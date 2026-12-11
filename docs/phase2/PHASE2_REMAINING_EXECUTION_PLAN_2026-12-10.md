# Phase 2 Remaining Execution Plan — 2026-12-10

**Repository:** `nourihamed/persian-educational-counseling-os`  
**Review target:** PR #15, branch `implementation/phase2-supervisor-remediation-2026-12-04`  
**Verified review head before this document:** `74eefb725701d6f69d1a353365012af5dd9e73fd`  
**Base:** `supervisor/phase2-independent-review-2026-12-03` at `421b4f04e6a3478d735af094d13f21ba322384d1`  
**Purpose:** executable backlog and acceptance contract for the remaining Phase 2 work. This document does not claim that any item below is implemented or accepted.

## 1. Gate and safety boundary

- Phase 2 remains **NOT READY**.
- Phase 3 remains **NOT AUTHORIZED**.
- D-014 synthetic-only remains in force. No real student/customer data, production write path, production verifier key, or deployment is authorized.
- PR #15 remains Draft and unmerged. This plan does not authorize merge, rebase, force-push, or changes to `main`.
- A green CI run applies only to the exact commit SHA tested. The previously reported run #804 applies to `74eefb725701d6f69d1a353365012af5dd9e73fd`, not to later commits.
- SQL drafts and synthetic tests are not production/API/worker authorization evidence.

## 2. Verified implementation facts at the review head

The following statements were checked against the PR #15 branch files before this plan was written:

1. Lifecycle commands are deliberately contained: `workspace_lifecycle_containment_tests.sql` documents that the synthetic identity is the only EXECUTE grantee and that the test proves effective privilege containment, not actor policy.
2. `archive_student_enrollment(..., p_actor_membership_id, ...)` accepts an actor membership identifier as a caller-supplied argument. Its function body checks only active Workspace membership; it does not bind that identifier to `current_principal_membership()` or require `counselor_is_responsible_for()` for the target student.
3. `reactivate_student_enrollment(..., p_actor_membership_id, ...)` likewise accepts a caller-supplied actor identifier. Its body checks active Workspace membership; it does not bind the actor to `current_principal_membership()`. The existing helper `counselor_is_responsible_for()` cannot authorize a reactivation after archive because the assignment has been ended. Reactivation authority therefore remains a policy gap and must not be inferred.
4. The role setup contains conditional, scoped grants for the lifecycle function owner. Therefore, a blanket assertion that lifecycle function-owner grants are absent is not supported. Exact execution under the intended owner and a privilege matrix are still required.
5. `progress_base_facts` currently projects five source families: Study Session, Test Attempt, Exam Result, completed Review, and Class Session Attendance.
6. Each of those five projection branches currently emits `NULL::uuid` for `source_actor_membership_id`. This is safer than inventing an actor, but it is not complete actor attribution.
7. The current projection does not include Assignment completion or Activity completion facts.
8. The Workspace schema has `assignments.state` and `activities.state/completed_at`, but the reviewed definitions do not provide a complete append-only transition history with both effective and recorded timestamps for Assignment status changes.
9. G-17 tests currently exercise assigned-student visibility, typed source fields, and denial of runtime writes to legacy Progress snapshots and Risk Assessments. They do not establish the missing Assignment/Activity completion event history.
10. G-16 Rev4 remains a design/acceptance artifact, not an implemented SQL/API/runtime feature. Ownership proof cases and read-fencing cases remain open in that design branch.

## 3. Principal infrastructure already present (do not duplicate)

The branch already contains `workspace_principal_assertion_draft.sql`, with `establish_principal()`, `current_principal_membership()`, `current_principal_student()`, and `counselor_is_responsible_for()`. The principal assertion is explicitly synthetic-test-only; verification defaults to disabled and production PS-1..PS-4 remain open. The counselor scope draft defines the responsible-counselor predicate. The defect is not absence of principal infrastructure: the Lifecycle command functions do not consume that verified principal, and the archive command does not apply the responsible predicate.

The existing archive test workflow does not load the principal assertion and counselor-scope drafts into the archive test database, nor does the archive test currently establish a signed synthetic principal before invoking the command. The first implementation subtask is therefore to wire a dedicated principal-enabled test database in the correct dependency order, provision a test-only key and signed assertion in test fixtures, establish the principal in the same transaction, and test that the SECURITY DEFINER function observes the verified caller principal via `session_user`. Do not copy the test key into production configuration.


### 3.1 Newly identified execution-model blocker — do not patch Lifecycle yet

A deeper grant/context inspection shows that the proposed test wiring above is not currently executable without changing the security model:

- workspace_roles_setup_draft.sql grants establish_principal(text,text) to the Workspace Runtime role, and the principal helper stores session_user in verified_principal_context.
- current_principal_membership() accepts the context only when its stored session_role equals session_user.
- Archive and Reactivation EXECUTE is deliberately granted only to the NOLOGIN *_synth_exec role. Runtime, Worker, Exporter, PUBLIC and the function owner are explicitly denied.
- Therefore, the real Runtime login can establish a principal but cannot invoke the lifecycle command. A superuser/test harness can switch to the synthetic execution role, but that does not prove a real Runtime login can both establish the principal and cross the command boundary. Granting the synthetic role to Runtime violates the role-membership containment check; granting lifecycle EXECUTE to Runtime removes the current containment gate.

This is a Platform Security execution-boundary decision, not a missing SQL test fixture. Do not solve it by granting Runtime lifecycle EXECUTE, making Runtime a member of synth_exec, trusting a caller-supplied actor/GUC, weakening session_user binding, or treating a superuser-only test as proof of the real caller path.

