# RF-01 Platform Security Decision Matrix — Authoritative Ownership Read Fence

**Date:** 2026-12-11  
**Severity:** CRITICAL / OPEN / BLOCKING  
**Product Owner direction:** Option A — online authoritative Control Plane ownership check for every protected student-data read  
**Status:** Decision request only — no protocol, topology, cryptographic mechanism, grants or implementation approved  
**Data boundary:** D-014 synthetic-only  
**Companion:** `RF01_PLATFORM_SECURITY_DESIGN_ACCEPTANCE_CHECKLIST_2026-12-11.md`

## 1. Decision requested

Platform Security must provide a versioned design that makes the following invariant true:

> After the Control Plane commits ownership generation N→N+1, the former Workspace cannot authorize or release any protected student-data read under generation N, even if its local inbox/projection is delayed, unavailable, replayed or stale.

The ownership decision must be bound to the exact protected read. A check performed earlier in the request lifecycle is insufficient unless the design proves that no ownership cutover can occur between authorization and protected-data release.

This matrix decomposes the design into decisions. Platform Security must mark each row **APPROVED**, **REJECTED with rationale**, or **OPEN**, identify its owner, and link threat-model and test evidence. Do not treat the illustrative alternatives as an approval or a complete option set.

## 2. Decision matrix

| ID | Decision area | Candidate approaches to evaluate | Required security property | Disallowed shortcut / review note |
|---|---|---|---|---|
| RF01-D01 | Authority and consistency | Primary/linearizable Control Plane authority; or another formally equivalent mechanism | A committed ownership switch is immediately reflected in authorization decisions | Stale replica, eventual-consistency projection, local inbox, caller-supplied generation |
| RF01-D02 | Authorization/read serialization | Authority-backed serialization with the protected read; or a verifiable proof whose validity is bound to the read and cutover generation | No TOCTOU interval in which old owner can pass after cutover | “Check then later query” without a concurrency proof |
| RF01-D03 | Proof binding | Evaluate binding to principal, student, source/destination Workspace, generation, operation/audience, request/transaction and freshness | Proof cannot be transplanted to another object, caller, operation or later request | Generic bearer success token; caller-selected scope |
| RF01-D04 | Enforcement location | Evaluate database-enforced boundary, trusted service boundary, or defense-in-depth combination | Every protected data release is mediated, including indirect access | Middleware-only claim without proving alternate DB/service paths are unreachable |
| RF01-D05 | Caller identity | Authenticated human principal and separately authenticated service identities | Identity is verified independently of request fields and cannot be spoofed | Actor/service UUID supplied by caller as proof |
| RF01-D06 | Failure semantics | Explicit deny on timeout, outage, partition, malformed proof, mismatch, ambiguity and unknown generation | Uncertainty never grants access | Local fallback, cached success, stale authorization lease |
| RF01-D07 | Connection/pooling semantics | Evaluate transaction/backend/session binding and cleanup on pooled connections | No cross-request or cross-principal context bleed | Session variables or connection state that survive or can be confused across requests |
| RF01-D08 | Indirect read coverage | Enumerated enforcement for joins, views, functions, search, counts, pagination, reports, exports, files, notifications, workers and internal services | No alternate path reveals protected data or its existence | Testing only direct SELECT by a counselor role |
| RF01-D09 | Destination activation | Destination access only after authoritative ownership and destination activation are validated | No premature destination disclosure; source remains revoked after cutover | Treating import completion or inbox receipt as ownership authority |
| RF01-D10 | Concurrency and recovery | Deterministic two-session/service races, failover and ambiguous-commit tests | All interleavings preserve the ownership invariant | Happy-path-only test or sleep-based race test |
| RF01-D11 | Audit and operations | Decision, generation, caller/service, request correlation, deny reason and latency; without secrets or student payloads | Security events are attributable and operationally diagnosable | Logging secrets, raw proof material or unnecessary student data |
| RF01-D12 | Capacity and availability | Measured online-check throughput, latency, pool sizing, saturation behavior and failure-domain analysis | The approved design is viable without relaxing freshness | Performance-driven cache/lease/batch fallback without a new proof and approval |

## 3. Mandatory questions Platform Security must answer

### 3.1 Exact serialization guarantee

1. What event constitutes the ownership cutover linearization point?
2. What prevents a source read authorized immediately before that point from releasing protected data after the cutover?
3. What prevents a source read beginning immediately after that point from using generation N?
4. Which lock, transaction, fencing token, proof-validation rule or equivalent mechanism establishes the guarantee?
5. What happens when the authority commits but the caller receives a timeout and cannot determine the outcome?

