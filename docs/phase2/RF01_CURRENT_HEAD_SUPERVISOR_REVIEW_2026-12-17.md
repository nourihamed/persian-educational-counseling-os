# RF-01 Current-Head Supervisor Review — 2026-12-17

**Reviewed repository:** `nourihamed/persian-educational-counseling-os`  
**PR:** #15 — Open / Draft / Unmerged  
**Reviewed branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Reviewed head:** `0430737463280cd5d41809f5e50f6953e7702734`  
**Base:** `supervisor/phase2-independent-review-2026-12-03`  
**Finding:** RF-01 — CRITICAL / OPEN / BLOCKING  
**Method:** Current-branch static inspection of source SQL, design records, test SQL and recursive repository tree. No PostgreSQL execution or deployed-service inspection was performed.  
**Data boundary:** D-014 synthetic-only.

## 1. Executive conclusion

The repository contains a meaningful Control Plane ownership-transfer model and a durable per-recipient outbox/inbox Saga. It does **not** contain an authoritative online read fence that binds current ownership to each protected-data release.

The Product Owner's RF-01 decision selects Option A: online authoritative Control Plane ownership validation for every protected student-data read. The decision explicitly leaves protocol, topology, proof format, verifier placement, key custody, consistency implementation and read/cutover serialization to Platform Security. Those decisions remain unapproved.

The current Workspace read authorization is still based on local assignment and membership state. The asynchronous inbox eventually fences the source projection, but it cannot be the source-side confidentiality boundary because delivery may be delayed or unavailable.

## 2. Current-source findings

### RF01-CUR-01 — Local RLS does not consult authoritative ownership (CRITICAL)

In `docs/phase2/workspace/workspace_counselor_scope_draft.sql`, `counselor_may_access_student` checks:
- matching counselor membership and student;
- active counselor assignment;
- accepted assignment;
- active membership;
- counselor role.

It does not consult Control Plane ownership, compare an authoritative generation, or validate a proof bound to the protected read.

`docs/phase2/workspace/workspace_counselor_rls_draft.sql` delegates student reachability to this local predicate through the verified Workspace principal. This is a useful ordinary object-level authorization layer, but it does not establish current global ownership.

### RF01-CUR-02 — Transfer freeze is a write barrier, not a read fence (CRITICAL)

`docs/phase2/workspace/workspace_transfer_freeze.sql` implements a transaction-aware write barrier and freeze state machine. The barrier is invoked on write paths. It is not part of `counselor_may_access_student` or the RLS reachability predicate.

The existing transfer-freeze test contract explicitly permits reads of frozen student/enrollment rows while blocking writes. Therefore freeze success cannot be counted as source read revocation.

### RF01-CUR-03 — Inbox is asynchronous projection, not ownership authority (CRITICAL)

`docs/phase2/workspace/workspace_inbox_projection.sql` states that:
- the Workspace database does not hold global ownership;
- inbox application is not a distributed transaction with Control Plane;
- the production-intended entry point fails closed until trusted transport is approved;
- the synthetic entry point exists only for D-014 testing.

When a source event is applied, the consumer advances local generation, ends the local enrollment and active counselor assignments, and permanently fences the local write barrier. Until that transaction is received and applied, local read predicates may still see the old active assignment.

The payload hash is integrity consistency for the supplied envelope, not sender authentication.

### RF01-CUR-04 — Control Plane cutover is atomic with outbox, but no read serialization is shown (CRITICAL)

`docs/phase2/control_plane/schema/cp_02_switch_function_draft.sql` updates `student_ownership.owner_workspace_id` and `ownership_generation` under row locking and inserts the ownership-switched outbox event in the same Control Plane transaction. This is a sound ownership-write/outbox atomicity pattern.

However, the function explicitly notes that caller authorization for the Control Plane workflow is a separate Phase 4 identity concern. More importantly for RF-01, the inspected repository contains no corresponding read-side mechanism that serializes a Workspace protected read with this ownership-row cutover. Atomic ownership update plus asynchronous notification does not by itself revoke source reads.

### RF01-CUR-05 — Service and non-database release paths are not verifiable (CRITICAL)

Recursive tree inspection at the reviewed branch found `backend/.gitkeep` and `deployment/.gitkeep` rather than executable backend or deployment implementation. No executable route handlers, service middleware, repository/query layer, object-storage adapter, signed-URL issuer, download gateway, export service, cache/search adapter or notification delivery worker was found in this repository tree.

This is strictly a Source-of-Truth evidence limitation. It does not assert that no such service exists elsewhere. If it is external, the authoritative repository and exact commit must be supplied for review.

## 3. Saga/outbox test interpretation

The Control Plane outbox schema and `cp_38_saga_outbox_tests.sql` provide substantial evidence for:
- one durable ownership event committed with the ownership switch;
- immutable event envelope and declared source/destination recipients;
- per-recipient delivery, leases, attempts and acknowledgements;
- idempotent recipient acknowledgement;
- recovery after dispatcher lease expiry;
- per-recipient dead-letter and redrive behavior.

These tests validate delivery mechanics and event durability. They do **not** prove:
- source reads are denied immediately after Control Plane cutover;
- delayed or withheld source inbox cannot preserve old read access;
- a proof/check is bound to the exact protected-data release;
- already-issued signed URLs, queued messages, exports, caches or replicas are revoked;
- destination reads remain denied until authoritative activation;
- service-level and database-level race interleavings preserve the RF-01 invariant.

