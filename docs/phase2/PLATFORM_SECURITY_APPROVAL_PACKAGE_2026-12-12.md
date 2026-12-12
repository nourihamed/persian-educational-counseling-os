# Platform Security Approval Package — Phase 2 Trust Boundaries

**Prepared:** 2026-12-12  
**Repository:** `nourihamed/persian-educational-counseling-os`  
**PR:** #15 (review/remediation branch; do not merge)  
**Status:** For Platform Security review only — NOT APPROVED  
**Data boundary:** D-014 synthetic-only.

## 1. Purpose

This package consolidates the security decisions that cannot safely be inferred by the implementation team or Product Owner. It is intended for the designated Platform Security authority to approve, reject or return with required changes before any production trust-boundary implementation.

It does not select cryptographic algorithms, key custody, network topology, mTLS/CA model, token format, freshness window or database API. Those are security architecture decisions and remain deliberately unchosen.

## 2. Approval boundary A — RF-01 authoritative ownership on every protected read

### Product Owner direction already selected

The Product Owner selected **online authoritative Control Plane ownership checking for every protected student-data read**. This is the product/security invariant, not an implementation protocol.

### Decisions required from Platform Security

1. **Authority and consistency:** identify the authoritative ownership/generation source and define how reads observe a linearizable/current ownership decision during transfer cutover.
2. **Read/data-release serialization:** define the serialization point that prevents a read authorized before cutover from releasing protected data after the cutover barrier. Cover long-running/streaming reads, multi-query responses, retries and ambiguous outcomes.
3. **Proof binding:** define how the current authorization decision is bound to the exact principal, student, Workspace, generation, data object and actual release operation. Caller-supplied generation or a detached boolean is not sufficient.
4. **Failure behavior:** Control Plane timeout, unavailability, malformed/expired proof, stale/ambiguous ownership and verifier errors must fail closed. Define bounded operational behavior without silently falling back to local state.
5. **Full mediation:** approve the inventory of all 18 protected read surfaces and add code-level mappings for API responses, database reads, files/object storage, signed URL issuance/use, exports, notifications, queues, workers/retries, caches, search/indexes, support/admin and replicas.
6. **Trust topology and cryptography:** approve verifier placement, authenticated service identity, key custody/rotation/revocation, mTLS/CA or alternative channel binding, audit evidence and emergency rotation/revocation.
7. **Operations:** define availability objectives, observability, incident response, key compromise response, failover behavior and safe recovery.

### Required acceptance evidence

- Architecture decision record approved by Platform Security.
- Threat model covering TOCTOU, delayed inbox, replay, confused deputy, stale cache, signed URL, queue and support paths.
- Route-to-query/data-release inventory linked to actual source code and exact commits.
- PostgreSQL tests plus service-level deterministic race tests for read vs cutover, including delayed source inbox.
- Negative tests for all fail-closed paths.
- Exact-head CI logs and independent review of the production verifier implementation.
- No local Workspace projection, TTL cache, caller-supplied generation, unsigned freeze receipt or stale replica accepted as sole authorization evidence.

## 3. Approval boundary B — WS-ISO-01 trusted principal and lifecycle actor

### Decisions required from Platform Security

1. Define the authenticated service/executor identity and how it is cryptographically bound to the database transaction/session.
2. Define how the trusted principal assertion is verified and how the business actor is derived; caller-supplied actor UUID must never be treated as authority.
3. Define transaction, connection-pool and session-reset guarantees so principal context cannot bleed across requests or be replaced through SQL/session variables.
4. Define the permitted executor-to-command matrix for Runtime, Worker, Exporter, activation, archive, reactivation and any future lifecycle command.
5. Define revocation and membership/role changes under concurrency, including the lock/serialization order and re-check point.
6. Approve replay semantics: current caller and target authorization must precede disclosure/return of an idempotent result.
7. Approve the audit model distinguishing business actor from technical executor.

### Required acceptance evidence

- Signed/versioned protocol and key lifecycle approved by Platform Security.
- No production secret or key in repository; test key remains test-only.
- Tests for forged actor IDs, forged principal assertions, cross-session/pool reuse, stale/revoked membership, role inheritance, replay disclosure, concurrency and transaction rollback.
- Runtime/Worker/Exporter cannot execute lifecycle commands unless explicitly approved in the signed executor matrix.
- Archive requires explicit responsible-counselor/object authority; reactivation remains disabled until requester authority is decided and tested.

