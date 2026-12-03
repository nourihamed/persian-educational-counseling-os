# SUPERVISOR REVIEW — PHASE 2 RECONCILIATION (2026-12-03)

## Phase
Phase 2 — Database & Domain Model.

## Scope Reviewed
- GitHub source of truth: main, PR #12, PR #14, G-16 branch and independent Supervisor branch.
- G-16 Technical Design, Unresolved Decisions and Acceptance Test Plan (Revision 3).
- Workspace SQL: archive, activation, governance, principal assertion, role bootstrap and plan-item guards.
- Lifecycle/archive tests, role grants, CI workflow and exact Actions logs.
- Phase 2 unresolved-item register, gap matrix and project-state documentation.

## Summary
The current G-16 branch head is 909b76c209b007eadcefa82d221e426befefe265 and is identical to the branch ref. It still contains G-16 Revision 3, not Revision 4. No workflow run or commit status was returned for that exact SHA.

PR #14's current branch head is bcb2019383f662ef871ccf124584d37f6946cdc4. GitHub Actions run 45033036753 (run #702) completed successfully on that exact SHA. Its SQL blobs for the six reviewed Workspace files are identical to the corresponding blobs on the G-16 branch. Steps 15–31 completed successfully, including WS-ISO-01, WS-PLAN-01, Workspace schema, governance, activation/credit/capacity, entitlement lifecycle, archive-under-runtime, secret scan and register consistency. This is valid synthetic PostgreSQL 16 evidence for that exact SQL tree only.

Run #702 does not close the actor-authorization gap. On this Supervisor branch, an immediate containment patch now removes runtime/application EXECUTE on archive/reactivation and grants only the dedicated NOLOGIN synthetic identity. Tests were moved to that identity and runtime-denial/catalog assertions were added. The first run after the patch, #709 on commit 91a0cd1, failed at step 10 / INB-16 because one Inbox test still called archive as runtime. The Inbox and transfer-freeze test callers were corrected afterward. No CI run has been observed on final containment commit 116b30e; the patch is therefore implemented but not CI-verified.

**Phase 2 remains NOT READY. Phase 3 is NOT AUTHORIZED. D-014 synthetic-only remains mandatory. No merge or production use is approved.**

## Passed
- PR #14 current SQL tree has a fresh successful Actions run on its exact head SHA.
- CI step 15 passed the synthetic WS-ISO-01 principal/RLS suite; this is not production verifier approval.
- CI step 16 passed the WS-PLAN-01 schema and synthetic guard suites; this does not authorize production plan writes.
- CI run #702 step 26 passed the Student Credit entitlement lifecycle suite; step 28 passed archive/capacity tests under the then-current shared runtime role. This is evidence for the old grant model, not approval of it.
- The current Supervisor branch changes archive/reactivation execution to NOLOGIN synthetic-only and adds explicit runtime-denial and catalog assertions; exact-head CI remains pending.
- G-16 Revision 3 expanded the design and planned regression coverage to 299 IDs and explicitly retained blocked ownership/transfer cases. These are test specifications, not implemented or executed G-16 tests.
- G-15 Product Owner decisions are now recorded in PO_DECISION_G15_REVIEW_SERIES_2026-12-03.md; the approved Review Series/Review data model and duplicate-generation invariant remain an implementation blocker.
- Current main remains 5bb8e4ed07a7c770ecba7c506a1d2c278e36b6d6; PR #12 and PR #14 remain open, draft and unmerged.

## Findings

### CRITICAL

#### WS-LIFECYCLE-ACTOR-01 — Runtime lifecycle commands trust caller-supplied actor IDs
- Before containment, workspace_roles_setup_draft.sql granted the Workspace runtime role EXECUTE on archive_student_enrollment and reactivate_student_enrollment. Both are SECURITY DEFINER functions.
- Both functions are SECURITY DEFINER.
- The reviewed function bodies accept p_actor_membership_id from the caller and check only that the supplied membership is active. Neither binds it to current_principal_membership().
- Archive does not check the actor's responsible assignment or a specific manager permission. Reactivation checks the proposed counselor's role but not the actor's principal or student scope.
- workspace_archive_tests.sql explicitly calls the archive command under SET SESSION AUTHORIZATION runtime_role. ARC-03 tests an inactive membership only. A second active counselor with no assignment to the target student exists in the fixtures, but no negative test attempts to use that membership UUID as the supplied actor.
- The credit entitlement tests likewise call archive/reactivation as runtime.

