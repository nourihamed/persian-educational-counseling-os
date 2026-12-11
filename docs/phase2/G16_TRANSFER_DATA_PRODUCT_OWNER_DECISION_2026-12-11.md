# Product Owner Decision Brief — G-16 data during cross-Workspace transfer (X-07)

**Date:** 2026-12-11  
**Status:** DECISION REQUIRED — NO PRODUCT DECISION MADE  
**Scope:** G-16 DailyRoutine counter definitions, counter versions, event history, actor attribution and idempotency across Workspace transfer  
**Related:** G16_UNRESOLVED_DECISIONS.md §X-07; CROSS_WORKSPACE_TRANSFER_SAGA_CONTRACT.md; TRANSFER_WORKFLOW_CONTRACT.md; Q-020 retention  
**Data boundary:** D-014 synthetic-only. This brief authorizes no implementation.

## 1. Decision required

When a student moves from source Workspace A to destination Workspace B, what happens to the student's G-16 data?

G-16 data includes:
- counter definitions attached to DailyRoutine;
- append-only counter versions (unit, target/configuration and effective dates);
- immutable progress/correction events;
- actor attribution (actor_membership_id, actor_student_id);
- event idempotency keys and request fingerprints;
- timezone/local-date and recorded/occurred timestamps needed to interpret history.

The source and destination Workspace databases have distinct local membership and student identifiers. A source actor UUID cannot be copied as though it identifies the same person in the destination. A source idempotency key cannot automatically be treated as a destination replay guard. The transfer contracts require allowlisted, versioned manifests and staging isolation; no G-16 transfer staging/import path is implemented.

## 2. Product options

| Option | Transfer behavior | Consequence |
|---|---|---|
| **A — Full ledger transfer** | Transfer definitions, versions and all events. Preserve original actor identity through a reviewed cross-Workspace identity mapping or immutable external attribution reference. Define destination idempotency namespace and replay behavior. | Best continuity and audit history, but highest identity/privacy/security complexity. Must prevent false attribution, duplicate replay and unauthorized history injection. |
| **B — Derived state only** | Transfer current aggregate values, not the event ledger. | Simpler destination view, but loses the approved append-only source evidence and cannot independently reconstruct or audit the aggregate. |
| **C — Exclude all G-16 data** | Transfer none of the definitions, versions or events. Destination starts with no G-16 counters. Source retains its history subject to Q-020 retention and approved access/disposition rules. | Safest and simplest for MVP transfer; student loses continuity at destination. Source retention does not mean the former counselor retains read access after cutover. |
| **D — Definitions only** | Transfer counter definitions and versions, but not events. | Destination can continue the same counter structure, but prior progress/history is absent and targets may appear without the evidence that produced them. |

## 3. Decision dimensions that must not be silently inferred

If A is selected, Platform Security and Product Owner must separately define:
1. Whether original actor identity is represented by a stable Platform principal reference, a verified identity mapping, or an explicitly marked historical/unresolved actor. A bare source membership UUID is not sufficient.
2. Whether the student and former counselor remain attributable as historical actors after the source Workspace is closed to them.
3. Whether a source event idempotency key is preserved as historical metadata, transformed into a destination namespace, or retained only in a transfer import receipt. It must not be accepted by the live destination command as a replay credential.
4. How same-event duplicate import, retry after partial staging, manifest re-drive and changed-payload replay are detected.
5. How corrections that reference earlier progress events preserve referential integrity and the full correction chain.
6. Whether source Workspace history remains retained, who may access it, and how Q-020 retention/legal hold/deletion applies after ownership changes.
7. Whether destination users can see imported historical events, and which original actor details may be disclosed.

If B or D is selected, the system must not present imported values/definitions as if the original event history existed. Provenance must explicitly state that source events were not transferred.

If C is selected, the product must explain that destination G-16 starts empty; source retention must remain subject to Q-020 and the post-transfer read fence. Exclusion from the transfer manifest is not permission for the old Workspace to keep serving data to former counselors.

## 4. Security and integrity requirements for any option

- Transfer manifest remains explicit allowlist; excluded categories are recorded.
- Destination staging is inaccessible to application users until validation and cutover.
- Imported records are never inserted through the live G-16 append command.
- No caller-supplied actor UUID, source Workspace UUID, ownership generation or idempotency namespace is trusted.
- Preserve immutable source provenance and timestamps; do not rewrite historical occurred_at, recorded_at, timezone or local-date basis.
- No duplicate event, correction chain break, cross-tenant reference or false actor attribution is permitted.
- Any selected path requires manifest versioning, schema compatibility, checksum/count validation, failure recovery and exact-head PostgreSQL/service tests.
- No G-16 runtime or transfer import path is enabled until X-06 trusted ownership/read fencing and X-03/PS-1..PS-8 identity/projection trust are resolved.

## 5. Current fail-closed behavior — not a PO decision

Until the Product Owner and Platform Security decide otherwise, the current allowlist has no G-16 entity types. Therefore G-16 counters, versions and events are excluded from every transfer manifest by absence. This is a temporary safety posture, not a selected long-term product option.

The source history's retention and access are governed separately by Q-020 and the post-transfer read-fencing contract. Exclusion does not authorize stale source reads.

## 6. Supervisor assessment

No option is selected on the Product Owner's behalf. This is a product continuity/privacy decision with material consequences for educational history and auditability.

**Decision required from Product Owner:** select A, B, C or D, or provide a separately specified alternative.

**Platform Security co-approval required:** actor identity mapping, idempotency/replay semantics, staging/import trust boundary, source retained-history access and any signed projection/manifest mechanism.

**Supervisor recommendation:** keep the current fail-closed exclusion and do not implement transfer of G-16 data until the decision and security contract are approved. Do not treat the current exclusion as proof that source retention/access is safe; X-06 read fencing remains CRITICAL.

## 7. Gate impact

- X-07 remains OPEN / HIGH pending Product Owner + Platform Security decision.
- OWN-24 remains blocked; no executable G-16 transfer test is claimed.
- X-06 / RF-01 remains CRITICAL / BLOCKING.
- G-16 remains OPEN / BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.
- D-014 synthetic-only. No production keys, grants, migrations, transfer importer, runtime writes or real data are authorized.
