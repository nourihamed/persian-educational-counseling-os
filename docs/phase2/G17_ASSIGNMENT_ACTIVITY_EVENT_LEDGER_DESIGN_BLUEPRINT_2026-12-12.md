# G17-H04 — Assignment/Activity Lifecycle Event Ledger Design Blueprint

**Date:** 2026-12-12  
**Finding:** G17-H04 — HIGH / OPEN  
**Authority:** Product Owner-approved G-17 transition/actor matrix dated 2026-12-11.  
**Dependency:** Platform Security approval of the trusted command/principal boundary remains mandatory.  
**Status:** Architecture blueprint and acceptance criteria only; no schema, SQL, API, grant, migration or write-path authorization.  
**Data boundary:** D-014 synthetic-only.

## 1. Supervisor disposition

The current Assignment and Activity rows store current lifecycle state, but the reviewed G-17 schema has no append-only event ledger and no atomic lifecycle command implementation. The Product Owner's transition matrix is a policy contract, not executable behavior.

**G17-H04 remains HIGH / OPEN.** Do not add a writable status endpoint, trigger, event table or Worker/system mutation before the trusted command boundary is approved and unresolved Product Owner-owned reason/correction/due-date questions are settled.

## 2. Existing reusable pattern

The existing PlanItem implementation provides a useful, already-tested draft pattern:

- `plan_item_status_events` is append-only and stores one transition per row.
- `(plan_item_id, seq_no)` is unique, preventing concurrent history forks.
- The event carries from/to status, actor category, actor reference, time and reason.
- Current status is projected from the latest event rather than independently mutated by an application writer.
- The guard binds claimed actor to `current_principal_student()` or `current_principal_membership()`, obtains authority locks, verifies the current state and applies the exact approved transition graph.
- RLS, privilege containment, truncate denial and transfer write-barrier coverage are explicit.

This is a pattern reference, not automatic approval to copy the PlanItem schema or semantics into Assignment/Activity. In particular, PlanItem's actor/reason/terminal/correction rules must not be silently imported into G-17.

## 3. Approved policy that implementation must enforce

The exact actor/from/to matrix approved by the Product Owner is the only permitted transition policy:

### Assignment
- assigned → in_progress: assigned student
- in_progress → submitted: assigned student
- submitted → reviewed: responsible counselor
- submitted → in_progress: responsible counselor + reason
- assigned/in_progress → cancelled: responsible counselor + reason
- reviewed/cancelled are terminal for ordinary workflow.

### Activity
- planned → in_progress: student
- in_progress → completed: student
- planned → completed: student
- planned/in_progress → cancelled: responsible counselor + reason
- completed/cancelled are terminal for ordinary workflow.

Additional approved constraints:
- Parent/guardian has no state-changing authority in MVP.
- Worker/system has no lifecycle write authority in MVP; overdue is derived and read-only.
- Actor is derived from the verified authenticated principal, never caller-supplied actor UUID.
- Student self-scope and responsible-counselor scope are checked at command time.
- Technical executor is not the business actor and must not impersonate.
- Every unlisted transition is denied.

The matrix does not authorize corrections/reversals, review outcome semantics, reschedule/defer/carry-forward/pause, historical backfill, or additional actor categories.

## 4. Recommended technical shape — for review, not an approved schema

### 4.1 Typed event integrity

Prefer separate Assignment and Activity event tables, or a common immutable event envelope with strongly typed subtype tables and real foreign keys. Avoid a generic `source_type/source_id` pair without relational integrity.

Each event must be bound to:
- immutable Workspace/tenant identity;
- student identity;
- exact Assignment or Activity identity;
- monotonically increasing per-object sequence;
- exact from-state and to-state;
- approved business actor category and verified actor reference;
- distinct technical executor/service identity;
- occurrence time and server-recorded time;
- correlation/command ID and idempotency key;
- reason fields only where approved policy requires them.

