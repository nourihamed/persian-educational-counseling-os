# G17-M01 — Implementation Contract and Acceptance Gaps (2026-12-17)

**Finding:** G17-M01 — MEDIUM / OPEN (policy selection complete; implementation and security evidence incomplete).  
**Source of Truth reviewed:** PR #15 head `189ab45b16bb7788ae0d843ccb145193d00b7e16`.  
**Evidence:** PostgreSQL 16 Actions run #1491 (`50081115530`) completed SUCCESS on that exact head.  
**Data boundary:** D-014 synthetic-only.  
**Authority:** Product Owner's final nine-decision approval in `G17_M01_PRODUCT_OWNER_DECISIONS_SUPPLEMENT_2026-12-17.md`.  
**Purpose:** Convert approved policy into testable domain/command requirements without authorizing schema changes, DML, grants, migrations, production trust, deployment, external integration activation, or real data.

## 1. Supervisor finding

The current draft schema has no event-specific business-actor provenance fields for the five Progress source families. The `progress_base_facts` view deliberately emits `NULL::uuid` as `source_actor_membership_id` in all five branches. This is the correct fail-closed historical behavior, but it does not implement the now-approved actor semantics for new events.

The existing `workspace_review_progress_tests.sql` proves important containment:
- Runtime and Runtime login have no direct DML on the five source families.
- Direct Runtime inserts/updates are denied.
- All five Progress branches explicitly project NULL actor values.
- The projection has five typed source branches.

It does **not** prove the selected positive actor workflows. The only row-level provenance fixture explicitly asserted in the reviewed section is StudySession with NULL actor. No positive authenticated-principal test exists for the five selected policies. Therefore CI #1491 passing is evidence for the current synthetic fail-closed boundary and existing regression suite, not evidence that G17-M01 provenance is implemented.

## 2. Binding policy-to-domain contract

### 2.1 StudySession — A3

**Required semantic roles**
- Performer: the student whose study actually occurred; bind to the exact `student_id` in the same Workspace.
- Recorder: the authenticated principal that submitted the record. It may be the student or the responsible counselor acting on behalf, but the recorder must never be substituted for the performer.
- Technical executor: the service/database execution identity, stored or evidenced separately from the human recorder.

**Command requirements**
- Resolve the student and recorder from a verified principal and current authorization, not caller-supplied membership UUIDs.
- If a counselor records on behalf, verify current responsible-counselor scope for that exact student at command serialization time.
- New records must not silently omit a required recorder; legacy unknown actors remain NULL.
- The performer is the student subject, not the counselor who entered the data.

### 2.2 TestAttempt — B1

**Required semantic role**
- Submitter: the authenticated student principal bound to the exact `student_id` of the attempt.

**Command requirements**
- Only the student themself may originate/submit their own attempt.
- A counselor may read/analyze under existing object authorization but may not originate or submit an attempt on the student's behalf.
- Offline/counselor-entered test results are outside this command. If later needed, they require a distinct domain command and explicit Product Owner decision.
- Test-definition creator, Activity creator, database role, or technical executor is never a substitute for the submitter.

### 2.3 ExamResult — C4

- No MVP application write command and no MVP actor attribution path.
- Keep source rows read-only to application identities and keep the Progress actor NULL.
- No manual backfill, inference, or import path.
- Any future activation requires a separate Product Owner decision and Platform Security review.

### 2.4 Review — D3

**Required typed actions**
1. Student completion acknowledgement: the student reports that the review activity was completed.
2. Counselor review: the currently responsible counselor records a separate educational review/assessment action.

**Non-conflation requirements**
- These are distinct event types with distinct verified actors and timestamps.
- One event must not overwrite, impersonate, or imply the other.
- Counselor assessment is not inferred from student completion; student completion is not inferred from a counselor-generated schedule or technical executor.
- Preserve the existing G-15 Review state contract. Before implementation, explicitly map the two event types to that contract; do not invent a new Review state or reinterpret `completed` silently.
- Existing Review Series generation/execution identity remains technical provenance and is not the completion actor.

### 2.5 ClassSessionAttendance — E2

**Required typed actions**
1. Student self-check-in: an attendance claim by the authenticated student bound to the exact student and class session.
2. Verification: a separate action by the currently responsible counselor for that exact student. A separately authenticated instructor is OUT OF SCOPE for MVP.