## 4. Approval boundary C — G-16 transfer and history confidentiality

Product Owner policy is already selected: transfer the complete G-16 DailyRoutine history to the destination counselor while concealing the former counselor's identity. Historical actions must not be relabeled as actions of the destination counselor.

Platform Security co-approval is required for:
- destination field allowlist and redaction/pseudonymization;
- original actor/provenance retention in a separately protected and audited Platform record;
- source and destination read authorization during/after cutover;
- idempotency/replay and import manifest integrity;
- Q-020 retention/legal hold interaction;
- staging/import executor trust and authorization;
- notification/export/search/cache disclosure surfaces;
- executable positive/negative acceptance tests.

This policy applies to G-16 only; do not generalize it to other domains.

## 5. Existing containment and prohibited actions

Until approvals and tests are complete:
- Keep lifecycle commands NOLOGIN synthetic-only and fail-closed.
- Keep production verifier/key material absent; no production grants.
- Keep Runtime/Worker/Exporter lifecycle execution and unreviewed protected reads disabled.
- Do not use local freeze/generation state as an RF-01 read authorization substitute.
- Do not implement G-16 import/transfer writes.
- Do not migrate, deploy or use real student/customer data.
- Keep PR #15 Open/Draft/Unmerged and do not update `main`.

## 6. Approval record template

Platform Security should return a signed/recorded decision containing:
- reviewer identity and authority;
- decision: APPROVED / REJECTED / CONDITIONAL;
- exact document and commit reviewed;
- approved protocol/version and scope;
- explicit assumptions and exclusions;
- key lifecycle and operational owner;
- required tests and evidence;
- unresolved risks and expiry/re-review trigger.

A verbal or informal “looks good” is not sufficient to authorize production implementation.

## 7. Current gate

**RF-01: CRITICAL / OPEN / BLOCKING.**  
**LIFECYCLE-ACTOR-01: CRITICAL / OPEN / BLOCKING.**  
**G-16 transfer security co-approval: OPEN / BLOCKING.**  
**Phase 2: NOT READY. Phase 3: NOT AUTHORIZED.**
## 2026-12-12 — Security posture update after G-17 hardening

The Workspace role bootstrap now revokes direct application DML on the 11 tables listed in `RUNTIME_DOMAIN_WRITE_GRANT_INVENTORY_2026-12-12.md`. This is a fail-closed containment improvement, not a substitute for Platform Security approval.

GitHub Actions run #1271 passed on code commit `bf7bc128cad4f1a08ab66d898ecb72b1106fa658`, including the PostgreSQL 16 draft schema and privilege tests, WS-ISO-01 test-only principal/RLS suite, transfer-freeze and both in-flight barrier race modes.

Still required from Platform Security:
- RF-01 authoritative Control Plane ownership/generation proof bound to each protected read, verifier trust topology, crypto/key lifecycle, mTLS/CA, DB API and operational failure behavior.
- WS-ISO-01 production verifier/key lifecycle and trust deployment approval; production remains disabled.
- LIFECYCLE-ACTOR-01 verified actor binding, authorization-before-replay and responsible-counselor authority.
- G-16 transfer/read-fence co-approval and trusted principal boundaries.
- Review of remaining broad Runtime grants outside the 11-table deny list.

D-014 synthetic-only. No production keys/certificates, migrations, deployment or real student/customer data are authorized. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.

## 2026-12-12 — RUNTIME-WRITE-01 remaining matrix

The remaining 19 Runtime write targets are enumerated in `RUNTIME_WRITE_REMAINING_TABLE_AUTHORITY_MATRIX_2026-12-12.md`. A catalog-driven diagnostic now reports table-level and column-only Runtime write privileges in PostgreSQL 16 CI. RUNTIME-WRITE-01 remains HIGH/OPEN until Platform/Product authority is approved per table and column. The 11-table fail-closed overlay remains in place; no additional grants changed.



## 8. 2026-12-12 — Effective application-role containment evidence

The PostgreSQL 16 privilege test has been expanded beyond the initial Runtime-only inventory. On the synthetic draft role graph it now:

