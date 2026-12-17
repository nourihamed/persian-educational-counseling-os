# G-17 Progress Provenance — Five-Family Acceptance Matrix

**Date:** 2026-12-12  
**Branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Scope:** Static schema/view review and a proposed acceptance matrix. This document does not approve an actor vocabulary, new write path, schema change, or production behavior.  
**Data boundary:** D-014 synthetic-only.

## 1. Supervisor disposition

G17-M01 remains **MEDIUM / OPEN**. The current `progress_base_facts` view emits `NULL::uuid` for `source_actor_membership_id` in all five source families. The underlying source tables do not carry a verified business-actor membership field for the event represented by the Progress fact.

This is a provenance gap, not permission to infer an actor. Historical unknown actor attribution must remain NULL. No migration/backfill from creator, current counselor, database role, timestamp, or executor is permitted.

## 2. Source-by-source schema findings

| Progress family | Source table | Existing potentially confusing fields | Why they do not prove the event actor |
|---|---|---|---|
| Study Session | `study_sessions` | `activity_id`, `created_at`; linked Activity has `created_by_membership_id` | Activity creator is not necessarily the person who performed or recorded the Study Session. Study Session itself has no actor membership column. |
| Test Attempt | `test_attempts` | `started_at`, `submitted_at`, `submission_idempotency_key`; linked Test Definition has `created_by_membership_id` | Test Definition creator is not the person who submitted the attempt. Attempt submission currently has no verified actor membership field. |
| Exam Result | `exam_results` | `recorded_at`; linked Exam identifies the student | A recording timestamp does not identify who entered or verified the result. No actor membership field exists on the result. |
| Review | `reviews` | `created_at`; generated Series/command rows include `created_by_db_role` | Creation time is not actor identity. A database role is a technical executor, not a counselor/student business actor. Review completion actor is not stored. |
| Class Session Attendance | `class_session_participants` | `recorded_at`; attendance state | The row records an attendance value and time but not who recorded/verified it. Class or session creator, if any, is not necessarily the attendance recorder. |

The view's five UNION branches currently set `source_actor_membership_id` to NULL. Its comment correctly prohibits inferring an actor from the Activity author.

## 3. Acceptance matrix — common invariants

The following tests are required before G17-M01 can close. Tests marked **decision-gated** must not be implemented as assumed product policy until the relevant authority approves the semantics.

| ID | Scenario | Required expected result | Gate |
|---|---|---|---|
| PROV-C01 | Historical source row has no trustworthy actor | Projection returns NULL actor; no inferred attribution | Testable now |
| PROV-C02 | New actor-attributed event has a verified principal | Persist the verified business actor separately from technical executor; projection returns that actor | Platform Security + domain contract |
| PROV-C03 | Caller supplies a different active membership UUID from the verified principal | Reject; do not record caller-selected actor | Platform Security trusted command boundary |
| PROV-C04 | Actor belongs to another Workspace | Reject at command and relational integrity boundaries; no cross-tenant reference | Platform Security + schema |
| PROV-C05 | Actor is not authorized for the target student at command time | Reject; active membership alone is insufficient | Product Owner matrix + trusted principal boundary |
| PROV-C06 | Actor membership is revoked after an event was recorded | Preserve historical attribution; current read visibility still follows current tenant/object authorization | Security retention/read policy |
| PROV-C07 | Actor is absent or cannot be verified | Do not fabricate an actor; reject new actor-required command or preserve explicitly unknown historical attribution, as contract specifies | Domain contract |
| PROV-C08 | Duplicate provenance/event insertion | Same idempotency key and same canonical payload returns original event; changed payload is rejected | Event command contract |
| PROV-C09 | Source row is updated/deleted after provenance was recorded | Enforce the approved correction/retention model; never silently rewrite or orphan provenance | Domain + retention decision |
| PROV-C10 | Direct source-table SELECT and indirect view/list/report/export reads | RLS and tenant/object scope remain effective; no actor metadata or source fact leaks across Workspace/student boundary | Executable RLS suite |
| PROV-C11 | Projection is joined to a different student's source row | Composite student/source identity prevents mismatched provenance | Schema constraints |
| PROV-C12 | Technical executor differs from business actor | Both identities remain distinct; executor is never substituted for actor | Platform Security |

## 4. Family-specific acceptance cases

### Study Session

- **SS-P01:** verified student self-recording, if approved, attributes the student principal—not Activity creator.
- **SS-P02:** counselor-recorded correction, if approved, attributes the responsible counselor and preserves the original event/history.
- **SS-N01:** Activity creator differs from Study Session performer; projection must not use Activity creator.
- **SS-N02:** Study Session references an Activity for another student; reject through same-student integrity.
- **SS-R01:** direct source and Progress-view reads are denied to unrelated Workspace/student principals.

### Test Attempt

- **TA-P01:** verified student submission attributes the student principal if the domain contract confirms student submission authority.
- **TA-P02:** any later analysis/verification actor is represented separately from the attempt submitter; do not overwrite submission actor.
- **TA-N01:** Test Definition creator differs from attempt submitter; projection must not use definition creator.
- **TA-N02:** caller-supplied actor differs from verified principal; reject.
- **TA-R01:** attempt, responses, and Progress projection remain within the same student/Workspace boundary.

### Exam Result