**Non-conflation requirements**
- Self-check-in alone is a claim, not verified attendance.
- Verification must reference the exact claim/session/student and record verifier identity and time.
- The only MVP verifier is the currently responsible counselor for the exact student, resolved from a verified principal and current responsibility/ownership at command serialization time. Other counselors, instructors, parents, Workers, system actors and integrations are denied. The current schema's `instructor_label` is display text, not proof of an authenticated instructor identity or authorization.
- Anti-abuse requirements (duplicate/remote check-in controls, allowed check-in window, session binding, revocation handling, replay) must be specified and tested before enabling self-check-in. Counselor verification must re-check current student responsibility and exact claim/session binding at command time.
- The current single `class_session_participants.attendance` value cannot by itself represent both claim and independent verification without conflating the two.

**Product Owner decision — CLOSED (2026-12-17):** MVP verification is restricted to the currently responsible counselor. A separately authenticated instructor role is out of scope. No instructor authority is inferred from `instructor_label`. Any future instructor-verification capability requires a separate Product Owner decision and Platform Security review.

## 3. Cross-family invariants

- Correction policy A: no correction command/event in MVP for these five families. Do not edit/delete/overwrite the source event to repair mistakes. Any later correction capability requires a new Product Owner decision; do not borrow G17-H04's correction policy for Assignment/Activity.
- Historical actor visibility A: preserve provenance in a protected, audited view; destination counselor cannot see the former counselor's identity after transfer. Do not erase or relabel historical attribution.
- Historical backfill A: unknown actor remains NULL forever unless a future explicit Product Owner decision changes this policy. No inference from creator columns, current counselor, `session_user`, `current_user`, `created_by_db_role`, timestamps, or executor.
- External/automated sources: prohibited for these writes in MVP. Later versions may consider API-only integrations after separate per-integration Product Owner and Platform Security approval. Require distinct integration principal, narrow Workspace/student/object scope, source/evidence attribution, audit, idempotency/replay protections, and negative tests. No direct DB/table writes.
- Verified business actor and technical executor are separate concepts.
- Actor references must be bound relationally to the same student and Workspace as the source fact. Membership revocation/transfer must not rewrite history; current read authorization is still enforced.
- Authorize the exact object, tenant, student, command, and current ownership at serialization time. Authorization must precede any idempotency replay disclosure.
- All direct and indirect reads remain subject to RF-01 protected-read controls.

## 4. Required schema design work (not authorized for execution)

Before a migration or SQL change is proposed, prepare a normalized event/provenance design that:
- Represents multiple actor roles/actions without one ambiguous generic actor column.
- Stores the business actor separately from the technical executor.
- Preserves exact source identity, student identity, Workspace identity, event type, event time, recorded time, and immutable payload/evidence reference as appropriate.
- Enforces same-student and same-Workspace references using composite keys/FKs or an equally strong declarative boundary.
- Prevents mutation/deletion of immutable source/provenance events for these families.
- Supports a read projection that exposes actor attribution only to authorized principals and preserves the former-counselor confidentiality rule.
- Keeps ExamResult writes disabled and unknown historical actors NULL.
- Does not create an application write path until the Platform Security trusted-principal boundary and per-family authority contracts are approved.

Do not add five independent `actor_membership_id` columns without defining role cardinality, actor type, event timing, identity binding, and Workspace/student integrity.

## 5. Required executable acceptance suites

| Suite | Positive cases | Negative/security cases |
|---|---|---|
| StudySession | Student records own session; responsible counselor records on behalf; performer remains student; recorder is actual authenticated entrant | Wrong student; unrelated Workspace; non-responsible counselor; forged recorder; actor/executor mismatch; revoked membership; duplicate/replay |
| TestAttempt | Student submits own attempt; submitter is exact verified student | Counselor submission denied; student A submits for B denied; forged student/membership denied; cross-Workspace; replay authorization before disclosure |
| ExamResult | No positive application-write case in MVP; explicit fail-closed evidence | Runtime/counselor/Worker/API direct and indirect writes denied; no import/backfill |
| Review | Student completion acknowledgement; counselor review separately recorded; both visible as distinct events to authorized reader | Student cannot impersonate counselor review; counselor cannot impersonate student completion; scheduled/series executor not completion actor; no state conflation |
| ClassSessionAttendance | Student claim; authorized verifier separately confirms exact claim/session | Claim alone not verified; unauthorized instructor; unrelated counselor; wrong session/student; forged actor; duplicate/replay; outside-window/abuse controls |
| Cross-family | Same-student/Workspace provenance; protected authorized audit view | Destination counselor cannot see former counselor identity; unrelated tenant/student denied; actor NULL remains NULL; no correction/backfill; no Worker/direct DB writes |