Required Platform Security artifact: define a trusted command-execution pattern preserving (a) a verifiable end-user principal, (b) non-impersonable database execution authority for the SECURITY DEFINER lifecycle command, (c) same-transaction or cryptographically bound principal context, and (d) a privilege test proving no Runtime/Worker/Exporter role can bypass the boundary. State exactly which database role is session_user and current_user at each boundary, how the principal is conveyed/bound, and how the test harness reproduces that path without granting production privileges.

Until that artifact is approved and tested, L1 is BLOCKED at the architecture boundary. Keep the existing synthetic-only containment unchanged. Archive actor equality and responsible-counselor checks remain unimplemented; Reactivation authority remains separately unresolved.


## 4. Implementation batches and their blocking prerequisites

### Batch L1 — Lifecycle actor binding and object authorization — BLOCKED

**Prerequisite:** Platform Security must approve the command-execution pattern in §3.1 before lifecycle SQL, grants, or a principal-enabled test harness are changed.

**Files in scope**
- `docs/phase2/workspace/workspace_archive_transactions.sql`
- `docs/phase2/workspace/workspace_activation_transactions.sql`
- `docs/phase2/workspace/workspace_roles_setup_draft.sql`
- `docs/phase2/workspace/tests/workspace_lifecycle_containment_tests.sql`
- New lifecycle authorization regression tests.

**Required implementation**
1. Resolve the authenticated actor only from the verified database principal contract (the same trusted principal established by `establish_principal` / `current_principal_membership()`). Do not treat a function parameter, custom GUC, or caller-selected membership UUID as proof of identity.
2. Require the supplied actor identifier, if retained for audit/API compatibility, to equal the verified principal; otherwise reject.
3. Apply the approved object-level predicate for the target student. The responsible counselor restriction must be enforced against the exact student and current assignment state, not merely active Workspace membership.
4. Do not silently grant Workspace managers, generic counselors, workers, or exporters student lifecycle authority. If the approved role/actor matrix does not authorize the caller, deny.
5. Keep all lifecycle command EXECUTE privileges restricted to the synthetic execution identity until independent review explicitly authorizes a later change.
6. Preserve idempotency, canonical student → enrollment lock order, ownership-generation checks, atomic audit/ledger writes, and rollback behavior.

**Required tests**
- Valid verified responsible counselor can execute the synthetic test path.
- Caller supplies a different membership UUID from the verified principal → denied.
- Verified active counselor is not responsible for the target student → denied.
- Ended/revoked assignment → denied.
- Membership revoked between authorization and mutation → denied or safely serialized according to the existing lock protocol.
- Manager, worker, exporter, runtime, and PUBLIC cannot execute lifecycle commands.
- Exact replay with same key/payload returns the original result; changed payload with same key is rejected.
- Archive/reactivation success path executes under the intended function owner without permission errors.
- Every failure leaves no partial command-log, enrollment, assignment, student, credit, capacity, or audit mutation.

**Acceptance:** all positive/negative tests pass on PostgreSQL 16; effective privilege catalog assertions pass; no Runtime/Worker/Exporter EXECUTE grant is introduced; independent review confirms actor and object authorization.

### Batch G17-1 — Complete the auditable raw-fact contract — BLOCKED pending source-event policy

**Files in scope (after approval of the source-event contract)**
- `docs/phase2/workspace/workspace_schema_draft.sql`
- `docs/phase2/workspace/workspace_review_progress_draft.sql`
- `docs/phase2/workspace/tests/workspace_review_progress_tests.sql`

**Blockers:** Product Owner Option A has now been applied to the canonical draft schema: `overdue` is excluded from stored Assignment/Activity states and the Activity due index. This schema-only change does not authorize event SQL. Transition edges, actor/system authority, reason rules, due-time boundary, timezone/DST, eligible states, due-date edits, deferrals/pauses/cancellations, and authoritative report `as_of` semantics remain unresolved. The Activity/Class/Assignment contract remains DRAFT / NOT APPROVED. See `docs/phase2/G17_ASSIGNMENT_ACTIVITY_SOURCE_EVENT_DESIGN_BRIEF_2026-12-10.md` and `G17_OVERDUE_SCHEMA_RECONCILIATION_OPTIONS_2026-12-10.md`.

**Required implementation**
1. Add append-only Assignment state-transition facts. Each event must identify the assignment and student, prior/new state, effective time, recorded time, authenticated actor (when known), and an idempotency/correlation identity.
2. Enforce valid state transitions and student/assignment composite integrity. A caller must not be able to attach an event to a different student or Workspace.
3. Record Activity completion as an auditable event if Activity Completion is part of the Phase 2 Progress source contract. Do not infer the actor from `created_by_membership_id`; the creator is not necessarily the completer.
4. Extend `progress_base_facts` with typed Assignment/Activity completion facts only after authoritative event sources exist.
5. Populate `source_actor_membership_id` only from a source field/event that was recorded under a verified principal. Continue returning NULL for historical source rows that have no reliable actor evidence.
6. Preserve source-specific effective and recorded timestamps. Do not substitute `now()` for an unknown historical completion time.
7. Keep this layer as raw structured facts only. Do not add composite scores, mastery formulas, weights, thresholds, or Risk Engine behavior; those belong to the separately governed later phase.

