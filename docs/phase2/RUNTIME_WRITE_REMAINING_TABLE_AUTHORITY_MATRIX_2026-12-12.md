# RUNTIME-WRITE-01 — Remaining Runtime Table Authority Matrix

**Date:** 2026-12-12  
**Branch:** implementation/phase2-supervisor-remediation-2026-12-04  
**PR:** #15 (Open / Draft / Unmerged)  
**Status:** Inventory and decision preparation; no new grant changes authorized  
**Severity:** HIGH / OPEN  
**Data boundary:** D-014 synthetic-only

## 1. Executive result

The Workspace role bootstrap initially grants table-level SELECT, INSERT and UPDATE to the Runtime role on 30 educational/domain tables. The 2026-12-12 fail-closed overlay revokes INSERT/UPDATE/DELETE from application roles on 11 tables:

- activities, assignments;
- study_sessions, test_attempts, test_responses, exam_results, class_session_participants;
- reviews, daily_routines, progress_snapshots, risk_assessments.

That leaves 19 original broad-grant targets requiring per-table/per-column authority review. The inventory below is derived from the exact bootstrap grant at workspace_roles_setup_draft.sql and subsequent explicit revokes. It is not a statement that every remaining operation is intended, safe or fully authorized.

The initial blanket grant does not include DELETE. Later SQL may further narrow particular columns or protect state transitions with triggers/RLS. Those guards do not replace an explicit operation/actor authority contract.

## 2. Remaining broad-grant targets

| Table | Remaining Runtime write surface from bootstrap | Current evidence/guard known from repository | Supervisor disposition |
|---|---|---|---|
| program_templates | INSERT + UPDATE | No complete per-operation actor/tenant authority matrix independently verified | Unresolved; candidate read-only to Runtime, Platform-managed command path |
| program_versions | INSERT + UPDATE | Versioned domain object; exact author/publisher separation not fully proven | Unresolved; candidate draft-write/publish command separation |
| student_plans | INSERT + UPDATE | Student-plan domain; PlanItem is separately normalized and command-guarded | Unresolved; counselor authority and versioning boundary required |
| student_plan_versions | UPDATE table-level; INSERT narrowed after broad grant to explicit columns | Runtime INSERT revoked then re-granted only on an explicit column list; table-level UPDATE still needs review | Unresolved; review each remaining UPDATE column and require version command |
| subjects | INSERT + UPDATE | Curriculum reference data; no complete Runtime write authority found | Candidate read-only to Runtime |
| chapters | INSERT + UPDATE | Curriculum reference data | Candidate read-only to Runtime |
| topics | INSERT + UPDATE | Curriculum reference data | Candidate read-only to Runtime |
| student_topic_mastery | INSERT + UPDATE | Mastery interpretation deferred to Phase 16; no approved direct Runtime write contract | Candidate read-only; computed/command path only after Phase 16 |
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
| in_app_notifications | INSERT + UPDATE | Worker has separate notification duties; Runtime broad write remains from initial grant | Candidate revoke Runtime DML; Worker-only append/delivery command path |

## 3. Important distinctions

1. **RLS is not a complete write-authority contract.** RLS limits rows, but it does not by itself establish which role may change which column or transition.
2. **Triggers are not a substitute for authorization.** Test Definition publication guards and file ownership guards protect specific invariants, not every operation.
3. **Column-level grants matter.** student_plan_versions has a later Runtime INSERT revoke and explicit-column INSERT grant, but the original table-level UPDATE remains unless separately revoked.
4. **No blanket delete authority is present in the initial Runtime grant.** This does not mean UPDATE/INSERT are safe.
5. **Application Runtime, Worker, Exporter, Function Owner, table owner and synthetic test identities are distinct.** Do not conflate a NOLOGIN synthetic identity with a production application role.

## 4. Recommended remediation sequence

A. **Expanded in CI:** `workspace_role_privilege_tests.sql` now asserts that all 11 protected Activity/Assignment, Progress source, Review, DailyRoutine, ProgressSnapshot and RiskAssessment tables have no table-level INSERT/UPDATE/DELETE and no column-level INSERT/UPDATE privilege for Runtime, Runtime login, Worker, Worker login, Exporter, Exporter login or Function Owner. It also emits catalog-driven effective table-level and column-only write privileges for each of those seven identities across public base/partitioned tables. This includes inherited login-role privileges and is diagnostic/containment evidence only, not an allowlist; review of the remaining 19 Runtime targets is still required.

B. For each of the 19 tables, approve an operation matrix with: business actor, tenant/student scope, allowed columns, transition constraints, correction/reversal behavior, audit event, idempotency, and whether writes belong to Runtime, Worker or a dedicated command owner.

C. Prefer deny-by-default table DML plus narrowly granted command functions or explicit column grants. Preserve required SELECT under RLS/security-invoker views.