- asserts that the 11 protected Activity/Assignment, Progress source, Review, DailyRoutine, ProgressSnapshot and RiskAssessment tables have no table-level INSERT/UPDATE/DELETE and no column-level INSERT/UPDATE privilege for Runtime, Runtime login, Worker, Worker login, Exporter, Exporter login or Function Owner;
- emits effective table-level and column-only write privilege diagnostics for those seven identities across public base/partitioned tables, including inherited login-role privileges.

GitHub Actions run #1280 completed SUCCESS on commit `c0d76f9179b63850e01c71d5913f472a06509669` (34/34 workflow steps, no failures). This proves only the wired synthetic draft database-role assertions and diagnostic. It does not approve any production role, trust protocol, command owner, or the 19 remaining Runtime grant targets.

The latest documentation reconciliation is on PR head `1aba1308aa857b7ff306d1e906b571ba5bc36d37`; exact-head CI run #1284 is in progress. This section does not alter the approval boundaries in Sections 2–4.

**No approval has been granted by this evidence.** RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; G-16 transfer security co-approval remains OPEN/BLOCKING; RUNTIME-WRITE-01 remains HIGH/OPEN. PR #15 Open/Draft/Unmerged; D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-12 — Column-level fail-closed assertion added

A second-pass QA review identified that table-level privilege assertions alone would not fail on a surviving column-only INSERT/UPDATE grant. The PostgreSQL 16 privilege test now explicitly checks every column on each of the 11 protected tables for all seven application identities, in addition to table-level INSERT/UPDATE/DELETE. The check is fail-closed and reports the exact protected table/column/identity on failure.

This is a test-strengthening change only; no database grants were changed. Actions run #1280 passed the preceding table-level/all-identity diagnostic version. The new column-level assertion passed exact-code-head CI run #1286 on commit `872f747d05907cdad9880f025d25cd4b214a7b84` (34/34 workflow steps, no failures). Exact-head CI is still required for the later documentation-only reconciliation. RUNTIME-WRITE-01 remains HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-12 — RUNTIME-WRITE-01 per-table authority review

A supervisor review of the exact role bootstrap, schema and plan-item guards produced `docs/phase2/RUNTIME_WRITE_01_PER_TABLE_AUTHORITY_DECISION_MATRIX_2026-12-12.md`. It covers all 19 remaining Runtime broad-grant targets with candidate command owners, column/transition boundaries, scope checks, audit/idempotency requirements and acceptance tests. It is explicitly a proposal, not PO or Platform Security approval; no SQL grants changed.

This review identified four HIGH design/authorization concerns requiring remediation before the relevant grants can be accepted: (1) Worker has table-level UPDATE on `in_app_notifications`, while the schema exposes `read_at` but no distinct delivery-state fields, so Worker can mutate recipient/student/payload/recipient-read fields; (2) Runtime still has table-level UPDATE on `student_plan_versions` despite the later narrow INSERT list, leaving draft mutable columns broader than a reviewed command contract; (3) platform-reference curriculum ownership is not enforced by the broad Runtime grants/parent FKs alone; and (4) counselor notes/private file metadata require verified-principal and sensitive-data command boundaries. Class ownership/scheduling is also under-specified (MEDIUM).

The preceding exact-head CI for documentation/code head `cc5c5e59c8d3b9103867d269771cd24f8a6878d5` passed as Actions run #1296 (34/34 steps). The new authority matrix is a later documentation commit and requires its own exact-head CI. RUNTIME-WRITE-01 remains HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-12 — PlanVersion UPDATE least-privilege follow-up

The base Workspace role bootstrap now revokes table-level Runtime UPDATE on `student_plan_versions` and grants only `UPDATE(status,published_at)`. This occurs immediately after the base broad grant and outside the optional PlanItem extension block, so it applies even in databases where that extension is not installed. The PlanItem extension block additionally revokes UPDATE from all other known version columns. Tests cover Runtime and Runtime-login effective column privileges, plan publication, legacy migration denial, and independent table-owner trigger checks for legacy/published immutability.

