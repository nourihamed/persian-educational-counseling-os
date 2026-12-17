# RF-01 Platform Security Response & Decision Record Template — 2026-12-17

**Status:** RESPONSE TEMPLATE ONLY — all decisions remain OPEN until an authorized owner supplies evidence and records approval.  
**Finding:** RF-01 — CRITICAL / OPEN / BLOCKING  
**Product Owner decision:** Option A, online authoritative ownership check for every protected student-data read (PO-RF-01-2026-12-11).  
**Data boundary:** D-014 synthetic-only.  
**Related records:** `RF01_PLATFORM_SECURITY_DECISION_MATRIX_2026-12-11.md`, `RF01_PLATFORM_SECURITY_DESIGN_ACCEPTANCE_CHECKLIST_2026-12-11.md`, `RF01_CURRENT_HEAD_SUPERVISOR_REVIEW_2026-12-17.md`.

## 1. How to complete this record

Platform Security is the design authority for the technical trust boundary. For each decision below, record:
- status: **APPROVED**, **REJECTED with rationale**, or **OPEN**;
- accountable role/team and named approver (do not infer a person);
- versioned design/ADR and threat-model references;
- implementation boundary and prohibited alternatives;
- executable acceptance test IDs and exact evidence commit;
- residual risks and operational owner.

A row is not approved merely because a candidate is described. An approval must include the security argument and evidence that makes the required property true. If an option changes the Product Owner's selected invariant or creates a material product/cost/availability trade-off, return it to the Product Owner for a separate decision; do not silently weaken the invariant.

## 2. Decision response register

| ID | Required decision / accountable owner | Minimum approval evidence | Current status |
|---|---|---|---|
| RF01-D01 | **Authority and consistency** — Platform Security / Control Plane owner | Identify authoritative ownership record, generation-switch transaction, consistency contract, failover/replica rules and proof that committed cutover is immediately reflected. | OPEN |
| RF01-D02 | **Read/cutover serialization** — Platform Security / database & service architecture owners | Define both linearization points and prove read-release/cutover ordering. A pre-cutover authorization must not permit protected data to be released after cutover unless the Product Owner explicitly changes the invariant. | OPEN |
| RF01-D03 | **Proof/request binding** — Platform Security / identity & protocol owner | Specify principal, student, source/destination Workspace, generation, operation/audience, request/transaction context, freshness and replay rejection. | OPEN |
| RF01-D04 | **Enforcement location** — Platform Security / database and application architecture owners | Enumerate trusted enforcement points; prove no direct SQL, function, API, file or internal-service bypass. Show how RLS and service checks compose. | OPEN |
| RF01-D05 | **Caller identity** — Platform Security / authentication owner | Define independently verified human and service principals, delegation boundaries, credential lifecycle and anti-impersonation controls. Request-supplied actor IDs are not identity proof. | OPEN |
| RF01-D06 | **Failure semantics** — Platform Security / SRE owner | Explicit deny behavior for timeout, outage, partition, overload, circuit-breaker, malformed/ambiguous response, missing owner/generation and recovery. No cached-success/local fallback. | OPEN |
| RF01-D07 | **Pooling and transaction context** — Platform Security / PostgreSQL owner | Prove transaction/backend/session binding and cleanup; cover pool reuse, retries, nested/multi-query reads, streaming and cancellation. | OPEN |
| RF01-D08 | **Complete mediation** — Platform Security / each service owner | Signed-off inventory of every read/release path with caller, data, enforcement point, binding, test ID and accountable owner. Include indirect/derived and operational paths. | OPEN |
| RF01-D09 | **Destination activation** — Platform Security / transfer owner | Define authoritative activation boundary and prove destination denies before activation; after activation it still enforces ordinary student/object scope. | OPEN |
| RF01-D10 | **Concurrency and recovery** — Platform Security / QA & database owners | Deterministic two-session/service tests for all meaningful race orderings, failover, ambiguous commit and recovery; no sleep-based race proof. | OPEN |
| RF01-D11 | **Audit and operations** — Platform Security / SRE & privacy owners | Auditable allow/deny and generation/caller/request/failure data, secret-safe logging, monitoring, incident response, emergency deny-all and recovery procedures. | OPEN |
| RF01-D12 | **Capacity and availability** — Platform Security / SRE; Product Owner only if product trade-off required | Measured throughput, latency, saturation, connection and failure-domain budgets. Any optimization must preserve the invariant and have separate security proof. Escalate material product/SLA/cost trade-offs to PO. | OPEN |