D. Add positive and negative tests per table/operation, including cross-tenant, cross-student, role inheritance, direct SQL bypass, replay-before-authorization, concurrent revocation and background-worker identity.

E. Only then change the remaining grants. Do not remove all 19 blindly: some existing test-authoring and user-preference workflows have deliberate guards, and their product authority must be preserved through reviewed command paths.

## 5. Current gate

**RUNTIME-WRITE-01 remains HIGH / OPEN.** The 11-table fail-closed overlay is verified by PostgreSQL 16 CI, but the remaining 19 broad-grant targets have not yet received a complete approved per-table/per-column authority matrix.

No additional grant change is made by this document. It does not authorize production writes, keys, migration, deployment or real student/customer data. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged.


## 2026-12-12 — Column-level fail-closed assertion added

A second-pass QA review identified that table-level privilege assertions alone would not fail on a surviving column-only INSERT/UPDATE grant. The PostgreSQL 16 privilege test now explicitly checks every column on each of the 11 protected tables for all seven application identities, in addition to table-level INSERT/UPDATE/DELETE. The check is fail-closed and reports the exact protected table/column/identity on failure.

This is a test-strengthening change only; no database grants were changed. Actions run #1280 passed the preceding table-level/all-identity diagnostic version. The new column-level assertion passed exact-code-head CI run #1286 on commit `872f747d05907cdad9880f025d25cd4b214a7b84` (34/34 workflow steps, no failures). Exact-head CI is still required for the later documentation-only reconciliation. RUNTIME-WRITE-01 remains HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-12 — RUNTIME-WRITE-01 per-table authority review

A supervisor review of the exact role bootstrap, schema and plan-item guards produced `docs/phase2/RUNTIME_WRITE_01_PER_TABLE_AUTHORITY_DECISION_MATRIX_2026-12-12.md`. It covers all 19 remaining Runtime broad-grant targets with candidate command owners, column/transition boundaries, scope checks, audit/idempotency requirements and acceptance tests. It is explicitly a proposal, not PO or Platform Security approval; no SQL grants changed.

This review identified four HIGH design/authorization concerns requiring remediation before the relevant grants can be accepted: (1) Worker has table-level UPDATE on `in_app_notifications`, while the schema exposes `read_at` but no distinct delivery-state fields, so Worker can mutate recipient/student/payload/recipient-read fields; (2) Runtime still has table-level UPDATE on `student_plan_versions` despite the later narrow INSERT list, leaving draft mutable columns broader than a reviewed command contract; (3) platform-reference curriculum ownership is not enforced by the broad Runtime grants/parent FKs alone; and (4) counselor notes/private file metadata require verified-principal and sensitive-data command boundaries. Class ownership/scheduling is also under-specified (MEDIUM).

The preceding exact-head CI for documentation/code head `cc5c5e59c8d3b9103867d269771cd24f8a6878d5` passed as Actions run #1296 (34/34 steps). The new authority matrix is a later documentation commit and requires its own exact-head CI. RUNTIME-WRITE-01 remains HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-12 — PlanVersion UPDATE least-privilege follow-up

The base Workspace role bootstrap now revokes table-level Runtime UPDATE on `student_plan_versions` and grants only `UPDATE(status,published_at)`. This occurs immediately after the base broad grant and outside the optional PlanItem extension block, so it applies even in databases where that extension is not installed. The PlanItem extension block additionally revokes UPDATE from all other known version columns. Tests cover Runtime and Runtime-login effective column privileges, plan publication, legacy migration denial, and independent table-owner trigger checks for legacy/published immutability.

GitHub Actions run #1312 passed on functional code commit `1ca2f3b851ddda605190250063db66ce9e7257d3` (34/34 steps). Temporary ACL diagnostic output was removed afterward in test-only cleanup commit `386d1053460bf10b6b640c76be01b32b086fdd06`; exact-head CI for the cleaned-up and documentation-reconciled head is still required. This closes only the broad UPDATE sub-issue. Runtime INSERT remains explicitly column-scoped but its verified-author/command authority is unresolved; RUNTIME-WRITE-01 remains HIGH/OPEN for the other targets and unresolved INSERT authority.


## 2026-12-12 — Phase 2 mastery write freeze

The base role bootstrap now revokes INSERT/UPDATE/DELETE on `student_topic_mastery` from Runtime, Worker, Exporter and Function Owner while preserving Runtime SELECT. Mastery score/confidence are treated as derived educational interpretations until Phase 16 defines source assessment, provenance, calculation version and recomputation. CI role tests assert table-level and per-column write denial for Runtime and Runtime login. This is a Phase 2 synthetic-draft containment boundary, not a Phase 16 product decision; writes remain disabled until the Phase 16 model and authorized command are approved.