GitHub Actions run #1312 passed on functional code commit `1ca2f3b851ddda605190250063db66ce9e7257d3` (34/34 steps). Temporary ACL diagnostic output was removed afterward in test-only cleanup commit `386d1053460bf10b6b640c76be01b32b086fdd06`; exact-head CI for the cleaned-up and documentation-reconciled head is still required. This closes only the broad UPDATE sub-issue. Runtime INSERT remains explicitly column-scoped but its verified-author/command authority is unresolved; RUNTIME-WRITE-01 remains HIGH/OPEN for the other targets and unresolved INSERT authority.


## 2026-12-12 — Phase 2 mastery write freeze

The base role bootstrap now revokes INSERT/UPDATE/DELETE on `student_topic_mastery` from Runtime, Worker, Exporter and Function Owner while preserving Runtime SELECT. Mastery score/confidence are treated as derived educational interpretations until Phase 16 defines source assessment, provenance, calculation version and recomputation. CI role tests assert table-level and per-column write denial for Runtime and Runtime login. This is a Phase 2 synthetic-draft containment boundary, not a Phase 16 product decision; writes remain disabled until the Phase 16 model and authorized command are approved.


## 2026-12-12 — Notification table write freeze

The base role bootstrap now revokes INSERT/UPDATE/DELETE on `in_app_notifications` from Runtime, Worker, Exporter and Function Owner. Runtime and Worker retain SELECT only. The current schema exposes `read_at` but no distinct delivery-state/attempt fields; the prior Worker table-level UPDATE could therefore mutate recipient-owned read state and immutable recipient/payload fields. Role tests now assert table-level and per-column DML denial for Runtime/Runtime login/Worker/Worker login and preserve SELECT. This is a fail-closed synthetic-draft boundary; notification writes may return only after a typed creation/recipient command, explicit delivery-state schema and Platform Security-approved principal binding. Exact-head CI passed in run #1335 on code/test commit `11cb249f15f50d786ab445b47c060b1f23097796` (34/34 steps); exact-head CI is still required for subsequent documentation reconciliation.


## 2026-12-12 — Notification write freeze exact-head verification

GitHub Actions run #1335 passed on code/test commit `11cb249f15f50d786ab445b47c060b1f23097796` (34/34 workflow steps, no failures). It verifies Runtime/Worker SELECT-only notification access, table-level and per-column DML denial, and the updated WS-ROLE-10 / WS-ISO-09 test expectations. The earlier failure was an obsolete test expecting Worker UPDATE to reach RLS; it has been corrected to assert privilege denial. No notification write grant was restored. Exact-head CI is still required for the documentation-only reconciliation that follows this code/test commit.


## 2026-12-12 — Preference and file-object write freezes

The base role bootstrap now revokes INSERT/UPDATE/DELETE on `notification_preferences` and `private_file_objects` from Runtime, Worker, Exporter and Function Owner. Runtime SELECT remains; Worker retains preference SELECT as previously granted. Preferences store `platform_user_id` without a self-principal RLS policy/verified self-service command, so direct writes could target another platform user. File objects have no approved ingestion/scanning/key-management writer or object-store client; direct Runtime writes could set metadata/state without the approved pipeline. Role tests assert table-level and per-column DML denial. File reads/downloads still require Platform Security approval; the write freeze does not approve read access. Exact-head CI passed in run #1348 on `9408829e181434451ac471ed842b768df8a5f211` (34/34 workflow steps).


## 2026-12-12 — Preference and file-object write-freeze CI result

GitHub Actions run #1348 passed on exact head `9408829e181434451ac471ed842b768df8a5f211` (34/34 workflow steps, no failures). This includes Runtime/Worker/Exporter/Function Owner DML revocation on `notification_preferences` and `private_file_objects`, per-column role assertions, and the disposable transfer-freeze test harness's temporary Runtime UPDATE grant used only to reach the row trigger. The normal bootstrap remains read-only for application identities; the temporary grant exists only in `workspace_freeze_test` and is not part of production or normal role setup.


## 2026-12-12 — Documentation exact-head CI result

GitHub Actions run #1353 passed on exact documentation head `9acf1b9f942fa800306565fadf2f78c411f45e72` (34/34 workflow steps, no failures). This confirms the current state/security/authority reconciliation after the notification, preferences and file-object write freezes. The disposable transfer-freeze test harness's temporary UPDATE grant remains limited to `workspace_freeze_test`; normal role bootstrap continues to deny application DML on private file objects.
