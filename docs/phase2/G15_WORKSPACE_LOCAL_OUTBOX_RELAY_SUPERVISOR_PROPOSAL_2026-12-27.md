# G15 Workspace-local Outbox Relay — Supervisor Technical Design Proposal

Date: 2026-12-27  
Status: **SUPERVISOR PROPOSAL — NOT IMPLEMENTED; NOT A PLATFORM SECURITY APPROVAL**  
Authority: Product Owner approved the physical topology in G15: logically shared/Platform-governed Outbox, physically local transactional table per Workspace database. This document proposes a safe relay protocol consistent with that decision.

## 1. Decision boundary and architecture

The authoritative Series transaction runs inside one Workspace database. It must atomically:
1. perform the authorized Series cancellation/replacement;
2. append the corresponding notification intent to that Workspace's Platform-governed transactional Outbox.

The local transaction must not call a remote queue/provider and must not depend on network availability. No cross-database distributed transaction participates in the Series commit.

A Platform-operated Relay reads eligible local Outbox events and forwards them to a central durable inbox/queue. A separate central Dispatcher performs recipient resolution, delivery-time authorization, preference checks, content freshness checks, provider dispatch and suppression/retry policy.

Logical flow:

Workspace DB (Series + local Outbox, one commit)
→ tenant-scoped Relay
→ central durable Inbox (deduplicated)
→ Dispatcher (fresh authorization/content checks)
→ provider adapter

The central Inbox is a delivery-work projection, not the source of truth for whether the Series operation committed. The local Outbox remains the durable source until central acceptance is durably acknowledged.

## 2. Local Outbox event contract

Use a versioned, typed event envelope. Candidate fields (final names/types are schema work):
- immutable event UUID;
- Workspace ID and stable Workspace-database identity;
- aggregate type and Series ID;
- Student ID;
- event type (e.g. Series cancelled/replaced) and schema version;
- occurred-at timestamp;
- idempotency/deduplication key;
- minimal immutable operation facts needed to interpret the event (not a copied student/Series record);
- audience intent categories, not stale recipient assignments (student; current responsible counselor; currently authorized parent);
- provider/configuration version reference selected for this event, without raw credentials;
- relay state/attempt metadata separated from immutable event facts.

Do not put notification body text, full student data, former-counselor identity, parent contact details, provider secrets or broad authorization snapshots in the event. Recipient identities and permissions are resolved/revalidated at dispatch time. If a stable student platform-user reference is required, use a non-secret opaque identifier and protect it as sensitive metadata.

The event payload must be encrypted at rest where it contains sensitive identifiers/facts. Encryption keys and provider credentials remain in Platform-controlled secret/key systems; no raw secret appears in the Workspace Outbox.

## 3. Relay and central Inbox protocol

Recommended at-least-once relay with idempotent central acceptance:

1. Relay discovers the Workspace database from trusted Platform routing metadata, never from a caller-supplied database/tenant selector.
2. Relay connects using a Workspace-scoped, least-privilege credential. Do not give one global database credential access to every Workspace. Exact credential issuance, rotation and network policy require Platform Security approval.
3. Relay claims a bounded batch using a database-safe lease/claim operation. Claiming must not hold a database transaction open during network I/O.
4. Relay sends the immutable event envelope and stable event ID to the central Inbox.
5. Central Inbox enforces a unique key on (Workspace ID, event ID) and stores the accepted event durably. Repeated submissions return the same acceptance result and do not create duplicate work.
6. Only after durable central acceptance does Relay mark the local event as forwarded/acknowledged.
7. If Relay crashes after central acceptance but before local acknowledgement, it resubmits; central uniqueness makes the replay harmless.
8. If the central acknowledgement is uncertain, Relay must query/reconcile by the same event key before treating the event as failed or issuing another delivery intent.
9. If local acknowledgement fails, keep the event eligible for safe re-forwarding. Never delete the local event merely because a network request was attempted.

This protocol provides at-least-once transport with idempotent acceptance. It does not claim exactly-once provider delivery.

## 4. State separation

Keep three state machines distinct:

**Local relay state** (transport from Workspace DB to central Inbox): pending, leased, forwarded/acknowledged, retryable failure, relay dead-letter/manual review.

**Central notification state** (recipient/provider lifecycle): pending authorization, dispatching, sent/accepted, transient retry, suppressed terminal, provider-uncertain/manual review, delivery dead-letter.

**Domain Series state**: scheduled/completed/cancelled under the Series contract. Notification state must never roll back or rewrite Series state.

A privacy/security suppression is terminal and is never retried. A transient relay failure and a transient provider failure are separate failure domains with separate bounded retry policies and observability. Numeric retry limits/backoff values remain Platform-configurable and are intentionally unspecified.

## 5. Tenant isolation and privilege boundaries

