# G-15 Notification Outbox, Delivery and Privacy Decisions

Date: 2026-12-27  
Status: **PRODUCT OWNER POLICY DECISIONS APPROVED — DESIGN/IMPLEMENTATION/SECURITY VERIFICATION OPEN**  
Scope: Review Series cancellation/replacement notifications and related delivery lifecycle.  
Authority: Product Owner decisions recorded in the 2026-12-26/27 conversation. This record does not grant production permissions or approve Platform Security trust controls.

## 1. Core transaction and Outbox ownership

1. The core Review Series operation (including cancellation or replacement) is independent of notification delivery. A delivery failure must never roll back an already committed Series operation.
2. The Series state change and its notification Outbox event(s) must be committed atomically in the same database transaction. A committed operation must not lose its required notification event due to a crash between the domain write and enqueue.
3. The Outbox is Platform-owned and shared, with a validated `workspace_id` tenant boundary on each Workspace-scoped event.
4. Tenant isolation must be enforced at database and Worker/service boundaries, not only in the API. No Workspace can read or mutate another Workspace's events.
5. The dedicated notification Worker and explicitly authorized Platform services receive least-privilege access through controlled paths. Counselors, parents, ordinary users, unrelated Workers and Workspace managers have no direct Outbox access.
6. Outbox payloads are minimal. Sensitive stored content must be encrypted. Prefer identifiers and immutable event facts over copied student records or unnecessary personal data.

## 2. Recipient and delivery-time authorization

1. Cancellation/replacement notifications are intended for the student and the currently responsible counselor. A parent may be notified only when current parent authorization and applicable notification preferences permit it, and only within that parent's access scope.
2. Do not notify a former counselor merely because that counselor previously owned a private Template or was historically responsible for the student.
3. Revalidate recipient authorization at actual delivery time, not only when the Outbox event is created.
4. Revalidate current student responsibility. If responsibility has transferred, the former counselor must not receive the notification. The current counselor may receive a properly scoped notification only if current authorization and preferences permit it.
5. Delivery and responsibility transfer must have a deterministic serialization/authorization point. If current authorization cannot be proven at the delivery point, suppress or defer delivery and record a privacy-safe outcome. Never send on uncertainty.
6. Revalidate notification preferences/opt-in at actual delivery. If the recipient disabled notifications after enqueue, do not send.
7. A suppressed event is terminal. Re-enabling authorization or preferences later does not authorize delivery of the old notification. A new valid event or explicitly authorized new command is required.

## 3. Content minimization and freshness

1. Notifications disclose only the minimum information necessary for the notification purpose and recipient scope.
2. Do not send stale content captured at Outbox creation when relevant information has changed before delivery.
3. At delivery, re-evaluate only the minimum variable information needed under current authorization, current student responsibility, current preferences and content validity.
4. Do not load or include the entire student or Series record merely to build a notification.
5. If content validity or permission cannot be established, suppress safely.
6. Do not disclose former counselor identity, historical private Template ownership, or other recipients' information in ordinary notifications.

## 4. Suppression and audit

1. Revoked authorization, disabled preferences, invalid/stale content, or inability to prove current authorization produce a terminal suppression/non-delivery outcome. They are not transient technical failures and must not be retried.
2. Retain a minimal durable audit record for suppressed/non-delivered events: event identifier, final outcome/status, timestamp, reason code, and only necessary technical metadata.
3. Do not retain the notification body or unnecessary sensitive student/recipient data in the suppression audit.
4. Detailed delivery/suppression audit records are restricted to explicitly authorized Platform Security and designated operational roles, with audited access.
5. Counselors and parents may see only a high-level status relevant to their own notification context. They must not see security details, reasons that expose another person's access/relationship, or other recipients' information. Workspace managers receive no blanket access to full notification audit history.

## 5. Transient delivery failures, retries and DLQ

1. Only transient technical delivery failures are retryable. Use bounded retries with exponential backoff and Platform-configurable maximum attempts and timing. Numeric limits are intentionally not fixed in this decision record.
2. After retry exhaustion, move the event to a Dead Letter Queue (DLQ) with durable, privacy-safe operational metadata.
3. DLQ inspection and reprocessing are restricted to explicitly authorized Platform operational personnel through limited, audited commands.
4. Reprocessing is permitted only after the transient technical cause is resolved and current recipient authorization, current student responsibility, notification preferences, content validity and duplicate-delivery status are revalidated.
5. Privacy/security suppression outcomes are terminal and must never be resent from the DLQ.
6. Workspace managers and counselors have no direct DLQ reprocessing authority.

## 6. Duplicate delivery and uncertain provider outcomes

1. Every delivery has a unique Outbox-level delivery/idempotency key.
2. Pass the same key to the external provider when that provider supports idempotent submission.
3. If a Worker crashes or the result is uncertain after provider handoff, reconcile/check provider delivery status before retrying where supported. Do not blindly resend.
4. If safe reconciliation is impossible, record an explicit uncertain/manual operational state rather than risking duplicate disclosure.
5. Document provider-specific capabilities and limits. Do not claim universal exactly-once delivery.

