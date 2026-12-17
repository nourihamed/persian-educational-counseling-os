# Lifecycle Actor Binding Remediation Contract — 2026-12-17

**Status:** DESIGN-ONLY / NOT APPROVED / SYNTHETIC-ONLY (D-014)  
**Finding:** LIFECYCLE-ACTOR-01 — CRITICAL / OPEN  
**Scope:** `archive_student_enrollment`, `reactivate_student_enrollment`, their command logs, audit attribution, and replay behavior.  
**Authority:** This document proposes a security remediation contract. It does not grant application execution, approve an actor-role policy, authorize a migration, or enable production verification.

## 1. Executive finding

The current draft functions accept caller-supplied actor identifiers:

- `archive_student_enrollment(..., p_actor_membership_id, ...)`
- `reactivate_student_enrollment(..., p_actor_membership_id, p_counselor_membership_id)`

Those values are subsequently used for membership checks, command-log identity, capacity events, and audit attribution. They are data supplied to the function, not proof of the authenticated business actor.

Archive also looks up and returns an idempotency result before acquiring the Student-first locks and before checking the actor's current membership. Reactivation locks the student first, but still performs the idempotency lookup/return before current actor authorization and counselor-role validation.

The existing principal assertion helper is explicitly synthetic-test-only and currently exposes counselor/student principal accessors. It does not establish a production trusted identity or authorize either lifecycle command.

## 2. Required security invariants

1. **Verified principal only:** business actor identity MUST be obtained from a verified principal context established by the approved authentication boundary. A caller-supplied membership UUID MUST NOT establish identity.
2. **Actor is not executor:** record the verified business actor separately from `session_user` / technical executor / function owner. Never infer the business actor from `current_user`, `session_user`, a database role, a display name, or a request body.
3. **Fail closed:** absent, expired, malformed, wrong-Workspace, transaction-mismatched, session-mismatched, or unsupported principal context MUST deny the command.
4. **Command-specific authority:** authentication is not authorization. Each command MUST evaluate its approved actor class, current membership state, Workspace, student, enrollment, and command-specific authority.
5. **Current authority at execution:** check current authorization after acquiring the canonical locks and before any state mutation or replay disclosure. A principal that was valid when an assertion was issued may have lost authority before command execution.
6. **Student-first serialization:** for student-bound lifecycle commands, acquire the Student row lock first, then the relevant Enrollment row lock(s), then entitlement/command-log rows, following the repository's approved global lock order. Never rely on join-plan lock ordering.
7. **Authorization before replay:** an existing idempotency record MUST NOT be returned until the current caller has been authenticated and authorized for the same command and object. Replay is a response path, not an authorization bypass.
8. **Intent binding:** an idempotency key is bound to the command type, Workspace, student, target enrollment, expected ownership generation, verified actor, normalized reason/decision inputs, and any approved responsible-counselor input.
9. **No caller-selected authority:** any counselor to be appointed during reactivation is a target/decision input, not the actor. Validate the target counselor's current active membership, counselor role, and any approved assignment/acceptance rules independently.
10. **Atomicity:** command log, lifecycle transition, capacity ledger, entitlement movement, and audit event remain in one transaction. Any failure rolls back the complete command.
11. **Audit integrity:** append the verified actor identity and technical executor as separate fields. Preserve correlation/idempotency identifiers and the authorization decision context needed for later review.
12. **No production enablement:** production verifier, key custody, principal issuer, trusted broker, and execution grants remain blocked pending Platform Security approval and independent tests.

## 3. Proposed command execution order

The following is a normative ordering contract, not executable SQL.

### 3.1 Common preflight

1. Begin transaction.
2. Require an authenticated principal context for this backend, transaction, session role, Workspace, and request.
3. Resolve the immutable business actor from that context. Reject any API/SQL interface that treats caller-supplied actor IDs as identity.
4. Validate syntactic command inputs and idempotency-key format. Do not query or return command-log data yet.
5. Resolve the immutable student identity for the target enrollment where applicable. Treat unresolved or mismatched object identity as a denial/not-found response that does not disclose cross-tenant existence.

### 3.2 Archive

