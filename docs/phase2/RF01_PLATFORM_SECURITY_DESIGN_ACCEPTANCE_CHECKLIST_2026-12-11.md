# RF-01 Platform Security Design & Acceptance Checklist

**Date:** 2026-12-11  
**Finding:** RF-01 — CRITICAL / OPEN / BLOCKING  
**Product Owner direction:** Option A — online authoritative Control Plane ownership check for every protected student-data read  
**Status:** Review checklist / design input only — NOT a protocol approval, implementation authorization, or production approval  
**Data boundary:** D-014 synthetic-only

## 1. Purpose and decision boundary

This checklist turns the Product Owner's RF-01 Option A direction into reviewable Platform Security deliverables. It does not choose the wire protocol, database topology, signing algorithm, key custody, mTLS/CA model, verifier placement, cache policy, grants, or deployment design.

The invariant is:

> Once the authoritative Control Plane commits ownership generation N→N+1, the former source Workspace must not authorize or release a protected student-data read under generation N, including while its inbox/outbox projection is delayed, unavailable, replayed, or stale.

The ownership decision must be bound to the protected read strongly enough to eliminate a cutover/read TOCTOU gap. Failure to establish the current authoritative decision means deny.

## 2. Required Platform Security design record

Platform Security must produce a versioned decision/design record answering every item below. Mark each item **APPROVED**, **REJECTED with rationale**, or **OPEN**; do not silently assume defaults.

### 2.1 Authority and consistency

- [ ] Identify the single authoritative ownership record and the transaction that commits the generation switch.
- [ ] Define whether the authoritative check reads from the primary/linearizable authority or another mechanism with an equivalent proof.
- [ ] Specify consistency guarantees at the instant a protected read is authorized.
- [ ] Prove that a committed N→N+1 switch cannot be followed by a source authorization based on N.
- [ ] Define behavior during replication lag, partition, failover, recovery and ambiguous commit outcome.
- [ ] Explicitly prohibit stale replica, TTL cache, local projection, delayed inbox and caller-supplied generation as authorization evidence.

### 2.2 Request, principal and object binding

- [ ] Identify every caller class: authenticated student, counselor, API service, worker, scheduler, export service, file service, notification service and internal service.
- [ ] Define how the authenticated principal/service identity is verified and protected against caller impersonation.
- [ ] Bind the decision to student ID, source Workspace, current owner, ownership generation, caller identity, operation/purpose and request/correlation ID.
- [ ] Define audience/domain separation and reject cross-Workspace, cross-student, cross-operation and wrong-generation responses.
- [ ] Define replay resistance and nonce/request binding where applicable.
- [ ] Verify ordinary object-level authorization independently; current ownership proof must not grant a counselor access to an unassigned student or broaden student scope.

### 2.3 Read-to-check atomicity / TOCTOU

- [ ] Specify the exact serialization/fencing mechanism joining the ownership decision to data release.
- [ ] Define the linearization point for a read and for a transfer cutover.
- [ ] Analyze both possible race orderings: read authorization wins before cutover, and cutover commits before read authorization.
- [ ] State whether a read already in progress may complete after cutover; define the permitted boundary explicitly and justify it against the confidentiality invariant.
- [ ] Prove a pooled connection, transaction retry, statement retry or multi-query request cannot reuse a prior successful ownership decision.
- [ ] Ensure a caller cannot bypass the mechanism with direct SQL, mutable session settings, a forged GUC, a function parameter or an alternate service route.

### 2.4 Fail-closed and recovery behavior

- [ ] Control Plane timeout/unavailable → deny protected read.
- [ ] Network partition, overload, circuit-breaker open or rate-limit response → deny protected read.
- [ ] Malformed, unsigned, invalidly signed, expired, ambiguous or mismatched response → deny.
- [ ] Missing owner, missing generation, conflicting owner or unknown state → deny.
- [ ] No fallback to local enrollment, assignment, freeze receipt, inbox projection or cached success.
- [ ] Define safe recovery after authority restoration without replaying stale success or exposing queued data.
- [ ] Distinguish authorization denial from infrastructure failure without leaking student existence or ownership to unauthorized callers.

### 2.5 Complete mediation inventory

Platform Security must supply a path inventory with, at minimum, **path / data classes / caller identity / enforcement point / authoritative check binding / negative test ID / owner**.

