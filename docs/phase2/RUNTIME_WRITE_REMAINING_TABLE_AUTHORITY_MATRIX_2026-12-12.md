# RUNTIME-WRITE-01 — Remaining Runtime Table Authority Matrix

**Date:** 2026-12-12  
**Branch:** implementation/phase2-supervisor-remediation-2026-12-04  
**PR:** #15 (Open / Draft / Unmerged)  
**Status:** Current inventory and decision preparation; selective fail-closed/least-privilege changes recorded below  
**Severity:** HIGH / OPEN  
**Data boundary:** D-014 synthetic-only

## 1. Executive result

The Workspace role bootstrap initially grants table-level SELECT, INSERT and UPDATE to the Runtime role on 30 educational/domain tables. The 2026-12-12 fail-closed overlay revokes INSERT/UPDATE/DELETE from application roles on 11 tables:

- activities, assignments;
- study_sessions, test_attempts, test_responses, exam_results, class_session_participants;
- reviews, daily_routines, progress_snapshots, risk_assessments.

That leaves 19 original grant targets requiring per-table/per-column authority review. Two follow-up changes have since narrowed this surface: `student_plan_versions` UPDATE is limited to `status,published_at`, and `student_topic_mastery` is read-only to application identities pending Phase 16. The inventory below distinguishes the original grant from the current effective Runtime write surface. It is not a statement that any remaining operation is intended, safe or fully authorized.

The initial blanket grant does not include DELETE. Later SQL may further narrow particular columns or protect state transitions with triggers/RLS. Those guards do not replace an explicit operation/actor authority contract.

## 2. Remaining broad-grant targets

| Table | Remaining Runtime write surface from bootstrap | Current evidence/guard known from repository | Supervisor disposition |
|---|---|---|---|
| program_templates | INSERT + UPDATE | No complete per-operation actor/tenant authority matrix independently verified | Unresolved; candidate read-only to Runtime, Platform-managed command path |
| program_versions | INSERT + UPDATE | Versioned domain object; exact author/publisher separation not fully proven | Unresolved; candidate draft-write/publish command separation |
| student_plans | INSERT + UPDATE | Student-plan domain; PlanItem is separately normalized and command-guarded | Unresolved; counselor authority and versioning boundary required |
| student_plan_versions | INSERT on explicit columns; UPDATE(`status`,`published_at`) only | Base role bootstrap revokes table-level UPDATE immediately after the broad grant; PlanItem extension also revokes other version-column UPDATE. Exact-head CI #1325 passed. | UPDATE surface contained; Runtime INSERT actor/command authority remains unresolved |
| subjects | INSERT + UPDATE | Curriculum reference data; no complete Runtime write authority found | Candidate read-only to Runtime |
| chapters | INSERT + UPDATE | Curriculum reference data | Candidate read-only to Runtime |
| topics | INSERT + UPDATE | Curriculum reference data | Candidate read-only to Runtime |
| student_topic_mastery | SELECT only; Runtime/Worker/Exporter/Function Owner DML revoked | Phase 2 fail-closed freeze; CI #1325 checks table-level and per-column Runtime/Runtime-login DML denial | Keep read-only until Phase 16 approves provenance, calculation version, recomputation and authorized writer |
| test_definitions | INSERT + UPDATE | Test authoring lifecycle exists, but exact counselor/platform authority and publish workflow need matrix | Unresolved; typed authoring commands and immutable publication |
| test_definition_versions | INSERT + UPDATE | Published-version guards and WS-ROLE-15/17 tests exist; no DELETE grant | Preserve existing guard; verify actor, draft-only edits and publication authority |
| test_definition_version_questions | INSERT + UPDATE | WS-ROLE-17 proves a published version rejects mutation by trigger; no DELETE grant | Preserve guard; verify draft-version actor authority and immutable publish |
| exams | INSERT + UPDATE | Transfer-freeze write barrier tested; exact counselor/student originator and correction rules remain incomplete | Unresolved; event/command path and student scope required |
| classes | INSERT + UPDATE | Class ownership/scope exists; complete role matrix not established | Unresolved; counselor-managed command path likely, but do not assume |
| class_sessions | INSERT + UPDATE | Schedule data; timezone and reschedule semantics require domain contract | Unresolved; typed schedule/reschedule commands |
| class_participants | INSERT + UPDATE | Enrollment/participation relation; distinct from ClassSessionAttendance source facts | Unresolved; counselor/student self-service authority must be explicit |
| counselor_notes | INSERT + UPDATE | Sensitive counselor domain; exact responsible-counselor visibility/correction rules not proven by this grant review | Candidate responsible-counselor-only command path; direct Runtime table DML should be narrowed |
| private_file_objects | INSERT + UPDATE | Forward-only ownership and transfer freeze guards exist; upload scanning/encryption/storage service path still needs independent review | Keep only if upload service contract is proven; separate metadata and object-storage authority |
| notification_preferences | INSERT + UPDATE | User preference domain; exact self/guardian scope and field-level authorization need matrix | Candidate self-scoped command path; never cross-user writes |
| in_app_notifications | SELECT only; Runtime/Worker/Exporter/Function Owner DML revoked | No verified recipient command or delivery-state columns; Worker is SELECT-only | Keep read-only until typed notification creation, delivery metadata and recipient read-state commands are approved |