Concurrency and transactional requirements:
- Concurrent duplicate requests with the same idempotency key and same canonical payload produce one logical event and deterministic replay.
- Reuse of the same key with changed payload is rejected.
- Authorization is re-evaluated before returning an existing event.
- A failed command leaves no partial source row, provenance row, or projection update.
- Transfer/ownership switch races serialize against the authoritative owner/generation and cannot permit stale-source reads or writes (RF-01).

## 6. Evidence and gap status

**Verified on current PR #15 head**
- `progress_base_facts` has five source branches and explicit NULL actor projection in each.
- Existing PostgreSQL tests assert Runtime DML denial and NULL actor projection.
- CI #1491 passed on exact head `189ab45b16bb7788ae0d843ccb145193d00b7e16`.

**Not implemented / not proven**
- No event-specific actor fields/ledger for the five families.
- No trusted-principal command path implementing A3/B1/D3/E2.
- No positive authenticated-principal tests for the five policies.
- No separate Review completion and counselor-review event representation.
- No separate Attendance self-check-in and verification representation.
- No authenticated instructor identity/role contract; `instructor_label` is not authorization.
- No per-family provenance API/service handlers; repository tree still contains only `backend/.gitkeep` and `frontend/.gitkeep`.
- RF-01 complete service/read mediation and LIFECYCLE-ACTOR-01 remain critical blockers.

## 7. Required next actions

1. Platform Security: approve the verified-principal assertion and command execution boundary, including revocation/transfer freshness and serialization semantics.
2. Implementation/QA: encode the approved counselor-only verifier policy in the design and synthetic negative tests; do not enable writes until Platform Security approves the trusted-principal boundary.
3. Supervisor/Implementation: produce the normalized event/provenance schema proposal and explicit G-15 Review mapping; keep it design-only until reviewed.
4. Implement synthetic-only PostgreSQL tests for all positive and negative cases before considering any application write grant.
5. Inventory and implement API/service/read mediation in the repository; SQL RLS alone is not sufficient evidence for RF-01.
6. Reconcile PR #15's diverged ancestry and `mergeable=false` state through a separate reviewed integration plan. Do not merge, rebase, or retarget automatically.

## 8. Gate

G17-M01 Product Owner policy selection: **CLOSED**.  
G17-M01 implementation and acceptance: **OPEN / MEDIUM**.  
RF-01: **CRITICAL / OPEN / BLOCKING**.  
LIFECYCLE-ACTOR-01: **CRITICAL / OPEN / BLOCKING**.  
Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**. D-014: **synthetic-only**.

This contract is a design/QA artifact only. It authorizes no SQL/schema/API/runtime DML, grants, production keys, migrations, deployment, integration activation, or real student/customer data.

 
## 9. StudySession A3 performer/recorder contract — 2026-12-17

Added the design-only contract `G17_STUDYSESSION_PERFORMER_RECORDER_CONTRACT_2026-12-17.md` after inspecting the exact PR #15 head schema and current PostgreSQL tests.

The current `study_sessions` row identifies the student performer but contains no recorder provenance or authenticated actor binding. The Progress projection deliberately emits NULL actor attribution; existing tests prove fail-closed Runtime DML denial and NULL projection, not the two positive A3 workflows. The proposed design separates performer (student), recorder (verified student or current responsible counselor), and technical executor. It prohibits deriving recorder identity from Activity creator, timestamp, DB role or executor, and requires same-student/Workspace integrity, transfer-safe authorization, auth-before-replay and immutable MVP records.

The student-account-to-student-record identity mapping is not yet demonstrated by the inspected local schema excerpt and remains a Platform Security/design dependency. No schema, API, DML, grants, migration or executable tests were changed. StudySession A3 design is prepared; implementation/acceptance remains OPEN.

 
## 10. TestAttempt B1 student-origin contract — 2026-12-17