- [ ] Direct row SELECT and direct API object retrieval.
- [ ] Guessed primary IDs and indirect child/related-row IDs.
- [ ] Joins, views, functions, search, list, pagination, sorting and counts.
- [ ] Dashboards, aggregate metrics, reports, analytics and exports.
- [ ] File metadata, object storage content, download endpoints and signed-URL issuance/use.
- [ ] Notification recipient resolution, queued notifications and delivery-time revalidation.
- [ ] Worker, scheduled, bulk, retry, reconciliation and internal service reads.
- [ ] Caches, search indexes, materialized views, projections and replicas.
- [ ] Audit/support/admin access and any exceptional operational tooling.
- [ ] Every new student-scoped table or read route must be added to the inventory before it is enabled.

A UI-only or list-endpoint-only check is insufficient. Every route capable of disclosing protected student data must be mediated.

### 2.6 Audit and operations

- [ ] Record allow/deny, student/Workspace references or privacy-preserving identifiers, authoritative generation, caller/service identity, request ID, decision time and failure category.
- [ ] Do not log secrets, tokens, signatures, key material or student payloads.
- [ ] Define monitoring for stale-generation denials, authority failures, bypass attempts, latency, saturation and unusual read volume.
- [ ] Define availability, latency, capacity, connection-pool and rate-limit budgets.
- [ ] Quantify the online-check load and failure-domain impact; performance optimizations require separate proof that they preserve the invariant.
- [ ] Define incident response, key/protocol rotation if applicable, revocation and emergency deny-all controls.

## 3. Mandatory acceptance evidence

All tests below are requirements until implemented and run. The proposed RF-READ-01..10 labels in the G-16 acceptance plan remain proposed; they must be mapped to executable tests and not counted as passed merely because the existing draft workflow is green.

| Test family | Required assertion |
|---|---|
| Cutover with delayed inbox | Commit N→N+1 in Control Plane; withhold source inbox; all source protected reads deny. |
| Direct and guessed-ID reads | No direct row or related-row identifier bypass. |
| Query shapes | Joins, lists, search, counts, pagination, views and functions do not leak rows or existence. |
| Derived surfaces | Dashboard, aggregate, report and export deny or exclude the former source after cutover. |
| Files | Metadata, content, download and signed-URL issuance/use are fenced. |
| Notifications | Recipient resolution and delivery-time access are fenced; queued messages cannot disclose post-cutover data. |
| Workers/internal paths | Worker, scheduler, bulk, retry and internal service paths cannot use stale ownership. |
| Authority failures | Timeout, outage, partition, lag, malformed/mismatched response and ambiguous state deny. |
| Binding/replay | Wrong student/Workspace/generation/audience/operation, replay and pooled-connection reuse deny. |
| Concurrency | A two-session or service-level race proves the approved cutover/read serialization guarantee. |
| Destination activation | Destination reads remain denied until its ownership activation is authoritatively established; then only its authorized principals can read. |
| Ordinary authorization | A current owner proof does not bypass counselor assignment, student self-scope, membership or object-level permission. |

Acceptance evidence must include:
1. Approved threat model and versioned Platform Security design.
2. Complete read-path inventory and traceable mapping to enforcement points.
3. PostgreSQL 16 tests plus service/API/file/notification/worker integration tests as applicable.
4. Deterministic cutover/read race tests with explicit ordering assertions.
5. Exact-head GitHub Actions evidence for the implementation commit.
6. Independent Supervisor inspection of RLS, grants, SECURITY DEFINER functions, service middleware, indirect paths and negative tests.
7. Performance/availability evidence demonstrating the approved online check is operationally viable without weakening freshness.

## 4. Explicit non-approvals

This checklist does not authorize:
- production verifier, key material, key registry or signing infrastructure;
- production Runtime/Worker/Exporter SELECT grants or read commands;
- changes to RLS, role ownership, grants or production execution boundaries;
- migrations, deployment, live student/customer data or production traffic;
- caching, batch authorization, leases or eventual-consistency fallback;
- resolution of X-07 transfer-data disposition.

Until the design is approved and the implementation evidence passes independent review, protected read paths remain unavailable/fail-closed wherever current ownership cannot be established.

## 5. Current evidence snapshot

- Product Owner RF-01 Option A is recorded in `PO_DECISION_RF01_AUTHORITATIVE_ONLINE_READ_FENCE_2026-12-11.md`.
- RF-01 remains CRITICAL / OPEN / BLOCKING.
- GitHub Actions run #1155 (ID `48803132875`) completed SUCCESS on commit `fc08a850d42f7bb398e4bb8ceaf2415100ae4312`; its `postgres-draft-tests` job completed all returned steps successfully.
- Run #1155 verifies only the existing wired draft workflow at that exact commit. It does not implement or execute RF-READ-01..10, and it does not close RF-01.
- X-07 remains a separate unresolved Product Owner + Platform Security decision.
- PR #15 remains Draft / unmerged; D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.
