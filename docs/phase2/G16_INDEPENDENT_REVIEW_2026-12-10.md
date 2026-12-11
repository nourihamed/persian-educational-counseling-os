# G-16 Independent Supervisor Review — 2026-12-10

**Review target:** G-16 revision 3 design documents carried into PR #15.  
**Reviewed artifacts:** `G16_TECHNICAL_DESIGN.md`, `G16_UNRESOLVED_DECISIONS.md`, `G16_ACCEPTANCE_TEST_PLAN.md`, `PO_DECISION_G16_DAILY_ROUTINE_COUNTERS_2026-11-23.md`, current Workspace principal/role/transfer/inbox/retention drafts and the current unresolved-item register.  
**Review type:** independent static architecture/security review. No G-16 SQL implementation exists in the reviewed branch; no G-16 database test was executed.  
**Disposition:** DESIGN CONDITIONALLY ACCEPTABLE FOR CONTROLLED CONTINUATION; G-16 NOT APPROVED; Phase 2 NOT READY.  
**Data policy:** D-014 synthetic-only.

## 1. Executive summary

Revision 3 is materially stronger than the earlier design: it explicitly separates approved Product Owner semantics from proposed mechanics, states the existing-draft gaps instead of inventing trust mechanisms, defines a global lock order, records legacy lock-order exceptions, and adds ownership-generation/transfer-fencing scenarios. It correctly states that it is documentation only.

The design must not be mistaken for an implementation or for evidence that 299 planned test IDs have run. The acceptance plan explicitly says no G-16 tests have been written or executed. No G-16 tables, functions, roles, grants, API or migrations are present.

## 2. Passed

1. Approved Product Owner decisions A-01..A-20 and N-01..N-15 are indexed and kept separate from proposals and unresolved items.
2. The event-ledger model is append-only, with compensating corrections rather than mutation of prior events.
3. Actor identity is intended to come from the trusted principal boundary, not request-body identity claims.
4. Same-counter serialization, per-counter event sequence, payload fingerprinting and command-marker defense are specified as proposals with test obligations.
5. The timezone model preserves the historical timezone/local-date basis and distinguishes user-asserted `occurred_at` from server-authoritative `recorded_at`.
6. Platform-controlled units/configuration are projected read-only into Workspace databases; missing configuration fails closed.
7. Archive is terminal and does not provide a reactivation path, consistent with the approved decision.
8. The design explicitly identifies and does not claim to fix the separate `WS-AUTHZ-RACE-01` PlanItem finding.
9. R-ORD-1 is split into anchor/order requirements; combined `FOR UPDATE OF e,s` statements are not falsely treated as proof of student-first order.
10. Ownership-generation gaps are explicit; the design does not trust a caller-supplied generation or claim the local projection alone proves current Control Plane ownership.

## 3. Findings

### HIGH — G16-H01: Transfer ownership currency and post-switch read fencing are not proven

Sections 26.2–26.5 explicitly establish that a Workspace may remain locally unfrozen after the Control Plane has switched ownership; no command-level currency proof exists; the production-intended inbox cannot apply the switch; and RLS does not consult transfer freeze/fence state for reads. The source-freeze-before-switch ordering is a Control Plane contract premise, not proof available from the Workspace artifacts reviewed.

**Risk:** a delayed source command or read after cutover could be accepted if the source was never durably frozen or if the cutover ordering/receipt validation is violated. This is a tenant ownership boundary risk.

**Required gate:** X-06 must be resolved by Platform Security/Supervisor with a verified current-generation proof or an explicitly bounded, evidenced freeze-before-switch protocol; read fencing must be covered by the transfer architecture. X-07 must decide whether G-16 counters/events transfer and how actor/idempotency continuity is handled. Until then, G-16 runtime writes and reads that could expose transferred student data must remain disabled/fail-closed. No caller-supplied generation is an acceptable substitute.

### HIGH — G16-H02: Platform projection channel and production principal verification do not exist

