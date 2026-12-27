# G15 Current-Head Independent Supervisor Review

Date: 2026-12-27  
Reviewed PR: #15  
Reviewed head: `1979b838112146fa40522c606a1b6d5309879c1e`  
Base: `supervisor/phase2-independent-review-2026-12-03`  
Branch: `implementation/phase2-supervisor-remediation-2026-12-04`  
Status: **SUPERVISOR REVIEW — G15 NOT ACCEPTED; SYNTHETIC-ONLY**

## 1. Scope and evidence

Inspected the live PR metadata, changed-file inventory, exact-head workflow run, G15 notification policy record, Workspace-local Outbox Relay proposal, versioned Review Template design, current Review Series SQL, Review generation tests/race harness, architecture and unresolved-item register.

GitHub Actions run **#1571** (ID `52148925406`) completed **SUCCESS** on the exact reviewed head `1979b838112146fa40522c606a1b6d5309879c1e`, event `push`, job `postgres-draft-tests`. All reported test/documentation steps completed successfully. The workflow currently runs the existing PostgreSQL draft suites, including the Review progress and generation-race coverage, and a documentation consistency check.

**Evidence limit:** run #1571 does not contain a dedicated G15 Template lifecycle suite, local Outbox/Relay/central Inbox suite, notification delivery-time authorization suite, or transfer-vs-notification-delivery race suite. A successful general draft workflow is not evidence that these new G15 designs are implemented.

PR #15 remains Open / Draft / Unmerged; `mergeable=false`. No merge, main-branch change, migration, production grant, deployment, production key/verifier, or real-data operation was performed or authorized.

## 2. Summary

The Product Owner's G15 policy decisions and the physical Workspace-local Outbox topology are documented on the PR branch. The topology is architecturally preferable to a central cross-database transactional Outbox under the current database-per-Workspace model: Series mutation and local Outbox insert can share one Workspace transaction, while forwarding to a central Inbox is asynchronous and idempotent.

However, the inspected repository still contains **design documents rather than an implemented G15 Template + Series lifecycle + notification pipeline**. The current SQL remains a synthetic per-offset Review generator. It does not satisfy the approved end-to-end G15 contract.

## 3. Findings

### CRITICAL

1. **Existing platform blockers remain unchanged:** RF-01 authoritative read/ownership fencing, LIFECYCLE-ACTOR-01 verified actor binding/replay authorization, and WS-ISO-01 Production principal/verifier trust remain CRITICAL / OPEN / BLOCKING. G15 cannot bypass or independently solve these shared trust boundaries.

### HIGH

1. **G15-IMPL-01 — Versioned Template linkage is absent.**  
   The current `start_review_series` accepts caller-supplied `p_cadence_offsets integer[]`. It does not accept/resolve a selected `template_version_id`, validate Template ownership/visibility and Published status, or persist `template_id` / `template_version_id` with the immutable Series snapshot. The existing Template design itself states that the current schema has no Review Template/Version tables. This conflicts with the approved policy that Series must preserve the exact selected Published version. Keep caller-supplied cadence synthetic-only; it must not become the production command contract.

2. **G15-IMPL-02 — Series plus all Reviews are not created atomically.**  
   `start_review_series` inserts the Series and returns. `generate_review_for_offset` is a separate command that creates one Review for one offset. The current model therefore permits a committed Series with zero or partially generated Reviews and does not implement the Product Owner's requirement that the Series and every generated Review be inserted in one transaction. A new command must resolve the exact Published Template version, validate all cadence constraints, insert the Series and all Reviews in one transaction, and roll everything back if any row fails. Do not paper over empty Series by fabricating a Review.

3. **G15-IMPL-03 — Approved Series lifecycle commands are absent from the inspected G15 SQL.**  
   The inspected draft provides Series start and per-offset generation but no complete authorized command path for cancellation, replacement linkage/reason, linear replacement-chain enforcement, completion eligibility, zero-Review cancellation, or cancellation behavior for completed/in-progress Reviews. These are Product Owner decisions and require DB constraints/transactional commands plus regression tests.

4. **G15-IMPL-04 — Approved notification Outbox/Relay pipeline is not implemented.**  
   The new Outbox and Relay documents are proposals/policy records. The inspected Workspace G15 SQL does not create a transactional notification Outbox, relay state, central Inbox contract, deduplication acceptance path, or a controlled relay claim/acknowledgement command. The current CI workflow has no dedicated tests for these components. Keep notification writes disabled; the existing notification write freeze is correct until the typed command and principal model exist.

5. **G15-IMPL-05 — Date-only SQL model conflicts with the later approved temporal contract.**  
   Current generated Reviews store `scheduled_local_date` and IANA timezone; `scheduled_at` is explicitly NULL. The current tests state that no local wall-clock timestamp is accepted and treat DST gap/fold conversion as not applicable. The Product Owner later approved preserving local date/time, IANA timezone, offset and UTC instant, rejecting nonexistent/ambiguous local times unless explicit disambiguation is supplied, and never rewriting existing instants after timezone-rule changes. The implementation contract must reconcile these approved decisions before scheduling code is extended. Do not silently downgrade the approved time-of-day/DST policy to date-only behavior.