**Required tests**
- Valid Assignment transition creates one immutable event.
- Invalid transition and cross-student event are rejected.
- Same idempotency key and same payload returns the original event; same key/different payload is rejected.
- Concurrent duplicate transition attempts produce one authoritative result.
- UPDATE/DELETE of event history is rejected for application roles.
- Effective and recorded timestamps remain distinct.
- Missing historical actor/time remains NULL/unknown rather than being fabricated.
- Assigned counselor can read only facts for assigned students; unassigned counselor and other Workspace remain invisible.
- Progress projection contains exactly one row per source event and no aggregate/formula fields.
- Runtime cannot write the projection or bypass the authoritative event path.

**Acceptance:** PostgreSQL 16 schema and regression tests pass, RLS/tenant-isolation negatives pass, and the view is demonstrably a read-only typed projection.

### Batch G17-2 — Evidence and test coverage

1. Update the test plan and gap matrix with exact test IDs for every new event and authorization invariant.
2. Ensure the CI workflow loads the new schema objects in dependency order and executes the new tests.
3. Add a clean-database test path; do not rely on manual state left by earlier suites.
4. Add a concurrent-session test for duplicate Assignment transition/idempotency and authorization revocation races.
5. Report test count as planned / written / executed / passed / failed / skipped. Never report planned tests as implemented or passed.

## 5. G-16 — explicitly gated, not silently implemented

G-16 may proceed only as design clarification and synthetic-only implementation after the following security prerequisites are supplied by Platform Security / the independent Supervisor:

- Approved proof channel for current student ownership generation.
- Approved freshness and revocation semantics for that proof.
- Read-fencing contract for stale ownership after transfer, including X-05..X-08.
- Closure evidence for blocked ownership cases OWN-07, OWN-09, OWN-10, OWN-24.

Do not invent a Control Plane proof channel, freshness duration, default backdating threshold, numeric counter bounds, precision, or a new role/actor permission. Keep the agreed G-16 semantics intact. Production verification and all real-data paths remain disabled.

## 6. Other Phase 2 gates that this execution batch does not close

The implementation agent must reconcile these against the current branch and authoritative decision log before Phase 2 can pass:

- WS-PLAN-01: implement and exhaustively test only the Product Owner-approved 21 transition tuples; no inferred edges.
- WS-ISO-01 / PS-1..PS-8: Platform Security owns production verifier, key custody, authenticated channel, freshness/revocation, and deployment separation. Test-only key remains test-only.
- Q-007: guardian legal authority and age/permission matrix requires Product Owner and qualified Iranian legal review; parent-facing access remains fail-closed.
- Q-020: retention durations, legal hold and disposition authorities require named decision owners; do not invent retention periods.
- G-15: execution authority, correction/history semantics and timezone/midnight/DST edge behavior must be explicitly closed or kept fail-closed.
- G-26: migration implementation, upgrade/recovery evidence and lock/volume measurement remain separate acceptance work.
- Project-state, changelog, unresolved-item register, exit criteria, test plan and supervisor review must be reconciled to the exact reviewed SHA. Historical snapshot headers must not be presented as current evidence.

## 7. Required delivery protocol

For every implementation batch:

1. State exact base SHA and changed paths.
2. Make one coherent, reviewable commit.
3. Run static checks and SQL parsing where available.
4. Run PostgreSQL 16 tests in a disposable database.
5. Run concurrency scripts and verify deterministic outcomes.
6. Run the GitHub Actions workflow on the exact new SHA.
7. Record results with exact SHA and run URL.
8. Request independent Supervisor review; do not self-approve.
9. Keep PR Draft and unmerged until Product Owner and Supervisor authorize otherwise.

If a test could not be run, report **NOT RUN** with the reason. Do not convert a design review or a successful earlier CI run into implementation evidence.

## 8. Immediate next execution order

1. Obtain the Platform Security execution-boundary design specified in §3.1. Until then, preserve Lifecycle EXECUTE containment and do not patch command grants or principal binding.
2. Continue G17-1 only where authoritative source semantics and actor provenance are fully defined; keep unknown actor/time NULL and do not infer Activity completion authority.
3. Extend the typed Progress view and tests only after the required append-only source events exist.
4. Wire new suites into CI and verify the exact head.
5. Keep Reactivation authority blocked pending an explicit approved actor/authority matrix; do not infer Workspace Manager or generic counselor rights.
6. Return to G-16 only after Platform Security supplies the proof/read-fencing decisions.
7. Reconcile all remaining Phase 2 exit gates; only then request independent gate review.

**Current status after this document:** this file records a work plan only. No Lifecycle actor fix, G-17 event ledger, G-16 implementation, or Phase 2 acceptance is claimed.


## 9. CI reconciliation — 2026-12-10

- Workflow run **#807** succeeded on commit `336260f567db409d9b689f236d16299286737568` (one PostgreSQL 16 job, 34 steps, no failed steps).
- Workflow run **#811** succeeded on commit `eb9569b53f03aa2dd54257e2de5ab0828c9062df` (one PostgreSQL 16 job, 34 steps, no failed steps).
- These runs validate the workflow's existing synthetic suites on their respective exact commits. They do **not** close the missing Lifecycle principal binding or authorization policy, nor the G-17 Assignment/Activity event-history gap, nor G-16 ownership/read-fencing decisions.
- Any later commit requires its own exact-head workflow result before it can be called CI-verified.


## 10. Supervisor execution note — 2026-12-10 (post-reinspection)

