# G-17 Assignment and Activity Source-Event Design Brief

**Status:** Supervisor technical analysis — NOT APPROVED as a product contract; no SQL/runtime implementation authorized by this document.  
**Date:** 2026-12-10  
**Scope:** Phase 2 raw Progress facts only; synthetic data only (D-014).  
**Current branch:** PR #15, `implementation/phase2-supervisor-remediation-2026-12-04`.

## 1. Verified current schema

The current Workspace schema has:

- `assignments(assignment_id, student_id, ..., state, created_by_membership_id, created_at)`, with states `assigned`, `in_progress`, `submitted`, `reviewed`, `overdue`, `cancelled`. It has a unique key on `(assignment_id, student_id)`, but no append-only state-transition event table.
- `activities(activity_id, student_id, ..., state, created_by_membership_id, created_at, completed_at)`, with states `planned`, `in_progress`, `completed`, `overdue`, `cancelled`. It has no append-only lifecycle/completion event table.
- `progress_base_facts` currently exposes five source families: Study Session, Test Attempt, Exam Result, completed Review, and Class Session Attendance. The view currently emits NULL for source actor membership in all five families.
- The existing Activity/Class/Assignment domain contract says defer, carry-forward, cancellation and completion should be explicit events with actor, timestamp and reason code, but the contract remains marked DRAFT / NOT APPROVED.
- Existing G-17 boundary approval authorizes structured raw facts, not an arbitrary metric catalog, mastery formula, aggregate or Risk Engine.

These are schema/document findings, not proof of API or production behavior.

## 2. Why no event SQL is added in this batch

Three authority gaps prevent a safe implementation:

1. **Transition policy:** the schema lists valid state values, but does not approve the allowed from-state → to-state graph, actor types allowed for each edge, or whether `overdue` is a stored transition or a time-derived condition. State membership is not a transition contract.
2. **Authenticated actor/system identity:** the source rows only retain creator in some places; creator is not the actor who later changes state. Lifecycle's principal/execution boundary is separately blocked in §3.1 of the Phase 2 execution plan. A nullable actor field can preserve unknown history, but it does not authorize new writes or establish who performed them.
3. **Effective-time semantics:** no approved rule defines whether an overdue transition is effective at the due instant, at the worker's observation time, or at a counselor action time. These must not be conflated. Historical timestamps must not be backfilled from `now()`.

Adding event tables without resolving these points would create an auditable-looking but semantically unreliable ledger.

## 3. Proposed minimum logical contract (design recommendation only)

If the relevant authorities approve it, Assignment and Activity lifecycle events should be separate typed event sources, not a generic polymorphic `source_type/source_id` table.

Each source-specific event should, at minimum, preserve:

- immutable event identity;
- source record ID and the same student ID, enforced with a composite foreign key;
- explicit event kind and prior/new state where applicable;
- effective timestamp and database-recorded timestamp as distinct values;
- actor classification (authenticated member, trusted system process, or unknown historical actor) and a membership reference only when verified;
- reason code/reference where the event requires one;
- idempotency identity and canonical payload fingerprint;
- transaction/correlation identity sufficient to prove projection and event commit atomically.

The source row remains the current-state projection; the event ledger is append-only history. Every permitted state change must update the projection and append exactly one matching event in the same transaction. Event UPDATE/DELETE must be rejected. Concurrent transitions must lock the source row and validate the expected prior state. Same-key/same-payload replay must return the original result; same-key/different-payload must fail.

This recommendation does not select transition edges, reason-code vocabulary, event actor permissions, or worker authority.

## 4. Progress projection rules

Once authoritative source-event tables exist and pass tests:

- expose only reportable, typed raw facts;
- preserve one Progress fact per source event, with a stable source-event identity;
- preserve effective and recorded timestamps separately;
- populate actor membership only from a verified event actor; leave historical unknown actor as NULL;
- do not infer actor from `created_by_membership_id`;
- do not manufacture historical completion times;
- do not add aggregates, scoring formulas, mastery scales, weights, thresholds, or Risk Assessment writes.

A view row should be traceable to exactly one authoritative source row/event. The projection must remain read-only and RLS-aware.

## 5. Required regression tests after policy approval

- every approved transition edge succeeds; every unlisted edge fails;
- wrong prior-state / stale expected-version update fails;
- cross-student event FK fails;
- event and projection update commit atomically or both roll back;
- event UPDATE/DELETE is rejected;
- actor mismatch and unverified actor are rejected for authenticated actions;
- trusted system event is accepted only through its separately approved non-user execution path;
- effective_at and recorded_at remain distinct;
- historical unknown actor/time remains NULL;
- same idempotency key and payload returns the original event; changed payload fails;
- concurrent duplicate transitions produce exactly one authoritative event;
- RLS hides facts from unassigned counselors and other Workspaces;
- Progress view exposes one row per source event and no derived metric/formula fields;
- runtime cannot bypass the event command or write directly to event/projection tables.

