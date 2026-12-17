# G17-M01 — Five-Family Provenance Product Owner Decisions (2026-12-17)

**Authority:** Product Owner's explicit final approval of all nine decisions on 2026-12-17 (Option A: approve the complete consolidated set).
**Status:** PRODUCT POLICY DECIDED; implementation/security acceptance OPEN.
**Scope:** StudySession, TestAttempt, ExamResult, Review, ClassSessionAttendance, and the four cross-family policies.
**Boundary:** This decision record does not authorize application DML, schema changes, migrations, production keys, deployment, external integrations, or real student/customer data. D-014 synthetic-only remains binding.

## 1. Per-family originator and provenance policy

1. **StudySession — A3:** The student is the performer; the authenticated person entering the record is separately attributed as recorder. Performer and recorder are distinct roles and must not be conflated.
2. **TestAttempt — B1:** Only the authenticated student may originate an attempt for themselves. The counselor may view and analyze it but may not create an attempt on the student's behalf. Offline/counselor-entered results, if later required, need a distinct command and policy.
3. **ExamResult — C4:** No actor attribution or application write authority for ExamResult in MVP. Preserve unknown provenance; keep writes fail-closed.
4. **Review — D3:** Student completion acknowledgement and counselor review are separate typed actions/events. Neither overwrites the other. This does not alter the previously approved Review status contract or imply a new state.
5. **ClassSessionAttendance — E2:** Student self-check-in is allowed as a claim of attendance; counselor/instructor verification is a separate actor/event. Self-check-in alone is not verified attendance. The verifier must have an explicitly authorized role; this choice does not itself define or grant instructor authority.

## 2. Cross-family policy

6. **Correction policy — A:** Corrections are not available in MVP for these five families. Recorded source events cannot be edited, deleted, or overwritten through an application correction path. Correction capability is deferred until a separately reviewed policy and trusted command implementation exist.
7. **Historical actor visibility after counselor transfer — A:** Preserve historical attribution in a separately protected and audited provenance view. The destination counselor must not see the former counselor's identity. This is consistent with the previously approved transfer-confidentiality direction; no identity erasure or relabeling is permitted.
8. **Historical backfill — A:** Never infer or backfill missing historical actors. Unknown actor fields remain NULL. No inference from creator, current counselor, database role, timestamp, or technical executor.
9. **External/automated sources — Product Owner clarification:** External integrations, Telegram bots, Workers, and automated sources are prohibited from originating these writes in MVP. In later versions, integrations may be considered only through approved, authenticated, narrowly scoped APIs with a distinct integration principal, explicit source/evidence attribution, auditability, tenant/student/object authorization, replay protection, and Platform Security approval. No direct database access or direct table writes. Each integration remains disabled until its own contract and tests are approved.

## 3. Binding security invariants and non-authorizations

- Actor identity must come from a Platform Security-approved verified principal; never trust caller-supplied membership IDs as proof.
- Bind authorization to the exact student, Workspace, object, command and current ownership/authority at execution/serialization time.
- Authorization must precede idempotency replay disclosure.
- Keep business actor distinct from technical executor.
- Enforce same-student and same-Workspace relational constraints for provenance references.
- All direct and indirect reads remain subject to RF-01 protected-read controls.
- Parent/guardian and Worker/system have no G-17 state-changing authority in MVP.
- Application DML remains denied on these source families until approved authority contracts and trusted principal commands exist.
- Later API integrations require a separate Product Owner/Platform Security approval per integration; this document is not advance approval to build or enable them.

## 4. Gate and evidence status

These nine decisions close the Product Owner policy-selection portion of G17-M01 only. They do **not** close G17-M01 implementation/evidence acceptance. Required work includes per-family command contracts, provenance schema/constraints, trusted-principal binding, protected reads, API/service authorization, negative and concurrency tests, and independent review. E2 additionally requires an explicitly authorized verifier role and abuse controls before self-check-in can be treated as verified attendance.

RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL / OPEN / BLOCKING. WS-ISO-01 production principal trust remains open. Phase 2 remains NOT READY; Phase 3 remains NOT AUTHORIZED. D-014 synthetic-only. PR #15 remains Draft / unmerged; no main-branch change.
