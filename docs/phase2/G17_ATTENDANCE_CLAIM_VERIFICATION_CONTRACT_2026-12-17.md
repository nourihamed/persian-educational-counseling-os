# G17-M01 — ClassSessionAttendance claim/verification contract (MVP)

Date: 2026-12-17
Status: DESIGN CONTRACT ONLY — NOT IMPLEMENTED / NOT APPROVED FOR RUNTIME WRITES
Decision owner: Product Owner (verifier policy A, 2026-12-17)
Security dependencies: Platform Security; RF-01; LIFECYCLE-ACTOR-01

## 1. Approved policy

For MVP, the only verifier is the **currently responsible counselor for the exact student**.
- Student may submit a self-check-in claim only for their own authenticated identity and an eligible session in which they are a participant.
- A claim is not verified attendance and must never be projected as confirmed attendance.
- Only the currently responsible counselor may create a separate verification event for that exact student/session/claim.
- Other counselors, instructors, parents/guardians, Workers, system actors and integrations are denied.
- classes.instructor_label is display text only. It is not a principal, membership, assignment or authorization grant.
- A future instructor-verification role requires a new Product Owner decision and Platform Security review.

## 2. Current schema gap

The current draft has class_session_participants.attendance with values expected | attended | absent | excused and recorded_at. It does not encode who submitted a student claim, a claim timestamp distinct from verification, who verified, verified-principal source, claim-to-verification relationship, separate event history or idempotency/replay identity. The existing Progress projection reads this single attendance value. It must not treat a student claim as verified attendance. The current row cannot safely encode both actions.

## 3. Logical event model (proposal, not migration approval)

Represent the two facts separately. Exact table names and physical normalization remain subject to SQL review.

### AttendanceClaim
- immutable claim identifier;
- Workspace and student identity;
- class-session identity (and class identity where needed for composite FK enforcement);
- claim kind/status vocabulary defined by product policy (do not infer attended/absent from a check-in);
- claimed_by derived from the verified student principal, never caller-supplied;
- claimed_at from trusted server time;
- idempotency key scoped to authenticated student + session + command version;
- source/evidence metadata limited to approved MVP fields.

### AttendanceVerification
- immutable verification identifier;
- reference to exactly one claim;
- Workspace/student/session copied or derivable with same-student/same-Workspace/same-session relational constraints;
- decision value from an explicit controlled vocabulary (do not invent status transitions from the legacy enum);
- verified_by derived from the verified principal and current responsible-counselor relationship;
- verified_at from trusted server time;
- mandatory reference to the claim and idempotency identity;
- no client-supplied actor or verification timestamp.

Corrections are not authorized by G17-M01 in MVP. A wrong claim or verification must not be overwritten or silently deleted. Any later correction policy requires a separate Product Owner decision for this family.

## 4. Command contracts

### 4.1 Student self-check-in
1. Resolve the caller from the Platform-Security-approved verified principal.
2. Resolve the student's current authorized Workspace membership; do not accept membership/student IDs as proof of identity.
3. Validate that the exact session exists and the student is an eligible participant under the approved participation rule.
4. Apply configured session-window and anti-abuse policy; this contract does not invent the window duration.
5. Create one immutable claim; duplicate idempotency replay returns the original claim only after authorization is rechecked.
6. Do not update legacy attendance to attended and do not emit confirmed-attendance Progress facts.

### 4.2 Counselor verification
1. Resolve caller from verified principal.
2. In the same transaction/serialization boundary, lock or otherwise serialize against student ownership/responsibility transfer using a lock order consistent with the approved student-first lifecycle protocol.
3. Re-read current responsible counselor and membership state after acquiring the serialization guard.
4. Require caller to be that currently responsible counselor for the exact student at command time.
5. Validate claim, student, Workspace and session linkage; reject mismatches and already-finalized/replayed conflicting decisions.
6. Create a separate immutable verification event and audit record atomically.
7. Only the verification event may feed a confirmed-attendance projection.
8. Idempotency replay must re-check caller authorization before disclosing the prior result.