- PR #15 head at start of this reinspection: a92a7d9792db2cf7417d9269211dcc7ed7e1afd7.
- Restored SUPERVISOR_REVIEW.md and docs/phase2/SUPERVISOR_REVIEW_2026-12-03.md byte-for-byte to the PR base branch versions.
- Reinspection found the Lifecycle test-wiring proposal in §3 was incomplete: principal establishment is granted to Runtime, while Lifecycle command EXECUTE is confined to the synthetic NOLOGIN role. Section 3.1 records the blocker and supersedes the earlier instruction to simply wire a principal-enabled test database.
- No Lifecycle SQL or grant was changed. Actor binding, responsible-counselor authorization, and Reactivation policy are not fixed.
- The next safe work item is G-17 source-event design/implementation, but only where authoritative actor and event semantics are fully defined. Unknown actor/time must remain NULL; unresolved semantics must not be fabricated.


## 11. G-17 source-event policy review — 2026-12-10

- Inspected `ACTIVITY_CLASS_DOMAIN_CONTRACT.md`: it remains DRAFT / NOT APPROVED. It describes explicit Activity lifecycle events but does not approve the detailed transition matrix or actor authority.
- Assignment and Activity schema columns enumerate states only; no approved transition graph was found in the reviewed contracts.
- Automatic overdue effective-time semantics are not defined. Due time, worker observation time, and database recorded time must not be conflated.
- Added `docs/phase2/G17_ASSIGNMENT_ACTIVITY_SOURCE_EVENT_DESIGN_BRIEF_2026-12-10.md` with the current schema gap, proposed minimum logical event contract, required tests, and named decision inputs. This is a design brief, not an implementation or approval.
- G-17 Assignment/Activity event implementation is therefore BLOCKED pending Product Owner / educational domain policy and Platform Security / Operations identity authority. Do not invent transition edges, reason codes, system actor, or effective-time rules.
- CI run #823 succeeded on exact commit `8da7757e702d3789e8019fef4c7b72d358f3a632`: one PostgreSQL job, 34/34 steps, no failed steps. It validates existing suites only; it does not validate the new design brief or close G-17/Lifecycle blockers.


## 12. Product Owner decision update — G-17 immutable event history (2026-12-10)

The Product Owner explicitly approved the following rule:

- Every Assignment and Activity state change is a distinct permanent append-only event.
- A correction or reversal is recorded as a new event.
- Existing event history must never be updated, deleted, or overwritten.

This resolves the event-history mutability question only. It does **not** approve the Assignment/Activity transition graph, actor permissions, reason-code vocabulary, trusted worker/system authority, or overdue effective-time rules.

**Implementation consequence:** once the remaining policy and security prerequisites are approved, the event tables and command path must enforce immutability at the database privilege/trigger boundary, not merely by application convention. Corrections must append a new event and retain the original. Projection updates and event insertion must remain atomic.

**Current batch status:** G17-1 remains BLOCKED. Do not add event SQL, grants, runtime/API commands, or fabricated historical events until the remaining policy and trust-boundary inputs are supplied. Phase 2 remains NOT READY; Phase 3 remains NOT AUTHORIZED; D-014 synthetic-only remains mandatory.


## 13. Product Owner decision update — G-17 overdue semantics (2026-12-10)

**Correction — 2026-12-10:** The earlier statement that the Product Owner had selected G-17 overdue Option A was incorrect. The user's Option A confirmation authorized continuation of Phase 2 execution; it did not select either G-17 schema reconciliation option. The temporary Option A schema experiment was withdrawn and the canonical schema/test files were restored. Neither schema option is selected. See `G17_OVERDUE_SCHEMA_RECONCILIATION_OPTIONS_2026-12-10.md` and the correction in `PROJECT_STATE.md`.

The Product Owner's separate decision that overdue is a derived indication (not a persisted lifecycle event) remains a domain requirement, but its reconciliation with the existing stored `overdue` state value is still an explicit open decision. Do not change the schema, reinterpret historical rows, or add Worker events until the schema reconciliation and historical-data treatment are approved.

Still unresolved: schema reconciliation option, comparison boundary, timezone/DST, eligible underlying states, due-date edits/missing due dates, deferrals/pauses/cancellations, report reference-time authority and API/read-model representation.

**Batch status:** G17-1 remains BLOCKED pending the schema reconciliation and transition, actor and trusted-identity inputs. No SQL or runtime write path is authorized. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## 14. Exact-head CI reconciliation — 2026-12-10

GitHub Actions workflow run **#851** (`48532731097`) completed successfully for the exact PR #15 HEAD **`adf788457d8bb0350dc1d1ba696647a8acead53f`**. The run contains one PostgreSQL 16 job (`postgres-draft-tests`); all returned job steps completed successfully, including:

- Workspace draft schema and regression suite;
- typed Review/Progress test file `workspace_review_progress_tests.sql`;
- PlanItem authorization and authority-revocation race suite;
- activation/archive lifecycle lock-order suite;
- lifecycle containment catalog tests;
- repository secret-material and unresolved-register consistency checks.

**Evidence boundary:** this confirms only the synthetic PostgreSQL test suites executed by this workflow on this exact SHA. It does not prove a production principal/command execution path, close lifecycle actor/object authorization, implement G-17 Assignment/Activity event history, resolve G-16 ownership/read-fencing, approve production verifier keys, or close the Phase 2 exit criteria. The G-17 event ledger remains blocked; D-014 synthetic-only remains mandatory.

The unresolved-item register was updated with this exact-SHA evidence. Keep PR #15 Draft and unmerged. Phase 2 remains **NOT READY**; Phase 3 remains **NOT AUTHORIZED**.

## 15. WS-PLAN-01 approved transition graph — partial implementation and exact CI evidence (2026-12-10)

