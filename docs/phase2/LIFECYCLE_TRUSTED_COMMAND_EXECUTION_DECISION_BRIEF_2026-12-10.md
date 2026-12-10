# Lifecycle Trusted Command Execution — Platform Security Decision Brief

**Date:** 2026-12-10  
**Status:** DESIGN OPTIONS FOR PLATFORM SECURITY — NOT APPROVED  
**Scope:** Archive and Reactivation command execution boundary only  
**Gate:** L1 remains BLOCKED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only

## 1. Decision required

Platform Security must select and specify a trusted execution pattern that allows an authenticated end-user principal to authorize an atomic SECURITY DEFINER lifecycle command without making a caller-supplied membership UUID, custom GUC, or assumable database role an identity proof.

This brief does not change grants, SQL, keys, or runtime privileges. It is not a Product Owner authorization and does not approve production use.

## 2. Verified current facts

Inspected on branch `implementation/phase2-supervisor-remediation-2026-12-04`:

1. `establish_principal(text,text)` is SECURITY DEFINER. It accepts a signed assertion, verifies the test-only HMAC key, Workspace, actor status, time window and nonce, and records `session_user` in `verified_principal_context`.
2. Production verification remains fail-closed; the current verifier explicitly accepts only `principal_verification_config.mode='synthetic_test'`.
3. `current_principal_membership()` accepts the context only for the same backend, transaction and `session_user`.
4. The Workspace Runtime role has EXECUTE on `establish_principal()`, but does not have EXECUTE on Archive or Reactivation.
5. The lifecycle commands are SECURITY DEFINER and EXECUTE is granted only to the per-Workspace NOLOGIN `*_synth_exec` identity. Runtime, Worker, Exporter, PUBLIC and function owner are explicitly denied.
6. Archive and Reactivation currently accept `p_actor_membership_id` as a caller-supplied argument and check active Workspace membership. They do not compare that argument with `current_principal_membership()`. Archive does not enforce the responsible-counselor predicate. Reactivation's authority after archive is unresolved.
7. The existing containment suite proves effective privilege containment; it does not prove a real Runtime-to-lifecycle command path.

These facts make the earlier suggestion to simply run lifecycle tests under a principal-enabled Runtime session insufficient: Runtime cannot execute the lifecycle command. A superuser switching to `*_synth_exec` does not reproduce the real authenticated caller path.

## 3. Non-negotiable security properties

Any approved pattern must demonstrate all of the following:

- **End-user identity integrity:** the actor is established by a trusted authentication/identity issuer, not by a caller-selected membership ID, request body, SQL parameter or mutable GUC.
- **Workspace audience binding:** the assertion is valid only for the target Workspace/database.
- **Command binding:** where appropriate, the assertion is bound to the command type and immutable request digest, including target enrollment/student, expected ownership generation, idempotency key and reason.
- **Replay resistance:** nonce/idempotency handling is transaction-safe and distinguishes exact replay from changed intent.
- **Object authorization:** the database command independently checks the approved actor-to-target relationship under the canonical lock protocol; authenticated identity alone is not authorization.
- **Role non-assumption:** no Runtime/Worker/Exporter role can SET ROLE, inherit, or otherwise assume a privileged executor identity.
- **Privilege containment:** no direct table-write grants or unintended EXECUTE grants are introduced; PUBLIC remains denied.
- **Revocation and freshness:** actor membership, role, counselor assignment, enrollment and ownership generation are checked at command time, with race-safe locking or equivalent freshness proof.
- **Audit integrity:** the trusted actor, executor identity, command correlation and outcome are persisted atomically.
- **Test fidelity:** PostgreSQL tests reproduce the actual login/session_user/current_user boundaries without superuser impersonation or grants that production will not have.
- **Production separation:** test-only HMAC material and synthetic roles cannot be enabled in production; PS-1..PS-8 remain owned by Platform Security.

## 4. Architecture options for Platform Security

### Option A — Runtime login invokes a narrowly scoped SECURITY DEFINER command using a signed principal assertion

Runtime receives EXECUTE only on the lifecycle command entry points, not table DML. The command verifies a signed, short-lived, Workspace-bound principal assertion and checks the verified actor against the target object and current policy. The database must ensure that the assertion cannot be forged, swapped between requests, or used to change the actor/target/command after issuance.

