# Independent Source Review — G-17 Progress Provenance and Lifecycle Authorization

**Date:** 2026-12-12  
**Review branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Reviewed PR:** #15, base `supervisor/phase2-independent-review-2026-12-03`  
**Review type:** Static source/schema/test inspection only. No fresh PostgreSQL execution was performed for this report.  
**Data boundary:** D-014 synthetic-only. No real student data.

## Executive disposition

G-17 remains **OPEN / BLOCKING**. Lifecycle commands remain **NOLOGIN-synthetic-only** and are not approved for Runtime, Worker or Exporter execution. The existing privilege-containment work is meaningful and independently supported by the reviewed SQL/tests, but it does not establish that the business actor named in command arguments is the authenticated principal or is authorized for the target student.

This review confirms and sharpens two already-tracked findings; it does not claim a new production exploit.

## Finding LIFECYCLE-ACTOR-01 — caller-supplied actor is not bound to the verified principal

**Severity:** CRITICAL  
**Status:** OPEN / BLOCKING  
**Classification:** Authorization / impersonation / object-level scope

### Evidence

1. `workspace_archive_transactions.sql`:
   - `archive_student_enrollment(..., p_actor_membership_id, ...)` accepts the actor as a caller-supplied UUID (function signature and argument validation, lines 52–70).
   - The command checks only that this UUID names an active Workspace membership (lines 112–114).
   - The archive authorization path does not compare the supplied actor to `current_principal_membership()`, does not require the actor to hold the counselor role, and does not verify that the actor is the responsible counselor for the target enrollment/student before the archive operation.
2. The same file's `reactivate_student_enrollment(..., p_actor_membership_id, p_counselor_membership_id)` checks that the supplied actor membership is active (lines 245–247). It validates that the proposed counselor is active and has the counselor role (lines 251–257), but does not bind the actor UUID to the authenticated principal or establish the actor's approved authority to reactivate.
3. `workspace_roles_setup_draft.sql` grants lifecycle SECURITY DEFINER EXECUTE only to the per-Workspace NOLOGIN `*_synth_exec` identity and revokes it from Runtime/Worker/Exporter and PUBLIC (archive around lines 273–291; reactivation around lines 295–307; aggregate containment around lines 319–350).
4. `workspace_lifecycle_containment_tests.sql` LCP-08 proves application roles are refused at the privilege boundary (lines 204–234). LCP-09 proves only that the synthetic identity reaches each function body with deliberately nonexistent IDs (lines 237–258); it does not prove authenticated actor equality or target-object authorization.
5. `workspace_archive_tests.sql` ARC-03 tests an inactive membership, but the reviewed archive test cases do not test an active but unauthorized member, non-counselor actor, non-responsible counselor, or actor UUID different from the verified principal.

### Assessment

The NOLOGIN containment is an effective current barrier against ordinary application roles executing these commands. It is not a substitute for the command's eventual trusted actor contract. If a trusted broker or runtime path is later enabled without first adding authenticated-principal equality and object-level authority checks, a caller able to reach the command could nominate another active member as the audit/business actor.

For Archive, the missing role/responsibility checks are additional to the principal-binding defect. For Reactivation, proposed-counselor validation is not equivalent to authorization of the actor who requests reactivation. Reactivation authority remains a Product Owner decision and must remain fail-closed.

### Required closure evidence

- Platform Security-approved trusted command boundary (broker/executor or another explicitly approved mechanism).
- Actor identity derived only from verified principal context; no caller-supplied actor UUID accepted as authority.
- Explicit authorization rule for Archive and Reactivation, including responsible-counselor/approved-manager scope and target student/enrollment binding.
- Revocation-safe authorization checked in the same command transaction and under a documented lock/serialization strategy.
- Positive and negative tests: actor/principal mismatch, active non-counselor, non-responsible counselor, cross-student, revoked membership, wrong Workspace, replay with changed actor, and concurrent revocation.
- Preserve NOLOGIN-synthetic-only execution until the complete evidence is independently accepted.

## Finding G17-M01 — Progress actor provenance is absent from all five projected source families

**Severity:** MEDIUM  
**Status:** OPEN  
**Classification:** Data provenance / auditability / test coverage

### Evidence

1. `workspace_review_progress_draft.sql` defines `progress_base_facts` as five UNION branches (lines 285–333): StudySession, TestAttempt, ExamResult, Review and ClassSessionAttendance. Each branch supplies `NULL::uuid` for `source_actor_membership_id` (lines 294, 300, 308, 315 and 333).
2. The corresponding source tables in `workspace_schema_draft.sql` do not carry a human actor membership field:
   - `study_sessions` lines 463–475;
   - `test_attempts` lines 587–616;
   - `exam_results` lines 755–768;
   - `class_session_participants` lines 800–810;
   - `reviews` lines 823–845.
3. The view comment explicitly says actor membership is NULL unless the source row records it and must not be inferred from the Activity author. That is a safe non-inference rule, but the reviewed source rows currently provide no actor membership for these five fact families.
4. `workspace_review_progress_tests.sql` exercises the StudySession family and assigned/unassigned student RLS boundary (G17-01a..01d, lines 118–132) and checks one typed view row (G17-05, lines 147–150). It does not assert actor provenance or independently exercise all five families.

### Assessment

The projection avoids fabricating an actor, which is correct. However, the data model currently cannot answer who recorded/submitted/assessed the source facts for these five families. The Progress view therefore cannot supply complete actor provenance for audit, dispute handling or counselor/student attribution. The tests also do not yet demonstrate equivalent tenant/RLS and source-integrity behavior for all five branches.

Do not fill the field by inferring the Activity creator, current counselor, database role, or technical executor. Those are not necessarily the business actor.

### Required closure evidence

- Product/Platform Security-approved actor vocabulary and attribution semantics per source family (student, responsible counselor, instructor/authorized recorder, external/system source where applicable).
- Source schema and command design that record verified business actor identity separately from technical executor identity; immutable provenance on append-only facts.
- Composite tenant/student/source constraints and RLS coverage for each of the five branches.
- Tests for each family: actor present/absent policy, principal mismatch, unauthorized actor, source/student mismatch, cross-tenant row invisibility, immutability and timestamp provenance.
- Exact-head PostgreSQL 16 CI and independent review.

## G17 Assignment/Activity event implementation boundary

The Product Owner-approved transition matrix and immutable event-history policy are product requirements, not implementation evidence. In the reviewed `workspace_schema_draft.sql`, Assignment and Activity have current-state rows, but no corresponding append-only Assignment/Activity event ledger is defined. The reviewed Progress tests do not create or validate such events. G17-H04 therefore remains OPEN/HIGH. No event SQL or command implementation should begin until Platform Security approves the trusted command boundary and remaining Product Owner-owned reason/correction/due-date authority questions are resolved.

## Gate and non-claims

- No production exploit or successful application invocation is claimed.
- No fresh PostgreSQL execution was performed for this static review.
- Existing lifecycle privilege-containment CI does not close business-actor authorization.
- Existing G-17 Progress CI does not establish actor provenance or full five-family test coverage.
- No production Runtime/Worker/Exporter grants, production keys, migration, deployment or real data are authorized.

**Disposition:** LIFECYCLE-ACTOR-01 remains CRITICAL / OPEN / BLOCKING; G17-M01 remains MEDIUM / OPEN; G17-H04 remains HIGH / OPEN. G-17 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