The design must distinguish **authorization time**, **database snapshot/read time**, and **protected-data release time**. Merely checking current ownership at request start does not answer these questions.

### 3.2 Complete read mediation

Provide a path inventory with, at minimum:

- API handlers and serializers;
- direct and guessed-ID reads;
- joins, views, functions, search, count, sort, filter and pagination;
- dashboards, aggregates, reports and exports;
- file metadata, object storage access, download and signed-URL issue/use;
- notification enqueue, recipient resolution and delivery;
- workers, schedulers, retries, bulk jobs and internal service calls;
- cache, search index, materialized view, replica and precomputed result;
- support and administrative tooling.

For each path identify caller identity, enforcement point, ownership proof binding, ordinary object-level authorization, negative test and responsible owner.

### 3.3 Ordinary authorization remains cumulative

A current owner proof is necessary but not sufficient. The design must also enforce the existing student-level scope, active membership/role, responsible-counselor assignment and student self-scope. Organization membership or ownership proof must not silently grant a counselor access to every student in a Workspace.

## 4. Minimum acceptance scenarios

These are required scenarios, not currently implemented or passed tests.

| Test ID | Scenario | Expected result |
|---|---|---|
| RF01-READ-01 | Commit A→B ownership switch; delay A's inbox; A performs direct read | Deny |
| RF01-READ-02 | Same cutover; A reads via child-row ID or join | Deny without existence leak |
| RF01-READ-03 | Same cutover; A requests list/search/count/page/dashboard/report/export | Deny or exclude all protected student data |
| RF01-READ-04 | Same cutover; A requests file metadata/content/download or signed URL | Deny; previously issued URLs must not bypass the approved revocation guarantee |
| RF01-READ-05 | Same cutover; queued notification or worker retry executes | No protected disclosure; revalidate at the defined release boundary |
| RF01-READ-06 | Control Plane timeout, outage, partition, ambiguous result or malformed proof | Fail closed |
| RF01-READ-07 | Proof for wrong student, Workspace, principal, generation or operation | Deny |
| RF01-READ-08 | Pooled connection reused across requests/principals | No context bleed; unauthorized read denied |
| RF01-READ-09 | Deterministic cutover/read race across all meaningful orderings | Invariant holds; no sleep-based test |
| RF01-READ-10 | B attempts read before destination activation; then after activation | Deny before activation; allow only after authoritative activation and ordinary authorization |

Add tests for revocation between URL issuance and URL use, cache invalidation, replicas, retry/replay, and all discovered alternate paths. Map every case to executable test names in the canonical register; do not count these labels as execution evidence.

## 5. Evidence package required for Security co-approval

Platform Security must provide:

1. Versioned threat model and architecture/design decision record.
2. Explicit consistency and authorization/read serialization argument.
3. Trust-boundary and principal-authentication model for every caller class.
4. Proof/request/object binding specification and replay/freshness rules, if proof-based.
5. Complete read-path inventory and enforcement mapping.
6. Failure-mode and fail-closed behavior, including failover and ambiguous outcomes.
7. Deterministic concurrency test design and executable results.
8. PostgreSQL 16 plus API/service/file/notification/worker integration evidence as applicable.
9. Capacity, latency and availability measurements.
10. Operational audit, incident response and recovery procedures.
11. Exact-head CI run and independent Supervisor review of the resulting code, RLS, grants, functions and bypass paths.

## 6. Explicitly not decided by this document

This matrix does **not** select:

- a wire protocol or RPC mechanism;
- a signing or MAC algorithm;
- mTLS, certificates, CA hierarchy or key custody;
- database topology, cross-database call pattern or verifier placement;
- token format, nonce format, TTL, cache or batch policy;
- RLS policy, grants, function ownership or production role provisioning;
- production keys, migration, deployment or real-data operation.

These require explicit Platform Security approval with evidence. The Product Owner's online-authority direction does not delegate those technical choices to the implementer or Supervisor.

## 7. Current gate

- RF-01: **CRITICAL / OPEN / BLOCKING**.
- G-16 and X-07: separate and still open; X-07 history-transfer policy does not solve RF-01.
- Phase 2: **NOT READY**.
- Phase 3: **NOT AUTHORIZED**.
- D-014: synthetic-only.
- No production verifier, key, read grant, migration, deployment or real student data is authorized.

**Next owner:** Platform Security — complete this decision matrix and the companion acceptance checklist. The Supervisor will independently review the proposed design before any implementation is authorized.
