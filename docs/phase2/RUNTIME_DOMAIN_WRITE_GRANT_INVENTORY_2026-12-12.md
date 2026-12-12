# Runtime Domain Write-Grant Inventory — Independent Supervisor Follow-up

**Date:** 2026-12-12  
**Reviewed PR/head:** #15 / `d9f79b5c30ad72662b2b0818c8edc3d54e6bfd02`  
**Scope:** Static review of Workspace role bootstrap, schema and privilege tests. No SQL execution, deployed-service inspection or production exploit test was performed.  
**Data boundary:** D-014 synthetic-only.

## 1. Executive finding

The G17-H05 Assignment/Activity lifecycle write gap is not an isolated grant. The initial general Runtime grant in `workspace_roles_setup_draft.sql` gives table-level `SELECT, INSERT, UPDATE` across a broad set of educational and student-related tables. Later statements narrow selected tables (for example PlanItem status/history, Review Series, governance and authorization tables), but the current privilege test suite does not establish a complete per-table/per-column least-privilege contract for the remaining broad grant set.

This creates two distinct concerns:

1. **Confirmed G17-H05:** Runtime has direct table-level UPDATE on `activities` and `assignments`, including state columns governed by the Product Owner-approved G-17 transition matrix and immutable event-history decision.
2. **HIGH assurance gap / scope requiring adjudication:** Other broad-granted tables contain workflow, assessment, attendance, routine, note, risk and result fields. The repository does not yet provide a complete explicit matrix mapping each Runtime INSERT/UPDATE privilege to the approved business operation, column set, immutable-history rule, and executable negative/positive tests.

This review does **not** claim that every listed table is exploitable or that every broad grant is necessarily wrong. It establishes that the current blanket grant plus partial exception model is not sufficiently justified or tested to certify least privilege.

## 2. Source evidence

At the reviewed head:

- `docs/phase2/workspace/workspace_roles_setup_draft.sql`, blob `f59ce295304a5db6d8a543fee01a9ed4803b79c8`, grants table-level `SELECT,INSERT,UPDATE` to `ws_<workspace>_runtime` for the table list below (the grant is assembled dynamically in the initial Runtime grant block).
- `docs/phase2/workspace/tests/workspace_role_privilege_tests.sql`, blob `103312c02885bde0372b1afb59e8ab1394c2a0f`, checks several important role boundaries, but does not assert an exhaustive expected Runtime column-privilege matrix for every table in the blanket grant.
- `docs/phase2/workspace/workspace_schema_draft.sql` defines workflow-bearing columns including Activity.state, Assignment.state, TestAttempt.state, ClassParticipant.state, ClassSessionParticipant.attendance, DailyRoutine.active, CounselorNote.archived_at and RiskAssessment fields.
- Later grant blocks revoke/narrow selected objects (notably PlanItems and Review Series command tables), but a complete deny-by-default replacement for the general Runtime table-level UPDATE grant is not present in the reviewed role bootstrap.

## 3. Blanket Runtime grant inventory

The general Runtime role receives table-level `SELECT,INSERT,UPDATE` on:

`program_templates, program_versions, student_plans, student_plan_versions, subjects, chapters, topics, student_topic_mastery, activities, study_sessions, test_definitions, test_definition_versions, test_definition_version_questions, test_attempts, test_responses, exams, exam_results, classes, class_sessions, class_participants, class_session_participants, assignments, reviews, daily_routines, progress_snapshots, risk_assessments, counselor_notes, private_file_objects, notification_preferences, in_app_notifications`.

This is a grant inventory, not an assertion that all fields should be mutable.

## 4. Priority table-by-table review

