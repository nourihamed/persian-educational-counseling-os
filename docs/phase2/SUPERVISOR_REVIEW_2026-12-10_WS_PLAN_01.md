# SUPERVISOR REVIEW

## Phase

Phase 2 — Database & Domain Model

## Scope Reviewed

**Narrow review target:** WS-PLAN-01 PlanItem transition graph, synthetic database write boundary, append-only status-event guard, authority locking, and PostgreSQL regression evidence.

Reviewed on branch `implementation/phase2-supervisor-remediation-2026-12-04`.

- Code SHA tested: `377656fdc949fce20834a49aa9450da1048af4bf`
- GitHub Actions run: #912 (`48578751078`)
- Workflow: PostgreSQL 16, one job, 34/34 returned steps successful
- PR #15 remains Draft and unmerged.
- Commits after the tested code SHA changed documentation only; no code or test files changed after run #912.

## Summary

The exact 21 actor/from/to tuples approved by the Product Owner on 2026-11-22 are seeded in `plan_item_transition_rules`. The catalog-equality test proves there are no missing or extra tuples.

The PlanItem test suite now exercises all 98 possible combinations of the two actor kinds and seven from/to statuses:

- 21 approved tuples accepted.
- 77 unapproved tuples refused.
- 84 separate approved setup transitions establish non-`planned` source states before each case.
- The matrix uses a separate synthetic PlanVersion and does not change the original seven-item rendering fixture.

The status-concurrency race and authorization-revocation race suites also pass. Independent review passes for this synthetic database enforcement slice only.

This does **not** approve production status writes, close all of WS-PLAN-01, approve Phase 2 exit, or authorize Phase 3.

## Passed

- Exactly 21 Product Owner-approved tuples are seeded; every other tuple remains denied.
- `PLN-H4-05` checks exact catalog equality.
- All 98 actor/from/to behavior cases pass.
- `WS-PLN-RACE-01..03`: second append blocks on the first uncommitted transition; the first commits; the second is rejected by the unique sequence constraint; history does not fork.
- `WS-AUTHZ-RACE`: assignment, role, and membership revocation races pass in both relevant orderings.
- Status history is append-only; UPDATE, DELETE, and TRUNCATE are refused.
- The actor is bound to the verified student or membership principal.
- Counselor transitions require the responsible counselor.
- The guard requires a published PlanVersion, correct next sequence, current from-status, non-terminal source, approved actor destination, and exact catalog tuple.
- Runtime/application roles remain read-only for PlanItem/status data and cannot mutate the transition catalog.
- Synthetic writer remains NOLOGIN and is not granted to application roles.

## Findings

### CRITICAL

- None identified within this narrow synthetic DB review scope.

### HIGH

- **Production actor/caller binding remains unresolved.** The current status writer is deliberately restricted to the NOLOGIN synthetic identity. Platform Security must define and verify a production command path that preserves the authenticated end-user principal without granting Runtime direct write access or impersonation capability.
- **Privileged identity provisioning/control remains unresolved.** Platform Security / Operations must define who may provision, hold, assume, audit, and recover the NOLOGIN synthetic writer and legacy migrator identities outside the test harness.

### MEDIUM

- **Student edit authority for generated PlanItems remains undecided.** Do not infer a student permission from the status-transition graph.
- Production API/service command contracts remain blocked until the trusted caller boundary is approved.

### LOW

- None that changes the conclusion of this narrow review.

## Architecture

- The plan remains normalized for new versions; legacy JSON remains historical/read-only.
- No scheduling/generation algorithm was added.
- Current status is derived from append-only status events.
- Published PlanVersions remain immutable except for the separately governed status-event mechanism.
- The transition graph is explicit and deterministic; there is no AI or implicit transition inference.

## Database

- Six typed source columns with exactly-one-source CHECK.
- Composite foreign keys bind student-owned sources and PlanVersion/Plan/student ownership.
- Unique `(plan_version_id, item_no)`, `(plan_item_id, seq_no)`, and composite identities prevent duplicate/forked records.
- Status events retain actor kind, membership where applicable, occurred time, reason, and sequence.
- Transition catalog is protected from application/runtime and synthetic-writer mutation.
- Student write barrier covers both PlanItem and status-event tables.
- Trigger order enforces principal binding, authority locks, publication, sequence/current-state validation, terminal-state refusal, A2 actor policy, responsible counselor, then exact graph membership.

## API

- No production API write contract is approved by this review.
- Runtime direct database writes remain prohibited.
- A trusted command-execution API must be designed only after Platform Security resolves principal binding and executor authority.

## Security

- Reviewed actor-to-principal binding and responsible-counselor enforcement.
- Reviewed K1..K4 lock order and fresh authority predicates after locks.
- Reviewed NOLOGIN / unheld / holds-nothing privileged identity posture as enforced by F-05 bootstrap checks.
- Reviewed runtime read-only grants and catalog immutability.
- No production verifier/key or runtime write path is approved.
- D-014 synthetic-only restriction remains mandatory.

## Testing

Exact PostgreSQL 16 Actions run #912 passed on `377656fdc949fce20834a49aa9450da1048af4bf`:

- 34/34 returned job steps successful.
- WS-PLAN-01 step 16 successful.
- 98/98 transition matrix cases passed (21 allowed, 77 denied).
- 84 approved setup transitions passed.
- WS-PLN-RACE-01..03 passed.
- WS-AUTHZ-RACE assignment/role/membership revocation cases passed.

The run's expected negative-path SQL errors in unrelated Control Plane/Workspace tests are assertions within those tests; the overall job and all steps concluded successfully.

## Documentation

Reconciled:

- `docs/phase2/unresolved_items.json`
- `docs/phase2/UNRESOLVED_ITEM_REGISTER.md`
- `docs/phase2/PHASE2_REMAINING_EXECUTION_PLAN_2026-12-10.md`
- `docs/phase2/PHASE2_GAP_MATRIX.md`
- `docs/phase2/PHASE2_EXIT_CRITERIA.md`
- `PROJECT_STATE.md`
- `CHANGELOG.md`

## Technical Debt

- Production caller binding / privileged identity operations.
- Student edit authority.
- Production API/service path and operational controls.
- No scheduling engine logic is in scope here.

## Required Changes

1. Platform Security / Operations: approve and test a production caller-binding and non-impersonable executor design; define privileged identity provisioning, custody, audit, and recovery.
2. Product Owner: decide whether and under what conditions students may edit generated PlanItems.
3. Keep runtime writes disabled until items 1 and 2 are resolved and separately reviewed.
4. Preserve the 98-case matrix and race suites as regression gates.

## Recommendation

Accept this implementation slice as **complete for synthetic-only database enforcement and test coverage**. Do not mark the entire WS-PLAN-01 workstream closed, enable production writes, merge PR #15, or advance Phase 2 until the production trust boundary and remaining Product Owner authority decision are resolved.

## Gate Status

**Phase 2: NOT READY.**  
**Phase 3: NOT AUTHORIZED.**  
**D-014: synthetic-only remains in force.**