## 7. Provider binding and secret management

1. Each Outbox event is bound to its intended provider and a versioned provider-configuration reference/snapshot sufficient for deterministic delivery and audit.
2. A provider configuration change applies to new events only. Existing pending events remain bound to their original provider/configuration unless moved by a separate controlled, authorized, audited migration/re-routing command with duplicate-delivery safeguards and fresh authorization/privacy checks.
3. No silent bulk rerouting or deletion of pending events is permitted.
4. Provider API keys, tokens, passwords and other secrets are stored only in the Platform Secret Manager. Raw secrets must never be stored in Outbox payloads or ordinary database configuration tables.
5. Outbox events may hold only a non-secret reference to a versioned provider configuration/secret.
6. Secret access, rotation, revocation and administrative changes are restricted and audited.
7. If a secret is expired, revoked, unavailable or invalid, stop delivery and record a recoverable operational failure without exposing the secret. Do not silently use an older secret or switch providers.
8. After repair, retry only after revalidating current authorization, responsibility, preferences, content validity and duplicate-delivery status.

## 8. Required design and acceptance work — not yet implementation evidence

The following must be designed, implemented where in scope, and independently tested before any delivery path is enabled:

- Typed event schema and versioning; event-to-Series correlation; required `workspace_id`; recipient identity binding; payload minimization and encryption.
- Atomic Series mutation + Outbox insert, rollback tests, and crash/recovery tests.
- Database privilege/RLS and Worker tenant-isolation tests, including cross-Workspace guessed identifiers and direct object access.
- Verified-principal and current-responsibility binding, including transfer-vs-delivery race tests and fail-closed behavior on authority uncertainty.
- Recipient-specific authorization and preference revalidation tests, including parent scope and same-student/different-recipient negative tests.
- Stale-content tests and proof that the Worker reads only the minimum allowed data.
- Suppression reason-code catalog, terminal-state constraints, privacy-safe audit schema, retention/access controls and audit-access tests.
- Bounded retry, exponential-backoff, exhaustion, DLQ authorization/reprocessing, secret revocation/recovery and provider-change tests.
- Provider-specific idempotency/status-reconciliation contract and tests for crash-after-handoff/uncertain outcomes.
- Operational metrics/alerts and safe manual-review procedures that do not expose payloads or bypass authorization.

## 9. Explicitly unresolved / approval boundaries

- The exact technical serialization mechanism between delivery and Control Plane ownership transfer remains subject to RF-01 and Platform Security decisions. This Product Owner policy does not close RF-01 or authorize a local cache, stale lease, inbox fallback or caller-supplied generation.
- Platform-configurable retry numbers, timing, retention periods and operational thresholds are not selected here.
- The provider-specific guarantee and reconciliation mechanism must be assessed for each selected provider.
- Production principal/verifier trust, key custody, deployment, migrations, Runtime/Worker grants and production delivery activation remain separately gated.
- D-014 synthetic-only remains in force. No real student/customer data or Production activation is authorized.

## 10. Decision status

The policies in sections 1–7 are approved Product Owner decisions. Sections 8–9 are implementation, test, operational and Platform Security requirements—not claims of completion. G-15 remains open until the approved policies are reflected in the authoritative design, implemented at the correct boundaries, and independently verified on an exact GitHub commit with relevant tests.


## 11. Physical Outbox topology — Product Owner decision (2026-12-27)

**Decision: Option A.** The Outbox is logically shared and Platform-governed, but its transactional table is physically located in each Workspace database. “Platform-owned/shared” describes governance, schema contract, policy and centrally operated processing; it does **not** mean one physical central table in a separate Platform database.

1. The Review Series state transition and corresponding Outbox insert occur in the same Workspace-database transaction.
2. A central Platform-operated Relay/Worker discovers and processes Workspace-local Outbox events only through controlled, least-privilege tenant-scoped access. The relay forwards delivery work to the central processing/provider path using stable event and idempotency identifiers.
3. Each event is bound to its Workspace/database identity and validated workspace_id; no tenant can read or mutate another tenant’s Outbox.
4. Central forwarding is asynchronous and retryable. The local Outbox remains the durable source until a confirmed relay/acknowledgement state is recorded. Relay crash, duplicate pickup, uncertain acknowledgement and replay must be safe and tested.
5. No cross-database distributed transaction is required or permitted as a prerequisite for the Series commit. The local domain transaction is authoritative; downstream delivery remains eventual.
6. This topology does not weaken delivery-time recipient/responsibility/preference revalidation or RF-01. Exact serialization with Control Plane ownership transfer remains Platform Security-owned and OPEN.

This decision resolves the physical-placement ambiguity in §§1 and 8. It does not authorize implementation grants, production Worker access, migration, deployment or real data. Schema, relay protocol, database discovery, tenant credential isolation, acknowledgements, retention and acceptance tests remain design/implementation work.