**Advantages:** fewer services and direct transactional execution; `session_user` remains the Runtime login and can be bound to the verified context.

**Risks / required controls:** this changes the current containment rule by granting Runtime command EXECUTE. The assertion issuer, signing algorithm, key custody, request binding, revocation/freshness, and Runtime's inability to mint or obtain assertions for another actor must be independently approved. Runtime must not become a member of `*_synth_exec`; the synthetic role remains separate.

### Option B — Dedicated trusted command broker / executor login

A separately controlled service authenticates or receives a verifiable assertion from the trusted identity boundary, validates command intent, and connects to PostgreSQL using a dedicated non-assumable executor login. The database verifies the signed principal assertion and binds it to the executor session and command. Runtime does not receive lifecycle EXECUTE.

**Advantages:** preserves separation between ordinary Runtime and lifecycle execution; clearer operational boundary and smaller Runtime privilege surface.

**Risks / required controls:** broker becomes a high-trust service and requires hardened authentication, deployment isolation, secret/key custody, request integrity, replay controls, observability, availability/failover and an independently tested session-binding protocol. A generic shared service credential or caller-supplied actor parameter is not sufficient.

### Option C — Keep lifecycle commands unavailable until a later approved security architecture

Retain current synthetic-only EXECUTE containment. Do not expose Archive/Reactivation to Runtime or a broker. Continue only schema/design/test work that does not require invoking the commands as a real user.

**Advantages:** no weakening of current boundary; no premature production trust decision.

**Costs:** lifecycle functionality remains unavailable and L1/Phase 2 cannot close.

## 5. Recommendation

**Recommend Option B for detailed Platform Security design**, subject to Platform Security's own threat model and feasibility review. It preserves the current distinction between Runtime and privileged command execution while creating an explicit place to validate a trusted end-user assertion.

This is a technical recommendation, not an approved architecture. If Platform Security cannot demonstrate a secure broker boundary within Phase 2, choose Option C rather than silently granting Runtime lifecycle EXECUTE. Option A should be accepted only if its assertion issuance, request binding and runtime compromise threat model are demonstrably adequate.

## 6. Required Platform Security response

Platform Security must provide a versioned design that answers:

1. Selected option (A/B/C) and rejected alternatives with threat rationale.
2. Exact role matrix: PostgreSQL `session_user` and `current_user` before assertion verification, inside each SECURITY DEFINER function, and at the lifecycle command boundary.
3. Which component authenticates the end user and issues the assertion; how the issuer is authenticated by PostgreSQL.
4. Exact signed claim schema, algorithm, key identifiers, audience, issuer, subject, command/request binding, issue/expiry times, nonce, canonicalization and maximum lifetime.
5. Whether the assertion is bound to a database session, transaction, executor login, request digest or a combination; how connection pooling and transaction pooling behave.
6. Revocation/freshness rules for membership, counselor assignment, student lifecycle and ownership generation.
7. How exact retries work after a lost response without allowing changed-intent replay.
8. Effective privileges and role-membership catalog assertions for Runtime, Worker, Exporter, broker/executor, function owner, PUBLIC and test harness.
9. Failure behavior for unavailable issuer, stale assertion, key rotation/revocation, broker outage, transaction retry and partial failure.
10. Test plan with positive, negative, concurrency, revocation-race, connection-pool and compromise scenarios. Tests must run as the actual intended login roles, not superuser role switching.
11. Deployment separation, monitoring, incident response, key custody and rollback/disable procedure.
12. Explicit statement of which PS-1..PS-8 decisions are required before production enablement.

## 7. Required acceptance tests (minimum)

