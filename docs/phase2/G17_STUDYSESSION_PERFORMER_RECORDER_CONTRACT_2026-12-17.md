# G17-M01 StudySession A3 — Performer/Recorder Provenance Contract

**Date:** 2026-12-17  
**Status:** Design and acceptance contract only — NOT an implementation or migration approval.  
**Source reviewed:** PR #15 exact head `58cfcac9811b43dcabe18d34d91f940a417ad69a`; `docs/phase2/workspace/workspace_schema_draft.sql`; `workspace_review_progress_tests.sql`; `workspace_schema_tests.sql`; G17-M01 Product Owner decision supplement.

## 1. Binding Product Owner policy

StudySession policy A3 distinguishes the student who performed the study from the person who entered the record:

- **Performer:** always the exact student identified by `study_sessions.student_id`.
- **Recorder:** the verified human principal that actually submits the recording command. It may be the student recording their own session or the currently responsible counselor recording on the student's behalf.
- Performer and recorder are distinct semantic fields even when they resolve to the same person. Do not infer the recorder from `activities.created_by_membership_id`, `study_sessions.created_at`, database role, `session_user`, or technical executor.
- A counselor may record on behalf only when that counselor is the currently responsible counselor for the exact student at command serialization time. Another counselor in the same Workspace is not authorized by membership alone.
- A student may record only their own StudySession. Parent/guardian, Worker, system, automated and integration principals are denied in MVP.
- No correction/update/delete path is allowed for this G17-M01 source family in MVP. Historical actor attribution is never backfilled; unknown historical recorder remains NULL.

## 2. Current schema and test evidence

`study_sessions` currently contains `study_session_id`, `student_id`, optional `activity_id`, start/end timestamps, planned/actual minutes, outcome and `created_at`. It has no performer actor field, recorder actor field, recorder event, authenticated principal binding, or technical-executor provenance.

`students` is a Workspace-local student projection. `workspace_memberships` identifies Workspace human memberships, while `counselor_assignments` records current responsible counselor assignment. The inspected schema excerpt does not establish a complete student-login-to-verified-principal mapping in the StudySession write contract; that mapping must be explicitly supplied by the approved Platform Security identity boundary, not invented in this document.

The current Progress projection emits `NULL::uuid AS source_actor_membership_id` for StudySession. Existing `workspace_review_progress_tests.sql` includes synthetic StudySession rows and verifies this fail-closed NULL projection. The suite also verifies Runtime has SELECT but no direct DML on the five source families. It does not test either positive A3 recorder workflow.

## 3. Recommended normalized representation (design proposal only)

Do not add a single ambiguous `actor_membership_id` column to `study_sessions`. Preserve the source fact and provenance as separate concepts:

1. `study_sessions.student_id` remains the immutable performer identity (the student who did the work).
2. A dedicated immutable `study_session_recordings` provenance record should identify the recorder business principal and the exact StudySession. The recorder identity should be represented by a typed principal reference resolved by the trusted command, not accepted as caller-supplied membership UUID.
3. The provenance record should retain `recorded_at`, command/idempotency identity, canonical payload fingerprint, and a distinct technical-executor reference. The technical executor must never substitute for the business recorder.
4. Enforce source/student/Workspace consistency declaratively. Prefer composite keys/FKs to the exact StudySession and student, plus a principal/identity binding that proves the recorder belongs to the same Workspace. If the student principal is not a Workspace membership, use a typed principal model rather than forcing it into `workspace_memberships`.
5. Keep `study_sessions` and its provenance immutable after creation. No in-place correction or deletion in MVP. A failed atomic command must leave neither a partial StudySession nor an orphan provenance record.
6. The Progress read model may expose the recorder only through a protected, authorized projection. The performer remains the student; do not label the recorder as performer.

This proposal intentionally does not prescribe final SQL column names or a migration. The exact student-principal mapping, typed principal relation, and Workspace identity FK strategy require Platform Security review before schema implementation.

## 4. Command contracts