## 3. Product Owner boundary

Already decided:
- Option A: online authoritative ownership check for every protected student-data read.
- A source Workspace must not retain post-cutover read authority through stale local state, delayed inbox, cached success or caller-supplied generation.
- Current ownership proof does not replace counselor/student object-level authorization.
- Authority uncertainty fails closed.

Not delegated to implementation or Supervisor:
- changing to bounded staleness, TTL leases, local projection or cached-success fallback;
- accepting post-cutover release of protected data authorized before cutover;
- relaxing destination activation or ordinary student/counselor scope;
- approving production trust material, grants, migrations, deployment or real data.

If Platform Security cannot meet the selected invariant without a material product trade-off, present the exact trade-off and consequences to the Product Owner. Until then, keep the strict invariant as the design target.

## 4. Mandatory path inventory response

Platform Security must attach a completed inventory with one row per independently callable release path. The following are minimum classes, not an assertion that each exists in this repository:

1. Direct database reads, guessed IDs, joins, views, functions, search, list, pagination, sorting and counts.
2. API handlers, serializers, dashboards, analytics and reports.
3. Export generation, stored artifacts and download.
4. File metadata, object storage, signed-URL issue and signed-URL use.
5. Notification recipient resolution, queue payload, delivery and retry.
6. Workers, schedulers, bulk jobs, reconciliation and internal service calls.
7. Cache, search index, materialized view, replica and precomputed data.
8. Support, audit, admin and exceptional operational tooling.

Required columns: path identifier; repository/service and exact commit; data classes; caller identity; enforcement point; ownership authority and generation binding; ordinary object-level authorization; failure behavior; negative test ID; accountable owner; evidence link.

No path may be marked covered solely because its UI route is hidden or because a different path is protected.

## 5. Mandatory race semantics

The approved design must explicitly analyze at least these schedules:

- **Read wins:** a protected read obtains its authorization/serialization right before cutover. Specify whether the read must finish releasing data before cutover can commit. If cutover commits first, no later protected bytes may be released under the old generation.
- **Cutover wins:** Control Plane commits N→N+1 before source read authorization. Source must deny even if its inbox still shows N and all local assignments remain active.
- **Overlap / ambiguous outcome:** authorization, cutover, timeout, retries, streaming, cancellation or failover overlap. The system must not guess; it must preserve the invariant or deny.
- **Destination:** destination must deny until authoritative activation is established; it must not infer ownership from imported rows or inbox delivery alone.

A successful check at request start is not sufficient if protected data is released later without a continuing serialization/fencing guarantee. Define what “release” means for buffered responses, streaming, files and queued notifications.

## 6. Required acceptance evidence before RF-01 closure

- Approved, versioned threat model and design covering RF01-D01..D12.
- Completed read-path inventory with repository/commit and accountable owner.
- Executable tests for source inbox withholding, direct/indirect reads, destination activation, every non-DB release path, fail-closed failures, proof binding, replay, pooling and deterministic cutover races.
- PostgreSQL 16 plus API/service/storage/notification/worker integration evidence as applicable.
- Performance/availability evidence under representative synthetic load.
- Exact-head CI for the implementation commit.
- Independent Supervisor review of source, effective grants, RLS, functions, service bypasses and tests.

Proposed test labels in existing documents are requirements, not passed tests. Existing Saga/outbox tests validate delivery mechanics, not the read-fence invariant.

## 7. Current response status

No Platform Security approval response is evidenced by this template. All RF01-D01..D12 remain **OPEN** pending signed/versioned response and evidence. No named Platform Security approver is recorded in the inspected repository material; the accountable team is identified, but an individual must not be invented.

- RF-01: **CRITICAL / OPEN / BLOCKING**.
- Phase 2: **NOT READY**.
- Phase 3: **NOT AUTHORIZED**.
- D-014: **synthetic-only**.
- No production verifier/key, grants, migrations, deployment, merge or real student/customer data is authorized.