## 3. Important distinctions

1. **RLS is not a complete write-authority contract.** RLS limits rows, but it does not by itself establish which role may change which column or transition.
2. **Triggers are not a substitute for authorization.** Test Definition publication guards and file ownership guards protect specific invariants, not every operation.
3. **Column-level grants matter.** student_plan_versions now has explicit-column INSERT and UPDATE limited to `status,published_at`; the original table-level UPDATE was revoked in the base role bootstrap. Runtime INSERT actor/command authority remains unresolved.
4. **No blanket delete authority is present in the initial Runtime grant.** This does not mean UPDATE/INSERT are safe.
5. **Application Runtime, Worker, Exporter, Function Owner, table owner and synthetic test identities are distinct.** Do not conflate a NOLOGIN synthetic identity with a production application role.

## 4. Recommended remediation sequence

A. **Expanded in CI:** `workspace_role_privilege_tests.sql` asserts that the 11 protected Activity/Assignment, Progress source, Review, DailyRoutine, ProgressSnapshot and RiskAssessment tables have no table-level INSERT/UPDATE/DELETE and no column-level INSERT/UPDATE privilege for seven application identities. A separate Phase 16 mastery assertion denies Runtime/Runtime-login table and column DML while preserving SELECT. A PlanVersion assertion allows only `status,published_at` UPDATE and rejects every other column. Catalog-driven effective privilege diagnostics remain in CI. These checks are synthetic containment evidence, not a complete allowlist; review of remaining targets is still required.

B. For each of the 19 tables, approve an operation matrix with: business actor, tenant/student scope, allowed columns, transition constraints, correction/reversal behavior, audit event, idempotency, and whether writes belong to Runtime, Worker or a dedicated command owner.

C. Prefer deny-by-default table DML plus narrowly granted command functions or explicit column grants. Preserve required SELECT under RLS/security-invoker views.

D. Add positive and negative tests per table/operation, including cross-tenant, cross-student, role inheritance, direct SQL bypass, replay-before-authorization, concurrent revocation and background-worker identity.

E. Only then change the remaining grants. Do not remove all 19 blindly: some existing test-authoring and user-preference workflows have deliberate guards, and their product authority must be preserved through reviewed command paths.

## 5. Current gate

**RUNTIME-WRITE-01 remains HIGH / OPEN.** The 11-table fail-closed overlay, Phase 16 mastery write freeze and PlanVersion UPDATE restriction are verified by PostgreSQL 16 CI. The remaining targets still lack complete approved per-table/per-column authority contracts; PlanVersion INSERT authority also remains unresolved.

No additional grant change is made by this document. It does not authorize production writes, keys, migration, deployment or real student/customer data. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged.


## 2026-12-12 — Column-level fail-closed assertion added

A second-pass QA review identified that table-level privilege assertions alone would not fail on a surviving column-only INSERT/UPDATE grant. The PostgreSQL 16 privilege test now explicitly checks every column on each of the 11 protected tables for all seven application identities, in addition to table-level INSERT/UPDATE/DELETE. The check is fail-closed and reports the exact protected table/column/identity on failure.

This is a test-strengthening change only; no database grants were changed. Actions run #1280 passed the preceding table-level/all-identity diagnostic version. The new column-level assertion passed exact-code-head CI run #1286 on commit `872f747d05907cdad9880f025d25cd4b214a7b84` (34/34 workflow steps, no failures). Exact-head CI is still required for the later documentation-only reconciliation. RUNTIME-WRITE-01 remains HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-12 — RUNTIME-WRITE-01 per-table authority review

A supervisor review of the exact role bootstrap, schema and plan-item guards produced `docs/phase2/RUNTIME_WRITE_01_PER_TABLE_AUTHORITY_DECISION_MATRIX_2026-12-12.md`. It covers all 19 remaining Runtime broad-grant targets with candidate command owners, column/transition boundaries, scope checks, audit/idempotency requirements and acceptance tests. It is explicitly a proposal, not PO or Platform Security approval; no SQL grants changed.

This review identified two HIGH design/authorization concerns still requiring remediation: (1) platform-reference curriculum ownership is not enforced by the broad Runtime grants/parent FKs alone; and (2) counselor notes/private file metadata require verified-principal and sensitive-data command boundaries. The notification table's former broad Worker/Runtime DML is now revoked in the synthetic draft pending a typed command and delivery-state schema. Class ownership/scheduling is also under-specified (MEDIUM). The former PlanVersion table-level UPDATE concern is resolved in the synthetic draft (see follow-up below); its INSERT actor/command authority remains unresolved.

The preceding exact-head CI for documentation/code head `cc5c5e59c8d3b9103867d269771cd24f8a6878d5` passed as Actions run #1296 (34/34 steps). The new authority matrix is a later documentation commit and requires its own exact-head CI. RUNTIME-WRITE-01 remains HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-12 — PlanVersion UPDATE least-privilege follow-up