1. Resolve the enrollment's immutable `student_id` without taking a lock.
2. Lock the Student row (`FOR UPDATE`).
3. Lock the target Enrollment row (`FOR UPDATE`); re-check its student relationship.
4. Re-read and validate current Workspace binding, current actor membership, approved actor class/authority for archive, student/enrollment state, and ownership generation. The exact business role allowed to archive remains governed by the approved lifecycle authorization matrix; this document does not expand it.
5. Only now read/lock the archive idempotency record.
6. If a record exists, compare the complete normalized intent and verified actor. Return the original result only if the caller is still authorized for this exact object and command. Otherwise deny without revealing whether a matching key exists.
7. If no record exists, lock entitlement rows in the canonical order; read wall-clock time only after the relevant lock as already required by the credit-window contract.
8. Apply entitlement/credit, capacity, enrollment, assignment, student, command-log, and audit changes atomically.
9. Commit.

### 3.3 Reactivation

1. Require verified principal context and resolve business actor.
2. Lock the Student row (`FOR UPDATE`).
3. Validate current Workspace binding, current actor membership and approved reactivation authority; validate target counselor separately as a proposed responsible assignee. Do not treat the target counselor as the actor.
4. Validate archived student state and expected generation.
5. Only now read/lock the reactivation idempotency record.
6. On replay, compare complete normalized intent and verified actor; re-authorize the current actor and target-counselor constraints before returning the original result.
7. If new command, lock the reserved entitlement, validate expiry after lock, then create enrollment/assignment and update capacity/student/entitlement/log/audit atomically.
8. Commit.

**Concurrency note:** the above sequence must be reconciled against the repository's global lock-order document and the actual transfer freeze/barrier protocol before implementation. If a conflict exists, stop and resolve it explicitly; do not silently reorder locks.

## 4. Function/API contract changes required

The current actor UUID parameters MUST NOT remain authoritative.

Preferred logical contract:

- `archive_student_enrollment(idempotency_key, enrollment_id, expected_generation, reason_code)`
- `reactivate_student_enrollment(idempotency_key, student_id, new_enrollment_id, expected_generation, target_counselor_membership_id)`

The database function obtains actor identity from a trusted verified-principal accessor, scoped to the current transaction and Workspace. These signatures are proposals only; they must be reconciled with SQL callers, test harnesses, overloads, grants, and API contracts before any code change.

The verified-principal accessor must fail closed if the principal kind is not permitted for the command. Do not add a generic arbitrary-actor override or a production bypass for tests.

## 5. Idempotency contract

An idempotency record must be namespaced by command and Workspace (or use an equivalently collision-safe globally unique key), and must bind at least:

- command type;
- Workspace ID;
- student ID;
- enrollment ID / new enrollment ID;
- expected ownership generation;
- verified actor kind and immutable actor ID;
- normalized reason code and other material intent;
- target responsible counselor for reactivation;
- stable result identifier and outcome.

The database must not return a prior result, disclose whether a key exists, or distinguish key-owner identity before authorization succeeds. Reuse with different intent is rejected after authorization. Concurrent first submissions serialize on the Student lock and/or a unique command-key constraint, then re-check the committed record and full intent.

A key is not a bearer credential. Possession of an idempotency key conveys no authority.

## 6. Audit contract

For each successful command, append:

- verified business actor kind and immutable actor ID;
- Workspace ID and student ID;
- command type and target object;
- technical executor/session role as a distinct field;
- authentication evidence reference (non-secret identifier only);
- ownership generation and authorization decision reference/version where available;
- idempotency/correlation ID;
- reason code and normalized material inputs;
- event timestamp and outcome.

Do not store raw assertions, signatures, HMAC keys, bearer tokens, or other secrets in audit rows. Failed authorization attempts may be security-logged under a separately approved policy, without creating a false business lifecycle event.

## 7. Required acceptance tests (proposed; NOT RUN)

