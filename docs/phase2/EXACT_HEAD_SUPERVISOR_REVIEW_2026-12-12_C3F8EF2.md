# Exact-Head Independent Supervisor Review — Phase 2 Continuation

**Date:** 2026-12-12  
**Repository:** `nourihamed/persian-educational-counseling-os`  
**PR:** #15 — Open / Draft / Unmerged  
**Reviewed head:** `c3f8ef2c6b7dc06612f7f1f33a879035411b9558`  
**Base:** `supervisor/phase2-independent-review-2026-12-03`  
**Review method:** GitHub tree, exact-head SQL and test source inspection, exact-head Actions metadata. No deployed environment or production database was accessed.  
**Data boundary:** D-014 synthetic-only.

## 1. Executive disposition

The current PR head is newer than the previously documented `d9f79b5...` review head. This review rechecked the relevant source at `c3f8ef2...` rather than carrying forward old-head evidence.

Actions run **#1217** (ID `48988995696`) is a successful **push** run on this exact head. Its single PostgreSQL draft-test job completed successfully; all 34 returned steps succeeded, including the Control Plane/Workspace regression suites and unresolved-item register consistency check. No matching `pull_request` event run was returned for this SHA.

This is meaningful evidence that the existing wired draft SQL suite passes at the current head. It is not evidence that proposed G17-H05/RUNTIME-WRITE tests, G-16 acceptance tests, RF-01 service/read-path tests, or production trust boundaries have been implemented or executed.

**Phase 2 remains NOT READY. Phase 3 remains NOT AUTHORIZED.**

## 2. Current-head source verification

### 2.1 Runtime grants — HIGH / OPEN

At the reviewed head, `workspace_roles_setup_draft.sql` still contains an initial dynamic grant of table-level `SELECT, INSERT, UPDATE` to the general Runtime role over the following 29 domain tables:

`program_templates, program_versions, student_plans, student_plan_versions, subjects, chapters, topics, student_topic_mastery, activities, study_sessions, test_definitions, test_definition_versions, test_definition_version_questions, test_attempts, test_responses, exams, exam_results, classes, class_sessions, class_participants, class_session_participants, assignments, reviews, daily_routines, progress_snapshots, risk_assessments, counselor_notes, private_file_objects, notification_preferences, in_app_notifications`.

Subsequent blocks narrow selected authorization, credit, lifecycle, governance and PlanItem surfaces, but do not replace this broad grant with a complete per-table/per-column allowlist.

The current `workspace_role_privilege_tests.sql` is targeted, not exhaustive. It contains checks for Assignments, test attempts/responses, question-version membership and other selected boundaries. Static term inspection found no explicit table-specific coverage for Activities, ExamResults, ClassParticipants, ClassSessionParticipants, DailyRoutines, RiskAssessments, ProgressSnapshots, CounselorNotes, StudySessions or StudentTopicMastery; nor does it enumerate the complete expected Runtime column-privilege matrix from the catalog.

This is a least-privilege assurance gap, not proof that every listed grant is independently exploitable or incorrect. The previously recorded G17-H05 direct lifecycle-state grant on Activities/Assignments remains part of this broader issue.

**Required:** replace the blanket UPDATE model with an approved allowlist; adjudicate INSERT and UPDATE separately for each table/column; add catalog-driven checks for direct, inherited and effective privileges; test direct SQL, views, SECURITY DEFINER functions, triggers and alternate login roles. Undecided writes must fail closed. Due-date authority is not inferred.

### 2.2 Lifecycle principal binding — CRITICAL / OPEN / BLOCKING

The exact-head principal helper exists, but the reviewed archive/reactivation command bodies still accept a caller-supplied actor membership UUID rather than deriving the business actor exclusively from verified principal context. Archive does not establish responsible-counselor role/object scope. Reactivation validates the proposed counselor but does not establish the requesting actor's authority. Both command bodies resolve/return idempotent replay before completing current-caller actor authorization.

Current NOLOGIN synthetic-only execution containment remains a valid barrier. It does not repair the command design or authorize a production executor. No current Runtime exploit is asserted.

**Required:** Platform Security-approved principal binding, actor derivation, object-level authority, revocation-safe lock ordering, and authorization-before-replay. Keep archive/reactivation fail-closed until these are independently tested.

### 2.3 RF-01 protected reads — CRITICAL / OPEN / BLOCKING

The exact-head recursive tree still has no executable backend or deployment service implementation: `backend/.gitkeep` and `deployment/.gitkeep` are the only files in those directories. The repository therefore does not provide route handlers, service middleware, query/data-release points, object-storage/signed-URL service, notification delivery, export, cache/search, worker or support-service source for independent review.