- Local Outbox schema/table ownership is Platform-governed within each Workspace database; ordinary Runtime, counselor, student, parent, unrelated Worker and Workspace manager principals receive no direct payload access.
- The Relay receives only the minimum read/claim/acknowledgement permissions required for that one Workspace database. Separate read/claim and acknowledgement privileges where practical; immutable event columns must not be updateable by Relay.
- Do not use database-owner, superuser, BYPASSRLS or cross-tenant global credentials for routine Relay work.
- Workspace/database identity must be checked against trusted routing metadata and the event's Workspace ID before forwarding.
- Central Inbox writes must be tenant-scoped and deduplicated; central Dispatcher must not infer authorization from possession of an event.
- All administrative access, replay, re-drive and manual resolution commands are authenticated, least-privileged and audited.
- Cross-Workspace negative tests must include guessed event IDs, wrong Workspace IDs, wrong database routing, replay across tenants and compromised/over-broad Relay credentials.

The precise principal model, credential lifecycle, network topology, and grants require Platform Security approval. This proposal does not authorize them.

## 6. Delivery-time authorization and transfer race

The central Dispatcher must resolve current recipients and revalidate:
- current student ownership/responsible counselor;
- recipient's current object/relationship authorization;
- parent scope and authorization, if applicable;
- current notification preferences/opt-in;
- content validity and minimum-disclosure rules;
- provider/configuration eligibility and secret availability.

The authorization decision must be serialized with Control Plane ownership transfer so a former counselor cannot receive a notification after cutover. Request-start checks, Workspace inbox projections, stale leases, TTL caches and caller-supplied generations are insufficient. If the Dispatcher cannot prove current authorization at the valid serialization point, it must suppress/defer without sending.

The exact read/delivery release fence, transaction ordering, verifier protocol and failure semantics are RF-01 / Platform Security work. This document does not resolve or override RF-01.

## 7. Crash, replay and failure matrix

| Failure point | Required recovery |
|---|---|
| Series transaction rolls back | Outbox insert rolls back; no central event exists |
| Series transaction commits, process crashes before relay | Local pending event remains and is later relayed |
| Relay crashes after claim, before central submit | Lease expires/recovery makes event eligible again |
| Central Inbox accepts, relay crashes before local ack | Relay resubmits same key; central unique key returns existing acceptance |
| Central ack is lost/uncertain | Query central Inbox by same key; do not blindly create a new event |
| Local ack fails after central acceptance | Safe re-forward; central deduplication prevents duplicate work |
| Dispatcher crashes before provider handoff | Central work remains retryable under bounded policy |
| Provider accepts, Dispatcher crashes before recording result | Reconcile provider status/idempotency key; if unsafe to retry, mark uncertain/manual review |
| Recipient authorization/preferences revoked before delivery | Terminal suppression; no retry even if later re-enabled |
| Provider secret revoked/unavailable | Recoverable operational failure; no fallback secret/provider; revalidate before retry |

## 8. Required acceptance tests

Minimum executable tests before enabling any delivery path:

1. Series mutation + Outbox insert commit atomically.
2. Any failure in Outbox insert rolls back the Series mutation.
3. Series commit survives Relay/central queue outage.
4. Relay duplicate pickup and lease expiry do not lose events.
5. Crash after central acceptance but before local acknowledgement is deduplicated.
6. Lost/uncertain central acknowledgement is reconciled by stable event key.
7. Wrong Workspace/database routing is rejected.
8. Relay credential for Workspace A cannot read/claim/ack Workspace B events.
9. Runtime, Worker (non-Relay), counselor, student, parent and Workspace manager cannot read or mutate Outbox payloads.
10. Immutable event facts cannot be changed by Relay acknowledgement operations.
11. Central Inbox uniqueness is enforced at the database boundary.
12. Transfer-vs-delivery race never sends to former counselor after authoritative cutover.
13. Parent authorization and notification preferences are checked at actual dispatch.
14. Suppression is terminal and cannot be re-driven through retry/DLQ.
15. Provider-accepted/unknown outcome is reconciled without blind duplicate disclosure.
16. Secret revocation fails closed and never leaks secret material.
17. Payload/log/audit inspection proves no body, unnecessary student data or former-counselor identity is exposed.
18. Retention and deletion controls preserve required audit while honoring approved data minimization.

Tests must run on disposable synthetic databases and exact PR head. No production delivery path is authorized by passing these tests alone.

## 9. Open decisions and explicit non-authorizations

Still required:
- Platform Security approval of Relay identity, per-Workspace credential provisioning/rotation, network access and exact database grants.
- RF-01 approval of delivery-vs-transfer serialization and authoritative proof binding.
- Final event schema, central Inbox schema, lease/claim mechanism and acknowledgement contract.
- Provider-specific idempotency/status reconciliation.
- Retention periods, operational thresholds, retry values and DLQ manual procedures.
- Independent security review and exact-head PostgreSQL acceptance evidence.

Not authorized:
- Production notification delivery;
- Runtime or Worker production grants;
- global cross-tenant database credential;
- production keys/secrets/certificates;
- migrations or deployment;
- real student/customer data;
- Phase 3 start or Phase 2 acceptance.

D-014 synthetic-only remains in force. Phase 2 remains NOT READY and Phase 3 NOT AUTHORIZED until all existing Critical blockers and phase gates are resolved.