- Runtime cannot execute lifecycle commands under Option B/C.
- Only the selected trusted executor boundary can execute the command; no role membership path permits assuming it.
- A valid signed assertion for an active responsible counselor and the correct target is accepted in the synthetic harness.
- Altered actor, Workspace, command, target, generation, request digest, nonce, expiry or signature is rejected.
- An authenticated but non-responsible counselor is rejected for Archive.
- Membership/assignment revocation racing with command execution is serialized or denied according to the approved lock protocol.
- Reactivation is denied until its separate actor/authority matrix is explicitly approved; Archive policy is not reused by assumption.
- Exact idempotent replay returns the original outcome; same key with changed intent is rejected.
- No failure leaves partial enrollment, assignment, student, credit, capacity, command-log or audit mutations.
- Connection-pool reuse cannot carry principal context from one request/transaction to another.
- Catalog checks prove no unintended table DML, EXECUTE, role membership, PUBLIC grant or BYPASSRLS path.
- The same tests pass on a clean PostgreSQL 16 database under the intended non-superuser identities.

## 8. Explicitly out of scope

This brief does not decide the Product Owner's lifecycle actor matrix, Reactivation authority, manager privileges, reason-code vocabulary, or whether a particular counselor may perform each operation. It does not implement any grants or runtime/API behavior. It does not close WS-ISO-01 production verification or PS-1..PS-8.

**Until an approved Platform Security design and independent test evidence exist:** retain the current containment unchanged; L1 BLOCKED; no production lifecycle command path; D-014 synthetic-only.


## 9. Extension to G-17 Assignment/Activity commands — 2026-12-11

This Platform Security decision is now a **shared trusted-command boundary** for two Phase 2 command families:

1. Workspace Lifecycle Archive/Reactivation (subject to its separate unresolved Product Owner actor/authority rules).
2. G-17 Assignment/Activity state commands, whose exact MVP transition and actor matrix has now been approved by the Product Owner in `G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`.

The extension does not broaden the business permissions of the executor. The executor is infrastructure, not an end-user actor. For G-17:

- The only permitted transitions are the exact approved edges; unlisted edges must be rejected at the database command boundary.
- A student assertion must bind to that student's authenticated principal and the target student's own Assignment/Activity scope.
- A counselor assertion must bind to the authenticated counselor and the current responsible-counselor relationship for the target student at command time.
- Parent/guardian and Worker/system have no state-changing authority in MVP. No scheduler may turn due-time passage into a lifecycle write.
- The signed command intent should bind at minimum: issuer, subject/membership, Workspace audience, command kind, source entity kind and ID, student ID, expected prior state/version, canonical request digest, idempotency key, issued/expiry time, nonce, and ownership generation where that concept applies. Exact claim encoding and canonicalization are for Platform Security to specify and test.
- The database must independently verify source-to-student/Workspace integrity, current actor scope, allowed transition edge, expected prior state, idempotency and atomic append-only event + current-state projection. Authentication is not a substitute for object authorization.
- Effective event time and database recorded time remain distinct. This trust decision does not decide overdue as_of, due-time boundary, timezone/DST, correction/reversal authority, or historical backfill.

**Required additional G-17 tests under the selected real command boundary:** valid student self-transition; valid responsible-counselor review/return/cancel; another student's target; non-responsible counselor; forged actor/Workspace/source/student/transition; unlisted transition; stale expected state; changed-payload idempotency replay; nonce replay; expired assertion; membership/assignment revocation race; concurrent duplicate transition; append-only UPDATE/DELETE denial; atomic rollback of source projection and event; Runtime/Worker/Exporter/PUBLIC privilege denial. Run using actual intended login roles, not superuser role switching.

**Decision ownership remains separated:** Platform Security chooses and specifies the technical trust pattern. The Product Owner's approved G-17 matrix defines business actor/transition policy. The still-open correction/reversal and overdue read-model semantics remain separate policy gates. This extension does not authorize implementation, grant changes, production keys, API writes, Worker writes, migrations or real data.

## 10. Consolidated recommendation and current gate

Use one reviewed trusted-command architecture rather than inventing separate identity bridges for Lifecycle and G-17. Option B (dedicated trusted command broker/executor login) remains the preferred candidate for Platform Security evaluation; if it cannot meet the requirements, retain Option C (commands unavailable) rather than silently granting broad Runtime/Worker EXECUTE. Platform Security may choose another design only with equivalent or stronger evidence against every property in §3.

Until Platform Security issues a versioned, threat-reviewed design and it passes exact-role PostgreSQL tests, both L1 lifecycle commands and G-17 Assignment/Activity commands remain unavailable. Existing synthetic-only containment remains unchanged. G-17 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
