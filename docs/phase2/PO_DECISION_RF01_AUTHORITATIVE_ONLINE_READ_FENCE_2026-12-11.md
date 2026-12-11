# Product Owner Decision — RF-01 Authoritative Online Read Fence

**Decision ID:** PO-RF-01-2026-12-11  
**Date:** 2026-12-11  
**Decision owner:** Product Owner  
**Status:** PRODUCT OPTION SELECTED — PLATFORM SECURITY DESIGN/APPROVAL AND IMPLEMENTATION EVIDENCE STILL REQUIRED  
**Scope:** G-16 / X-06 / RF-01 post-cutover source-side read fencing  
**Repository state:** PR #15, synthetic-only; this decision does not authorize production deployment or real student data.

## 1. Decision

The Product Owner selects **Option A — an online authoritative ownership check** for every protected student-data read.

The authorization decision must establish the student's current owner and ownership generation from an authoritative Control Plane source at the time the protected read is authorized. A stale Workspace-local enrollment projection, delayed inbox state, caller-supplied generation, unsigned freeze receipt, cached ownership result, or previously accepted assignment alone is not sufficient proof of current ownership.

This is the selected product/security direction. It is **not** approval of a particular protocol, database topology, API, key design, SQL/RLS implementation, or production deployment. Platform Security must design and approve the concrete mechanism before implementation.

## 2. Required security properties for Platform Security design

1. **Authoritative source:** Define the single authoritative Control Plane ownership record and generation, including how transfer cutover changes it.
2. **Freshness / consistency:** The check must have consistency semantics strong enough to guarantee that after the Control Plane commits generation N→N+1, the source Workspace cannot authorize a new protected read using generation N. Eventual consistency, stale replicas, TTL caches and inbox-delivery timing must not weaken this invariant.
3. **TOCTOU control:** Define how the ownership check is bound to the protected data read so ownership cannot change between check and data release in a way that permits a post-cutover source read. Specify transaction, fencing token, serialization, or equivalent proof.
4. **Fail-closed behavior:** If the authoritative check is unavailable, times out, is ambiguous, has an invalid response, or cannot establish current owner/generation, deny the protected read. Do not silently fall back to local projection or cached success.
5. **Complete mediation:** Apply the same current-owner check to direct row reads, guessed identifiers, joins, list/search/count/pagination, dashboards, reports, exports, file metadata/content and signed-URL issuance, notifications/recipient resolution, background jobs, scheduled tasks, bulk operations and internal service paths.
6. **Tenant/object scope:** Verify both current Workspace ownership and the authenticated principal's permitted student/object scope. Ownership proof does not replace counselor/student authorization.
7. **Replay and binding:** Bind every proof/response to the expected student, source/destination Workspace, ownership generation, request audience/purpose and bounded request context. Reject mismatches and replay where relevant.
8. **Auditability:** Record decision outcome, generation, request/correlation ID, caller/service identity and failure category without logging secrets or sensitive student payloads.
9. **Operational safety:** Define availability, latency, capacity, rate limiting, outage behavior, monitoring and recovery. Performance optimization must preserve the no-stale-read invariant; any cache or batch mechanism requires separate explicit security proof and approval.
10. **Negative controls:** Prove that delayed inbox delivery, stale local state, guessed IDs, pooled DB connections, stale/invalid proof, service impersonation and Control Plane outage cannot enable source reads after cutover.

## 3. Required acceptance evidence

Platform Security and implementation must provide:

- An approved threat model and protocol/design decision, including exact trust boundaries and identity of each caller.
- A complete inventory of all student-data read paths and enforcement points.
- PostgreSQL 16 and service/integration tests that commit Control Plane N→N+1 while withholding source inbox delivery, then prove every source read path denies access.
- A race test that overlaps cutover and protected read and demonstrates the approved serialization/fencing guarantee.
- Tests for Control Plane timeout/outage, stale replica/result, malformed or mismatched ownership proof, wrong Workspace/student/generation/audience, replay, connection pooling and all list/report/export/file/notification/worker surfaces.
- Positive tests proving the destination Workspace can read only after its own ownership activation is authoritatively established.
- Exact-head CI evidence and independent Supervisor review of SQL/RLS/grants, API/service enforcement and indirect read paths.

The proposed RF-READ-01..10 acceptance cases remain requirements to be made executable; they are not considered passed by the existing run #1147.

## 4. Explicit non-decisions and limits

This decision does not:
- select a wire format, signature algorithm, key registry, key lifecycle, mTLS/CA model or verifier topology (PS-1..PS-8 remain owned by Platform Security/Product Owner as previously assigned);
- authorize production keys, grants, Runtime/Worker read paths, migrations, deployment or real data;
- approve caching, bounded-staleness leases or a local-projection fallback;
- resolve X-07 G-16 transfer-data disposition;
- close RF-01 until the design is approved, implemented, tested and independently reviewed.

## 5. Gate effect

RF-01 remains **CRITICAL / OPEN / BLOCKING** until all required design and acceptance evidence is independently verified. G-16 remains OPEN/BLOCKING. Phase 2 remains NOT READY; Phase 3 remains NOT AUTHORIZED. D-014 synthetic-only remains in force.

## 6. Decision rationale

A student transfer is an ownership/confidentiality boundary. The source must stop authorizing reads at the authoritative cutover, not when an asynchronous local projection eventually catches up. The online authoritative check is selected because it directly addresses that invariant without accepting a defined stale-read window. Its latency, availability and capacity costs must be engineered and measured rather than hidden by weakening the security property.
