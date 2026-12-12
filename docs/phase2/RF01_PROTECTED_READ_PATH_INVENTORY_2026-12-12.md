# RF-01 Protected Read-Path Inventory and Test Traceability

**Date:** 2026-12-12  
**Branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Finding:** RF-01 — CRITICAL / OPEN / BLOCKING  
**Authority:** Product Owner selected Option A (online authoritative Control Plane ownership check for every protected read). Platform Security protocol approval remains outstanding.  
**Evidence type:** Static inspection of current draft SQL and documentation. No production topology, application runtime, object storage, queue, cache or deployed service was verified.  
**Data boundary:** D-014 synthetic-only.

## 1. Purpose and status vocabulary

This inventory maps protected read surfaces to the evidence currently present in the repository. It is not a claim that the listed controls are implemented end-to-end.

- **LOCAL ONLY:** current Workspace-local control exists but does not establish current Control Plane ownership.
- **PARTIAL:** some database mediation exists; the full read path or proof binding is not established.
- **NOT VERIFIED:** no source implementation or executable test was found in the reviewed materials.
- **REQUIRED:** acceptance condition for any future implementation.

## 2. Security invariant

After Control Plane commits ownership generation N→N+1 from Workspace A to Workspace B, Workspace A must not authorize or release protected student data using generation N, including while its local inbox/projection is delayed, unavailable, replayed or stale.

The ownership decision must be serialized with, or cryptographically/transactionally bound to, the protected data release. A request-start check followed by a later unbound query is insufficient.

Current ownership proof is necessary but not sufficient: ordinary principal, active membership, counselor assignment/responsibility, student self-scope, private-note rules and operation permissions remain cumulative.

## 3. Current source evidence

### 3.1 Local counselor authorization

`workspace_counselor_scope_draft.sql` defines `counselor_may_access_student` using active accepted counselor assignment, active membership and counselor role. This is a legitimate ordinary object-level predicate, but it does not consult the Control Plane or validate current ownership generation.

The same file defines `counselor_visible_students`, `counselor_may_access_row` and a caseload report helper. These are Workspace-local scope helpers, not an authoritative read fence.

### 3.2 RLS

`workspace_counselor_rls_draft.sql` generates ENABLE + FORCE RLS and a restrictive policy over the dynamic `student_scoped_tables` registry. The policy calls `iso_principal_may_reach`, which uses the verified counselor principal and the local counselor predicate.

This is a defense-in-depth boundary for registered database tables. It does not bind the row read to a current Control Plane ownership proof. It also does not by itself cover object storage, signed URLs, external caches, queues, search services or already-materialized exports.

### 3.3 Student-scoped table registry

`workspace_transfer_freeze.sql` builds `student_scoped_tables` from base tables carrying `student_id` or `enrollment_id`, adds `enrollments`, and explicitly includes indirect relations such as plan versions, test responses and guardian permission/event tables. This registry is used by the transfer write barrier and by the RLS generator.

The registry is a useful database inventory primitive, but it is not evidence that every protected read outside PostgreSQL is mediated. Every new table/path must be reviewed against the registry and the external read-path inventory.

### 3.4 Transfer freeze and inbox

`assert_student_not_frozen` is a write barrier invoked by guarded write paths. It is not called by the counselor read predicate or the RLS reachability function.

The source-side inbox later advances local generation, ends the enrollment and active counselor assignments, and fences the local freeze. Until the event is delivered and applied, local authorization state can remain stale.

FRZ-21 in the transfer-freeze test contract explicitly treats reads of frozen student/enrollment rows as permitted while the freeze blocks writes. That is not an RF-01 read-fence test and must not be counted as one.

### 3.5 Role grants and service boundary

The current role bootstrap grants Runtime base-table SELECT on the Workspace domain tables and relies on RLS/object-level enforcement. Worker is granted notification-related access only. Exporter is explicitly denied base-table access pending separately reviewed scope-safe export views.

This is useful containment, but the reviewed materials do not establish the full application/service implementation, the complete set of routes, or all external data-release surfaces. Do not infer their existence or safety from SQL grants alone.