## 6. Decisions / evidence required before implementation

| Item | Required authority | Required output |
|---|---|---|
| Assignment transition matrix and actor permissions | Product Owner / educational domain owner | Exact allowed edges, actors, terminal states, and treatment of overdue |
| Activity lifecycle matrix and required reasons | Product Owner / educational domain owner | Exact events, allowed edges, reason requirements, carry-forward semantics |
| Trusted authenticated member command boundary | Platform Security | Approved principal-to-command execution design and privilege tests |
| Trusted system/worker identity | Platform Security / Operations | Non-impersonable identity, event attribution, replay and failure semantics |
| Effective-time rules for automatic overdue events | Product Owner / Operations | Explicit distinction between due time, observed time and recorded time |

No decision is inferred by this brief.

## 7. Gate

**G-17 Assignment/Activity source-event implementation: BLOCKED pending the decisions/evidence above.** The current five-family typed Progress projection remains partial. Do not mark G-17 complete, do not enable a new runtime write path, and do not move to Phase 3.

**Phase 2: NOT READY. Phase 3: NOT AUTHORIZED. D-014 synthetic-only remains mandatory.**


## 8. Product Owner decision — immutable event history (2026-12-10)

**Decision:** Every Assignment and Activity state change is an independent, permanent, append-only event. A correction or reversal is represented by a new event; an earlier event is never updated, deleted, or overwritten.

**Authority:** Explicit Product Owner confirmation in the 2026-12-10 conversation. This resolves the event-history mutability question only.

**Consequences for the eventual implementation:**
- Event rows are immutable after insertion for all application roles.
- Corrections/reversals must append a new event and preserve the original event.
- The current-state source row remains a projection of the accepted event history and must be updated atomically with the new event.
- No correction mechanism may rewrite historical actor, effective time, recorded time, prior/new state, or reason on an existing event.

**Still unresolved and blocking implementation:** exact Assignment and Activity transition graphs; actor permissions for each edge; trusted authenticated-member and worker/system execution authority; reason-code policy; and automatic-overdue effective-time semantics. This decision does not authorize SQL/runtime implementation or determine those policies.

The design recommendation for separate typed Assignment and Activity event sources, stable event identity, effective/recorded timestamps, idempotency, same-student integrity, concurrency control, and immutable history remains a technical recommendation pending full policy/security approval.

**Gate unchanged:** G-17 event implementation BLOCKED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 9. Product Owner decision — overdue is derived (2026-12-10)

**Decision:** `overdue` is a derived status, not an independent state-transition event. Passing a due time alone must not create an Assignment or Activity event. The read/report layer may derive an overdue indication from due-time data and an explicit reference time; it must not write a synthetic overdue event or overwrite the source state.

This decision is paired with §8: all actual Assignment/Activity state changes remain permanent append-only events, and corrections/reversals append new events.

**Important schema reconciliation:** the currently reviewed schema enumerates `overdue` among stored Assignment/Activity states. That existing representation is not silently approved by this decision. Before implementation, the schema/domain contract must be reconciled so the persisted lifecycle state and the derived overdue indication are distinct. Do not silently drop or reinterpret existing values without a migration and historical-data policy.

**Still unresolved:** exact due-time boundary; timezone/DST semantics; which underlying states may be displayed as overdue; treatment of changed/missing due dates, deferrals, pauses and cancellations; authoritative reference time for reports; and how overdue is represented in read models/API responses. These are not decided by choosing the derived-status model.

**Gate unchanged:** G17-1 remains BLOCKED. No event SQL, runtime/API write path, or automatic Worker transition is authorized. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## 10. Supervisor schema-reconciliation proposal — not approved (2026-12-10)

The Product Owner decision in §9 makes `overdue` a derived indication, while the current Assignment/Activity state enumerations still persist `overdue`. The Supervisor prepared `docs/phase2/G17_OVERDUE_SCHEMA_RECONCILIATION_OPTIONS_2026-12-10.md` to compare two safe options:

- **Option A (recommended):** remove `overdue` from persisted lifecycle states and expose only a derived read-model indication against an explicit `as_of` timestamp; rebuild disposable synthetic databases or quarantine retained legacy values without guessing their prior state.
- **Option B:** retain `overdue` only as a deprecated legacy value, prohibit new writes to it, and expose a separate derived read-model indication.

**Status:** proposal only; Product Owner decision required before changing the schema or indexes. No migration or event SQL is authorized. The due-time boundary, timezone/DST, eligible states, due-date edits, deferrals/pauses/cancellations, report reference time, and API representation remain independently unresolved.


## 11. Product Owner Option A and exact-head schema QA — 2026-12-11