| ID | Scenario | Expected |
|---|---|---|
| LA-01 | No verified principal context | Deny; no mutation |
| LA-02 | Principal context belongs to another transaction | Deny; no mutation |
| LA-03 | Principal context belongs to another session role/backend | Deny; no mutation |
| LA-04 | Expired/revoked/invalid principal assertion | Deny; no mutation |
| LA-05 | Caller supplies a different actor UUID | Parameter ignored/rejected; verified principal remains sole actor |
| LA-06 | Active Workspace member without approved archive authority | Deny |
| LA-07 | Active counselor in same Workspace but not authorized for this student/object | Deny |
| LA-08 | Caller belongs to another Workspace | Deny without existence disclosure |
| LA-09 | Actor membership suspended/ended after assertion issuance | Deny at command time |
| LA-10 | Actor loses responsible assignment before command lock/authorization | Deny |
| LA-11 | Archive replay by same still-authorized actor and identical intent | Return original result; no second capacity/credit movement |
| LA-12 | Archive replay by different actor | Deny without revealing prior result |
| LA-13 | Archive replay after actor loses authority | Deny without revealing prior result |
| LA-14 | Archive key reused for different enrollment/student/generation/reason | Reject; no mutation |
| LA-15 | Two concurrent first Archive requests for same student/key | Exactly one transition and one capacity release |
| LA-16 | Transfer/ownership-generation race with Archive | One serializable winner; stale/unauthorized side denied |
| LA-17 | Reactivation target counselor is inactive or lacks counselor role | Deny; no enrollment/credit/capacity mutation |
| LA-18 | Reactivation actor and target counselor are different | Audit actor remains caller; target counselor only becomes assignee |
| LA-19 | Reactivation replay after actor loses authority | Deny; no result disclosure |
| LA-20 | Reactivation replay with different target counselor or generation | Reject; no mutation |
| LA-21 | Concurrent Reactivation requests for same student | Exactly one new enrollment, one capacity increment, one entitlement re-consumption |
| LA-22 | Failure after entitlement/capacity update but before final state/log/audit | Entire transaction rolls back |
| LA-23 | Function owner / Runtime / Worker / Exporter attempts direct invocation outside approved broker | Deny according to explicit allowlist |
| LA-24 | Audit row compares actor with executor | Distinct, correct identities; no inferred actor |
| LA-25 | Replay key guessed by another tenant/Workspace | No result, existence, or actor disclosure |
| LA-26 | Authorization check races with counselor transfer | Student-first serialization and current authority yield one deterministic outcome |

These tests must be executable against PostgreSQL 16 using the intended non-superuser login/executor topology. Synthetic test keys may be used only in isolated test harnesses. A passing SQL-only suite does not establish API, production authentication, or Platform Security approval.

## 8. Required evidence before closure

- Updated function signatures and implementation reviewed against all call sites.
- Explicit approved lifecycle actor/role matrix for Archive and Reactivation; this contract does not decide the business policy.
- Proof that the principal verifier is trusted and not caller-forgeable; production mode remains disabled until Platform Security signs off.
- Privilege matrix proving only the approved command boundary can execute these functions; no broad grants.
- PostgreSQL 16 positive, negative, replay, cross-tenant, transfer-race and rollback tests.
- Exact-HEAD CI run and artifacts.
- Independent review of audit actor/executor separation.
- API/service integration evidence proving caller-supplied actor identifiers cannot override the verified principal.
- Updated `PROJECT_STATE.md`, `UNRESOLVED_ITEM_REGISTER.md`, `SUPERVISOR_REVIEW.md`, and decision records as appropriate.

## 9. Explicitly out of scope / prohibited

This remediation contract does NOT authorize:

- changing production principal-verification mode or provisioning production keys;
- enabling Runtime/Worker/Exporter execution grants;
- granting direct table DML;
- applying migrations or executing the draft SQL against real data;
- changing lifecycle business roles or manager vocabulary without Product Owner decision;
- changing lock order without reconciliation against the global lock-order contract;
- merging PR #15, retargeting it, or authorizing Phase 3;
- using real student/customer data.

## 10. Current disposition

**LIFECYCLE-ACTOR-01 remains CRITICAL / OPEN.**  
The current SQL contains concrete actor-parameter and replay-order defects. The remediation sequence above is a proposed design contract only. No executable fix or acceptance test has been applied or run by this document.
