# G17-M01 TestAttempt B1 — Student-Originated Attempt Contract

**Date:** 2026-12-17  
**Status:** Design/acceptance only; no implementation or migration approval.  
**Source reviewed:** PR #15 exact head before current documentation updates `58cfcac9811b43dcabe18d34d91f940a417ad69a`; Workspace core schema; `workspace_assessment_exam_draft.sql`; `workspace_roles_setup_draft.sql`; assessment/guardian PostgreSQL tests.

## 1. Binding Product Owner policy

Only the authenticated student may originate a TestAttempt for their own student record. A counselor may read and analyze the attempt within the existing student authorization boundary, but must never create, start, submit, or impersonate the student in an attempt. A paper/in-person assessment result entered by another person is a separate future command/domain decision and is not an exception to B1.

Parents/guardians, other students, counselors, Workers, system actors and integrations have no MVP authority to originate or submit a TestAttempt. Caller-supplied `student_id`, membership IDs, analyst IDs or actor IDs are not proof of identity.

## 2. Current schema and test evidence

`test_attempts` stores `student_id`, test/version, state, start/submit times, answer counts, score, scoring-policy snapshot and submission idempotency evidence. It has no verified student-principal reference or submitter provenance. `test_responses` are tied to the exact attempt and immutable after submission. `submit_test_attempt(...)` is a SECURITY INVOKER SQL function that accepts attempt ID, counts, score, idempotency key and payload hash; it does not resolve or bind the caller to the attempt's student. The existing triggers enforce structural lifecycle and scoring consistency, not B1 business-actor authorization.

The current Runtime role bootstrap revokes direct INSERT/UPDATE/DELETE on `test_attempts` and `test_responses`. This is a useful fail-closed containment boundary. No student-specific application command is present. Existing tests exercise synthetic database-owner fixtures, published-version requirements, response/version integrity, scoring reconciliation, idempotent submission and immutability; they do not prove that a verified student can create only their own attempt or that a counselor is denied at the trusted-principal boundary.

`test_analysis_versions.analyst_membership_id` is a separate analysis attribution candidate. It must not be used as attempt creator/submitter and must itself be bound to the verified counselor principal before any analysis write is enabled.

## 3. Required command model (design proposal only)

Use distinct commands and provenance:

### `start_own_test_attempt`
- Resolve the caller from the Platform Security-approved verified student principal.
- Resolve the corresponding student record through an explicit, reviewed identity mapping; do not trust a caller-provided `student_id`.
- Verify that the exact test definition version is published and available to that student under the approved product scope.
- Derive the attempt's student identity, version, question count and scoring-policy snapshot from authoritative records.
- Create the attempt in `started` state only. The student is the business actor; technical executor is recorded separately.

### `submit_own_test_attempt`
- Resolve the same verified student principal and re-authorize access to the exact attempt and student before any replay result is returned.
- Require the verified student to match `test_attempts.student_id`; a counselor or another student is denied.
- Validate canonical response payload, exact version/question identity and scoring policy; preserve existing database integrity triggers.
- Atomically persist responses and submission state/evidence. The submitter is the verified student; do not infer it from `started_at`, idempotency key or executor.
- Same key and same canonical payload returns the original submission after fresh authorization; same key with changed payload is rejected.

Attempt start actor and submission actor are conceptually separate events even though B1 restricts both to the same student. If the design stores both, it must not collapse them into one generic actor field.

### Counselor analysis (separate authority)
- Counselor analysis is not TestAttempt creation or submission.
- If analysis writes are later approved, the analyst must be the currently responsible counselor for the exact student and the analyst identity must derive from the verified principal.
- The existing `analyst_membership_id` column is not sufficient proof by itself. Analysis authority, current-version selection, rerun policy and any student-visible output require their own explicit contract and security tests.

## 4. Integrity and concurrency invariants

- Attempt, response, test definition version and student identity remain relationally bound; cross-student/version substitution is impossible.
- Student identity and attempt ownership are immutable after start. No transfer or counselor reassignment rewrites the attempt's historical student/submitter attribution.
- Student ownership and access must be revalidated at command serialization time using the approved student-first lock order and transfer barrier.
- Authorization precedes idempotency replay disclosure. A stale/revoked principal cannot use a known attempt ID or idempotency key to learn submission state.
- Submission is atomic: no partial response set or submitted state survives a failed command.
- Existing scoring/count invariants remain database-enforced. Service-computed score must be checked against the exact approved scoring-policy snapshot; the current trigger comment says the database does not recompute the score, so independent service validation is required.
- Technical executor, verified student actor and any later counselor analyst remain distinct.
- No correction path is allowed for TestAttempt source facts in MVP; submitted attempt/responses remain immutable. Analysis reclassification, if allowed, is a separate append-only analysis version and does not edit submitted answers.

## 5. Acceptance tests to add (not yet implemented)

| ID | Scenario | Expected result |
|---|---|---|
| TA-B1-P01 | Verified student starts own attempt against published version | Accept; student identity derived from verified principal |
| TA-B1-P02 | Same student submits own attempt | Accept; submitter provenance binds to same verified student |
| TA-B1-N01 | Counselor attempts to start or submit attempt for student | Deny |
| TA-B1-N02 | Student A supplies Student B's ID | Deny; no attempt/response rows |
| TA-B1-N03 | Student A guesses Student B's attempt ID | Deny without revealing existence/state |
| TA-B1-N04 | Parent/guardian, Worker, system or integration attempts start/submit | Deny in MVP |
| TA-B1-N05 | Caller supplies forged student/actor membership ID | Reject/ignore; identity only from verified principal |
| TA-B1-N06 | Attempt references unpublished/wrong test version | Deny; preserve existing version trigger |
| TA-B1-N07 | Response cites another attempt/version/question | Reject by FK/command |
| TA-B1-N08 | Attempt owner or student identity is mutated after start | Deny |
| TA-B1-I01 | Same submission key and same canonical payload | One submission; replay only after fresh authorization |
| TA-B1-I02 | Same key with changed payload | Reject |
| TA-B1-R01 | Transfer/freeze races with start or submit | Serialize with student-first barrier; no stale ownership or cross-tenant access |
| TA-B1-R02 | Revoked/suspended student principal retries known attempt | Deny before replay disclosure |
| TA-B1-Q01 | Direct Runtime/Worker/Exporter DML or unauthorized function call | Deny |
| TA-B1-Q02 | Counselor reads/analyses own assigned student's attempt | Read allowed by protected-read policy; any analysis write separately gated |
| TA-B1-Q03 | Counselor or unrelated tenant reads attempt/response through direct, view, export or report path | Deny |
| TA-B1-H01 | Legacy attempt has no trustworthy submitter evidence | Actor remains NULL; no backfill from creator, timestamp or executor |

## 6. Open dependencies

- Platform Security must approve verified student principal binding and the mapping from Platform User to local student record.
- No dedicated student command/API exists in the repository; backend/frontend directories remain placeholders.
- The SQL `submit_test_attempt` function currently has no business-actor check. Do not grant it to Runtime or another application role as a substitute for the missing trusted command.
- Analysis actor/authority and current-analysis selection remain separate unresolved design matters.
- RF-01 protected-read and LIFECYCLE-ACTOR-01 trusted-principal/object-authorization findings remain CRITICAL/OPEN/BLOCKING.

## 7. Disposition

**TestAttempt B1 policy: DECIDED. Design contract: PREPARED. Implementation and acceptance: OPEN.** This contract grants no DML, EXECUTE privilege, API route, schema change, migration, production trust material or real-data use.

**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**