- **ER-P01:** result-entry actor is captured only after the domain owner specifies who may enter/verify results.
- **ER-P02:** if entry and verification are distinct actions, preserve separate typed provenance rather than collapsing them into one actor field.
- **ER-N01:** `recorded_at` is present but actor is absent; projection must keep actor NULL.
- **ER-N02:** result references an Exam belonging to a different student; reject through existing composite integrity.
- **ER-R01:** unrelated counselor/Workspace cannot read result or actor provenance through direct or indirect paths.

### Review

- **RV-P01:** completion actor is the verified student or responsible counselor only as permitted by the approved Review policy.
- **RV-P02:** generated scheduling/execution command records technical executor separately; never map `created_by_db_role` to a human actor.
- **RV-N01:** Review Series creator/executor differs from completion actor; projection must not substitute Series creator.
- **RV-N02:** historical Review has no trustworthy actor; retain NULL.
- **RV-R01:** Review and Progress projection enforce student/Workspace RLS.

### Class Session Attendance

- **CA-P01:** attendance recorder/verifier is captured only after the authorized role vocabulary (e.g. instructor/counselor/student, if applicable) is explicitly approved.
- **CA-P02:** if attendance is corrected, preserve original value/actor and append the approved correction provenance; do not overwrite silently.
- **CA-N01:** `recorded_at` exists without recorder identity; projection must keep actor NULL.
- **CA-N02:** participant/student does not belong to the class; existing class-participant integrity must reject the row.
- **CA-R01:** attendance and its provenance remain hidden from unrelated Workspace/student principals.

## 5. Required source-contract decisions

Before implementation, obtain explicit decisions for each source family:

1. Which principal may originate the fact (student, responsible counselor, another approved staff role, or an external trusted source)?
2. Is the actor the performer, submitter, recorder, reviewer, verifier, or correcting actor? These are not interchangeable.
3. Can one fact have multiple actors or stages? If yes, use distinct typed provenance records rather than one ambiguous actor column.
4. Which events are immutable, and how are corrections/reversals represented?
5. What is the retention and visibility rule for actor attribution after membership revocation or counselor transfer?
6. Which historical records remain unknown, and is any source-backed evidence sufficient to backfill? No backfill is allowed by this matrix absent explicit approval.

## 6. Implementation constraints

- Do not add a generic actor UUID and accept caller input as proof.
- Do not infer from `created_by_membership_id`, current responsible counselor, `session_user`, `current_user`, `created_by_db_role`, or `recorded_at`.
- Do not add Runtime/Worker/Exporter write grants or bypass the trusted command boundary.
- Keep technical executor identity separate from business actor identity.
- Use same-Workspace and same-student constraints for provenance references where applicable.
- Ensure all direct and indirect reads (view, joins, lists, search, counts, dashboards, reports, exports, file/notification surfaces where exposed) preserve tenant/object authorization.
- Add executable PostgreSQL regression tests for all five source families, including positive, negative, RLS, revocation, replay, and correction/retention cases.
- No production keys, grants, migrations, deployment, or real student/customer data.

## 7. Gate

**G17-M01: OPEN / MEDIUM.** The current projection is safe in that it does not invent actors, but it is incomplete for actor-level provenance. Close only after approved per-family actor semantics, trusted principal binding, schema integrity, all-five-family executable tests, RLS coverage, and independent source review.

**LIFECYCLE-ACTOR-01: CRITICAL / OPEN / BLOCKING.** This matrix does not remediate or authorize lifecycle command execution.

**Phase 2: NOT READY. Phase 3: NOT AUTHORIZED. PR #15 remains Draft and unmerged. D-014 synthetic-only.**


---

## 2026-12-17 Product Owner decision reconciliation (supersedes §5 undecided-policy prompts)

The Product Owner has now explicitly approved all nine G17-M01 policies. The previous §5 questions are retained as historical review prompts and are **superseded for policy selection** by `G17_M01_PRODUCT_OWNER_DECISIONS_SUPPLEMENT_2026-12-17.md`:

- StudySession A3: student performer; authenticated recorder separately attributed.
- TestAttempt B1: authenticated student only may originate own attempt.
- ExamResult C4: no MVP write/actor attribution.
- Review D3: student completion acknowledgement and counselor review are separate typed actions.
- ClassSessionAttendance E2: student self-check-in claim plus separate authorized counselor/instructor verification; claim alone is not verified attendance.
- Corrections A: no correction path in MVP.
- Historical actor visibility A: protected audit attribution; former counselor identity hidden from destination counselor.
- Historical backfill A: never infer/backfill; unknown actor remains NULL.
- External/automated sources: prohibited in MVP; later versions only through separately approved authenticated APIs; no direct DB writes.

**Important distinction:** policy questions are closed; implementation acceptance remains open. Current SQL still has no event-specific actor provenance columns/events for these source families, and all five `progress_base_facts.source_actor_membership_id` projections remain explicitly NULL. Existing G17-12..25 tests prove the fail-closed Runtime DML boundary and NULL projection/catalog shape; they do not prove positive actor attribution for A3/B1/D3/E2. The existing row-level actor fixture remains NULL-only. See `G17_M01_IMPLEMENTATION_CONTRACT_AND_ACCEPTANCE_GAPS_2026-12-17.md` for the binding command and test contract.

**G17-M01: policy CLOSED; implementation/evidence OPEN / MEDIUM.** RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
