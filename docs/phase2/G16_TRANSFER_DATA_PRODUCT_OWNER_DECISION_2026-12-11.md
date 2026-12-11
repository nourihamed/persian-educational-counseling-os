# Product Owner Decision — G-16 history during counselor-to-counselor transfer (X-07)

**Decision date:** 2026-12-11  
**Status:** PRODUCT POLICY SELECTED — PLATFORM SECURITY CO-APPROVAL AND IMPLEMENTATION STILL REQUIRED  
**Scope:** G-16 DailyRoutine counter definitions, versions, immutable events, historical attribution and idempotency during student transfer between two counselors  
**Related:** G16_UNRESOLVED_DECISIONS.md §X-07; CROSS_WORKSPACE_TRANSFER_SAGA_CONTRACT.md; TRANSFER_WORKFLOW_CONTRACT.md; Q-020 retention  
**Data boundary:** D-014 synthetic-only. This decision authorizes no implementation.

## 1. Confirmed terminology and transfer boundary

For X-07, a Workspace is the counselor-owned workspace. Workspace A belongs to Counselor A; Workspace B belongs to Counselor B. The transfer is the student's transfer from one counselor to another.

Two separate operations/policies must not be conflated:

1. **Student ownership transfer:** the authoritative owner changes from Counselor A to Counselor B.
2. **Historical-data transfer:** an explicitly allowlisted set of the student's historical records is imported into Counselor B's Workspace.

Transferring history does not preserve, restore or imply any access for Counselor A after ownership cutover. The former counselor must fail authorization for protected student data after the ownership switch, regardless of whether history is copied, retained or excluded.

## 2. Product Owner decision

**Selected direction: transfer the student's complete G-16 historical record to the destination counselor, while concealing the identity of the previous counselor from the destination counselor.**

The intended G-16 transfer scope is:
- counter definitions attached to DailyRoutine;
- append-only counter versions (unit, target/configuration and effective dates);
- immutable progress and correction events, including correction-chain links;
- timestamps and interpretation context required to understand history (occurred_at, recorded_at, timezone and local-date basis);
- provenance sufficient to distinguish student-authored events from counselor-authored events without disclosing the former counselor's identity to the destination counselor.

### Destination visibility rule

The destination counselor may see that a historical action was performed by **the previous/responsible counselor** (or an equivalent neutral historical-actor label), but must not see the former counselor's name, account, contact details, membership ID, Workspace identity or other directly identifying attributes.

Do not rewrite historical events as if Counselor B performed them. Do not falsely attribute a prior counselor's actions to the student or to the new counselor.

### Restricted audit provenance

The system must preserve enough original source attribution in a separately protected Platform-level audit/provenance record to support integrity, dispute handling, security investigation and applicable retention obligations. This restricted mapping must not be exposed through destination Workspace APIs, reports, exports, notifications, file metadata or ordinary counselor UI. Access to it must be separately authorized and audited.

This is an explicit separation between:
- **what the destination counselor can see** (historical actor category, not previous counselor identity); and
- **what the Platform may retain under restricted controls** (original provenance needed for audit and governance).

## 3. What this decision does not settle

The product direction above is selected, but the following technical/security details remain subject to Platform Security co-approval and detailed design:

1. The exact pseudonymization/redaction model and field-level allowlist for destination payloads.
2. The restricted Platform provenance store, its access roles, audit trail, retention and deletion/legal-hold behavior under Q-020.
3. How source actor references are preserved without copying source membership UUIDs as destination identities.
4. Idempotency-key handling, replay protection, duplicate import detection and partial retry semantics. Source idempotency keys must not become destination live-command credentials.
5. Versioned transfer manifest, schema compatibility, correction-chain referential integrity, checksum/count validation and recovery.
6. Whether any non-G-16 educational history is included. This decision is limited to G-16; it must not be generalized to all student data without a separate approved scope.
7. Student/parent-facing disclosure and any legal/privacy notice requirements.

## 4. Mandatory security and integrity invariants

- Ownership transfer and historical-data transfer are distinct, separately auditable steps.
- The Control Plane ownership switch is authoritative. Counselor A's protected reads must fail immediately after cutover; delayed Workspace inbox/projection processing cannot preserve access.
- Destination import is allowlist-only and isolated in staging until validation and authorized cutover.
- Imported records are never inserted through the live G-16 append command.
- No caller-supplied actor UUID, source Workspace UUID, ownership generation or idempotency namespace is trusted.
- Preserve immutable event content, timestamps, correction links and source provenance; never relabel a historical counselor action as an action by Counselor B.
- The destination-facing projection must be tested for identity leakage across APIs, joins, lists/search/count/pagination, dashboards, reports/exports, files, notifications and background/service paths.
- The restricted provenance path must be separately authorized, audited and unavailable to ordinary Workspace principals.
- Any selected path requires manifest versioning, schema compatibility, checksum/count validation, failure recovery, duplicate/replay tests and exact-head PostgreSQL/service acceptance tests.
- No G-16 runtime or transfer import path is enabled until X-06/RF-01 read fencing and X-03/PS-1..PS-8 principal/projection trust are resolved and approved.

## 5. Current implementation posture

This is a Product Owner policy decision, not an implementation approval. The current fail-closed transfer manifest may continue excluding G-16 until the transfer design and Platform Security approval are complete. No G-16 transfer importer, runtime write path, production grant/key, migration, deployment or real-student-data use is authorized.

Source retention and access remain governed separately by Q-020 and the authoritative post-transfer read fence. Excluding data from an import does not authorize the former counselor to keep reading it.

## 6. Gate impact

- **X-07:** Product Owner policy direction selected; Platform Security co-approval and technical acceptance remain OPEN.
- **OWN-24:** remains blocked; no executable G-16 transfer test is claimed.
- **X-06 / RF-01:** remains CRITICAL / BLOCKING until implemented, tested and independently approved.
- **G-16:** remains OPEN / BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.
- **D-014:** synthetic-only. No production keys, grants, migrations, transfer importer, runtime writes or real data are authorized.

## Historical decision brief (superseded)

The original A/B/C/D options and decision context are retained below for traceability only. They are superseded by the Product Owner policy above and must not be used to claim that X-07 is still awaiting a choice among A-D.

## Original options and decision context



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


## 7. Platform Security handoff and acceptance

The detailed design/acceptance instrument is G16_X07_PLATFORM_SECURITY_DESIGN_ACCEPTANCE_CHECKLIST_2026-12-11.md. It defines the required field allowlist, destination identity concealment, restricted Platform provenance, ownership/read-fence invariants, import integrity, complete disclosure-surface inventory and proposed X07-OWN / X07-PRIV / X07-HIS / X07-IDEM / X07-REC / X07-SEC / X07-RACE / X07-Q020 acceptance cases.

All test IDs in that checklist are requirements only until executable tests are implemented and run. The existing Phase 2 CI run #1162 succeeded on exact commit 3b50aec60c701b3edf00cd59c97133d9ec9bc924; it predates the new X-07 checklist and does not execute its test IDs. A new exact-head run is required after the documentation update, and implementation-specific acceptance remains outstanding.

Platform Security co-approval remains mandatory. X-07 is not closed by this checklist.