The base Workspace role bootstrap now revokes table-level Runtime UPDATE on `student_plan_versions` and grants only `UPDATE(status,published_at)`. This occurs immediately after the base broad grant and outside the optional PlanItem extension block, so it applies even in databases where that extension is not installed. The PlanItem extension block additionally revokes UPDATE from all other known version columns. Tests cover Runtime and Runtime-login effective column privileges, plan publication, legacy migration denial, and independent table-owner trigger checks for legacy/published immutability.

GitHub Actions run #1312 passed on functional code commit `1ca2f3b851ddda605190250063db66ce9e7257d3` (34/34 steps). Temporary ACL diagnostic output was removed afterward in test-only cleanup commit `386d1053460bf10b6b640c76be01b32b086fdd06`; exact-head CI for the cleaned-up and documentation-reconciled head is still required. This closes only the broad UPDATE sub-issue. Runtime INSERT remains explicitly column-scoped but its verified-author/command authority is unresolved; RUNTIME-WRITE-01 remains HIGH/OPEN for the other targets and unresolved INSERT authority.


## 2026-12-12 — Phase 2 mastery write freeze

The base role bootstrap now revokes INSERT/UPDATE/DELETE on `student_topic_mastery` from Runtime, Worker, Exporter and Function Owner while preserving Runtime SELECT. Mastery score/confidence are treated as derived educational interpretations until Phase 16 defines source assessment, provenance, calculation version and recomputation. CI role tests assert table-level and per-column write denial for Runtime and Runtime login. This is a Phase 2 synthetic-draft containment boundary, not a Phase 16 product decision; writes remain disabled until the Phase 16 model and authorized command are approved.


## 2026-12-12 — Current-state reconciliation after selective containment

This section supersedes earlier snapshot wording above where it conflicts with later implementation evidence:

- `student_plan_versions`: Runtime INSERT remains explicitly column-scoped; Runtime UPDATE is now limited to `status,published_at` by a base-bootstrap block that runs even when PlanItem is not installed. Run #1325 passed exact-head CI.
- `student_topic_mastery`: Runtime/Worker/Exporter/Function Owner INSERT/UPDATE/DELETE are revoked; Runtime SELECT remains. Run #1325 passed table and per-column denial assertions for Runtime and Runtime login. Phase 16 must approve any future writer.
- The original count of 19 refers to the original broad-grant inventory, not 19 currently identical broad grants. RUNTIME-WRITE-01 remains HIGH/OPEN because the other targets and PlanVersion INSERT authority still lack complete approved command/actor/column contracts.


## 2026-12-12 — Notification write freeze

The current role bootstrap revokes INSERT/UPDATE/DELETE on `in_app_notifications` from Runtime, Worker, Exporter and Function Owner; Worker receives SELECT only. The table currently has `read_at` but no separate delivery-state fields, so this is a fail-closed containment boundary pending a typed notification command and Platform Security-approved recipient binding. Role tests assert table and column DML denial for Runtime/Worker identities. Exact-head CI for this change is pending.


## 2026-12-12 — Notification write freeze exact-head verification

GitHub Actions run #1335 passed on code/test commit `11cb249f15f50d786ab445b47c060b1f23097796` (34/34 workflow steps, no failures). It verifies Runtime/Worker SELECT-only notification access, table-level and per-column DML denial, and the updated WS-ROLE-10 / WS-ISO-09 test expectations. The earlier failure was an obsolete test expecting Worker UPDATE to reach RLS; it has been corrected to assert privilege denial. No notification write grant was restored. Exact-head CI is still required for the documentation-only reconciliation that follows this code/test commit.


## 2026-12-12 — Preference and file-object write freezes

`notification_preferences` and `private_file_objects` are now SELECT-only to Runtime/Worker/Exporter/Function Owner application identities. Preferences lack a verified self-principal policy; file objects lack an approved ingestion/scanning/key-management writer. Role tests assert table-level and per-column DML denial. File reads/downloads remain subject to separate Platform Security approval; this write freeze does not approve read paths.


## 2026-12-12 — Preference and file-object write-freeze CI result

GitHub Actions run #1348 passed on exact head `9408829e181434451ac471ed842b768df8a5f211` (34/34 workflow steps, no failures). This includes Runtime/Worker/Exporter/Function Owner DML revocation on `notification_preferences` and `private_file_objects`, per-column role assertions, and the disposable transfer-freeze test harness's temporary Runtime UPDATE grant used only to reach the row trigger. The normal bootstrap remains read-only for application identities; the temporary grant exists only in `workspace_freeze_test` and is not part of production or normal role setup.


## 2026-12-12 — Documentation exact-head CI result

GitHub Actions run #1353 passed on exact documentation head `9acf1b9f942fa800306565fadf2f78c411f45e72` (34/34 workflow steps, no failures). This confirms the current state/security/authority reconciliation after the notification, preferences and file-object write freezes. The disposable transfer-freeze test harness's temporary UPDATE grant remains limited to `workspace_freeze_test`; normal role bootstrap continues to deny application DML on private file objects.