**Impact:** the original grants allowed runtime actor impersonation and cross-counselor lifecycle mutation. This violated the approved counselor-to-student isolation model.

**Containment applied but unverified:** the Supervisor branch now revokes runtime/worker/exporter/PUBLIC EXECUTE and grants only the NOLOGIN synthetic identity. Tests include runtime-denial checks, synthetic-only lifecycle execution and catalog assertions that application roles cannot assume the synthetic role. CI run #709 failed at INB-16 before follow-up test callers were corrected. No exact-head run exists after the corrections.

**Required full remediation:** principal equality, responsible-counselor scope, explicit manager authority if applicable, row locks and revocation-race tests. API-only validation is not sufficient. Runtime access must not be restored until full remediation is implemented and independently reviewed.

### HIGH
1. G-16 ownership-generation proof and Read Fencing remain unimplemented. Revision 3 records GAP-OG-1..7 and blocks tests OWN-07, OWN-09, OWN-10 and OWN-24. A Workspace-local freeze state is not proof of current Control Plane ownership generation. Read fencing must cover direct reads, derived views, reports, exports, files/signed URLs, caches, jobs, notifications, inbox/replay and stale source/destination projections.
2. G-16 lock-order legacy exceptions remain. LE-1 (archive_student_enrollment) and LE-2 (activate_student_enrollment_synthetic) use combined FOR UPDATE OF e,s statements whose row-lock order is not guaranteed. LE-3 (activate_student_enrollment wrapper) locks enrollment before student; it must be fixed before OQ-CRD-3 can permit the resolver to return successfully. No legacy exception is accepted as permanent.
3. WS-AUTHZ-RACE-01 remains open. Both plan guards evaluate authority predicates without locking dependent student, assignment, membership and role rows. Supervisor decision: containment only while plan writes remain NOLOGIN synthetic-only; lock-then-evaluate remediation is mandatory before production plan writes. The G-16 protocol does not fix these guards.
4. WS-ISO-01 production verifier remains fail-closed. Test-only HMAC assertion and RLS draft tests passed, but PS-1..PS-8, production key/channel/freshness policy, student read scope, worker identity and manager permission vocabulary remain unresolved.
5. G-15 Review data model is incomplete. The current reviews table has no original-activity reference, Review Series identity, method, mastery-before/after, result or duplicate-generation uniqueness. Supervisor scope decision: these are Phase 2 domain-model requirements; the Review Engine remains later work. Approved G-15 decisions must be implemented without inventing unresolved timezone, correction or vocabulary semantics.
6. Phase 2 still has unresolved Product Owner and Platform Security dependencies, including Q-007, Q-020, OQ-CRD-2/3, OQ-SAGA-1/2, OQ-ASM-1/2, PS-1..PS-8, OQ-D/OQ-E, transfer conflict authority and PR disposition. None may be silently decided by implementation.
7. **G-17 Progress/Risk remains HIGH/BLOCKING.** Product Owner Option A is recorded: Phase 2 stores typed, validatable, reportable and auditable Progress base facts; Phase 16 owns formulas/indicators/thresholds/Risk Engine. Current progress_snapshots.metrics opaque JSONB does not satisfy this. Mastery scale/versioning and manual Risk Assessment permission remain open; risk writes must remain disabled.

### MEDIUM
- The machine-readable register previously had generated_at 2026-11-18, while the Markdown update date was 2026-11-28.
- The register narrative said 13 of 32 items although the current register contained 35. The current reconciliation updates the register to 36 items and corrects the count.
- Prior gap-matrix and PR descriptions contain stale counts/status wording and need reconciliation against current exact branch heads.
- M-05 duplicate-key rejection at raw ingress and M-06 shared canonicalization vectors remain non-blocking technical debt while all relevant production ingress/verifier paths remain absent or fail-closed.