### `record_own_study_session`
- Resolve caller from the verified principal assertion.
- Prove that the caller maps to the exact `student_id` being recorded.
- Set performer to that student and recorder to the verified student principal.
- Validate timestamps, duration and source/activity relationship; do not accept caller-selected actor identifiers.
- Atomically create the StudySession and provenance record.

### `record_study_session_on_behalf`
- Resolve caller from the verified principal assertion and prove active membership.
- Resolve the exact student and current responsible counselor assignment from authoritative ownership state.
- Require caller to be that currently responsible counselor at serialization time; same-Workspace membership alone is insufficient.
- Set performer to the student and recorder to the verified counselor principal.
- Atomically create the StudySession and provenance record.

Both commands must bind authorization to exact Workspace, student, source object and command. Recheck current responsibility under the approved Student-first lock/serialization order. Authorization must precede idempotency replay disclosure. Same key + same canonical payload returns the original logical result; same key + changed payload is rejected. A replay after counselor transfer must not disclose an event to a caller who is no longer authorized.

## 5. Acceptance tests to add (not yet implemented)

| ID | Scenario | Expected result |
|---|---|---|
| SS-A3-P01 | Verified student records own StudySession | Accept; performer=student; recorder=student principal |
| SS-A3-P02 | Current responsible counselor records for exact student | Accept; performer=student; recorder=counselor principal |
| SS-A3-P03 | Student and recorder are the same human | Preserve both semantic roles explicitly; no role collapse |
| SS-A3-N01 | Student A attempts to record for student B | Deny; no source/provenance rows |
| SS-A3-N02 | Counselor from another Workspace | Deny |
| SS-A3-N03 | Same-Workspace counselor who is not currently responsible | Deny |
| SS-A3-N04 | Caller submits a forged recorder membership/principal ID | Ignore caller attribution or reject; persist only verified principal |
| SS-A3-N05 | Technical executor differs from business recorder | Persist distinct identities; executor cannot replace recorder |
| SS-A3-N06 | Revoked/suspended membership or stale ownership generation | Deny new command |
| SS-A3-N07 | Parent, Worker, system or integration attempts write | Deny in MVP |
| SS-A3-I01 | Same idempotency key and same payload | One logical event; replay returns original only after fresh authorization |
| SS-A3-I02 | Same key with changed payload | Reject; no second event |
| SS-A3-R01 | Counselor transfer races with on-behalf recording | Student-first serialization yields either pre-transfer authorized commit or post-transfer denial; never stale authorization |
| SS-A3-R02 | Former counselor retries after transfer | Deny, including replay disclosure |
| SS-A3-R03 | Provenance references a different student/source/Workspace | FK/command rejects |
| SS-A3-H01 | Historical StudySession has no recorder evidence | Progress actor remains NULL; no backfill/inference |
| SS-A3-H02 | Attempt to update/delete a recorded StudySession/provenance row | Deny; no MVP correction path |
| SS-A3-Q01 | Direct Runtime/Worker/Exporter table DML | Deny; existing containment remains intact |
| SS-A3-Q02 | Direct and indirect Progress reads by unrelated student/counselor | Deny under RF-01 protected-read policy |

## 6. Open dependencies and blockers

- Platform Security must approve verified student/counselor principal resolution, trusted command boundary, revocation freshness and technical-executor attribution.
- The exact student-account-to-student-record identity relation must be documented and tested; the current local schema excerpt is not sufficient evidence.
- The normalized provenance relation and composite same-student/Workspace integrity design require a separate schema review.
- RF-01 protected reads and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING.
- This design does not authorize application DML, grants, SQL/schema changes, migrations, production keys, deployment, external integrations or real student data.

## 7. Disposition

**StudySession A3 policy: DECIDED. Design contract: PREPARED. Implementation and acceptance: OPEN.** Continue with TestAttempt B1 and Review D3 contracts as separate family-specific designs. Keep the five-family Runtime DML freeze and NULL historical attribution unchanged.

**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**