The Product Owner selected Option A for overdue schema reconciliation. This supersedes the earlier proposal-only wording in §10 and the older schema inventory in §1: the canonical draft schema no longer permits `overdue` in persisted Assignment/Activity states. The Activity due-date partial index covers only persisted `planned` and `in_progress` states.

The change was verified on exact commit `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778` by PostgreSQL 16 Actions run #1082 (`48629267389`). The job log records PASS for G17-OVERDUE-01..03 and the Activity source integrity suite completion. The independent Supervisor re-review closes G17-H01 for draft-schema scope only.

**Still not approved or implemented:** overdue calculation semantics and API representation; transition matrices; actor permissions; trusted worker/system authority; immutable Assignment/Activity event ledger and commands; source actor provenance. Passing CI does not authorize any of these.

The current state contract remains DRAFT / NOT APPROVED. No production migration, runtime/API write path, automatic overdue Worker, or production trust key is authorized. D-014 synthetic-only; G-17 remains OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.

## 12. Consolidated policy reconciliation after Product Owner decisions — 2026-12-11

The earlier open-policy statements in §§2, 3, 5, 6, 8, 9, 10 and 11 are historical and are superseded to the extent specified below. This addendum is the current policy crosswalk; it does not authorize implementation.

### 12.1 Approved business policy
- **Immutable event history:** every actual Assignment/Activity state change is a permanent append-only event; correction/reversal, when separately authorized, is a new event and never an update/delete of the old event.
- **Overdue:** derived read-only status, never a persisted lifecycle state or synthetic event. Canonical schema excludes `overdue`; G17-OVERDUE-01..03 passed run #1082.
- **Assignment and Activity transition/actor matrix:** Product Owner approved the exact MVP matrix in `G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`. Only listed transitions/actors are allowed. Student self-actions and responsible-counselor actions must be checked at command time against the verified principal and current relationship. Parent/guardian and Worker/system have no state-changing authority in MVP. Unlisted transitions are denied.
- **Overdue read model:** Product Owner approved Option A in `G17_OVERDUE_READ_MODEL_POLICY_DECISION_2026-12-11.md`: strict `due_at < as_of`; eligible Assignment states `assigned/in_progress`; eligible Activity states `planned/in_progress`; null due dates and terminal/submitted/cancelled states excluded; absolute-instant comparison; Workspace timezone only for display and local-input interpretation; DST gaps/overlaps must be rejected or explicitly resolved; due-date edits must be auditable; historical reports retain immutable `as_of` and due-date basis; no inferred deferral/pause/carry-forward/reschedule; live query uses one trusted server/database instant; unresolved due-time input is not-calculable.

### 12.2 Consequences for technical design
- Do not create a system/Worker lifecycle event path in MVP. Worker/system is not a permitted business actor for Assignment/Activity state changes.
- Historical rows with unknown actor or unknown event time remain explicitly unknown; never infer actor from creator or backfill effective time from `now()`.
- Keep Assignment and Activity event sources separately typed with same-student composite integrity, append-only enforcement, idempotency/payload binding, expected-prior-state checks, source-row locking, atomic event-plus-projection update and RLS.
- `effective_at` and `recorded_at` remain distinct fields, but the authority and input semantics for `effective_at` must be specified in the command contract; do not accept caller-controlled historical timestamps by default.
- Due-date edits are auditable domain changes, but their actor/authority and exact edit-history mechanism still require a separately approved contract.
- The transition matrix requires a reason for counselor return/cancellation. The canonical reason-code vocabulary, whether supplementary text is permitted, and retention/redaction rules remain undecided; do not invent values.
- Append-only history does not itself grant anyone a generic correction/reversal capability. Correction authority and the allowed correction event kinds remain separately gated.

### 12.3 Remaining gates before event implementation
1. Platform Security approves and tests the trusted authenticated-principal-to-database-command execution boundary. Current lifecycle synthetic executor containment must not be bypassed.
2. Product Owner/educational domain owner decides the outstanding reason-code vocabulary and any correction/reversal authority not already defined by the approved transition matrix.
3. Platform Security/Operations define request freshness, idempotency scope, replay/revocation handling, audit correlation and command transaction boundary for this domain.
4. Implement typed Assignment/Activity event tables and narrowly scoped commands only after gates 1–3; no direct Runtime table writes.
5. Wire PostgreSQL 16 tests for every allowed/denied edge, actor/object/tenant scope, stale state, same-key replay and changed-payload rejection, append-only enforcement, atomic rollback, concurrency, RLS, and exact one-fact-per-event Progress projection.
6. Obtain independent review on exact tested head.

**Current disposition:** G17-H01 closed for draft-schema scope; H02 partially resolved at policy level; H03 overdue policy closed at policy level; H04 event implementation/tests open; M01/M02 provenance and complete typed Progress coverage open. G-17 remains OPEN/BLOCKING. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. No event SQL, API/Worker writes, production grants/keys, migrations, deployment or real data are authorized.