6. **G15-IMPL-06 — Idempotency fingerprint is not yet the approved full-intent contract.**  
   The current start fingerprint covers Activity, Student, timezone, reason and caller-supplied offsets. It cannot cover the missing Template version, start date/time, captured temporal rules, replacement relation/reason, or every other intent field approved by the Product Owner. Replay also occurs under the synthetic writer boundary without the future verified human actor/current-authorization-before-replay contract. A new canonical request contract must be versioned and checked at the transaction serialization point; do not extend the existing partial fingerprint by ad hoc field additions.

7. **G15-IMPL-07 — Platform scheduling bounds are not enforced.**  
   The inspected function validates non-empty, positive, unique offsets, but does not enforce the approved Platform-configurable maximum Review count or minimum interval. The numeric values remain intentionally unset; implementation must read validated Platform configuration and reject max+1 / interval violations before persistence. Do not invent constants or silently truncate/adjust cadence.

### MEDIUM

1. **G15-DOC-01 — Template design contains stale unresolved questions.**  
   Its earlier follow-up section asks whether lifecycle is Draft→Published and whether archived Templates are selectable, while later Product Owner decisions have resolved Draft→Published, immutable Published versions, archive blocking new Series, restore by authorized owner, one active Draft, discard terminality, optimistic concurrency, and archive/restore ownership-loss behavior. Reconcile the design document so historical questions are marked superseded/resolved and the full approved policy is represented once, without implying implementation.

2. **G15-QA-01 — Exact-head CI is green but G15-specific acceptance coverage is absent.**  
   Add dedicated synthetic PostgreSQL suites and deterministic race harnesses for Template lifecycle/visibility, atomic Series+Reviews creation, cancellation/replacement, idempotency, temporal/DST rules, Outbox atomicity, Relay crash/replay, tenant isolation, delivery-time authorization/preferences/content, suppression terminality, DLQ access and provider uncertainty. Each run must be tied to the exact PR head.

## 4. Architecture assessment

The approved topology is sound at the transaction boundary:
- Workspace DB: Series state + local transactional Outbox in one commit.
- Relay: tenant-scoped, least-privilege, at-least-once forwarding.
- Central Inbox: durable deduplicated acceptance keyed by Workspace/database identity + event ID.
- Dispatcher: delivery-time authorization, current responsibility, preferences, content validity and provider reconciliation.
- Provider delivery: no universal Exactly-once claim.

Important design constraints before implementation:
- Separate local relay state from central notification state and Series state.
- Central Inbox acceptance must be durable before local Outbox acknowledgement.
- Relay crash after central acceptance/before local acknowledgement must be safe to replay.
- No global cross-tenant database credential, database-owner, superuser or BYPASSRLS routine identity.
- Do not let possession of an Outbox event act as authorization to notify.
- Transfer-vs-delivery serialization remains governed by RF-01 / Platform Security; request-start authorization or stale Workspace projection is insufficient.
- Provider-specific idempotency/status reconciliation must be explicit; uncertain provider outcomes must not trigger blind resend.

## 5. Required implementation order

1. Reconcile the G15 Template design document against all approved Product Owner decisions; keep implementation status explicitly OPEN.
2. Define Template/Version schema, composite tenant FKs, ownership constraints, one-active-Draft uniqueness, immutable Published-version enforcement, archive/restore and audited command contracts.
3. Define the complete temporal/canonical request model, including date/time, IANA zone, offset/UTC instant, DST disambiguation, Template version, replacement data and canonical hash version.
4. Implement one synthetic-only `create_review_series_from_template` command that authorizes/revalidates, validates Platform cadence bounds, and inserts Series + every Review atomically.
5. Implement synthetic-only cancellation/replacement/completion commands and DB-level invariants, preserving completed/in-progress Reviews and the linear replacement chain.
6. Implement Workspace-local Outbox schema and atomic append in the same cancellation/replacement transaction; do not grant Runtime/Worker writes until trusted actor and command-specific security approvals exist.
7. Implement central Inbox deduplication and Relay claim/ack/replay using per-Workspace credentials only after Platform Security approval.
8. Implement Dispatcher recipient resolution and delivery-time authorization/preferences/content checks only after RF-01 provides an approved serialization mechanism.
9. Add the G15-specific PostgreSQL suites and deterministic concurrency/crash tests; verify exact-head CI.
10. Independently review all code, effective privileges, RLS, tenant isolation, audit, retention and failure behavior before any phase gate change.

## 6. Gate and authorization

- G15: **NOT ACCEPTED — POLICY APPROVED; IMPLEMENTATION AND SECURITY VERIFICATION OPEN**.
- Phase 2: **NOT READY**.
- Phase 3: **NOT AUTHORIZED**.
- D-014: **SYNTHETIC-ONLY**.
- No Production notification delivery, Runtime/Worker write enablement, migration, deployment, production principal/verifier, or real student/customer data is authorized.

This review records evidence and required work. It does not close RF-01, LIFECYCLE-ACTOR-01, WS-ISO-01, RUNTIME-WRITE-01 or any Product Owner/Platform Security approval boundary.