Do not relabel Saga delivery tests as RF-01 read-fence tests.

## 4. Product and Platform Security decision boundary

The Product Owner's `PO_DECISION_RF01_AUTHORITATIVE_ONLINE_READ_FENCE_2026-12-11.md` selects online authoritative ownership validation for every protected read. It does not authorize the Supervisor or implementation agent to invent the protocol.

Platform Security must still approve a versioned design addressing:
1. authoritative consistency/primary-read semantics;
2. exact cutover linearization point;
3. serialization or equivalent proof binding between ownership decision and data release;
4. principal, student, Workspace, generation, operation, request and audience binding;
5. fail-closed behavior for timeout, partition, lag, overload, malformed/ambiguous results and failover;
6. pooled connection, transaction retry, multi-query and streaming-read behavior;
7. complete mediation of direct/indirect SQL, API, files, signed URLs, notifications, exports, workers, cache/search/replicas and support tooling;
8. destination activation ordering;
9. audit, capacity, latency and availability evidence.

No candidate wire protocol, cryptographic mechanism, key custody, topology, cache policy, grant or production verifier is selected by this review.

## 5. Required acceptance evidence

The existing RF01-READ-01..10 and protected-read-path inventory remain requirements, not execution evidence. Before closure, require:

- deterministic two-session/service tests for both read-wins-before-cutover and cutover-wins-before-read orderings;
- a test that commits A→B and withholds A's inbox, then proves every source protected read denies;
- negative tests for guessed IDs, joins, child rows, lists, search, counts, pagination, dashboards and aggregates;
- generation-bound destination activation tests;
- signed URL issuance/use revocation tests, including URL issued before cutover and used after cutover;
- queued notification enqueue/delivery, worker retry and export generation/download tests;
- cache/search/materialized-view/replica stale-data tests;
- timeout, outage, partition, failover, ambiguous-commit and connection-pool reuse tests;
- exact-head PostgreSQL 16 plus service integration CI;
- independent review of all grants, RLS policies, SECURITY DEFINER functions, service bypasses and object-storage policies.

Each test must map to an executable test name and exact commit. Proposed labels alone are not passed tests.

## 6. CI and repository state

At review time, GitHub Actions push run `50108436797` exists for exact head `0430737463280cd5d41809f5e50f6953e7702734` and is **in progress**. No pull_request-triggered run was returned for that SHA. This review therefore does not claim CI success. Recheck the run after completion and require a new exact-head run for any later commit.

PR #15 remains Open / Draft / Unmerged. No merge, rebase, retarget, main-branch change, SQL/API/schema/grant/migration/runtime modification, production key/verifier, deployment or real-data operation is authorized.

## 7. Required next actions

1. Platform Security completes and approves the RF-01 design matrix and checklist, including the read/cutover serialization proof. Any OPEN decision remains a blocker.
2. Product Owner / implementation owner supplies the authoritative service repository and commit if API, file, export, notification, cache or worker services live outside this repository.
3. Implementation owner maps every protected release path to an approved enforcement point and executable negative test.
4. Implement only after the approved design is reviewed; retain synthetic-only/test-only trust boundaries.
5. Run deterministic race and full-path integration tests on the exact candidate head.
6. Independent Supervisor reviews the resulting source and evidence before RF-01 closure is considered.

## 8. Gate

- RF01-CUR-01..05: **CRITICAL / OPEN / BLOCKING**.
- RF-01: **CRITICAL / OPEN / BLOCKING**.
- Phase 2: **NOT READY**.
- Phase 3: **NOT AUTHORIZED**.
- D-014: **synthetic-only**.


## 9. Subsequent documentation/CI reconciliation — 2026-12-18

The source inspection above is intentionally retained as a historical snapshot of the exact source tree reviewed at `0430737463280cd5d41809f5e50f6953e7702734`. Later changes through PR head `7487b436737442f1d0913f4535a9cc702f395f27` in this continuation are documentation-only; no SQL, RLS, grants, API, runtime, service or deployment implementation was added to resolve RF-01.

GitHub Actions run #1539 (ID `50126673030`) completed SUCCESS on exact PR #15 head `7487b436737442f1d0913f4535a9cc702f395f27` via `push`, with the PostgreSQL 16 `postgres-draft-tests` job completing 34 steps and zero failures. Run metadata links the exact head/base to PR #15. No `pull_request`-triggered run was returned. This run validates the wired draft workflow only and does not prove RF-01 read fencing, complete mediation, destination activation, read/cutover serialization or the proposed service-level tests.

The RF-01 Platform Security response template is now present at `RF01_PLATFORM_SECURITY_RESPONSE_TEMPLATE_2026-12-17.md`; all RF01-D01..D12 remain OPEN. The Product Owner's Option A invariant remains unchanged. No named Platform Security approver or technical approval response is evidenced. The exact current PR head at this reconciliation is `7487b436737442f1d0913f4535a9cc702f395f27`; this addendum is documentation-only and is not itself covered by run #1539.

**Current disposition:** RF-01 remains CRITICAL / OPEN / BLOCKING. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. No merge, rebase, retarget, production trust material, grants, migration, deployment or real data is authorized.