X-03 remains open; the design says projection tables are empty and event commands must fail closed until a verified, versioned one-way Platform-to-Workspace channel exists. PS-1..PS-8 / production principal verifier and key management remain Platform Security dependencies. Existing principal and projector mechanisms are draft/synthetic-only.

**Required gate:** no production command, projector, key, or application grant until Platform Security supplies a reviewed trust protocol, issuer/key lifecycle, audience/Workspace binding, freshness/replay controls, revocation behavior, audit evidence and exact-head negative tests.

### HIGH — G16-H03: No implementation or G-16 test evidence exists

The acceptance plan lists 299 planned IDs, but expressly states no test has been written or run. The SQL schema, functions, roles, grants, RLS integration, transfer fencing, retention registration and API are design-only. Earlier CI runs on other branches/SHAs do not validate G-16.

**Required gate:** implement only after product/security decisions and dependency gates are resolved; then add executable PostgreSQL 16 tests, run the exact final commit in CI, and independently inspect the SQL and grant/RLS catalog. Do not convert planned test-ID counts into a pass claim.

### MEDIUM — G16-M01: Product semantics and configuration decisions remain open

The decision register still requires PO approval/clarification for X-01, U-01..U-10, X-02, X-04, X-05 and X-07, including aggregation bucket, numeric precision/bounds, target versioning, correction semantics, unit retirement, configuration behavior, clock skew, DST/midnight rules, counter administration, enrollment-state authority and transfer-manifest treatment. X-06 is a Platform Security/Supervisor gate, not a PO decision. U-11 is different: the design recommends no stored aggregate for v1 (Option A), which needs no PO decision; PO approval is needed only if an eventually consistent value is presented as authoritative. The recommendations in the design are explicitly not decisions.

**Required gate:** obtain explicit PO decisions for items marked PO approval required; preserve no-default/fail-closed behavior until decisions and operational configuration are recorded. Do not implement recommendations as if approved.

### MEDIUM — G16-M02: Existing lock-order exceptions are not closed

LE-1 (`archive_student_enrollment`) and LE-2 (`activate_student_enrollment_synthetic`) use combined student/enrollment locking whose internal acquisition order is not established; LE-3 (`activate_student_enrollment`) locks Enrollment before Student, although its resolver currently always raises. The design correctly treats these as exceptions, not conformance.

**Required gate:** remediate LE-3 before the resolver can return; remediate LE-1/LE-2 or obtain explicit Supervisor acceptance with defined deadlock retry semantics and measured interleavings. Verify role grants and exact-head tests. This review does not accept the exceptions.

### MEDIUM — G16-M03: The unresolved register and companion artifacts need a single current-state reconciliation

The G-16 design itself says revision 3 is not implemented. Ensure the main unresolved-item register, JSON register, gap matrix, exit criteria and project state all state the same current facts: G-16 design-only; X-03/X-06/X-07 unresolved; LE-1..LE-3 not all closed; 299 tests planned, zero executed. Do not allow older status rows or CI evidence from unrelated SHAs to imply G-16 acceptance.

## 4. Architecture / Database / API

- Architecture: the Workspace/Platform split is coherent as a proposed design, but the projection channel and ownership proof are hard dependencies.
- Database: composite ownership FKs, immutable ledger, finite numeric domains, uniqueness, lock anchors and append-only triggers are directionally sound. They remain specifications, not verified DDL.
- API: identity is excluded from request payloads and decimal/timestamp formats are specified. Transport mapping, rate limiting, object-level 404 behavior and API tests remain later-phase work.
- Multi-tenancy: student ownership and transfer state are the highest-risk boundary; X-06/X-07 must remain blocking.
- Security: synthetic-only containment is mandatory; no production key, Runtime EXECUTE, or projector write grant.
- Testing: 299 planned IDs are not executed tests. Exact-head PostgreSQL 16 evidence is required after implementation.
- Documentation: the approved/proposed/open labels are useful; reconcile the project-wide status records before any gate review.