The exact column types, actor representation and reason vocabulary remain design inputs, not decisions in this document.

### 4.2 Actor and executor separation

The business actor must be derived inside the approved trusted command boundary from the verified principal context. A request-body actor UUID is never proof.

The event should preserve both:
- **business actor:** student or responsible counselor who is authorized to perform the transition;
- **technical executor:** the trusted service/database role that carried out the transaction.

Never substitute `session_user`, `current_user`, SECURITY DEFINER owner, Worker identity or `created_by_db_role` for the business actor.

### 4.3 Atomic transition command

A future command must, in one transaction:
1. Authenticate and bind the principal using the Platform Security-approved boundary.
2. Resolve the target object and its immutable Workspace/student relationship.
3. Acquire the canonical authorization and target-row locks in documented order.
4. Revalidate current membership, role, student self-scope or responsible-counselor assignment at the serialization point.
5. Read current state and verify expected from-state/sequence.
6. Match exactly one approved actor/from/to tuple.
7. Validate required reason presence and any subsequently approved reason vocabulary.
8. Resolve idempotency only after current caller and object authorization; replay must not disclose protected result to a now-unauthorized principal.
9. Append the immutable event and update any required current-state projection atomically.
10. Write audit metadata without secrets or unnecessary student payload.

Any failed step rolls back both event and projection. No Worker or scheduled job may mutate lifecycle state in MVP.

### 4.4 Current-state representation

Two acceptable technical patterns require comparative review:
- **Event-derived state:** current state is read from the latest event, as in PlanItem. This avoids duplicate mutable truth but may require indexes/materialized projection for read performance.
- **Atomic projection:** retain the current state column as a projection, but only the trusted command may update it in the same transaction that appends the event. A consistency constraint/test must prove projection equals the event tail.

Do not let application code write both independently. Choose only after measuring query/performance needs and reviewing lock semantics; the choice does not alter the approved transition policy.

## 5. Required acceptance matrix

These are proposed test IDs, not current executable tests.

| ID | Scenario | Expected result |
|---|---|---|
| G17-EVT-01 | Each approved Assignment transition | Only the exact approved actor/from/to edge succeeds |
| G17-EVT-02 | Each approved Activity transition | Only the exact approved actor/from/to edge succeeds |
| G17-EVT-03 | Exhaustive transition matrix | Every unlisted actor/from/to tuple is denied |
| G17-EVT-04 | Caller actor differs from verified principal | Deny; no event or projection mutation |
| G17-EVT-05 | No verified principal / invalid assertion / wrong audience | Fail closed |
| G17-EVT-06 | Student acts on another student's Assignment/Activity | Deny |
| G17-EVT-07 | Counselor is active but not responsible for target | Deny |
| G17-EVT-08 | Parent/guardian attempts transition | Deny |
| G17-EVT-09 | Worker/system/scheduler attempts lifecycle write | Deny at privilege boundary |
| G17-EVT-10 | Wrong Workspace or guessed object ID | Deny without cross-tenant existence disclosure |
| G17-EVT-11 | Two concurrent transitions from same state | Exactly one succeeds; no fork/duplicate sequence |
| G17-EVT-12 | Stale expected state/sequence | Deny; append no event |
| G17-EVT-13 | Same authorized principal retries identical idempotency key | Return original outcome; no duplicate event/effect |
| G17-EVT-14 | Different principal or revoked actor retries old key | Reauthorize current caller; deny protected replay result if no longer authorized |
| G17-EVT-15 | Same key with changed target/transition/reason/request digest | Reject |
| G17-EVT-16 | Direct UPDATE/DELETE/TRUNCATE of event history | Deny, including owner/application identities outside approved maintenance path |
| G17-EVT-17 | Direct state-column mutation bypassing command | Deny |
| G17-EVT-18 | Event and projection update fails midway | Full rollback; no partial history/current state |
| G17-EVT-19 | Ownership transfer races with lifecycle command | Serialize against authoritative ownership/read/write fence; old Workspace cannot write after cutover |
| G17-EVT-20 | Membership/assignment revocation races with command | Deterministic lock/serialization; no stale authority |
| G17-EVT-21 | Direct/indirect RLS reads of events | Same Workspace/student scope as source object; no provenance leak |
| G17-EVT-22 | Transfer write-barrier coverage | Every new event table is included in student-scoped write barrier and RLS registries |
| G17-EVT-23 | Correction/reversal attempt | Fail closed until explicit policy and event semantics are approved |
| G17-EVT-24 | Overdue processing by Worker/system | No lifecycle event; overdue remains derived read-only |

