# Lifecycle Actor Binding — Existing Test Gap Review (2026-12-17)

**Finding:** LIFECYCLE-ACTOR-01 — CRITICAL / OPEN / BLOCKING  
**Scope:** Static inspection of `workspace_lifecycle_containment_tests.sql` and `workspace_operations_tests.sql` on the implementation branch.  
**Status:** Documentation-only; no test executed by this review.

## 1. What the current tests actually prove

The current `workspace_lifecycle_containment_tests.sql` is a privilege/role containment suite, not a lifecycle authorization suite.

| Existing test | Actual coverage | Does NOT prove |
|---|---|---|
| LCP-01 | Lifecycle functions exist in test database | Correct actor binding or command behavior |
| LCP-02 | EXECUTE grantee set is exactly NOLOGIN synthetic identity | Authenticated human identity |
| LCP-03 | Effective EXECUTE denial for other Workspace roles | Object-level authorization |
| LCP-04 | Synthetic identity cannot be assumed by other non-superuser roles | Production trusted identity |
| LCP-05 | Synthetic identity is NOLOGIN, non-privileged, owns no objects | Correct actor attribution |
| LCP-06 | No role/database startup setting assumes the synthetic role | API caller identity |
| LCP-07 | SECURITY DEFINER ownership and pinned search_path | Function-level business authorization |
| LCP-08 | Runtime/Worker/Exporter and login roles are denied before function body | Correct behavior for an authorized principal |
| LCP-09 | Synthetic identity passes EXECUTE check and enters each function body | Successful, authorized lifecycle command; calls intentionally fail or return inside the body |
| LCP-10 | No unregistered lifecycle-named function escapes containment inventory | Authorization for discovered commands |
| LCP-11 | Reports application-reachable SECURITY DEFINER function/identity pairs | Pass/fail authorization guarantee; inventory only |

The current `workspace_operations_tests.sql` exercises files, notifications, legal holds and related operational constraints. Its inspected content does not provide positive/negative Archive or Reactivation actor-binding, replay-authorization, transfer-race or audit-attribution acceptance coverage.

## 2. Critical distinction

The LCP suite is valuable and should be retained. It verifies a necessary containment condition:

> Ordinary application identities cannot invoke the current lifecycle SECURITY DEFINER functions; the NOLOGIN synthetic identity can reach their bodies in the disposable test topology.

It does not verify the separate command security condition:

> A trusted, currently authorized business actor can invoke exactly the permitted command for exactly the permitted student/object, and cannot obtain a replay result after losing that authority.

Do not rename, reinterpret or count LCP-01..LCP-11 as passing actor authorization tests.

## 3. Missing executable test families

The following must be implemented as separate PostgreSQL 16 acceptance tests when a testable trusted-principal command boundary exists:

1. Principal provenance: missing, forged, expired, wrong Workspace, wrong transaction/backend/session, revoked membership.
2. Actor/parameter mismatch: caller-supplied actor UUID must not override verified actor; ideally remove actor parameters from command signature.
3. Object scope: same Workspace but unrelated counselor; different Workspace; wrong student/enrollment; non-responsible counselor where policy requires responsible assignment.
4. Current authority: membership suspension/end, assignment end, counselor transfer, ownership-generation change between assertion issuance and command execution.
5. Replay: same authorized actor; different actor; former actor after transfer; key reuse with altered command/student/enrollment/generation/reason/target counselor; concurrent duplicate requests.
6. Atomicity: failures at each mutation boundary roll back capacity, entitlement, enrollment, command log and audit together.
7. Audit: actor kind/ID is the verified business principal; executor is separately captured; no caller-supplied actor or DB role inference.
8. Invocation boundary: Runtime, Worker, Exporter, login roles, function owner and unrelated service identities cannot reach the command except through the specifically approved command boundary.

The 26 proposed LA-01..LA-26 cases in `LIFECYCLE_ACTOR_BINDING_REMEDIATION_CONTRACT_2026-12-17.md` are the initial acceptance inventory. They remain proposed, not executable, not run, and not passed.

## 4. Required sequencing

1. Preserve LCP-01..LCP-11 as the synthetic execution-containment suite.
2. Obtain Platform Security approval for the trusted principal issuer/verifier and command boundary; production mode remains disabled.
3. Resolve the Product Owner-approved Archive/Reactivation actor-role matrix without inferring broader permissions from membership or counselor role alone.
4. Implement command signatures and authorization ordering only after the above.
5. Add LA tests with real transaction/session boundaries and at least two concurrent PostgreSQL sessions for replay/transfer races.
6. Run the exact branch HEAD CI and independently inspect artifacts.

## 5. Disposition

No test coverage found in the inspected files closes the actor-binding or authorization-before-replay defect. Existing NOLOGIN synthetic-only containment is a valid mitigation and must remain. LIFECYCLE-ACTOR-01 remains CRITICAL / OPEN / BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
