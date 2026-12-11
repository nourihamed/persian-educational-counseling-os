# RF-01 Independent Source Review — Confirmed Read-Fence Gap

**Date:** 2026-12-11  
**Severity:** CRITICAL / OPEN / BLOCKING  
**Reviewed branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Reviewed PR:** #15 (Draft / Open / Unmerged)  
**Review type:** Static source/contract inspection; no production exploit claim and no fresh database execution in this review  
**Data boundary:** D-014 synthetic-only

## 1. Finding

**RF01-SRC-01 — Local counselor RLS authorization is not bound to current Control Plane ownership generation.**

The current Workspace counselor predicate authorizes a counselor when it finds an active, accepted counselor assignment and active membership with the counselor role. It does not consult the Control Plane, validate a current ownership-generation proof, or require the local enrollment generation to be current at the read authorization boundary.

The transfer inbox later ends the source enrollment and active assignments and advances the local generation. Until that event is received and applied, the source Workspace's local projection may remain stale. The RLS predicate can therefore continue to authorize the former counselor during that interval.

This is the precise stale-projection gap RF-01 was raised to prevent.

## 2. Source evidence

### 2.1 Counselor authorization predicate

File: `docs/phase2/workspace/workspace_counselor_scope_draft.sql`, lines 60–76.

The function `counselor_may_access_student(p_membership, p_student)` joins:
- `counselor_assignments`;
- `enrollments`;
- `workspace_memberships`;
- `membership_roles`.

Its predicates require:
- matching counselor membership and student;
- `ca.state = 'active'`;
- `ca.accepted_at IS NOT NULL`;
- `m.status = 'active'`;
- role `counselor`.

It does **not** check:
- Control Plane current owner;
- Control Plane ownership generation;
- a proof bound to this read;
- a locally projected generation against an authoritative current generation;
- any transfer cutover marker that is authoritative before inbox delivery.

### 2.2 RLS enforcement

File: `docs/phase2/workspace/workspace_counselor_rls_draft.sql`, lines 50–74.

`iso_principal_may_reach` delegates to `counselor_may_access_student(current_principal_membership(), ...)`. The generated restrictive RLS policy uses this function for student-scoped tables.

This correctly binds the ordinary counselor check to the verified Workspace principal and row's student owner. However, the predicate's underlying ownership decision remains Workspace-local and assignment-based. RLS does not itself establish current global ownership.

### 2.3 Freeze is a write barrier, not a read fence

File: `docs/phase2/workspace/workspace_transfer_freeze.sql`, lines 124–158.

`assert_student_not_frozen` checks the freeze table from the write barrier. It is called by guarded write paths. It is not part of `counselor_may_access_student` or `iso_principal_may_reach`.

### 2.4 Delayed inbox updates the local projection

File: `docs/phase2/workspace/workspace_inbox_projection.sql`, lines 135–199.

On a source-side ownership event, the inbox consumer later:
- updates local `enrollments.ownership_generation`;
- ends the enrollment;
- ends active counselor assignments;
- marks the freeze `fenced`.

The Workspace file itself states that the Workspace database does not hold global ownership authority and that the inbox is not a distributed transaction with the Control Plane. Until this consumer applies the event, the old local assignment can remain active.

### 2.5 Existing test explicitly demonstrates visibility during freeze

File: `docs/phase2/workspace/tests/workspace_transfer_freeze_tests.sql`, lines 268–280.

FRZ-21 explicitly passes when reads of a frozen student's `students` and `enrollments` rows still work. Its NOTICE says the barrier stops writes, not visibility.

That behavior is not a regression in the freeze test: it is an explicit statement of the current contract. It does, however, confirm that freeze cannot satisfy RF-01.

## 3. Impact and classification

**Severity: CRITICAL.**

After Control Plane ownership changes from Workspace A to Workspace B, Workspace A may continue authorizing the former counselor through local RLS while its inbox projection is delayed. This violates the required immediate source read revocation invariant.

No claim is made that an external attacker exploited this. The concern is an architectural authorization gap in the current draft.

## 4. What is and is not established

Established by static inspection:
- ordinary Workspace principal binding exists in the counselor RLS path;
- student-level active-assignment scoping exists;
- transfer freeze guards writes;
- delayed inbox application ends the local source assignment;
- FRZ-21 intentionally allows reads while frozen.

Not established:
- online authoritative Control Plane ownership validation;
- proof-to-read binding or a serialization guarantee against cutover/read TOCTOU;
- complete mediation of API, exports, files, notifications, workers and internal service paths;
- a deterministic test proving source reads deny after authoritative cutover while inbox delivery is withheld;
- any production-safe protocol or implementation.

This review did not execute PostgreSQL tests or inspect deployed infrastructure. No production deployment is claimed.

## 5. Required remediation sequence

1. Platform Security must complete and approve the RF-01 design matrix and companion acceptance checklist. It must state the exact cutover linearization point and how authorization is serialized with protected-data release.
2. Keep the current counselor RLS predicate as an ordinary object-level authorization layer; do not mistake it for global ownership authority.
3. Add the approved authoritative read-fence enforcement to every protected read surface. Do not rely on local inbox, local freeze, local generation, TTL cache, stale replica or caller-supplied generation as proof.
4. Add a deterministic test that commits Control Plane A→B, withholds the source inbox, then proves every source read surface fails closed. Include cutover/read race orderings and indirect paths.
5. Verify the destination remains denied until its authoritative activation is established, and then still applies ordinary membership/assignment/student-scope checks.
6. Obtain exact-head PostgreSQL 16 and service integration CI, followed by independent Supervisor review of RLS, grants, functions and bypass paths.

No protocol, key, grant, migration, production runtime, deployment or real-data work is authorized by this report.

## 6. Gate

- RF01-SRC-01: **CRITICAL / OPEN / BLOCKING**.
- RF-01: **CRITICAL / OPEN / BLOCKING**.
- G-16 / X-07: separate, still open.
- Phase 2: **NOT READY**.
- Phase 3: **NOT AUTHORIZED**.
- D-014: synthetic-only.
- PR #15 must remain Open / Draft / Unmerged.