| Priority | Table(s) | Sensitive mutable/workflow fields visible in schema | Supervisor disposition |
|---|---|---|---|
| CRITICAL/HIGH existing | `activities`, `assignments` | `state`; Activity also `completed_at`; both have due-date/priority or submission-related semantics | G17-H05 remains HIGH/OPEN. Remove direct Runtime lifecycle-state authority; do not assume due-date authority. |
| HIGH review required | `test_attempts`, `test_responses`, `exam_results` | Attempt `state`, submission timestamps, answer counts, score, idempotency/hash; response answer/outcome fields; exam result counts/score | Define immutable submission/analysis commands and corrections before certifying broad UPDATE. Test direct mutation of submitted/analysed records. |
| HIGH review required | `class_participants`, `class_session_participants` | Enrollment/withdrawal state and attendance | Define actor authority, correction history and whether attendance is append-only or mutable. No implicit Runtime blanket authority. |
| HIGH review required | `daily_routines` | `active`, schedule specification, timezone | Align with G-16 named-counter and routine ownership boundaries; no G-16 SQL implementation is currently present. |
| HIGH review required | `risk_assessments`, `progress_snapshots` | Risk level, input snapshot, explanation, override fields; opaque metrics snapshot | Existing product boundary says manual Risk writes fail closed and Progress is a typed read-only projection. Verify DB triggers/guards and effective privileges; a broad grant should not be treated as safe merely because a UI is absent. |
| MEDIUM/HIGH review required | `counselor_notes` | visibility, content, archive timestamp | Enforce private-to-author vs workspace-scoped visibility and correction/archive authority at DB/service boundaries. |
| MEDIUM/HIGH review required | `study_sessions` | start/end, planned/actual minutes, outcome | Define correction rules and immutable audit requirements for recorded study activity. |
| MEDIUM review required | `test_definitions`, `test_definition_versions`, `test_definition_version_questions` | definition policy, publication state and question membership | Existing version-specific guards cover some publication behavior; privilege matrix must prove exactly which draft/published columns can be changed and by whom. |
| MEDIUM review required | `program_templates`, `program_versions`, `student_plans`, `student_plan_versions` | template/version lifecycle and plan content/status | Reconcile against versioning decisions and the separate synthetic PlanItem writer; verify no broad grant reopens protected version fields. |
| MEDIUM review required | `student_topic_mastery` | mastery/progress values | Mastery scale and source semantics remain unresolved in G-15/G-17; broad update authority is not self-justifying. |
| MEDIUM review required | `subjects`, `chapters`, `topics`, `exams`, `classes`, `class_sessions` | curriculum/catalog and scheduling fields | Establish tenant/catalog ownership and whether these are tenant-admin, counselor or platform-controlled writes. |
| MEDIUM review required | `private_file_objects`, `notification_preferences`, `in_app_notifications` | file ownership/metadata; notification routing/preferences and delivery state | Keep file metadata separate from object content access; define actor vs Worker permissions and post-transfer read fencing. |

## 5. Test coverage gap

The current role privilege tests contain targeted assertions for membership/role tables, student/enrollment lifecycle, credits, governance, assessment deletion, and select special cases. They do not enumerate all blanket-granted tables and assert the exact allowed Runtime columns and operations for each.

Required new executable contract (proposed; not implemented or run):

- **RUNTIME-WRITE-01:** catalog-driven inventory of every effective Runtime INSERT/UPDATE/DELETE/TRUNCATE privilege, including inherited login-role privileges.
- **RUNTIME-WRITE-02:** exact expected column-level UPDATE allowlist for every table; fail if a blanket table-level UPDATE exists on a workflow/immutable/audit-bearing table.
- **RUNTIME-WRITE-03:** exact INSERT allowlist, including generated identity, actor, student, tenant and recorded-time fields.
- **RUNTIME-WRITE-04:** direct SQL negative tests for unauthorized workflow/status/score/attendance/note/risk/progress field mutation.
- **RUNTIME-WRITE-05:** positive tests only for explicitly approved mutable columns and business operations.
- **RUNTIME-WRITE-06:** tests through views, SECURITY DEFINER functions, triggers, inherited roles and alternate login identities.
- **RUNTIME-WRITE-07:** immutable history/correction semantics, including transaction rollback and concurrent writes.
- **RUNTIME-WRITE-08:** RLS and tenant/student isolation remain effective for every positive write.
- **RUNTIME-WRITE-09:** role grant graph and default privileges cannot reintroduce broad access after bootstrap.
- **RUNTIME-WRITE-10:** exact-head PostgreSQL 16 CI logs and regression evidence.

The identifiers above are proposals only. They are not current executable tests and must not be reported as passed.

## 6. Required remediation

