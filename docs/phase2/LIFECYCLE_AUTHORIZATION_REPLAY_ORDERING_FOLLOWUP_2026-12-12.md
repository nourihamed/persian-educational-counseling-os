# Lifecycle Authorization Follow-up — Principal Binding, Replay Ordering and Object Scope

**Date:** 2026-12-12  
**Review branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Reviewed PR:** #15  
**Review type:** Static source review of lifecycle command bodies, principal assertion helpers, role bootstrap and containment tests.  
**Data boundary:** D-014 synthetic-only. No production execution or exploit is claimed.

## 1. Disposition

`LIFECYCLE-ACTOR-01` remains **CRITICAL / OPEN / BLOCKING**.

The current NOLOGIN `*_synth_exec` execution containment is a necessary barrier and remains in place. It does not make the command bodies ready for a future trusted executor. This follow-up identifies a further command-ordering requirement: authorization must precede idempotent replay disclosure/return.

No SQL, grants, schema, API or runtime behavior is changed by this review.

## 2. Confirmed source findings

### 2.1 Principal helper exists but lifecycle commands do not consume it

`workspace_principal_assertion_draft.sql` defines `establish_principal(text,text)`, `current_principal_membership()`, and `current_principal_student()`. The current-principal helper is scoped to the same backend, transaction and `session_user`, and returns NULL unless synthetic-test verification mode is enabled.

However, the reviewed bodies of `archive_student_enrollment` and `reactivate_student_enrollment` accept `p_actor_membership_id` as a function argument and do not compare it to `current_principal_membership()`. A caller-supplied UUID is therefore still the recorded business actor inside these draft command bodies.

### 2.2 Archive does not establish responsible-counselor authorization

Archive checks that the supplied actor membership is active. The reviewed body does not require the actor to hold the counselor role or to be the responsible counselor for the target student/enrollment. Active membership is not sufficient business authorization.

### 2.3 Reactivation actor authority is unresolved and not enforced

Reactivation checks that the supplied actor membership is active. It validates that the *proposed responsible counselor* is active and has the counselor role, but that is not proof that the requesting actor is authorized to reactivate the student. The Product Owner authority rule for reactivation remains unresolved. Keep the command fail-closed.

### 2.4 Idempotent replay precedes actor authorization

- Archive validates non-null arguments, reads `archive_command_log` by idempotency key, compares caller-supplied fields, and returns the original enrollment ID before it loads/locks the student and before it checks that the supplied actor membership is active.
- Reactivation locks the student, reads `reactivation_command_log`, compares caller-supplied fields, and returns the original enrollment ID before it checks actor membership status or validates the proposed counselor role.

Consequently, a future executor-enabled command could return an object identifier/outcome for a prior command without re-evaluating the current caller's verified identity and object-level authority. A matching idempotency key is a replay-safety mechanism, not an authorization credential. Current Runtime/Worker/Exporter cannot execute these functions under the existing ACL; this is a future-boundary design defect, not a claim of a currently reachable Runtime exploit.

## 3. Required command ordering for any future enablement

The exact implementation is for Platform Security and the command designer, but the security invariant is mandatory:

1. Verify the signed principal assertion inside the approved trusted boundary and bind it to the actual executor session/transaction.
2. Derive the business actor from the verified principal context. Do not accept a caller-selected actor UUID as authority.
3. Resolve the target object and its immutable Workspace/student relationship.
4. Acquire the documented authorization/ownership/assignment locks or otherwise establish a race-safe serialization point.
5. Check current actor status, role, responsible-counselor or other explicitly approved object-level authority, target Workspace/student scope, lifecycle state and expected generation.
6. Only then resolve the idempotency key. A replay must be bound to the authenticated actor, command, target and canonical request digest; changed intent must be rejected.
7. Return only the result that the currently authorized caller is permitted to know. If authorization has been revoked, the replay must not disclose a protected object identifier or prior result.
8. For a new command, perform the state transition, ledger/capacity effects, immutable command/event record and audit record atomically.

The ordering must be specified for concurrent membership/assignment revocation and ownership transfer. Do not rely on a pre-transaction authorization check or stale local projection.

## 4. Required regression tests before any command grant

| ID | Test | Expected |
|---|---|---|
| LIF-AUTH-01 | Supplied actor differs from verified principal | Reject; no mutation |
| LIF-AUTH-02 | No verified principal context | Reject closed |
| LIF-AUTH-03 | Principal belongs to another Workspace | Reject; no object disclosure |
| LIF-AUTH-04 | Active non-counselor requests Archive | Reject |
| LIF-AUTH-05 | Active counselor is not responsible for target | Reject |
| LIF-AUTH-06 | Membership or responsible assignment revoked before command authorization point | Reject |
| LIF-AUTH-07 | Revocation races with command | Serialize deterministically; no stale authorization |
| LIF-REPLAY-01 | Same authorized actor retries identical command | Return original outcome; no duplicate effects |
| LIF-REPLAY-02 | Different principal retries an existing key | Reject without returning protected object ID/outcome |
| LIF-REPLAY-03 | Same key, changed actor/target/generation/reason/counselor/digest | Reject |
| LIF-REPLAY-04 | Previously authorized actor is now revoked and retries | Deny protected replay result |
| LIF-REPLAY-05 | Replay races with revocation or ownership transfer | Follow the documented serialization point; no stale disclosure |
| LIF-REACT-01 | Reactivation authority not explicitly approved | Reject all business principals |
| LIF-EXEC-01 | Runtime/Worker/Exporter/PUBLIC attempt execution | Denied at ACL under current containment |
| LIF-EXEC-02 | Selected trusted executor with valid synthetic assertion | Only approved command can enter body; actor is assertion-derived |
| LIF-EXEC-03 | Connection-pool reuse after transaction | Prior principal context is unavailable |

Tests must execute as the actual intended login roles and trusted executor identity. Superuser role switching or direct manipulation of principal context is not acceptable evidence.

## 5. Existing test evidence and its limits

- LCP-08 proves Runtime, Worker, Exporter and their login roles are denied at the privilege boundary for the covered lifecycle functions.
- LCP-09 proves the synthetic executor passes the EXECUTE ACL and reaches function bodies using deliberately nonexistent IDs. It does not prove a successful Archive/Reactivation, principal equality, responsible-counselor authorization, or replay authorization.
- Principal assertion tests establish a synthetic-only principal-context helper; they do not prove that the lifecycle functions consume that context.
- Therefore existing containment and principal-helper tests do not close this finding.

## 6. Gate

- `LIFECYCLE-ACTOR-01`: **CRITICAL / OPEN / BLOCKING**.
- Archive responsible-counselor authorization: **OPEN**.
- Reactivation business authority: **OPEN / fail-closed**.
- Replay-before-authorization ordering: **OPEN / required correction**.
- Keep lifecycle EXECUTE restricted to the existing NOLOGIN synthetic identity. No Runtime/Worker/Exporter grant, production key, migration, deployment or real data.
- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**. PR #15 remains Draft and unmerged.