The positive and negative transition tests must cover all actor/from/to tuples, not just representative happy paths. Include exact SQLSTATE/error contract and rollback assertions.

## 6. Open decisions — preserve as blockers, do not infer

1. **Reason vocabulary:** the transition matrix requires a reason on specified edges, but the canonical reason-code vocabulary and whether a note is also required remain unresolved.
2. **Correction/reversal:** whether/how an incorrect submitted/reviewed/completed/cancelled event can be corrected is unresolved. Do not silently reopen terminal states.
3. **Review semantics:** the exact meaning and evidence required for `submitted → reviewed` remain unresolved.
4. **Due-date changes:** who may edit due dates, effective-time semantics, history, timezone/DST gap/overlap handling and their interaction with overdue remain unresolved where not explicitly covered by the approved overdue policy.
5. **Historical data:** backfill of events/actors must not infer actors from current counselor, row creator, DB role or timestamps.
6. **Trusted command boundary:** Platform Security owns production principal verification, executor trust, key/protocol lifecycle, DB/API integration and grants. Until approval, all lifecycle writes remain disabled outside the NOLOGIN synthetic test executor.

## 7. Gate

- G17-H04: **HIGH / OPEN**.
- LIFECYCLE-ACTOR-01: **CRITICAL / OPEN / BLOCKING**; no lifecycle SQL/API writes or grants until trusted principal binding and object authorization are approved and tested.
- RF-01: **CRITICAL / OPEN / BLOCKING**; ownership cutover/read and write serialization must be incorporated before any production lifecycle enablement.
- G17-M01: **MEDIUM / OPEN**; event provenance semantics must align with this event model but remain a distinct source-fact issue.
- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**.
- PR #15: Open / Draft / Unmerged. D-014 synthetic-only.


---

## 2026-12-17 — Product Owner decisions superseding Section 6 open policy inputs

The Product Owner has now resolved the four policy inputs that Section 6 previously listed as open. This addendum supersedes only those four statements; the technical and security gates remain.

1. **Reason vocabulary:** mandatory controlled reason code; explanatory note optional. Official code vocabulary is Platform-defined/managed only. Workspaces/counselors cannot add or edit codes.
2. **Correction authority:** original event author or currently responsible counselor may append a correction event; mandatory controlled reason code and explicit reference to original event. Reauthorize verified identity and scope at command time. Never edit/delete the original event.
3. **Reviewed semantics:** Assignment `reviewed` means the currently responsible counselor has checked and confirmed actual performance of the reported activity. It is not a quality, correctness, mastery or learning-outcome certification.
4. **Due-date changes:** student may request a due-date change; only currently responsible counselor may approve and change the official date. Preserve auditable request, rejection/approval and change history.

The exact Platform-owned reason-code catalogue, stable identifiers, versioning, applicability by command and validation constraints remain implementation specification. Effective-time details not already governed by the approved overdue/as-of policy must be explicitly specified and reviewed.

**No implementation authorization:** trusted verified-principal command boundary, append-only event tables, atomic commands, RF-01 ownership/read fence, exact-head PostgreSQL acceptance tests and independent review remain mandatory. No schema/API/runtime write/grant/production key/migration/deployment/real-data authorization. G17-H04 HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