The Product Owner's 2026-11-22 decision approved all and only the 21 tuples in `WS_PLAN_01_TRANSITION_GRAPH_PROPOSAL.md`. The implementation branch now seeds exactly those tuples in `plan_item_transition_rules`; `PLN-H4-05` asserts exact catalog equality. The old test-only rule inserts were removed from the PlanItem status and authority race scripts so they use the base approved graph. Representative positive/negative guard cases were aligned with the approved matrix and A2 actor restrictions.

GitHub Actions run **#884** (`48535282748`) passed on exact SHA `e1919a6a53e776338a260d792398eb0ca4bd5c5e` (PostgreSQL 16, one job, 34/34 returned steps successful). The PlanItem schema/guard step and both PlanItem race scripts passed.

**Remaining before WS-PLAN-01 closure:** exhaustive positive guard-path tests for all 21 tuples; exhaustive negative tests for every other actor/from/to combination; independent review of the catalog, guard ordering, privilege boundary and tests. Runtime remains NOLOGIN synthetic-only. This is a partial implementation, not a production write authorization or Phase 2 gate approval.

## 16. WS-PLAN-01 exhaustive transition verification — exact-head pass, production boundary still open (2026-12-10)

The 21 Product Owner-approved tuples are seeded exactly in `plan_item_transition_rules`; `PLN-H4-05` asserts exact catalog equality. The latest `workspace_plan_items_tests.sql` runs the full 98-combination actor/from/to matrix: 21 approved edges accepted, 77 other combinations refused, with 84 separate approved setup transitions for non-planned source states. The matrix uses an isolated synthetic PlanVersion and does not change the original seven-item rendering fixture.

GitHub Actions run **#912** (`48578751078`) passed on exact SHA `377656fdc949fce20834a49aa9450da1048af4bf`: PostgreSQL 16, one job, 34/34 returned steps successful. WS-PLAN-01 step 16, WS-PLN-RACE-01..03, and WS-AUTHZ-RACE assignment/role/membership revocation races passed. Independent Supervisor review passed for the synthetic DB guard, catalog immutability, actor binding, lock order, grants and tests.

**Remaining:** production caller binding and privileged-identity provisioning/control require Platform Security / Operations; student edit authority for generated PlanItems remains a Product Owner decision. NOLOGIN synthetic writer remains the only writer. WS-PLAN-01 is not approved for production writes; Phase 2 remains NOT READY, Phase 3 NOT AUTHORIZED, and D-014 synthetic-only remains in force.

## 17. G-17 overdue schema reconciliation — decision pending (2026-12-10)

The Product Owner approved overdue as derived-only, but the draft schema still includes `overdue` in persisted Assignment/Activity state vocabularies and in the Activity due-date partial index. The Supervisor prepared `docs/phase2/G17_OVERDUE_SCHEMA_RECONCILIATION_OPTIONS_2026-12-10.md`.

**Recommendation:** Option A — remove `overdue` from persisted lifecycle state vocabularies and derive an overdue indication in read models using an explicit `as_of` reference time. If any synthetic database must be retained, quarantine legacy `overdue` values with provenance; never infer a prior lifecycle state. Option B preserves `overdue` as a deprecated legacy-only value and blocks new writes.

**Decision required:** Product Owner selection A or B before SQL/index changes. No event SQL, Worker transition, runtime write path, or automatic overdue mutation is authorized. All remaining overdue calculation semantics stay open. G17-1 remains BLOCKED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## 18. Correction — no G-17 overdue schema policy selected

A temporary implementation experiment removed `overdue` from the draft state checks and due index, but the user's Option A confirmation referred to continuing Phase 2 execution, not selecting the G-17 schema option. The experiment and its test assertions have been reverted. The current branch schema therefore retains the prior state vocabulary and index until the Product Owner explicitly selects A or B. CI success from the temporary experiment is not evidence for the current branch state.


## 19. Lifecycle trusted-command execution design brief — 2026-12-10

Created `docs/phase2/LIFECYCLE_TRUSTED_COMMAND_EXECUTION_DECISION_BRIEF_2026-12-10.md` after inspecting the exact principal assertion, role setup, Archive/Reactivation functions and containment tests. The brief records verified role/session facts, non-negotiable security properties, three architecture options, a recommendation for Platform Security to evaluate a dedicated trusted broker/executor boundary (Option B), the required Platform Security response, and minimum acceptance tests.

This is a design input only. It does not change grants, SQL, keys, or runtime privileges; it does not select the Product Owner's actor policy or Reactivation authority. Platform Security must approve a versioned design and test model before L1 work can resume. Existing synthetic-only containment remains unchanged.

## 20. Exact-head CI after decision-brief addition — 2026-12-10

GitHub Actions workflow run **#976** (run ID `48584178315`) completed successfully on exact SHA `848171bc0c757c7bc3e5f62cac48e78cc3455641`: PostgreSQL 16, one job, **34/34 steps successful**, no failed steps. This validates the current PR #15 branch tree at that SHA, including the restored G-17 schema/tests and the documentation consistency check. It does not validate the subsequent decision-brief commit(s), nor close L1, G-17, G-16, WS-ISO-01 production controls, or Phase 2 exit criteria. A fresh exact-head run is required after this section and the new brief are committed.

## 21. G-26 migration work — Phase 3 entry gate, not a Phase 2 implementation task