Added `G17_TESTATTEMPT_STUDENT_ORIGIN_CONTRACT_2026-12-17.md` after inspecting the current attempt schema, SQL submission function, role bootstrap and assessment tests.

The existing `test_attempts` row has no verified student-principal or submitter provenance. `submit_test_attempt(...)` is SECURITY INVOKER and accepts an attempt ID/payload but does not bind the caller to `test_attempts.student_id`. Existing triggers validate version, response, count, scoring and immutability invariants, not B1 business-actor authority. Runtime direct DML is revoked, which remains the correct fail-closed boundary; do not grant function EXECUTE as a substitute for the missing trusted command.

The design separates student-originated start/submission from later counselor analysis. It requires verified student identity resolution, exact attempt/student authorization, authorization-before-replay, transfer-safe serialization and protected reads. The existing `analyst_membership_id` is not proof of an authenticated analyst. No schema/API/DML/grants/migration or executable tests were changed. TestAttempt B1 design is prepared; implementation/acceptance remains OPEN.

 
## 11. Review D3 dual-action contract — 2026-12-17

Added `G17_REVIEW_STUDENT_COMPLETION_COUNSELOR_ASSESSMENT_CONTRACT_2026-12-17.md` after inspecting the current Review schema, G-15 Review read model, generation guards and PostgreSQL tests.

The current `reviews` row has one persisted state and completion timestamp but no student completion actor and no separate counselor-assessment event. Review Series/generation records `created_by_db_role`, which is technical executor provenance only. Existing tests cover schedule generation, idempotency, state vocabulary, derived missed status and generated-history immutability; they do not prove either positive D3 action.

The proposed mapping is intentionally explicit and subject to G-15 compatibility validation: student acknowledgement drives the existing scheduled-to-completed transition; counselor assessment is a separate immutable event and does not change Review state. No mastery inference is permitted. No schema/API/DML/grants/migration or executable tests were changed. Review D3 design is prepared; implementation/acceptance remains OPEN.

 
## 12. ExamResult C4 and consolidated five-family matrix — 2026-12-17

Added `G17_EXAMRESULT_C4_MVP_FAIL_CLOSED_CONTRACT_2026-12-17.md` and `G17_M01_FIVE_FAMILY_PROVENANCE_AUTHORIZATION_MATRIX_2026-12-17.md`.

ExamResult C4 remains a deliberate no-application-write/no-actor-attribution MVP policy. The inspected schema has aggregate counts, score, scoring-policy snapshot and recorded_at, but no actor. Role setup revokes INSERT/UPDATE/DELETE from Runtime, Worker, Exporter and Function Owner. The NOLOGIN synthetic domain writer receives SELECT only. Existing Progress tests assert Runtime has SELECT but no DML, Runtime login inherits no DML, and explicitly expect INSERT/UPDATE denial; the privilege assertion includes DELETE. Synthetic owner-fixture writes in assessment tests exercise reconciliation constraints and are not application write paths. This is partial fail-closed evidence, not proof that every indirect path and protected read is complete.

The consolidated matrix documents all five families and 93 proposed family-specific acceptance cases (19 StudySession, 18 TestAttempt, 14 ExamResult, 19 Review, 23 Attendance). These are design IDs, NOT executed tests. Existing CI success does not imply these cases passed. ExamResult C4's indirect function/API/import/worker absence and exhaustive role privilege boundary still need catalog/integration evidence.

No schema/API/DML/grants/migration or application behavior was changed.

 
### Review D3 correction — preserve G-15 status-transition authority (2026-12-17)

A cross-check of `PO_DECISION_G15_REVIEW_SERIES_2026-12-03.md` and `PRODUCT_OWNER_APPROVAL_G15_G17_2026-12-12.md` confirms that the persisted status vocabulary is `scheduled/completed/cancelled` and `missed` is derived, but exact actor authority for execution-status transitions remains unresolved. The G17-M01 D3 decision establishes separate student completion and counselor assessment events; it does not itself assign either event permission to mutate `reviews.state` or `completed_at`.

The Review D3 contract was corrected: both events are separate immutable actions; neither automatically changes Review status. The exact actor/transition authority for `completed` remains OPEN pending a separate G-15-compatible decision. This preserves the user's explicit requirement that the existing Review status contract not change.