This does not prove that no external service exists. It means complete mediation cannot be verified from the current GitHub Source of Truth. SQL RLS and Workspace transfer-write freezes do not prove that indirect reads or already-issued data-release paths are fenced.

Product Owner Option A (online authoritative Control Plane ownership check on every protected read) remains the approved direction. Platform Security must still approve the consistency/serialization protocol, proof binding to the actual data release, fail-closed behavior, trust topology, key lifecycle, audit and operational model. No implementation is guessed here.

### 2.4 G-16 — DESIGN ONLY / NOT APPROVED

The exact-head tree still contains the G-16 technical design and 299 planned acceptance IDs, but no G-16 SQL implementation and no executable G-16 acceptance test file. The previously selected Product Owner policy for complete DailyRoutine history transfer with former-counselor identity hidden remains policy-only. Platform Security co-approval, trusted principal boundary, RF-01 read fencing, transfer manifest/provenance and executable acceptance remain open.

### 2.5 G-17 and G-15

- G17-H04 remains HIGH/OPEN: Assignment/Activity immutable event ledger and atomic commands are not implemented.
- G17-H05 remains HIGH/OPEN: direct Runtime lifecycle-state write path and wider blanket-grant issue remain.
- G17-M01 remains MEDIUM/OPEN: source actor provenance is unknown for the five Progress fact families; NULL remains the correct non-inference fallback.
- LIFECYCLE-ACTOR-01 remains CRITICAL/OPEN/BLOCKING.
- G15-M03 is CLOSED only for the tested timezone-stable same-key replay cases. G-15 overall remains OPEN/BLOCKING for review-start authority, execution/status authority, correction/cancellation policy, DST/local-time policy and mastery scale.

## 3. Exact-head CI evidence boundary

| Evidence | Result | What it establishes |
|---|---|---|
| Actions run #1217 / `48988995696` | SUCCESS; push event; exact head `c3f8ef2...`; 34/34 returned steps successful | Existing wired PostgreSQL 16 draft suite and register consistency check pass at this head |
| Pull-request event run for this SHA | Not found | No PR-event run is claimed |
| Proposed G17-H05-DB-01..24 | Not implemented/executed | No closure evidence |
| Proposed RUNTIME-WRITE-01..10 | Not implemented/executed | No exhaustive privilege assurance |
| G-16 299 planned IDs | Design plan only; zero executable G-16 tests | No G-16 implementation acceptance |
| RF-01 service/read-path tests | No service source in this repository tree | No end-to-end read-fence evidence |

## 4. Required work before Phase 2 can pass

1. **Platform Security decision package:** approve (or reject with rationale) the trusted principal/proof protocol and the authoritative read/cutover serialization design. This is a genuine external security approval dependency, not a coding task to guess.
2. **Runtime least privilege:** create an exhaustive per-table/per-column INSERT/UPDATE/DELETE contract and executable catalog-driven tests; remove broad grants that are not explicitly approved.
3. **Lifecycle commands:** bind actor to verified principal, enforce object scope and authorization before replay, and retain deny-by-default containment.
4. **G-17:** implement the approved Assignment/Activity event ledger and atomic command path only after the trusted actor boundary and remaining correction/review/due-date authority questions are resolved.
5. **G-16:** keep design-only until RF-01, Platform Security transfer approval, trust boundary and executable acceptance are complete.
6. **RF-01 source of truth:** identify/add the authoritative service repository and map all protected read/data-release paths to code and race tests.
7. **G-15 remaining product policy:** obtain only the outstanding Product Owner decisions; do not reopen G15-M03.
8. **Re-run exact-head CI** after each code/test change and independently inspect the logs for the newly added tests, not merely the existing workflow's green status.

## 5. Constraints and gate

- PR #15 remains Open / Draft / Unmerged; do not merge, rebase or retarget it.
- Do not modify `main`.
- D-014 remains synthetic-only.
- No real student/customer data, production keys/certificates/grants, migration, deployment or production Runtime/Worker/Exporter enablement.
- No lifecycle writes or protected-read implementation may bypass Platform Security approval.
- This document is a current-head static review and evidence reconciliation; it does not claim that any proposed test has passed.

**Recommendation:** continue Phase 2 remediation on the existing review branch, but keep the phase gate blocked until all Critical blockers and required executable acceptance evidence are closed.

**Gate:** **NOT READY** — Phase 3 **NOT AUTHORIZED**.