## Architecture
Workspace-centric tenancy remains the approved architecture. A shared Workspace runtime identity cannot be trusted to supply a membership UUID as proof of the actor. Database command boundaries must bind actor identity and object scope themselves.

## Database
The archive/reactivation command boundaries are SECURITY DEFINER and are granted to the shared runtime role. Their current actor checks are insufficient. The archive and activation combined-row lock statements also do not prove student-before-enrollment lock order. These issues require code and regression-test remediation, not documentation-only closure.

## API
No API is deployed. Any future API must pass authenticated principal context, but the database functions must independently verify it; the API cannot be the only enforcement point. Object-level authorization must prevent a counselor from acting on another counselor's student even within the same Workspace.

## Security
- Cross-Workspace isolation and within-Workspace counselor isolation are separate.
- Runtime actor impersonation through lifecycle SECURITY DEFINER commands is CRITICAL.
- Production principal verification remains disabled/fail-closed.
- No production keys, live credentials or real student data are authorized.

## Testing
Actions run #702 is successful for the exact PR #14 head and the reviewed SQL blobs. Run #709 on the Supervisor branch failed at step 10 / INB-16 because an Inbox stale-generation test still called archive as runtime after the new revoke. The affected Inbox and transfer-freeze test callers were corrected, but no exact-head run has been observed after those fixes. The new catalog/runtime-denial tests have therefore not been executed. G-16's 299 test IDs are planned only; no G-16 runtime suite exists.

## Documentation
The unresolved-item register now includes the CRITICAL finding, its unverified containment status and Supervisor-owned scope decisions. G-15 Product Owner decisions are recorded in DECISION_LOG.md and a dedicated decision file. The JSON/Markdown pair passed the register consistency check in run #709, but that run used an earlier branch commit; the latest JSON/Markdown pair still needs exact-head CI. The project-state and gap-matrix addenda must not be interpreted as approval.

## Technical Debt
M-05 and M-06 remain MEDIUM, non-blocking technical debt. Migration framework WS-MIG-01 is classified as a mandatory Phase 3 entry gate, not a Phase 2 domain-model exit item.

## Required Changes
1. Immediate runtime/application EXECUTE containment is implemented in the Supervisor branch; obtain green exact-head PostgreSQL 16 CI and independently inspect effective grants before treating containment as verified. Keep runtime access disabled until full principal/object authorization is implemented.
2. Implement verified-principal equality and object-level authorization for archive/reactivation, including responsible-counselor scope and only explicitly approved manager permissions.
3. Add membership/role/assignment locking and revocation-race tests; audit actor must equal the verified principal.
4. Remediate LE-1, LE-2 and LE-3 and demonstrate lock-order behavior under PostgreSQL concurrency tests; define bounded deadlock retry/idempotency behavior.
5. Remediate WS-AUTHZ-RACE-01 across both plan guards before production plan writes; keep writer closed meanwhile.
6. Complete G-16 ownership-generation proof and independent Read Fencing; resolve X-05/X-06/X-07 only through their named owners. No production G-16 writes.
7. Implement the approved G-15 Review schema and duplicate-generation invariant; leave unresolved G-15 semantics fail-closed.
8. Implement typed Progress base facts per approved G-17 Option A; keep risk writes and mastery interpretation fail-closed until separately approved.
9. Complete the remaining Product Owner/Platform Security decisions; do not infer them.
9. Reconcile stale root docs, gap matrix, PR descriptions and branch state. Do not merge PR #12/#14 or change main without explicit Product Owner instruction.
10. Before Phase 3, make Alembic the first implementation task and prove clean upgrade, catalog equivalence and rollback.

## Recommendation
Do not approve Phase 2. Do not start Phase 3. Do not enable runtime lifecycle, plan or G-16 write paths. Continue only safe synthetic/documentation work while CRITICAL/HIGH items remain blocked.

## Gate Status
**NOT READY**


## 13. Implementation follow-up — 2026-12-04