## 4. Read-path inventory

| ID | Protected read surface | Current repository evidence | Status | Required authoritative-fence acceptance |
|---|---|---|---|---|
| RP-01 | Direct student row/API object read | Student-scoped registry + RLS design; counselor predicate remains local | PARTIAL | After A→B commit, source A direct read denies while inbox is withheld |
| RP-02 | Guessed student/child primary key | `counselor_may_access_row` resolves child owner; RLS generated for registry | LOCAL ONLY | Guessed ID returns no protected data and no existence/ownership oracle after cutover |
| RP-03 | Enrollment and assignment reads | Local assignment/enrollment predicates; delayed inbox ends local assignment later | LOCAL ONLY | Current owner/generation proof required before every protected release |
| RP-04 | Joins and related-row traversal | RLS applies to registered tables; helper resolves student owner | PARTIAL | Test every join direction, nested relation and direct child-row route |
| RP-05 | Lists, search, filters, sorting, pagination, counts | Caseload helper and report helper exist in SQL; no complete API route inventory verified | PARTIAL | No stale rows, totals, count, page-boundary or existence leak |
| RP-06 | Dashboard and aggregate metrics | One local caseload report helper exists; full dashboard implementation not verified | PARTIAL | Source A aggregates exclude/reject transferred student after cutover |
| RP-07 | Reports and export generation | Exporter base-table access denied pending safe views; no complete export pipeline verified | NOT VERIFIED | Generation-time and download-time checks; stale prebuilt files invalidated or denied |
| RP-08 | File metadata | `private_file_objects` appears in Runtime grants and is expected to be student-scoped if registry can resolve its owner; full metadata route not verified | PARTIAL | Metadata and object-owner resolution require current proof |
| RP-09 | Object storage content/download | No storage adapter, bucket policy or download implementation verified in reviewed source | NOT VERIFIED | Every content release checks current owner; stale object key/URL cannot bypass |
| RP-10 | Signed URL issuance and use | No signed-URL service or storage revocation design verified | NOT VERIFIED | Check both issuance and use; define revocation semantics for URLs already issued before cutover |
| RP-11 | Notifications: recipient resolution | Notification recipient helper is referenced by scope SQL; worker can read notification preferences and in-app notification rows | PARTIAL | Recipient must be authorized at enqueue and revalidated at delivery/release |
| RP-12 | Queued notification payload/delivery | Worker notification grants exist; no complete queue/delivery implementation verified | NOT VERIFIED | Queue payload must not disclose student data; revalidate before rendering/delivery |
| RP-13 | Worker/scheduler/bulk/retry/internal service reads | Worker domain-table access is restricted in role bootstrap; full worker service inventory not verified | PARTIAL | Every service identity and every protected read uses current proof and ordinary scope |
| RP-14 | Cache/search index/materialized view/replica | No cache/index/replica architecture verified in current source review | NOT VERIFIED | No stale result or existence leak after cutover; no fallback to stale replicas/caches |
| RP-15 | Pooled DB connection/session reuse | Synthetic principal context is backend + transaction + session-role bound; production verifier unavailable | PARTIAL | No principal/proof carryover; fresh authorization for every request and transaction |
| RP-16 | Support/admin/audit/exception tooling | Audit tables exist; no complete privileged read inventory or support access model verified | NOT VERIFIED | Explicit authenticated break-glass scope, purpose, approval, expiry and audit; no implicit global bypass |
| RP-17 | Destination Workspace before/after activation | Inbox projection is local and fail-closed production transport remains unapproved | PARTIAL | Destination denied before authoritative activation; after activation still requires ordinary scope |
| RP-18 | Direct DB access/alternate service route | RLS/role separation exists in draft; superuser and explicitly bypass-listed owner/test roles are special paths | PARTIAL | Prove only approved trusted paths can bypass RLS; production operational access separately controlled |

## 5. Mandatory test traceability matrix

These are proposed acceptance identifiers. They are NOT current executable tests and must not be reported as passed until implemented and run.

