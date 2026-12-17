# PROGRAM-PLAN-AUTHORITY-01 — Program Template and Student Plan Ownership Review

**Date:** 2026-12-17  
**Phase:** 2 — Database & Domain Model  
**Reviewed PR head:** `46e674a54067637e74f2bf6950cfbbd2b2dd072d`  
**PR:** #15 — Open / Draft / Unmerged  
**Data boundary:** D-014 synthetic-only  
**Severity:** HIGH / OPEN — tracked under RUNTIME-WRITE-01

## Executive finding

The Workspace schema contains the expected program/template and student-plan version tables, and it has a useful published-version mutation trigger. However, the current draft does not yet establish a complete, tested authority contract for creating, editing, publishing, and attributing those records. In particular, Runtime has broad write privileges over the template/version parent tables, and the student-plan version INSERT allowlist still permits caller-supplied creator/approver membership identifiers. The current test suite contains no dedicated program-template or student-plan-version behavior/authorization test file.

This is a draft-design/evidence gap, not proof of a production exploit. No backend/service implementation or production database was available to validate an actual request path.

## Source evidence at the reviewed head

### 1. Schema and ownership

In `docs/phase2/workspace/workspace_schema_draft.sql`:

- `program_templates` contains `template_id`, `name`, `status`, `created_by_membership_id`, and `created_at`; it has no explicit source/owner discriminator or creator-attribution immutability rule.
- `program_versions` references `program_templates`, has per-template `version_no`, JSON content, status, creator membership, and publication timestamp.
- `student_plans` contains only `plan_id`, `student_id`, and `created_at`; it has no parent-level creator/responsible-counselor or lifecycle metadata.
- `student_plan_versions` references the plan and optional source program version, and stores an input snapshot, rule version, plan content, status, approver membership and publication timestamp.
- These tables are in the per-Workspace database fixture, so the local foreign keys constrain references to that database. This is a useful database boundary, but does not by itself prove responsible-counselor authorization within a Workspace or safe platform/shared-template semantics.

### 2. Runtime write grants

In `docs/phase2/workspace/workspace_roles_setup_draft.sql`, the initial dynamic grant gives Runtime table-level `SELECT, INSERT, UPDATE` on:

- `program_templates`
- `program_versions`
- `student_plans`
- `student_plan_versions`

The later PlanVersion ACL block narrows Runtime UPDATE on `student_plan_versions` to `status,published_at`, and a later PlanItem block narrows INSERT to a column list. That INSERT list still includes `approved_by_membership_id` and `created_by_membership_id`. No database-side binding to the verified principal or responsible-counselor scope is demonstrated by the reviewed SQL/tests.

The broad Runtime UPDATE on `program_templates` and `program_versions` is not similarly narrowed by a table-specific command contract or role assertion in the reviewed files.

### 3. Published-version trigger

The shared `reject_published_version_mutation()` trigger rejects UPDATE/DELETE when the row's OLD status is `published`. This provides a useful guard against later edits to already-published rows.

It does not itself establish:
- who may publish a draft;
- that creator/approver IDs correspond to the authenticated actor;
- that publication is a valid, audited state transition;
- concurrency-safe version numbering or publication;
- immutable parent-template ownership and metadata;
- an append-only correction/supersession lineage for student plans.

The trigger is a row immutability guard, not a complete authorization or publication command.

### 4. Test coverage

At the reviewed head, the Workspace test directory contains 39 files. None is named for program templates, program versions, student plans, or student-plan versions. The current `workspace_role_privilege_tests.sql` checks the special PlanVersion UPDATE columns (`status,published_at`) but does not provide equivalent effective-privilege assertions for `program_templates`, `program_versions`, or `student_plans`, nor does it test whether caller-supplied creator/approver membership IDs can be forged through the Runtime insert path.

Actions run #1433 (ID `50007084840`) passed on this exact reviewed head, with the PostgreSQL draft job completed successfully. That run does not close this finding because the relevant semantic and authorization assertions are not present in the wired test suite.

## Required remediation

1. Define whether program templates are Workspace-owned only, Platform reference templates, or support both through explicit source/owner metadata. Do not infer platform/shared ownership from a name or creator field.
2. Define parent-level StudentPlan authority: responsible counselor, student scope, creator, lifecycle, current/published version semantics, and how counselor reassignment preserves history without exposing the previous counselor identity.
3. Derive creator/approver membership from a verified principal inside the trusted command boundary. Do not accept those identifiers as authoritative caller-controlled INSERT values.
4. Replace broad Runtime UPDATE on `program_templates` and `program_versions` with an approved per-command/per-column allowlist after the command contract exists; add negative effective-privilege assertions for Runtime and Runtime-login.
5. Define and test draft edit, publish, archive, supersede and correction behavior; include unique version sequencing, concurrent publication, idempotency/replay, and immutable published snapshots.
6. Add cross-student, wrong-counselor, revoked-membership, wrong-Workspace/database, forged-creator/approver, and direct-SQL privilege negative tests. Keep all test data synthetic.
7. Keep API/service mediation blocked until RF-01 and LIFECYCLE-ACTOR-01 prerequisites are satisfied.

## Supervisor recommendation (not a Product Owner decision)

Do not treat the current grants as approved product authority. Keep all writes synthetic-only and fail-closed at the application/service boundary. No ACL or schema change is made by this finding. The proposed ownership and publication semantics require a Product Owner decision where they affect product behavior, and Platform Security approval where verified-principal or privileged-command trust is involved.

## Status

- PROGRAM-PLAN-AUTHORITY-01: **HIGH / OPEN** (under RUNTIME-WRITE-01).
- RF-01: **CRITICAL / OPEN / BLOCKING**.
- LIFECYCLE-ACTOR-01: **CRITICAL / OPEN / BLOCKING**.
- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**.
- PR #15: **Open / Draft / Unmerged**. D-014: **synthetic-only**.


## Scope clarification — existing D-012 / Q-013 decision

The Product Owner has already resolved that MVP ProgramTemplate and ProgramVersion records are tenant/Workspace-owned only; Platform-owned/shared templates are outside MVP (D-012 / Q-013). This is not a new Product Owner decision request. The per-Workspace database-local foreign keys and membership references are consistent with a coarse Workspace boundary, and the remediation must preserve that approved tenant-only scope. The open issue is enforcement and evidence: the schema/role/test package must prove that template/version rows cannot be routed, referenced or mutated across Workspace boundaries and that only authorized members can perform permitted writes within their own Workspace. The remaining StudentPlan responsible-counselor, creator/approver provenance and transfer-history semantics must likewise align with the existing PO-approved separation of ownership from historical records. This clarification supersedes any wording in this finding that could be read as reopening the Platform/shared-template product decision.
