# G-16 / Transfer Read-Fencing Independent Follow-up — 2026-12-11

**Status:** CRITICAL SECURITY FINDING — OPEN / BLOCKING  
**Reviewed branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Reviewed head:** `f16b1bdbad211167ca4f78e1ae53f5182a3c9d17`  
**Scope:** X-06 ownership-generation currency proof and post-cutover source-side read fencing  
**Data boundary:** D-014 synthetic-only. This is a draft-source review, not production evidence.

## 1. Finding

**CRITICAL — RF-01: Source Workspace reads are not fenced at the Control Plane ownership switch.**

The transfer contracts require the source Workspace at generation N to reject reads requiring current ownership after the Control Plane commits N→N+1, including while outbox delivery is delayed. The current Workspace draft does not enforce that property.

The source freeze is a write barrier only. It intentionally leaves reads available while a student is frozen. The counselor RLS predicate checks the active accepted counselor assignment and active membership, but does not check the transfer-freeze state, current Control Plane owner, or a fresh ownership-generation proof. The source inbox applies the permanent local fence only when the ownership-switch event is delivered and processed. Therefore, between the Control Plane cutover and successful source inbox projection, the source can remain locally frozen at generation N while former counselor read access remains possible.

This is an ownership-boundary confidentiality failure, not merely a stale UI or consistency issue.

## 2. Direct repository evidence

All paths below were inspected at the reviewed head.

1. `docs/phase2/workspace/tests/workspace_transfer_freeze_tests.sql`, FRZ-21 (around line 275): explicitly asserts that reads of a frozen student still work and states that the barrier stops writes, not visibility.
2. `docs/phase2/workspace/workspace_transfer_freeze.sql`, `student_write_barrier()` and `assert_student_not_frozen()`: freeze state is consulted by write triggers; the functions reject writes for `frozen` / `fenced` students. No equivalent read predicate is defined there.
3. `docs/phase2/workspace/workspace_counselor_rls_draft.sql`, `iso_principal_may_reach()`: RLS delegates to `counselor_may_access_student(current_principal_membership(), resolve_student_for_barrier(...))`; it does not consult `student_transfer_freezes` or verify current ownership generation.
4. `docs/phase2/workspace/workspace_counselor_scope_draft.sql`, `counselor_may_access_student()`: access is based on active accepted counselor assignment, active membership and counselor role. It does not include transfer state or Control Plane ownership currency.
5. `docs/phase2/workspace/workspace_inbox_projection.sql`, `apply_inbox_event_synthetic()`: the source enrollment is ended and the freeze is changed to `fenced` only when the source processes the ownership-switch inbox event. Production `apply_inbox_event()` still fails closed because the trusted transport is not approved.
6. `docs/phase2/transfer/TRANSFER_WORKFLOW_CONTRACT.md` §3 and §5: after the Control Plane switch, source reads requiring current ownership must fail closed; no user-supplied generation is trusted; cache use requires bounded-staleness proof.
7. `docs/phase2/transfer/CROSS_WORKSPACE_TRANSFER_SAGA_CONTRACT.md` §8–§9: source generation N must be rejected for reads, jobs, files, exports and notifications after cutover, even if outbox delivery is delayed.

The local freeze record is also not a trusted ownership proof: `freeze_student_for_transfer()` accepts a caller-supplied source generation and compares it with the local maximum enrollment generation. The function itself documents that its freeze receipt is unsigned (`signed_receipt=false`); the trusted controller/transport and Platform Security PS decisions remain open.

## 3. Impact and severity

**Severity: CRITICAL.**

If the Control Plane has already committed the new owner but the source inbox has not yet applied the switch event, a previously authorized source counselor may still read student-scoped records through the source Workspace RLS boundary. The delay is not bounded by the current draft. The same gap may affect derived read paths, reports, exports, file metadata/content authorization, notifications and worker reads unless each path independently performs a current-owner check.

The source write barrier does not mitigate disclosure. Ending the enrollment/assignment later is not an adequate cutover fence because it is asynchronous.

No claim is made that this has been exploited in production; the project remains synthetic-only and no production path is approved. The finding is about the draft architecture failing its own post-switch invariant.

## 4. Required remediation — no implementation authority implied

Platform Security and Supervisor must approve one explicit, verifiable read-fencing model before G-16 or transfer runtime can be enabled. At minimum:

- A read authorization decision must be bound to the authenticated principal, student, Workspace, current ownership generation and data-access operation.
- It must be checked at the actual database/API/file/export/notification/worker boundary, not only in the UI or a list endpoint.
- After N→N+1 commits, source generation N must be denied even when the source inbox/outbox is delayed or unavailable.
- The mechanism must fail closed when current ownership cannot be proved; stale caches and caller-supplied generation values are not proof.
- Read fencing and write fencing must use a consistent trusted ownership authority and explicit freshness semantics.
- Tests must pause/delay source inbox delivery after a committed cutover and attempt direct SELECT, guessed-ID access, list/report queries, exports, file access, notifications and worker reads as the former counselor and service roles.
- Tests must also cover CP outage, stale/expired proof, connection-pool reuse, replay, revocation, race at cutover and exact N/N+1 boundary.

### Architecture alternatives for Platform Security

A. **Online authoritative check:** each protected read obtains a current Control Plane ownership decision (or a synchronous trusted decision service) bound to the request. Strongest freshness; availability and latency depend on the authority service. Any inability to check denies the read.

B. **Signed short-lived read lease/projection:** Control Plane issues a signed, Workspace/student/generation-bound lease with a strictly bounded expiry. Source reads require a currently valid lease and fail closed at expiry. Platform Security must select the maximum staleness, revocation behavior and renewal protocol; no numeric value is assumed here. This trades bounded revocation delay for availability.

C. **No source reads during transfer / unavailable until proven current:** preserve source freeze as a deny-all read+write barrier for the transfer lifecycle, and keep source unavailable after switch until a trusted cutover proof is applied. This is safest as a temporary operational fallback but does not by itself prove a delayed-event source cannot be accessed unless the local read path is actually blocked.

**Supervisor recommendation:** A for the strict ownership invariant; B is acceptable only if Platform Security and the Product Owner explicitly accept a measured, bounded stale-read window and tests prove the bound. C is a mandatory fail-closed fallback until A or B is approved and implemented. Do not silently treat inbox delivery as synchronous.

## 5. Required closure evidence

1. Versioned Platform Security decision covering issuer, audience, claim schema, signing/key lifecycle, request binding, expiry/freshness, revocation, replay and failure behavior.
2. Actual database and service read paths enforce the approved fence; no caller-supplied generation or mutable GUC can bypass it.
3. Complete inventory of student-scoped SELECT, list, report, export, file, notification and worker paths, including indirect tables and derived projections.
4. PostgreSQL 16 negative and race tests proving former source access is denied immediately at the approved boundary after cutover while inbox delivery is deliberately withheld.
5. Exact-head CI evidence and independent review of role grants, RLS policies, SECURITY DEFINER functions, file/object storage authorization and background jobs.
6. Reconciliation updates to X-06, G-16 acceptance plan, transfer contracts, security docs and PROJECT_STATE.

## 6. Gate impact

- X-06 remains OPEN and is elevated to **CRITICAL / BLOCKING** for source-side reads.
- X-03 / PS-1..PS-8 remain open; the production signed projection/identity channel is not available.
- X-07 remains open; G-16 counters, versions, events, actors and idempotency mapping remain excluded from transfer manifests by fail-closed policy.
- G-16 remains OPEN/BLOCKING. The 299 planned acceptance IDs remain unexecuted; no G-16 executable acceptance suite is evidenced.
- Phase 2 remains **NOT READY**. Phase 3 remains **NOT AUTHORIZED**.
- D-014 synthetic-only remains mandatory.
- No production keys, grants, Runtime/Worker/Exporter authority, migration, deployment or real data are authorized.

This follow-up does not alter SQL, RLS, roles, APIs, schema, keys or runtime behavior. It records an independently observed gap and the evidence required to close it.


---

## 2026-12-11 Product Owner decision — Option A selected

The Product Owner selected **Option A: online authoritative ownership check** for every protected student-data read. The check must establish the current Control Plane owner and generation at authorization time and be bound to the protected read strongly enough to prevent a cutover/read TOCTOU gap. Local Workspace projection, delayed inbox state, caller-supplied generation, unsigned receipt, stale replica, TTL cache or cached success cannot authorize a read. If the authoritative check is unavailable, ambiguous or invalid, deny the read.

This is a product/security direction, not a concrete protocol approval. Platform Security must specify and approve consistency/serialization, caller identity, proof binding, outage behavior, complete read-path mediation, audit and operational capacity. No production implementation or grant is authorized by this decision. RF-01 remains CRITICAL/OPEN/BLOCKING until delayed-inbox and cutover-race tests cover all direct/indirect read surfaces and pass independent review.

Full decision record: `PO_DECISION_RF01_AUTHORITATIVE_ONLINE_READ_FENCE_2026-12-11.md`.