### Implemented synthetic-only changes
- **G-15:** Review Series and generation-command schema; immutable series/Review history; per-Series idempotency and row serialization; local-calendar offsets; separate execution/result and nullable mastery fields. Starter authority, execution vocabulary/authority, correction history, offset configuration and midnight/DST remain open. No runtime Review write path.
- **G-17:** read-only `security_invoker` typed Progress projection over Study Sessions, Test Attempts, Exam Results, completed Reviews and Class Session attendance. Legacy opaque Progress snapshot writes and all Risk Assessment writes fail closed. No formulas, mastery interpretation or Risk Engine. Source actor provenance and complete typed fact inventory remain open.
- **WS-AUTHZ-RACE-01:** PlanItem guards acquire K1 Student -> K2 Assignment -> K3 Membership -> K4 MembershipRole shared locks before authorization predicates. Concurrent assignment/role/membership revocation and append-first tests are wired.
- **LE-1/LE-2/LE-3:** archive and synthetic activation lock Student before Enrollment in separate statements; activation wrapper no longer pre-locks Enrollment before the fail-closed entitlement resolver. Lock-order probes cover all three paths.

### CI evidence
Actions run **#788** is running on implementation commit `8a177253391b418affd48e4bc243f68cf78c853b`. At the latest observed point, the following steps had passed: Control Plane and transfer regression suites, Workspace RLS/tenant isolation, Workspace transaction-barrier races, PlanItem authorization/revocation races, G-15/G-17 domain tests, concurrent activation/credit tests and LE-1/LE-2/LE-3 lock-order probes. The full workflow, secret scan and register check had not yet completed. Do not label the full run green until its final conclusion is successful.

### Remaining blockers
- **CRITICAL — WS-LIFECYCLE-ACTOR-01:** runtime execution is contained to a NOLOGIN synthetic identity, but authenticated-principal equality and object-level responsible-counselor/approved-manager authorization are not implemented. Do not restore runtime EXECUTE.
- **HIGH — G-16:** ownership-generation proof, independent Read Fencing, transfer lifecycle/read semantics and X-05/X-06/X-07 remain open; Revision 3 is not approved.
- **HIGH — WS-ISO-01:** production verifier/key lifecycle remains unapproved and fail-closed.
- **G-15/G-17:** starter authority/correction policy, full Progress actor provenance, mastery scale and manual-risk policy remain open.
- **D-014:** synthetic-only. No real student data or production write paths.

**Gate remains Phase 2 NOT READY / Phase 3 NOT AUTHORIZED.** These code changes do not constitute Phase 2 approval or production authorization.

## Final CI reconciliation — 2026-12-04

Full PostgreSQL 16 workflow run **#797** succeeded on implementation commit `787ce67f40154b6a0637705118dab94c57bcce93`. It covered the Control Plane and transfer suites, Workspace RLS/tenant isolation, write-barrier races, WS-PLAN-01, G-15/G-17 domain tests, PlanItem authorization revocation races, LE-1/LE-2/LE-3 lifecycle lock ordering, Student Credit entitlement lifecycle and the credit lock-boundary race.

The only change after that tested commit is test-script cleanup (removing an unused role variable and clarifying that the credit lock probe must use the NOLOGIN synthetic executor). Exact-current-head run **#798** is pending; do not label the current head green until it completes.

**Gate remains Phase 2 NOT READY / Phase 3 NOT AUTHORIZED.** CI success verifies the synthetic test suite, not production readiness.

### Remaining blockers
- CRITICAL WS-LIFECYCLE-ACTOR-01: principal equality and object-level authorization remain unimplemented; runtime EXECUTE stays revoked.
- HIGH G-16: ownership-generation proof, independent Read Fencing and transfer lifecycle/read semantics remain open; Revision 3 is not approved.
- WS-ISO-01 production verifier/key lifecycle remains unapproved and fail-closed.
- G-15 starter authority, execution vocabulary and correction/history; G-17 complete typed fact inventory, actor provenance, mastery scale and manual-risk policy remain open.
- D-014 synthetic-only. No real student data or production write paths.