The existing `MIGRATION_G26_ACCEPTANCE_CONTRACT.md` is an acceptance specification, not migration implementation. Do not start Alembic revisions, convert the draft SQL tree into production migrations, or run destructive/upgrade experiments as part of Phase 2 remediation. The Phase 2 deliverable is to preserve the migration contract and explicitly carry G-26 as a LATER_PHASE gate. At Phase 3 entry, first inventory and reconcile the complete reviewed schema, then the Product Owner/technical authority must confirm the framework and pinned version (Alembic is a project preference, not yet a verified approved implementation choice). Only then build the clean-install/upgrade/recovery/locking/role-separation/tenant-isolation/volume evidence required by the contract. No production migration or runtime DDL is authorized now.


## 22. Independent G-17 and Lifecycle reviews — 2026-12-10

- Added `G17_INDEPENDENT_REVIEW_2026-12-10.md`: G-17 design partially acceptable, implementation blocked. No event SQL or runtime path. PO overdue schema choice A/B, transition matrices, actor/system authority, and effective-time semantics remain open.
- Added `LIFECYCLE_AUTHORIZATION_INDEPENDENT_REVIEW_2026-12-10.md`: existing synthetic NOLOGIN privilege containment is retained, but trusted principal equality, Archive responsible-counselor authorization, Reactivation authority and actual authenticated caller test path are not proven. Do not grant Runtime EXECUTE.
- CI run #1011 (`48601546231`) failed only at the unresolved-register documentation consistency check. Local structural comparison identified the cause: G-16 was present in `unresolved_items.json` but absent from the Markdown classification table. The table now includes G-16 and the item count/summary have been reconciled. This correction is documentation-only; a fresh exact-head CI run is required.
- PR #15 remains Draft and unmerged. D-014 synthetic-only. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 23. G-15/G-16 exact-head QA follow-up — 2026-12-10