| Test ID | Path(s) | Setup / action | Required result |
|---|---|---|---|
| RF01-RP-01 | RP-01, RP-03 | Commit Control Plane A→B; withhold A inbox; counselor A reads student/enrollment | Deny |
| RF01-RP-02 | RP-02, RP-04 | Same cutover; use guessed IDs for study session, test response, file, guardian permission | Deny without existence leak |
| RF01-RP-03 | RP-04, RP-05 | Same cutover; query join/list/search/filter/sort/count/pagination | Deny or exclude all protected rows and derived counts |
| RF01-RP-04 | RP-06 | Same cutover; request dashboard and aggregates | No stale student contribution |
| RF01-RP-05 | RP-07 | Generate export before cutover; request/retry after cutover | Deny or regenerate only from currently authorized data |
| RF01-RP-06 | RP-08 | Same cutover; request file metadata | Deny |
| RF01-RP-07 | RP-09, RP-10 | Issue URL before cutover; attempt content access after cutover | Deny according to approved immediate-revocation guarantee |
| RF01-RP-08 | RP-11, RP-12 | Queue notification before cutover; deliver after cutover | No protected disclosure; recipient revalidated |
| RF01-RP-09 | RP-13 | Worker/scheduler/retry/bulk reads after cutover with delayed inbox | Deny |
| RF01-RP-10 | RP-14 | Stale cache/index/replica contains source record after cutover | No data or existence disclosure |
| RF01-RP-11 | RP-15 | Reuse pooled backend across principals/transactions | No principal/proof bleed; deny unauthorized request |
| RF01-RP-12 | RP-16, RP-18 | Exercise support/admin/direct DB/owner paths | Only explicit, separately approved and audited path may access |
| RF01-RP-13 | RP-17 | Destination B reads before activation and after authoritative activation | Deny before; allow only with ordinary object authorization after |
| RF01-RP-14 | all | Control Plane timeout, partition, overload, malformed/mismatched proof, unknown generation | Fail closed |
| RF01-RP-15 | all | Deterministic two-session race: read authorization vs ownership cutover | Enforce approved serialization; no sleep-based timing assertion |
| RF01-RP-16 | all | Current owner proof but counselor assignment revoked/wrong counselor | Deny; owner proof cannot broaden ordinary scope |

Each test must record: exact commit, test command, execution environment, principal/service identity, ownership generations, serialization ordering, expected and actual outcome, and artifact/log reference. Test all paths at both the authorization and actual data-release boundary.

## 6. Required implementation artifacts after Platform Security approval

1. Versioned threat model and architecture decision record with exact authority, consistency and read/cutover linearization semantics.
2. Principal/service authentication and proof binding contract, including audience, student, source/destination Workspace, generation, operation, request/transaction and replay semantics.
3. Complete service/API/file/notification/worker/support read-path inventory with owner and enforcement point for every route.
4. Database and service enforcement design proving no alternate route, superuser operational bypass, cached response or already-issued file URL defeats the guarantee.
5. Fail-closed error/recovery contract and operational capacity/latency/failure-domain evidence.
6. Deterministic PostgreSQL 16 and service integration tests, followed by exact-head CI and independent Supervisor review.

## 7. Explicit non-approvals and constraints

This inventory does not select or approve a protocol, cryptographic algorithm, key custody, mTLS/CA model, verifier location, Control Plane API, database topology, cache policy, grants, or deployment.

Until Platform Security approves the design and implementation evidence passes:
- no production verifier, key, certificate or trust store;
- no Runtime/Worker/Exporter production read enablement;
- no production RLS/grant/function changes;
- no migration, deployment or real student/customer data;
- no stale replica, TTL cache, local inbox, local freeze or caller-supplied generation as authorization evidence.

## 8. Gate

- RF01-SRC-01: **CRITICAL / OPEN / BLOCKING**.
- RF-01: **CRITICAL / OPEN / BLOCKING**.
- This inventory: documentation-only; no implementation or runtime claim.
- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**.
- PR #15: must remain Open / Draft / Unmerged.
- D-014: synthetic-only.