## 5. Required changes

1. Record this review and G16-H01..H03 / G16-M01..M03 in `UNRESOLVED_ITEM_REGISTER.md`, `unresolved_items.json`, `PHASE2_GAP_MATRIX.md` and `PHASE2_EXIT_CRITERIA.md`.
2. Keep G-16 explicitly DESIGN ONLY / NOT APPROVED; no SQL, migrations, runtime grants or production keys.
3. Obtain Platform Security resolution for X-03, X-06 and principal verification; keep X-07 transfer manifest decision open until approved.
4. Obtain the Product Owner decisions required by `G16_UNRESOLVED_DECISIONS.md`; do not adopt recommendations silently.
5. Keep LE-1..LE-3 and `WS-AUTHZ-RACE-01` separately tracked with their stated containment.
6. Only after the above, prepare a bounded implementation plan and executable PostgreSQL 16 acceptance suite.

## 6. Gate recommendation

**G-16:** DESIGN CONDITIONALLY ACCEPTABLE FOR CONTINUED DOCUMENTATION/DECISION WORK; NOT APPROVED FOR IMPLEMENTATION OR RUNTIME.  
**Phase 2:** NOT READY.  
**Phase 3:** NOT AUTHORIZED.  
**Production / real student data:** NOT AUTHORIZED; D-014 synthetic-only remains in force.


## 7. Decision-scope clarification — 2026-12-10

The companion decision register contains U-01 through U-11 and X-01 through X-07. U-11 (aggregate caching/read consistency) does not block v1 if the design's recommended no-stored-aggregate Option A is used; Product Owner approval is required only if an eventually consistent value is presented as authoritative. X-06 remains Platform Security/Supervisor-owned, while X-07 requires PO + Platform Security decision. This clarification does not change the G-16 gate.


---

## 8. Independent follow-up — lock-order finding disposition (2026-12-11)

The 2026-12-10 review's G16-M02 text is stale for the current PR #15 source. A source and exact-head CI reinspection is recorded in `G16_LOCK_ORDER_REVIEW_FOLLOWUP_2026-12-11.md`.

- LE-1 archive and LE-2 synthetic activation now acquire Student `FOR UPDATE` before Enrollment `FOR UPDATE` in separate statements.
- LE-3 activation wrapper uses an unlocked identity read and reaches the still-fail-closed entitlement resolver without pre-locking Enrollment.
- Actions run #1126, exact SHA `67db835b7f3279196264bbb317bcc5c6e300de5b`, passed the dedicated lock-order step. Job log explicitly reports PASS for WS-ACT-RACE-01 and LE-1, LE-2 and LE-3.
- The same exact-head run completed the lifecycle containment and role privilege tests. Archive/activation command EXECUTE remains restricted to the per-Workspace NOLOGIN synthetic executor in the draft roles setup; Runtime/Worker/Exporter do not gain production execution authority.

**Revised disposition:** G16-M02 is **CLOSED for LE-1..LE-3 remediation and the named synthetic test scope only**. This does not certify every R-ORD-1..4 obligation or every Workspace command. LE-3's resolver remains deliberately fail-closed under OQ-CRD-3; no successful entitlement activation is accepted.

All other findings remain:
- G16-H01 OPEN/HIGH: X-06 ownership-generation currency proof and post-switch Read Fencing; X-07 transfer and actor/idempotency mapping.
- G16-H02 OPEN/HIGH: X-03 and PS-1..PS-8 production principal/projection trust.
- G16-H03 OPEN/HIGH: 299 planned G-16 acceptance IDs, zero executable G-16 tests and no G-16 implementation.
- G16-M01 OPEN: unresolved product/technical details not covered by the explicit PO decision record.
- WS-AUTHZ-RACE-01 remains a separate item.

**G-16 gate remains:** DESIGN ONLY / NOT APPROVED FOR IMPLEMENTATION OR RUNTIME. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
