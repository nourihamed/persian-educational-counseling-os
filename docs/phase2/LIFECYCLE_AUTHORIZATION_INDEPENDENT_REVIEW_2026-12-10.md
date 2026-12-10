# Lifecycle Authorization Independent Review — 2026-12-10

**Disposition:** SECURITY CONTAINMENT PARTIALLY ACCEPTABLE; L1 NOT APPROVED; Phase 2 NOT READY.  
**Reviewed branch head:** `eae4a884b0ea1c034dde1a0f2b5ea85071398192`  
**Scope:** Archive and Reactivation command authorization, identity binding, role grants, object authorization, audit attribution, and test fidelity.  
**Data boundary:** D-014 synthetic-only.

## Scope and evidence inspected

- `workspace_archive_transactions.sql`
- `workspace_roles_setup_draft.sql`
- `workspace_principal_assertion_draft.sql`
- `workspace_counselor_rls_draft.sql`
- `workspace_lifecycle_containment_tests.sql`
- `LIFECYCLE_TRUSTED_COMMAND_EXECUTION_DECISION_BRIEF_2026-12-10.md`
- CI run #1011 / `48601546231` on the reviewed SHA.

## Summary

The database privilege boundary is intentionally restrictive: ordinary Runtime does not receive EXECUTE on Archive/Reactivation; only a per-Workspace NOLOGIN synthetic executor does. This is safer than exposing an untrusted lifecycle command, but it does not provide a usable authenticated-user execution path. The current functions accept a caller-supplied actor membership UUID and verify only that the membership is active. The verified principal context is not compared with that argument. Consequently, the current SQL cannot be treated as a complete authenticated authorization design.

The tests establish privilege containment, not an end-to-end caller identity path. A privileged test harness or SET ROLE into the synthetic executor is not evidence that an ordinary authenticated Runtime or a future broker can safely invoke the command.

## Passed

- Archive and Reactivation are SECURITY DEFINER with a restricted search_path.
- PUBLIC execution is revoked.
- The reviewed role model confines lifecycle EXECUTE to the per-Workspace NOLOGIN synthetic executor; Runtime/Worker/Exporter are not granted that command path.
- Command logs are append-only and idempotency keys reject changed intent.
- Archive checks active membership and expected ownership generation; Reactivation checks active actor membership and requires the designated responsible counselor to be an active counselor-role member.
- Credit, capacity, enrollment, student state, assignment and audit mutations occur within the command transaction.
- Synthetic PostgreSQL tests cover containment and lifecycle/credit races.

## Findings

### CRITICAL

None newly established by this static review. This is not a production security approval.

### HIGH

**LIF-H01 — No trusted actor binding at the command boundary.**  
Both lifecycle functions accept `p_actor_membership_id` from the caller and check that it names an active Workspace membership. Neither compares it with `current_principal_membership()` or another independently verified request-bound identity. A future EXECUTE grant without first closing this gap would create actor spoofing and audit-integrity risk.  
**Required:** approved Platform Security trust design; command derives actor from a verified, Workspace-bound principal/request context and rejects mismatches. Do not solve by trusting a GUC or request parameter.

**LIF-H02 — No responsible-counselor authorization for Archive.**  
Archive checks active membership but does not establish that the actor is the responsible counselor for the target enrollment or an explicitly approved manager/delegate. The predicate must be checked against the exact target under a race-safe lock protocol.  
**Required:** Product Owner actor/manager policy plus implementation of the exact approved predicate and revocation-race tests. Until then keep Archive unavailable to Runtime.

**LIF-H03 — Reactivation authority is not a resolved policy.**  
Reactivation checks an active actor membership and separately accepts a caller-selected active counselor membership with the counselor role. It does not prove that the actor is authorized to reactivate this archived student or appoint that counselor.  
**Required:** explicit Product Owner matrix for actor classes, authority after archive, counselor assignment/consent, and manager delegation. Do not reuse Archive policy by assumption.

**LIF-H04 — No real authenticated Runtime-to-command test path.**  
Existing tests prove grants/denials and synthetic executor behavior but do not exercise an approved trusted broker or Runtime invocation with a cryptographically bound principal, exact target, command and idempotency intent.  
**Required:** tests using actual intended non-superuser login identities, no superuser role switching, and realistic connection-pool reuse/replay/revocation races.

### MEDIUM

**LIF-M01 — Actor authorization and audit attribution are separate from membership liveness.**  
An active membership test does not prove role, responsible assignment, target scope, or authorization freshness. Audit rows currently record the passed actor UUID, so spoofing would also corrupt attribution.  
**Required:** derive actor from trusted context and perform object-level authorization under the approved lock protocol before writing audit records.

**LIF-M02 — Reactivation counselor binding is only partial.**  
The function verifies the proposed counselor's active membership and counselor role, but the reviewed function does not establish the Product Owner-approved selection authority, assignment continuity, or consent semantics.  
**Required:** close PO policy and test the full allowed/denied matrix.

## Architecture and security conclusion

Do not grant Runtime EXECUTE on either lifecycle command as a shortcut. Platform Security must select and specify the trusted command execution boundary (the separate decision brief recommends evaluating a dedicated broker/executor; retaining the current disabled path is safer than a premature grant). The selected boundary must bind issuer, Workspace audience, actor, command, target, generation, request digest, nonce, expiry and replay semantics; it must also preserve revocation freshness and prohibit executor-role assumption.

The database command must independently enforce object authorization. Authentication is not authorization. Membership UUIDs supplied by callers, mutable custom GUCs, and shared service credentials are not sufficient identity proofs.

## Required changes

1. Platform Security: approve a versioned trusted execution architecture and role/session matrix; keep current containment unchanged until accepted.
2. Product Owner: decide Archive actor matrix, responsible-counselor/manager scope, Reactivation authority, and counselor appointment semantics.
3. Implement verified-principal equality and target-bound authorization only after items 1–2 are approved.
4. Add negative tests for forged actor, wrong Workspace, unrelated counselor, revoked assignment/membership, manager overreach, changed-intent replay, stale generation and pool reuse.
5. Demonstrate the actual intended login path on a clean PostgreSQL 16 database; no superuser impersonation.
6. Update the exact-head CI and obtain a fresh independent review.

## Recommendation

Maintain the current fail-closed privilege containment. L1 remains BLOCKED. No Runtime lifecycle EXECUTE, no production keys, no production path, no real student data.

**Gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.