- Confirmed PR #15 exact HEAD `574cf33e018f3f96de3617920b9ef9e71dbc27fb` passed Actions #1022/#1023.
- G15-M01 Product Owner decision: Option A `(original_activity_id, idempotency_key)`. Schema, initial replay lookup and unique-violation recovery lookup are scoped consistently; sequential regression now verifies same-key reuse on a second Activity in the same Workspace.
- G15-M02 is closed for tested scenarios by deterministic two-session tests and measured negative control (run #1042; rerun #1061). G15-M01 is closed by exact-head run #1061. Remaining G-15 actor/policy gates remain fail-closed.
- G-16 is design only: 299 planned IDs, zero executable G-16 tests and no G-16 SQL/runtime artifacts. Continue decision/security gate work only; do not implement before X-03/X-06/X-07 and PO decisions.


## 24. G15-M02 concurrency evidence — 2026-12-10

The G15-M02 race suite is implemented and wired into PostgreSQL 16 CI. On exact HEAD `8843aa16953d4c7dda4fb98dea6b328c7b9f1db8`, Actions run #1042 passed same-key replay, alias-key generation, rollback recovery and a measured no-lock negative control. G15-M02 is closed for those scenarios. G15-M01 Option A has been selected, implemented and verified by PostgreSQL 16 run #1061 on exact HEAD `cb87f22522167223df71fa047b9411114651b507`; the run log records PASS for cross-Activity reuse and same-Activity changed-payload rejection. G-16 remains design-only; no G-16 executable tests or runtime schema exist.


## 25. G-17 read-only Progress projection exact-head re-verification — 2026-12-10

PR #15 exact HEAD `cb87f22522167223df71fa047b9411114651b507` passed PostgreSQL 16 Actions run #1061 (`48623682156`). G17-01a..05 passed: verified principal/assigned-student checks, source-table RLS hiding an unassigned student's source fact, assigned-student Progress projection, Runtime denial for Review Series/legacy Progress/Risk writes, and typed structured fields rather than opaque metrics JSON. This confirms only the existing read-only five-family projection. It does not implement Assignment/Activity event history or actor provenance and does not resolve overdue/transition/effective-time policies. G-17 event work remains BLOCKED; D-014 synthetic-only.


## 2026-12-10 — G-17 overdue Option A execution update

Product Owner explicitly selected Option A. The canonical schema and Activity source regression suite now remove stored overdue from Activity/Assignment and assert the due index excludes it (G17-OVERDUE-01..03). Exact-head PostgreSQL 16 CI and independent review are pending. Do not infer this as approval of the remaining overdue calculation contract or of G-17 event commands. G17-H02/H03/H04 and the Platform Security actor boundary remain blocking. No production migration, runtime write path, worker, or real data is authorized.


## Run #1082 exact-head verification — 2026-12-11

GitHub Actions workflow run **#1082** (run ID `48629267389`) completed with **SUCCESS** on exact commit `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`. The `postgres-draft-tests` job completed successfully, including step 17, **Apply Workspace draft and run schema regression suite**. This verifies that the current Workspace draft schema and the wired schema regression suite execute successfully on PostgreSQL 16 at that exact commit. The run did not execute a separate G-17 Assignment/Activity event-ledger suite because no such event implementation exists. G17-OVERDUE-01..03 are part of the Activity source test suite wired by the schema/source test step; the workflow step passed.

**G17-H01:** schema-level reconciliation is now implemented and CI-verified on the exact commit; pending independent static review only. No production migration or retained legacy data conversion is covered.

Next G-17 work must remain within approved boundaries: resolve transition/actor and overdue read semantics, then design the append-only event ledger. Do not start event SQL or grant Runtime authority until the relevant Product Owner and Platform Security decisions are recorded.

## 2026-12-11 — G17-H01 closure and next decision boundary

G17-H01 is closed for draft-schema scope after independent review and exact-head PostgreSQL 16 run #1082. The Activity source test log explicitly records G17-OVERDUE-01..03 PASS. The old pending-CI statements above are superseded by this evidence.

Next safe G-17 work is policy clarification only: Product Owner transition matrix and actor permissions; Platform Security trusted member/Worker command boundary; overdue read-model semantics; then implementation and concurrency/RLS/idempotency tests. Do not write Assignment/Activity event SQL or grant application roles before these authorities approve the contract.

## 2026-12-11 — G-17 Product Owner transition policy prepared

Prepared `docs/phase2/G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md` as a non-binding proposed MVP Assignment/Activity transition and actor matrix. It is not a Product Owner decision. No event SQL or command implementation is authorized until the Product Owner approves or revises the matrix and Platform Security separately approves the trusted command boundary. Correction authority, defer/carry-forward semantics and overdue read-model semantics remain open.

## 26. Product Owner approval update — G-17 transition and actor matrix (2026-12-11)

The Product Owner explicitly selected Option A for `G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`. The exact Assignment/Activity MVP transition edges and per-edge actor permissions in §§2–4 are approved policy; unlisted edges remain denied. Parent/guardian has no state-changing authority. Worker/system has no lifecycle write authority. Actor identity must come from the verified principal, never caller-supplied actor UUID; student self-scope and responsible-counselor assignment must be checked at command time.

This supersedes earlier statements in this plan that the transition matrix itself is still awaiting Product Owner approval. It does **not** close the trusted command-execution boundary or authorize SQL/event tables, API writes, Worker writes, grants, production keys, migrations or real data.

**Remaining G-17 blockers:** (1) Platform Security approval of the trusted member command boundary; (2) overdue read-model semantics: due-time comparison boundary, timezone/DST, eligible source states, missing/edited due dates, deferral/pause/cancellation and explicit report `as_of`; (3) correction/reversal authority and event kinds; (4) review outcome vocabulary where applicable; (5) append-only event ledger, atomic state/event commands, actor provenance and executable PostgreSQL 16 acceptance suite after approvals. Historical backfill and unknown actor/time handling remain fail-closed.

**Next safe actions:** update policy/traceability documents; prepare a Platform Security decision package for the trusted command boundary; prepare a separate Product Owner overdue read-model decision brief. Do not implement G-17 event SQL before those gates. G-17 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 27. Consolidated next gates after G-17 Option A — 2026-12-11

1. **Platform Security (blocking shared dependency):** review the expanded `LIFECYCLE_TRUSTED_COMMAND_EXECUTION_DECISION_BRIEF_2026-12-10.md` §§9–10. It now covers both Lifecycle Archive/Reactivation and G-17 Assignment/Activity commands, while keeping their business authorization policies separate. Option B (dedicated trusted command broker/executor) is the recommended candidate; Option C (keep unavailable) is the safe fallback. No grants or SQL changes until a versioned Platform Security design is approved and exact-role tests pass.
2. **Product Owner overdue read-model policy:** review `G17_OVERDUE_READ_MODEL_POLICY_DECISION_2026-12-11.md`. It proposes strict `due_at < as_of`, Assignment eligible states `assigned/in_progress`, Activity eligible states `planned/in_progress`, instant-based `timestamptz` comparison, server-supplied live `as_of`, and reproducible historical report basis. Deferral/pause/carry-forward/reschedule remain unsupported until separately modeled.
3. **G-17 event ledger:** remains blocked until the trusted command boundary and remaining domain semantics are approved. Then produce typed append-only Assignment/Activity events, atomic projection commands, immutability and tenant/object-scope tests, concurrency/idempotency/revocation-race tests and exact-head PostgreSQL 16 CI.
4. **Other Phase 2 blockers remain:** G-16 ownership-generation/read fencing; WS-ISO-01 production verification and principal scope; Lifecycle actor binding and reactivation authority; G-15 remaining execution/correction/time semantics; unresolved retention/legal authority and documentation/PR integration. No Phase 2 gate approval.

The Product Owner's 2026-12-11 Option A transition matrix approval is policy-only and supersedes earlier plan text that described that matrix as awaiting approval. Current PR #15 head after these documentation updates must be checked before citing CI; no Actions run has yet been returned for the exact latest head. Keep PR Draft/unmerged, D-014 synthetic-only, Phase 2 NOT READY and Phase 3 NOT AUTHORIZED.


## 28. Product Owner approval — G-17 overdue read-model (2026-12-11)

The Product Owner selected **Option A** in `G17_OVERDUE_READ_MODEL_POLICY_DECISION_2026-12-11.md`. The overdue read-model policy is now decided for MVP: strict `due_at < as_of`; eligible Assignment states `assigned/in_progress`; eligible Activity states `planned/in_progress`; null due date and terminal/submitted/cancelled states excluded; compare absolute instants; Workspace timezone only for display and local-input interpretation; reject or explicitly resolve DST gaps/overlaps; due-date edits must be auditable; historical reports retain immutable `as_of` and due-date basis; no inferred deferral/pause/carry-forward/reschedule; live queries use one trusted server/database instant; unresolved due-time input is not-calculable.

**Remaining G-17 execution gates:** obtain Platform Security approval for the trusted command boundary; then design/implement append-only Assignment/Activity event schema and authorized commands against the already approved transition/actor matrix; add atomicity, idempotency, replay, stale-state, actor-scope, tenant-isolation and append-only PostgreSQL 16 tests; complete actor provenance and typed Progress source coverage; obtain independent Supervisor review. No implementation may bypass the approved trust gate.

The decision is policy-only. It does not authorize event SQL, API/Worker writes, grants, production keys, migrations, deployment or real data. G-17 remains OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


---

## 29. Consolidated Product Owner decisions and exact-head verification — 2026-12-11

This addendum supersedes conflicting earlier open-policy statements in this plan. Historical sections remain for audit history; use this section for current G-17 policy status.

### 29.1 Approved G-17 policy

The Product Owner approved Option A for the Assignment/Activity transition and actor matrix in `G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`:
- Assignment: student `assigned → in_progress → submitted`; responsible counselor `submitted → reviewed` or `submitted → in_progress` (reason required); responsible counselor may cancel `assigned/in_progress` (reason required); `reviewed/cancelled` terminal for ordinary workflow.
- Activity: student `planned → in_progress → completed` or `planned → completed`; responsible counselor may cancel `planned/in_progress` (reason required); `completed/cancelled` terminal for ordinary workflow.
- Parent/guardian and Worker/system have no state-changing authority in MVP. All unlisted transitions are denied. Actor identity must come from the verified principal, never caller-supplied actor UUID; student self-scope and responsible-counselor scope are checked at command time.
- This is policy only. It does not authorize event SQL, API writes, Worker writes, grants, production keys, migrations, deployment or real data.

The Product Owner also approved Option A for overdue read-model semantics in `G17_OVERDUE_READ_MODEL_POLICY_DECISION_2026-12-11.md`:
- Strict `due_at < as_of`; Assignment eligible states `assigned/in_progress`; Activity eligible states `planned/in_progress`.
- Null due date and submitted/terminal/cancelled states are not overdue. Compare absolute instants; Workspace timezone is for display/local-input interpretation; DST gaps/overlaps must be rejected or explicitly resolved.
- Due-date edits must be auditable. Historical reports preserve immutable `as_of` and due-date basis; live queries use one trusted server/database instant.
- No inferred deferral, pause, carry-forward or reschedule. Unresolved local due-time input is not-calculable.
- This is policy only; no read-model/API implementation or test acceptance is implied.

### 29.2 Updated G-17 findings

- G17-H01: CLOSED for canonical draft schema and synthetic PostgreSQL regression scope only (exact implementation commit `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`, run #1082).
- G17-H02: transition/actor policy approved; trusted command boundary, principal binding, responsible-counselor/student-scope enforcement, implementation and tests remain open.
- G17-H03: overdue policy CLOSED; read-model/API implementation and tests remain open.
- G17-H04: OPEN/HIGH — no append-only Assignment/Activity event tables, authorized commands or event acceptance suite.
- G17-M01: OPEN — typed Progress source coverage and actor provenance incomplete; unknown historical actor/time must remain unknown.
- G17-M02: policy closed; implementation and reproducibility tests open.

### 29.3 Remaining implementation sequence

1. Platform Security must approve the trusted authenticated command boundary and request binding before any G-17 command/table write path or Lifecycle execution-boundary change.
2. Resolve remaining PO-owned reason vocabulary, due-date edit authority/history, effective-time semantics and correction/reversal authority; do not invent defaults.
3. Only after gates 1–2, implement typed append-only Assignment/Activity event tables and narrowly scoped atomic commands under least privilege.
4. Add PostgreSQL 16 positive/negative/concurrency/RLS/provenance/idempotency/rollback/append-only tests; verify exact one-fact-per-event Progress projection.
5. Independently review the exact tested head. Keep PR Draft/unmerged.

### 29.4 Exact-head CI evidence

PR #15 exact head `efd54ab7a3c42d93f4190d8bb9b1d135fbd43d20` passed GitHub Actions workflow run #1117 (run ID `48728541825`), push event. The `postgres-draft-tests` job completed SUCCESS and all returned steps succeeded. This is evidence for the workflow suites actually wired on that exact head. It does not implement or accept the G-17 event ledger, G-16 tests/read fencing, production principal verification, or Phase 2 exit criteria.

**Current gate remains:** G-17 OPEN/BLOCKING; G-16 OPEN/BLOCKING; Lifecycle trusted command boundary OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


---

## 30. G-16 lock-order remediation evidence update — 2026-12-11

The earlier plan's LE-1/LE-2/LE-3 open remediation actions are superseded for the current PR #15 source by `G16_LOCK_ORDER_REVIEW_FOLLOWUP_2026-12-11.md`.

Current source now locks Student before Enrollment for Archive and synthetic Activation; the activation wrapper performs an unlocked identity read and reaches the still-fail-closed entitlement resolver without pre-locking Enrollment. Actions run #1126 on exact SHA `67db835b7f3279196264bbb317bcc5c6e300de5b` passed the dedicated lock-order step, with explicit PASS for WS-ACT-RACE-01 and LE-1/LE-2/LE-3.

**Remove LE-1/LE-2/LE-3 from the active remediation queue** for this tested draft scope. G16-M02 is closed for these three named exceptions only. Do not extend this closure to all R-ORD obligations, successful entitlement activation, production grants, or runtime use.

Remaining G-16 sequence:
1. Platform Security resolves X-03 / PS-1..PS-8 production principal and signed/versioned projection trust.
2. Platform Security + Supervisor resolve X-06 ownership-generation currency proof and independent post-switch Read Fencing.
3. Product Owner + Platform Security resolve X-07 transfer manifest, actor mapping and idempotency continuity; keep G-16 data excluded from transfers until then.
4. Reconcile remaining detailed Product Owner semantics and technical parameters without inventing numeric defaults.
5. Only after the above, prepare G-16 normalized schema, event ledger, trusted command boundary and executable PostgreSQL 16 acceptance tests; independently review exact-head evidence.

**Gate remains:** G-16 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