No direct table DML or untrusted client actor fields may bypass these commands. Until Platform Security approves the trusted-principal boundary and RF-01/LIFECYCLE-ACTOR-01 are closed, both commands remain disabled for application roles.

## 5. Transfer race and freshness requirements

The ownership check must be serialized with transfer/reassignment. A counselor who is no longer responsible when the verification command commits must not create a verification event, even if they were responsible when the student made the claim or when the request first arrived.

Test both transaction orders: verification obtains the student/ownership serialization guard first and transfer waits; or transfer commits first and former counselor verification is denied. Also test revocation during request processing, stale membership, concurrent duplicate verification, and replay after transfer. Do not add a new lock order that conflicts with the existing Student-first activation/archive/transfer protocol.

## 6. Required acceptance tests

| ID | Scenario | Expected |
|---|---|---|
| ATT-CLM-01 | Authenticated student claims own eligible session | One claim created; not confirmed attendance |
| ATT-CLM-02 | Student claims another student's session | Denied; no row |
| ATT-CLM-03 | Student not a participant / wrong class-session pair | Denied; no row |
| ATT-CLM-04 | Forged membership/student/actor fields | Rejected; principal-derived identity only |
| ATT-CLM-05 | Duplicate same idempotency key | Original claim returned after auth recheck; no duplicate |
| ATT-CLM-06 | Reuse key with different session/payload | Conflict; no mutation |
| ATT-VER-01 | Current responsible counselor verifies exact claim | Separate verification event created |
| ATT-VER-02 | Different counselor in same Workspace verifies | Denied |
| ATT-VER-03 | Counselor from another Workspace verifies | Denied |
| ATT-VER-04 | Former counselor verifies after transfer | Denied |
| ATT-VER-05 | Instructor named in instructor_label verifies | Denied |
| ATT-VER-06 | Parent, Worker, system or integration attempts verification | Denied |
| ATT-VER-07 | Claim belongs to another student/session/Workspace | Denied |
| ATT-VER-08 | Conflicting second verification | Deterministic conflict; immutable first event preserved |
| ATT-RACE-01 | Verification races with counselor transfer | Serialized current-responsibility invariant |
| ATT-RACE-02 | Membership revoked during command | Denied if no longer authorized at serialization/commit boundary |
| ATT-RACE-03 | Concurrent duplicate verification | Exactly one effective event; deterministic idempotent result |
| ATT-RACE-04 | Replay old verification key after transfer | Re-check authorization before result disclosure |
| ATT-READ-01 | Progress reads claim without verification | Not shown as confirmed attendance |
| ATT-READ-02 | Progress reads verified claim | Confirmed fact references verification event |
| ATT-READ-03 | Direct Runtime/Worker/Exporter DML | Denied |
| ATT-ABUSE-01 | Check-in outside configured session window | Denied according to configured policy |
| ATT-ABUSE-02 | Repeated/remote/session-token abuse | Controlled by approved anti-abuse policy; no guessed numeric thresholds |

All tests must include wrong-tenant/student negative assertions and run against disposable synthetic PostgreSQL data. Positive tests require test-only verified-principal fixtures; they do not prove production identity trust.

## 7. Progress/read-model rule

Until claim and verification are represented independently, the legacy class_session_participants.attendance value must not be populated from self-check-in. A future typed Progress fact must distinguish claim submitted (not confirmed attendance), counselor verification (confirmed decision), and unknown historical actor (NULL; never infer). Any projection must retain source-event references and be protected by the same student/Workspace read authorization. No new read path is authorized by this design.

## 8. Open dependencies and gate

- Platform Security approval of principal verification, revocation freshness and service/DB trust boundary.
- RF-01 protected-read mediation and LIFECYCLE-ACTOR-01 actor/object authorization remain CRITICAL/OPEN/BLOCKING.
- Anti-abuse values (window, rate limits, remote/session proof) require explicit product/security specification.
- SQL constraints, RLS, least-privilege grants, atomic command implementation and exact-head CI remain unimplemented/unverified.
- PR #15 ancestry/mergeability remains a separate integration risk.

**No migration, schema change, application DML, grant change, production key/verifier, deployment, merge or real-data use is authorized.** D-014 synthetic-only. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.