1. Replace the broad table-level Runtime `UPDATE` grant with explicit per-table/per-column grants only after each operation is mapped to a decided business authority.
2. For every table that requires updates, document: actor, object scope, columns, allowed state edges, correction semantics, event/audit record, idempotency, and transaction boundary.
3. For tables whose writes are not yet approved (including Risk and G-16 DailyRoutine implementation), revoke/fail closed rather than infer authority from the generic grant.
4. Keep Worker and Exporter separate; do not widen their grants as a workaround.
5. Add the executable privilege matrix and direct-DML regression tests before considering G17-H05 or the wider Runtime grant surface closed.
6. Obtain Platform Security approval for any trusted command identity and actor-binding mechanism. Do not solve this by trusting caller-supplied actor IDs or by enabling production lifecycle commands.

## 7. Relationship to existing blockers

- G17-H05: **HIGH / OPEN** — direct Assignment/Activity lifecycle UPDATE.
- LIFECYCLE-ACTOR-01: **CRITICAL / OPEN / BLOCKING** — caller-supplied actor identity and replay-before-authorization concerns.
- G17-H04: **HIGH / OPEN** — immutable Assignment/Activity event ledger and atomic command path absent.
- RF-01: **CRITICAL / OPEN / BLOCKING** — authoritative ownership read fence not implemented/approved.
- G-16: **DESIGN ONLY / NOT APPROVED** — no G-16 SQL implementation or executable acceptance test file; 299 planned IDs only.
- New inventory disposition: **HIGH / OPEN** — comprehensive Runtime write-grant least-privilege matrix and tests absent.

## 8. Gate and constraints

No SQL, schema, API, grant, migration, production key, deployment or real student/customer data was changed or authorized by this review. This is a static review artifact only.

PR #15 remains Open / Draft / Unmerged. Phase 2 remains **NOT READY**. Phase 3 remains **NOT AUTHORIZED**. D-014 remains synthetic-only.
## 2026-12-12 — Effective privilege remediation delta

The original inventory remains a historical record of the broad table-level Runtime grant. The current draft bootstrap now adds an explicit deny-by-default overlay. INSERT/UPDATE/DELETE are revoked from PUBLIC, Runtime, Worker, Exporter and Function Owner on:

| Tables | Reason |
|---|---|
| `activities`, `assignments` | G-17 lifecycle transitions require a verified-principal command/event boundary; no direct table DML or due-date exception is approved. |
| `study_sessions`, `test_attempts`, `test_responses`, `exam_results`, `class_session_participants` | Five Progress source families remain read-only until per-family authority/provenance/correction contracts and trusted principal commands are approved. |
| `reviews` | G-15 execution/correction authority is not production-enabled; generated history remains immutable. |
| `daily_routines` | G-16 remains design-only pending Platform Security and trusted-principal approvals. |
| `progress_snapshots`, `risk_assessments` | Progress remains a typed read-only projection; manual Risk Assessment writes are deferred to Phase 16. |

SELECT grants needed by scoped reads/projections remain subject to the existing RLS and security-invoker boundaries.

**Verification:** Actions run #1271 passed on code commit `bf7bc128cad4f1a08ab66d898ecb72b1106fa658`. Effective Runtime and Runtime-login privilege assertions passed; G17 direct DML tests passed.

**Test-only exception:** the disposable transfer-freeze race DB temporarily grants minimal Runtime DML on StudySession/ClassSessionAttendance to test the row-lock barrier; the disposable WS-ISO DB temporarily grants StudySession INSERT/UPDATE to test RLS. These grants are applied only in those ephemeral test DBs. The ordinary Workspace bootstrap still denies DML.

**Still open — RUNTIME-WRITE-01 HIGH:** broad initial Runtime grants outside the 11-table deny list remain to be reconciled against a complete per-table/per-column authority matrix. This update does not claim all Runtime grants are least-privilege. Do not remove or add other write privileges without an approved authority contract and regression coverage.

No production keys, migrations, deployment or real data. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## 2026-12-12 — Remaining Runtime write matrix

See `RUNTIME_WRITE_REMAINING_TABLE_AUTHORITY_MATRIX_2026-12-12.md` for the 19 remaining original broad-grant targets, current guard evidence and recommended review sequence.

The role privilege test now emits a catalog-driven Runtime table/column write matrix in PostgreSQL 16 CI. It is diagnostic only; the remaining grants are not thereby approved. RUNTIME-WRITE-01 remains HIGH/OPEN pending per-table/per-column authority decisions and tests. No further grants changed.

