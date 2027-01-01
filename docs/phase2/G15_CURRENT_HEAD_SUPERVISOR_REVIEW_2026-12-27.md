# G15 Current-Head Independent Supervisor Review

Date: 2026-12-29  
Reviewed PR: #15  
Reviewed head: `480da57e5c38352e8f6924b7c3b1c6a62821cf03`  
Base: `supervisor/phase2-independent-review-2026-12-03`  
Branch: `implementation/phase2-supervisor-remediation-2026-12-04`  
Status: **G15 NOT ACCEPTED — STRUCTURAL FOUNDATION PRESENT; COMMANDS / SECURITY / END-TO-END QA OPEN**

## 1. Scope and evidence

Inspected the live PR metadata, current G15 Template SQL and tests, normalized occurrence SQL, the existing G15 design proposal, Workspace role/schema definitions and exact-head GitHub Actions results.

PR #15 remains Open / Draft / Unmerged. Its base is `supervisor/phase2-independent-review-2026-12-03`, not `main`. Current head is `480da57e5c38352e8f6924b7c3b1c6a62821cf03`.

Actions runs #1626 and #1627 completed SUCCESS. Run #1627 is on the exact current head above; its PostgreSQL draft-test job and all reported workflow steps completed successfully, including the G15 Template structural and normalized Occurrence/DST structural test steps. The latest commit adds a statement-level BEFORE TRUNCATE guard for `review_template_events` and a regression assertion expecting SQLSTATE `23514`.

**Evidence limit:** these are synthetic structural tests. They do not prove verified human actor binding, manager/counselor object authorization, production RLS policies, a trusted command boundary, end-to-end Series generation, or notification delivery safety. The CI result does not approve Production or close shared Phase 2 blockers.

## 2. Summary

Compared with the 2026-12-27 review, the current branch now contains a real G15 structural SQL foundation:

- `review_templates`, `review_template_versions`, and `review_template_events`.
- Workspace-shared and counselor-private scope fields, with local Workspace membership references.
- One active Draft per Template, monotonically allocated version identity at the schema level, Draft/Published/Discarded states, and immutable Published/Discarded versions.
- Template lifecycle states and structural transition guards.
- Append-only Template event ledger, now protected from UPDATE, DELETE and TRUNCATE.
- Normalized `review_series_occurrences` with local date/time, IANA timezone, offset, UTC instant, DST disambiguation, resolver evidence, resolver version and tzdb release.
- Composite Series/Student/Occurrence linkage and immutable occurrence rows.
- FORCE RLS with no policies and explicit application-role privilege revocation.

This is meaningful structural progress, but the code still does not implement the approved end-to-end G15 workflow. No trusted Template management commands, Template-backed atomic Series creation, cancellation/replacement/completion commands, full-intent idempotency, or G15 transactional Outbox/Relay/Dispatcher path are present in the inspected SQL. The structural tables remain inaccessible to ordinary application roles, which is the correct fail-closed posture while command authority is unresolved.

## 3. Findings

### CRITICAL

1. **Shared Phase 2 security blockers remain open.**
   - RF-01 authoritative read revocation / ownership-generation fencing.
   - LIFECYCLE-ACTOR-01 verified actor binding, current authorization and replay safety.
   - WS-ISO-01 Production principal/verifier trust.
   
   G15 cannot bypass these boundaries. In particular, delivery-time notification authorization and transfer-vs-delivery serialization require an approved RF-01 mechanism.

### HIGH

1. **G15-IMPL-01 — Template commands and actor authorization are absent.**  
   The new tables and triggers enforce structural invariants, not who may create, edit, publish, discard, archive, restore, or inspect a Template. Workspace-manager mapping remains unresolved against the canonical authorization vocabulary. Counselor-private visibility requires object-level isolation against guessed IDs, joins, search, exports and error side channels. The event ledger's actor/reference fields must be populated only by a trusted command from verified principal context; caller-supplied membership IDs or assertion references are not proof.

2. **G15-IMPL-02 — Template-backed Series creation and all-Review atomicity are absent.**  
   Existing `start_review_series` still accepts caller-supplied cadence offsets and is not linked to a selected Published Template Version. `generate_review_for_offset` remains a separate per-offset operation. A new synthetic-only command must resolve the exact selected Published Version, validate current actor/tenant/student/template eligibility and Platform scheduling policy, then insert the Series, every normalized occurrence and every Review in one transaction. Any failure must roll back the entire operation. Caller-supplied cadence must not become production-authoritative.

3. **G15-IMPL-03 — Series lifecycle commands are absent.**  
   The inspected G15 SQL does not implement authorized cancellation, replacement, required reason/audit, one-successor linear chain, completion eligibility, zero-Review cancellation, or the approved handling of completed/in-progress Reviews during cancellation. These rules need transactional commands, database constraints and regression/race tests.

4. **G15-IMPL-04 — Full-intent idempotency is absent.**  
   The existing legacy fingerprint cannot cover selected Template Version, start date/time, timezone/temporal snapshot, replacement relation and reason, or the approved canonical intent. A versioned canonical request hash and authorization-before-replay/current-authorization-at-serialization contract are required. Do not incrementally extend the legacy fingerprint as a substitute.

5. **G15-IMPL-05 — Temporal resolver trust is incomplete.**  
   The occurrence trigger verifies that the stored UTC instant maps to the supplied local date/time and that the stored offset is mathematically consistent. It does not prove that the local time was ambiguous, that the selected earlier/later fold was valid, or that the resolver evidence is genuine. A trusted, versioned timezone resolver must validate gap/fold semantics and persist evidence. The current schema is a storage/consistency boundary, not a complete DST decision engine.

6. **G15-IMPL-06 — Platform cadence bounds are not enforced by a trusted creation command.**  
   Maximum Review count and minimum interval remain Platform-controlled with numeric values intentionally unset. The eventual command must read validated Platform configuration and reject violations before persistence; it must not truncate, split or silently adjust cadence.

7. **G15-IMPL-07 — G15 notification Outbox/Relay/Dispatcher is absent.**  
   The approved Workspace-local transactional Outbox topology remains a design/policy decision, not implemented G15 SQL. No local Outbox append in the Series transaction, central Inbox deduplication, Relay claim/ack/replay, delivery-time authorization/preferences/content validation, suppression terminality, DLQ access or provider uncertainty reconciliation has been implemented and wired into dedicated G15 CI. Keep notification writes disabled.

### MEDIUM

1. **G15-QA-01 — Structural tests do not constitute G15 acceptance.**  
   Current Template tests cover schema shape, lifecycle/version guards, append-only event behavior and fail-closed RLS/privileges. Occurrence tests cover local/UTC/offset consistency, DST gap rejection, both fall-back instants, immutability and fail-closed access. Missing are command-level authorization/visibility tests, stale-revision publish races, atomic Series+all-Review rollback, idempotency concurrency/recovery, cancellation/replacement races, Outbox atomicity, Relay crash/replay and transfer-vs-delivery tests.

2. **G15-DOC-01 — Design document and review status need reconciliation.**  
   The 2026-12-23 design proposal still describes the earlier schema as having no Template tables. That statement is historically accurate for its inspected head, but must be clearly labelled as historical and superseded by the current structural implementation. The design must continue to distinguish PO-approved policy, structural SQL, trusted command implementation and security approval.

3. **G15-DATA-01 — Event semantics are not yet command-enforced.**  
   The event table is append-only and references the Template/Version, but no trusted command currently guarantees that every lifecycle/version transition emits exactly the matching event in the same transaction with authenticated actor attribution. The future command boundary must make state transition and audit append atomic; table immutability alone is insufficient.

## 4. Architecture assessment

The current fail-closed posture is appropriate:
- Template and occurrence tables use ENABLE/FORCE RLS with no policies.
- Runtime, Worker, Exporter and Function Owner do not receive direct Template table privileges.
- No production write path or notification delivery path was enabled.
- Template versions and occurrence snapshots are immutable at the structural database boundary.
- Workspace-local Outbox remains the preferred transaction topology under the per-Workspace database model, but still requires implementation and security review.

The membership references in the Template tables are local to each Workspace database. The base `workspace_memberships` table has no `workspace_id` column because the database itself is the Workspace boundary; therefore a missing composite membership/workspace FK is not recorded as a cross-tenant defect. Template/version rows separately bind to the local `workspace_profile.workspace_id` through their own foreign keys.

The database occurrence trigger is a useful consistency check, but must not be mistaken for a trusted timezone resolver. Similarly, a state-transition trigger is not an authorization mechanism: the future command must bind a verified actor and enforce current object-level authority before mutation.

## 5. Required next implementation order

1. Reconcile G15 design documentation and status against the now-present structural SQL without describing structural work as command implementation.
2. Resolve and document the canonical Workspace Manager permission mapping; do not invent a new role or platform-admin authority.
3. Define trusted Template commands for create/edit/copy/publish/discard/archive/restore, with optimistic concurrency, atomic event append, verified actor binding and visibility tests.
4. Define the complete versioned canonical Series-creation request and trusted temporal resolver contract.
5. Implement a synthetic-only Template-backed command that creates Series + all occurrences + all Reviews atomically and enforces Platform cadence bounds.
6. Implement cancellation/replacement/completion commands and database-level lifecycle/linear-chain invariants.
7. Implement Workspace-local Outbox append in the same Series transaction, while preserving the existing application write freeze.
8. Implement central Inbox and Relay crash/replay semantics only after Platform Security approves the least-privilege service identities and cross-database access.
9. Implement delivery-time authorization/preferences/content checks only after RF-01 provides an approved serialization mechanism.
10. Add dedicated G15 authorization, concurrency, rollback, idempotency, DST, Outbox, Relay and transfer/delivery tests; require exact-head CI for every subsequent change.

## 6. Gate and authorization

- G15: **NOT ACCEPTED — STRUCTURAL FOUNDATION PARTIALLY IMPLEMENTED; COMMANDS / SECURITY / END-TO-END QA OPEN**.
- Phase 2: **NOT READY**.
- Phase 3: **NOT AUTHORIZED**.
- D-014: **SYNTHETIC-ONLY**.
- PR #15: **OPEN / DRAFT / UNMERGED**, base is not `main`.
- No merge, production migration, deployment, production Runtime/Worker write enablement, production verifier/key, notification delivery or real student/customer data is authorized.

Actions run #1627 passed on the exact reviewed head `480da57e5c38352e8f6924b7c3b1c6a62821cf03`. This is evidence for the wired synthetic draft suites only and does not close any of the findings above.

---

## Exact-head reconciliation — 2026-12-29 (PR #15 head e8a3038)

This addendum supersedes the earlier head/CI metadata and corrects the role-mapping wording in this review.

### Exact repository and CI state

- PR #15 is Open / Draft / Unmerged; base remains `supervisor/phase2-independent-review-2026-12-03`, not `main`.
- Reviewed PR head: `e8a3038cc3934e7e93b4b44ff88f72f95b9ea193`.
- GitHub Actions run #1629 (ID `52545792548`) completed SUCCESS on commit `e1bbbbb172068575b1fe8aa8534cb833790ddac9`.
- GitHub Actions run #1630 (ID `52545801835`) completed SUCCESS on the exact current head `e8a3038cc3934e7e93b4b44ff88f72f95b9ea193`.
- Both runs report all 33 principal workflow steps successful, including G15 Versioned Review Template structural tests and normalized Review Occurrence UTC/DST structural tests.
- Run #1630 is the exact-head evidence for the current documentation head. Neither run proves trusted command implementation, production authorization, or G15 end-to-end acceptance.

### Correction — Organization Manager policy mapping

The Product Owner's 2026-12-23 decision in the G15 design addendum selected the existing **Organization Manager** role for Workspace-shared Template management, scoped only to that manager's own Workspace. Therefore the earlier statement in §3 that the *Product Owner mapping decision* remains unresolved is superseded.

The remaining implementation/security gap is narrower and still blocking for G15 commands:

- `membership_roles.role_key` is free text in the inspected Workspace schema; no canonical in-schema role catalog or CHECK constraint establishes the exact Organization Manager key.
- The inspected role bootstrap grants Runtime read access to membership/role/permission tables but does not itself establish a trusted Organization Manager identity or a dedicated Template-management permission.
- The implementation must bind the PO-approved Organization Manager concept to the existing authoritative role/permission vocabulary and verified active Workspace membership through the approved governance/principal path. A caller-supplied role string, membership UUID, database role, or unverified assertion is not proof.
- No new role, broad governance permission, general Workspace write access, unrestricted student-record access, or Platform Admin Template authority is approved.
- Counselor-private Template operations remain owner-only and require object-level isolation.

Accordingly, G15-IMPL-01 remains HIGH / OPEN because trusted commands, verified principal binding, canonical role binding, object-level authorization, private-template isolation and executable tests are still absent—not because the Product Owner has failed to choose the conceptual role.

### Gate remains unchanged

- G15: NOT ACCEPTED — structural foundation only; commands/security/end-to-end QA open.
- Phase 2: NOT READY.
- Phase 3: NOT AUTHORIZED.
- D-014: synthetic-only.
- RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 Production principal/verifier trust remain CRITICAL / OPEN / BLOCKING.
- No merge, main-branch change, migration, deployment, production DML, production key/verifier, notification delivery or real student/customer data is authorized.

---

## Governance authority follow-up — 2026-12-29

Reviewed at the exact prior PR head `a8485eadaf9635f56e3d7ab4c6518b83d4bade8e`; this follow-up records findings from `workspace_governance_events_draft.sql`, `workspace_roles_setup_draft.sql`, `workspace_schema_draft.sql`, and the corresponding role/schema tests.

### Confirmed existing controls

- `membership_roles` is the canonical Workspace role-assignment projection; role is not duplicated on `workspace_memberships`.
- Runtime has SELECT access to membership/role/permission data but no direct INSERT/UPDATE/DELETE on the role or permission projections.
- A dedicated `NOLOGIN` `governance_owner` owns the `SECURITY DEFINER` event materializer. The inspected role tests verify that Runtime/Worker/Exporter cannot execute it and cannot assume owner roles.
- The materializer appends an immutable governance event and updates the supported membership-role/permission projection in the same transaction. The function is not a complete authorization command service.

### HIGH — GOV-AUTH-01: governance materializer trusts caller-supplied identity/evidence fields

The function accepts `p_actor_membership_id`, `p_authn_event_ref` and `p_authority_ref` as caller parameters. It checks active membership and non-empty references, but does not independently verify the authenticated principal, cryptographic assertion, grant authority, delegation chain, target/scope authority or policy entitlement. The source comments correctly require a separately reviewed trusted authorization adapter; no such adapter is implemented in this SQL path.

**Current exposure:** Runtime/Worker/Exporter are not granted EXECUTE and the owner is NOLOGIN, so this finding is not evidence of an exposed Runtime exploit in the inspected draft. It is a blocking prerequisite before any service is allowed to invoke governance mutations or before G15 relies on role assignment as trusted authorization.

**Required:** implement and independently review a trusted adapter that binds the authenticated Platform principal to the active Workspace membership, verifies current grant/delegation authority and exact target/scope, validates signed/opaque evidence, serializes revocation/role changes, and only then invokes the narrow materializer. Never treat a supplied UUID or non-empty reference as proof.

### HIGH — GOV-CATALOG-01: role and permission vocabulary is not constrained

`membership_roles.role_key` and `membership_permissions.permission_key` are free text. The materializer accepts any non-empty `role_key`; it does not enforce a canonical role catalog or the approved Organization Manager assignment lifecycle. The synthetic fixture containing `organization_manager` proves only that a string can be stored.

**Required:** identify the authoritative approved role/permission catalog and Organization Manager appointment source; enforce allowed keys and assignment/delegation policy in the trusted governance command. Preserve the Product Owner decision: Organization Manager may manage Workspace-shared Review Templates only within their own Workspace; no general Workspace/student access or private-template access follows from that role. Do not invent a new role or broad permission.

### MEDIUM — GOV-DOC-01: stale limitation comment in governance SQL

The final comment in `workspace_governance_events_draft.sql` said the ledger did not update `membership_roles` or `membership_permissions`, but the function body does materialize those projections transactionally. This was a documentation defect, not a missing projection implementation. The comment has been corrected to distinguish projection materialization from trusted authorization and role-catalog enforcement.

### Gate impact

These findings do not change the existing phase gate. G15 remains NOT ACCEPTED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. No application role is granted governance execution, no production authority is enabled, and no PR merge/main/production action is authorized.


---

## Exact-head reconciliation — 2026-12-31 (PR #15 head af1d998)

### Repository and CI evidence

- PR #15 remains Open / Draft / Unmerged. Base: `supervisor/phase2-independent-review-2026-12-03`; head branch: `implementation/phase2-supervisor-remediation-2026-12-04`.
- Exact head reviewed: `af1d998f649ba1b5290d6a843f7c84993a96cd42`.
- GitHub Actions run #1633 (ID `52578750691`) completed SUCCESS on this exact head. The `postgres-draft-tests` job completed successfully; all 33 principal workflow steps passed, including G15 Template and normalized Occurrence/DST structural tests, Workspace governance ledger tests, principal assertion/verifier-boundary test doubles, and role/privilege tests.
- This is synthetic draft-suite evidence only. It does not establish Production verifier trust, trusted human actor binding, full G15 command implementation, or end-to-end acceptance.

### Current branch inventory and architecture boundary

- The repository tree at this head still has placeholder-only `backend/`, `frontend/`, `deployment/`, `scripts/` and root `tests/` directories. The substantial Phase 2 material remains SQL/document/test drafts under `docs/phase2/`. Do not describe this as an implemented application/backend or production-ready service.
- Workspace role bootstrap grants Runtime read access to membership/role/permission projections but does not grant Runtime/Worker/Exporter execution of the governance materializer. The dedicated governance owner is NOLOGIN. This is a fail-closed boundary, not a usable trusted governance command path.
- Governance materializer inputs `actor_membership_id`, `authn_event_ref` and `authority_ref` remain caller-supplied references; non-empty references do not authenticate the caller or prove grant/delegation authority.
- `membership_roles.role_key` and `membership_permissions.permission_key` remain free-text fields in the inspected schema path; no canonical allowlist or approved Organization Manager appointment lifecycle was established.

### Findings carried forward

- **CRITICAL / OPEN / BLOCKING:** RF-01 authoritative read revocation and ownership-generation fencing; LIFECYCLE-ACTOR-01 verified actor binding/current authorization/replay safety; WS-ISO-01 Production principal/verifier trust.
- **HIGH / OPEN:** GOV-AUTH-01 trusted governance adapter; GOV-CATALOG-01 canonical role/permission vocabulary and appointment enforcement; G15 trusted Template commands and private-template isolation; Template-backed atomic Series+Review generation; lifecycle commands; full-intent idempotency; trusted temporal resolver; Workspace-local Outbox/Relay/Dispatcher and delivery-time authorization; command-level/race/rollback end-to-end tests.
- The Organization Manager concept for Workspace-shared Template management is already PO-approved. The remaining issue is verified binding to an authoritative role/permission catalog and trusted active Workspace membership, not a missing product decision.

### Gate

- G15: NOT ACCEPTED — structural foundation only; trusted commands, security and end-to-end QA remain open.
- Phase 2: NOT READY.
- Phase 3: NOT AUTHORIZED.
- D-014: SYNTHETIC-ONLY.
- No merge, main-branch change, production migration/deployment, production key/verifier, broad Runtime authority, notification delivery or real student/customer data is authorized.


---

## G15 occurrence-to-Review integrity follow-up — 2026-12-31

Exact head inspected: `5cc72f3a367e2c08660b3f05f520fce64afb55e0`.

### HIGH — G15-OCC-LINK-01: occurrence-to-Review cardinality and schedule snapshot are not enforced

Evidence:
- `review_series_occurrences` has unique sequence/date-time/offset keys, but `reviews.occurrence_id` is nullable and has no UNIQUE constraint. The composite FK therefore permits multiple Review rows to reference the same occurrence.
- There is no deferred/transaction-end invariant proving that every occurrence has exactly one generated Review. A Series can therefore have orphan occurrence rows or duplicate Review links if a future command writes an incomplete/inconsistent set.
- `guard_review_occurrence_link()` checks only Review local date and timezone against the occurrence. It does not compare the Series cadence offset, local time, UTC instant or UTC offset with a corresponding Review-side field; the current legacy Review row shape keeps `scheduled_at IS NULL` for Series rows and has no local-time/offset column.
- The current structural tests exercise occurrence UTC/DST consistency and occurrence immutability, but do not attempt duplicate Review-to-occurrence linkage, orphan occurrence sets, or mismatch of all schedule snapshot fields at the Review link boundary.

Impact:
- The occurrence is described as the normalized authoritative schedule record, but the relational model does not yet enforce a one-to-one generated Review mapping or completeness of the generated set. Downstream queries may encounter duplicate Reviews for one scheduled occurrence or a Review whose own stored date/timezone representation is incomplete relative to the authoritative occurrence.

Required correction before G15 acceptance:
1. Enforce at most one Review per occurrence with a UNIQUE constraint on `reviews.occurrence_id` (or an equivalent composite unique key), while preserving NULL for legacy rows.
2. Add a transactionally enforceable completeness invariant for template-versioned Series: each expected occurrence has exactly one Review and no extra Series-generated Review exists. Use a deferred constraint trigger or a single trusted atomic command with independently tested postconditions; a plain FK is insufficient.
3. Define the authoritative schedule read contract explicitly. Either make the occurrence the sole source and ensure all Review schedule reads join it, or persist the full Review-side snapshot and compare local date/time/timezone/offset/UTC instant against the occurrence. Do not retain ambiguous duplicated fields.
4. Add negative and concurrency tests for duplicate occurrence linkage, missing Review, extra Review, mismatched schedule fields and rollback of the complete Series+occurrence+Review set.

This finding is HIGH / OPEN. It is an additional G15 structural integrity gap, not evidence of an exploitable production path: the new tables remain FORCE RLS with no policies and no application grants, and no trusted G15 creation command is present. Exact-head CI #1634 passed the existing suite but does not cover these missing assertions.

Gate unchanged: G15 NOT ACCEPTED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 SYNTHETIC-ONLY.


## Private Template restoration after Workspace reactivation — 2027-01-01

Exact head inspected: `5b8cd5abe938e223a7c8b326578a4cea29fe5a16`.

### HIGH — G15-TPL-RESTORE-01: Workspace reactivation bypasses private-owner revalidation

Evidence in `workspace_review_templates_draft.sql`:
- The lifecycle transition matrix explicitly permits `workspace_inactive` → `active`.
- The trigger requires `ownership_revalidated_at`, an active owner membership and an active revalidating membership only for `owner_locked` → `active`.
- The branch for all other transitions rejects changes to the revalidation fields but does not require revalidation for `workspace_inactive` → `active`.
- The trigger does not check that the private Template owner is still active on that transition.

The existing `workspace_review_templates_tests.sql` tests the `owner_locked` → `active` path, but does not exercise Workspace deactivation/reactivation for a private Template, an inactive owner at Workspace reactivation, or the required per-Template explicit restore evidence.

Impact: a future lifecycle command could reactivate a private Template merely by changing its state from `workspace_inactive` to `active`, without proving that the original owner is currently active or recording the explicit per-Template revalidation required by the Product Owner's Workspace reactivation policy. This is inconsistent with the rule that Workspace reactivation must not automatically reactivate Templates and each Template requires an explicit restore. Current tables remain FORCE RLS with no policies and no application grants; this is a structural invariant gap, not evidence of an exposed production path.

Required correction before G15 acceptance:
1. For a private Template, prohibit `workspace_inactive` → `active` unless the original owner is currently active and explicit, current per-Template revalidation evidence is supplied by an authorized restore command.
2. Ensure shared Template restoration also occurs through an explicit authorized per-Template command, not an automatic Workspace-wide state flip.
3. Add regression tests for private/shared Template reactivation, inactive owner, missing/stale revalidation evidence, and attempted bulk Workspace reactivation; verify failed transitions leave state and audit events unchanged.
4. Keep verified actor binding and current owner/manager authorization in the trusted command; the trigger's membership checks are not authentication or authorization.

This finding is HIGH / OPEN. It is separate from the existing G15 Template command/actor-authority blocker and must be tracked independently.

Gate unchanged: G15 NOT ACCEPTED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 SYNTHETIC-ONLY.


## Template Version to Series binding integrity — 2027-01-01

Exact head inspected: `0caff759d7ffea57a571a6c6065e47c01163f652`.

### HIGH — G15-TPL-VERSION-BIND-01: Series snapshot is not constrained to the selected Published Template Version

Evidence:
- `workspace_review_series_occurrences_draft.sql` adds `review_series.template_id`, `template_version_id` and `scheduled_local_time`, with a composite FK proving only that the version belongs to the Template.
- The `review_series_scheduling_model_shape_ck` constraint checks non-null shape for `template_versioned`, but does not require the referenced version to be `published`, nor compare the Series' `scheduled_local_time` with `review_template_versions.scheduled_local_time`.
- `guard_review_series_occurrence()` compares each occurrence's time to the Series snapshot, not to the selected Template Version. Thus an internally consistent Series/Occurrence set can still diverge from the immutable Published Version it claims to instantiate.
- The existing `guard_review_series()` in `workspace_review_progress_draft.sql` validates legacy date-only fields and synthetic writer identity, but does not validate Template/version state or time binding. The current `start_review_series()` signature does not accept Template/version identity and does not implement the approved Template-backed Series command.

Impact: the relational constraints do not prove that a Template-versioned Series was created from an eligible Published Version or that it preserved that version's configured local time. A future faulty command could persist a Draft-version reference or an altered schedule snapshot while satisfying the present FK and occurrence checks.

Required correction before G15 acceptance:
1. Add a trusted Template-backed Series creation path that locks/revalidates the Template and exact selected Version at the serialization point, requires the Template to be active/unarchived and the Version Published, and never substitutes a newer version.
2. Enforce equality between Series `scheduled_local_time` and the selected Version's immutable local time, either through a carefully designed database invariant/trigger or an atomic command with independently tested postconditions and a documented single source of truth.
3. Add negative tests for Draft/Discarded/foreign Template Version references, archived/locked Template, mismatched local time, and concurrent archive/publish/create races.
4. Keep current actor, owner/Organization Manager authority and Workspace scope checks in the trusted command; a valid FK is not authorization.

This finding is HIGH / OPEN and distinct from the missing trusted command implementation. It is not evidence of a production exploit: Template/Occurrence access remains fail-closed and no trusted G15 Series command is present.

Gate unchanged: G15 NOT ACCEPTED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 SYNTHETIC-ONLY.


## G15 atomic Series creation and normalized occurrence integration — 2027-01-01

Exact head inspected: `a62ed5997fa1977415ee940d69b93d774be86961`.

### HIGH — G15-SERIES-ATOMIC-01: No atomic Template-backed Series creation command

Evidence:
- `workspace_review_series_occurrences_draft.sql` explicitly states in its LIMITATIONS that no Series-creation command populates the Template/version columns and normalized occurrences, and that all-Reviews atomic creation is not implemented.
- `workspace_review_progress_draft.sql` exposes `start_review_series(...)` for the legacy date-only model and `generate_review_for_offset(...)` which generates one Review per invocation. It does not create Template-backed occurrences and does not atomically generate the complete set of Reviews for a Series.
- The generation race shell test exercises concurrent calls to the per-offset legacy generator; it does not establish atomic all-occurrence/all-Review creation for a Template-backed Series.

Impact: the implementation does not meet the PO-approved transaction contract: create the Series and its entire Review set in one database transaction, with any failure rolling back the entire operation. A caller orchestrating one call per offset across transactions can leave a partial Series. The synthetic writer gate reduces current exposure but does not satisfy the required design or acceptance criteria.

Required correction:
1. Implement one trusted Template-backed command that accepts canonical intent and, in one transaction, locks/revalidates current actor authority, Student eligibility, Template ownership/scope/state, exact Published Version and Workspace timezone; persists Series snapshot, all normalized occurrences, all corresponding Review rows, idempotency result and Outbox events.
2. Ensure any failure at any insert/validation point rolls back the complete set; no partially usable scheduled Series is externally visible.
3. Preserve concurrency semantics for same-key/same-intent replay, same-key/different-intent conflict, and different-key duplicate active Series prevention at the database boundary.
4. Add tests for injected failures at each stage, full-set rollback, same-key concurrent starts, changed-payload conflict, different-key concurrent duplicate starts, and transaction visibility.
5. Keep this path disabled for Runtime until verified-principal and authority blockers are closed.

### HIGH — G15-OCC-GEN-01: Normalized occurrences are not integrated with Review generation

Evidence:
- `workspace_review_series_occurrences_draft.sql` defines `review_series_occurrences` and requires a Template-versioned Review to reference an occurrence, but its own LIMITATIONS state that no Series-creation command populates occurrences.
- The existing `generate_review_for_offset(...)` writes a Review using legacy Series offset/date/timezone columns and does not create or bind an occurrence_id.
- The occurrence guard verifies local date/time/timezone/UTC mapping, but no current command composes it with Review generation into a complete, atomic Template-backed operation.

Impact: the normalized schedule model is currently a disconnected schema draft rather than the authoritative executable scheduling path. The new PO-approved Template-local-time policy, DST evidence and occurrence linkage are therefore not end-to-end implemented or tested.

Required correction:
1. Replace/extend the legacy per-offset path with a Template-backed command that creates one occurrence and exactly one Review per cadence offset.
2. Enforce one-to-one Review/occurrence linkage and complete-set invariants, including unique non-null `reviews.occurrence_id`, and ensure no orphan occurrence or missing Review can commit.
3. Make all schedule reads use one documented authoritative source (prefer normalized occurrence for Template-backed Reviews); do not allow divergent duplicated schedule fields to be independently consumed.
4. Add negative and concurrency tests for duplicate links, orphan/missing rows, mismatched local date/time/timezone/UTC offset, DST ambiguity evidence, and all-or-nothing rollback.

These are HIGH / OPEN implementation blockers. They overlap with but are distinct from G15-OCC-LINK-01 and G15-TPL-VERSION-BIND-01: the prior findings concern constraints on persisted rows; these findings concern the missing trusted atomic command and disconnected normalized model.

Gate unchanged: G15 NOT ACCEPTED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 SYNTHETIC-ONLY.


## G15 Series uniqueness, replacement lifecycle and Outbox transaction review — 2027-01-01

Exact PR head inspected: `f3db68e460863f3587f262345ea2490f80aff0dc`.

### HIGH — G15-ACTIVE-UNIQUE-01: At-most-one active Series per Student is not enforced at the database boundary

Evidence:
- The base `review_series` table contains identity, student, source Activity, start snapshot, cadence, idempotency key and fingerprint fields. It has no persisted Series lifecycle/status field.
- The normalized occurrence migration adds scheduling-model and Template/version snapshot fields, but no Series lifecycle state or active-state representation.
- The only Series uniqueness constraints in the inspected schema are `(review_series_id, student_id)` and global `idempotency_key`. Neither prevents two distinct idempotency keys from creating two active Series for the same Student.
- `reviews_series_offset_key` and occurrence uniqueness constrain rows within a Series; they do not enforce uniqueness across Series for one Student.
- No partial unique index, exclusion constraint, or serialized trusted command implementing the PO-approved active-Series invariant was found in the inspected G15 SQL.

Impact: two concurrent requests using different valid idempotency keys can create two Series for the same Student if a future command relies only on the current schema. This violates the PO-approved maximum of one active `scheduled` Series per Workspace/Student. Since Series lifecycle state is not represented, the schema cannot distinguish active from completed/cancelled Series for this invariant.

Required correction:
1. Add an explicit, constrained persisted Series lifecycle state with only the approved values and transition semantics; do not infer active status from Review rows.
2. Enforce one active `scheduled` Series per Student with a database-level partial unique index or an equivalently strong serialized database invariant. In the per-Workspace database, Student identity is already Workspace-local; document how the invariant maps to `(workspace_id, student_id)` globally.
3. Ensure the trusted creation command serializes competing different-key requests and maps the losing request to a deterministic conflict without leaving partial rows.
4. Add two-session race tests with different idempotency keys, plus tests proving completed/cancelled Series no longer block a new Series and a failed creation rolls back all state.

Status: HIGH / OPEN. This is a database invariant gap, not evidence of a currently exposed production path; G15 writes remain fail-closed.

### HIGH — G15-REPLACEMENT-01: Replacement relationship and linear successor invariant are absent from the Series schema

Evidence:
- The inspected `review_series` definition has no `replaces_series_id`, replacement reason or successor relation.
- No unique constraint limits a cancelled Series to at most one successor, and no FK/check enforces same-Student replacement, same-Workspace scope, prior-cancelled-only replacement or no branching.
- No cancellation/replacement command or Series lifecycle event path is present in the inspected SQL. The current per-offset Review generation function does not implement these operations.

Impact: the approved replacement policy cannot be represented or enforced at the database boundary. A future application-only check would be vulnerable to concurrent replacement requests creating multiple successors or linking a Series to the wrong Student/Workspace or to a non-cancelled predecessor.

Required correction:
1. Add a self-referencing replacement relation with composite Student/Workspace scope integrity and a required normalized replacement reason captured immutably.
2. Enforce prior Series is cancelled before successor creation, same Student and Workspace, and at most one successor per predecessor; prevent cycles and non-linear branching.
3. Implement cancellation + replacement as one authorized transaction with audit/event append and the approved handling of completed and in-progress Reviews.
4. Add concurrent two-successor race tests, wrong-Student/Workspace tests, active-predecessor rejection, cancelled-predecessor acceptance, cycle/branch rejection and rollback tests.

Status: HIGH / OPEN. This is separate from the general missing lifecycle command finding: it identifies the absent relational representation and concurrency-safe linear-chain invariant.

### HIGH — G15-OUTBOX-ATOMIC-01: Approved Workspace-local Outbox topology has no implementation in the inspected G15 SQL

Evidence:
- The Product Owner-approved Outbox decision requires the Outbox table to live in each Workspace database so the Series mutation and Outbox event commit in the same local transaction; central relay is asynchronous.
- The inspected changed-file inventory contains the Outbox/Relay proposal and policy decision documents, but no G15 Workspace-local Outbox schema, append function, claim/ack contract or central Inbox implementation.
- The normalized occurrence SQL explicitly lists Outbox as not implemented; the Series creation/generation functions contain no Outbox insert or transactional event append.
- The inspected G15 tests do not exercise Series mutation + Outbox atomic commit/rollback, Relay crash/replay, central deduplication or tenant-scoped relay credentials.

Impact: even after a Series cancellation/replacement command exists, the system could commit the domain state without a durable notification event, violating the approved atomic enqueue contract. Conversely, a separately committed enqueue could announce a state change that rolled back. The current design document is not executable evidence.

Required correction:
1. Add a Platform-governed Workspace-local Outbox schema with immutable event facts, stable event/idempotency key, schema version, validated Workspace identity and minimal encrypted payload/reference fields.
2. Append required events inside the same transaction as Series cancellation/replacement; an Outbox insert failure must roll back the Series mutation.
3. Define narrowly scoped Relay claim/ack access and a central Inbox uniqueness/deduplication contract; do not grant ordinary Runtime, Worker, counselor, student, parent or Workspace manager direct payload access.
4. Add exact-head synthetic tests for atomic commit/rollback, relay lease expiry, crash after central acceptance before local acknowledgement, duplicate replay, wrong-Workspace routing and least-privilege access.
5. Keep delivery disabled until RF-01 transfer-vs-delivery serialization and Platform Security principal/credential approvals are complete.

Status: HIGH / OPEN. This is not an authorization to add production grants or enable notification delivery.

### Exact-head CI observation

At the time of this review, GitHub Actions push run #1638 (ID `53184554954`) had started on exact head `f3db68e460863f3587f262345ea2490f80aff0dc` and was still `in_progress`; no pull_request-triggered run was returned. No pass/fail conclusion is claimed. The current review addendum itself will create a new commit, which requires a separate exact-head CI result.

### Gate

- G15: NOT ACCEPTED.
- Phase 2: NOT READY.
- Phase 3: NOT AUTHORIZED.
- D-014: SYNTHETIC-ONLY.
- PR #15 remains Open / Draft / Unmerged; no merge, main-branch update, production migration/deployment, production grants, notification delivery or real student/customer data is authorized.


## G15 idempotency concurrency and Series lock-order follow-up — 2027-01-01

Exact PR head inspected: `e05d7d5a9705f5829cee40f7855651d02c208d62`.

### MEDIUM — G15-SERIES-IDEMP-RACE-01: Same-key Series-start concurrency is not covered by a deterministic race test

Evidence:
- `start_review_series(...)` performs an initial lookup by `idempotency_key`; if absent, it attempts the insert and catches `unique_violation`, then re-reads the key and returns the winning Series when the immutable request inputs match.
- The database's global-per-Workspace unique constraint on `review_series.idempotency_key` provides a useful serialization point for concurrent identical keys.
- `workspace_review_progress_tests.sql` tests sequential same-key replay and changed-intent conflict, but does not run two concurrent `start_review_series` calls.
- `workspace_review_generation_race.sh` tests concurrent `generate_review_for_offset` calls only. It does not exercise Series-start idempotency, transaction rollback recovery, or changed-payload collision under concurrent start.
- The current start function's catch-and-reread behavior depends on transaction isolation/snapshot visibility. No explicit isolation-level contract or test establishes the required same-key wait-and-replay behavior for every supported caller transaction mode.

Impact: the intended same-key concurrency contract is plausible under ordinary READ COMMITTED behavior, but it is not established by current executable evidence. A repeatable-read/serializable caller may have different visibility/retry behavior after a unique conflict. Do not claim the PO-approved concurrent start semantics are implemented until the supported isolation and retry contract is explicit and tested.

Required correction:
1. Define the supported transaction isolation level for the trusted Series command and its behavior after unique-key conflict; prefer an explicit command contract rather than relying on unspecified caller defaults.
2. Add deterministic two-session start tests for same key/same canonical intent, same key/different intent, first transaction rollback, and concurrent starts where the Activity/Workspace scheduling snapshot changes.
3. Assert both successful callers receive the same Series ID, exactly one Series row persists, the loser never returns a false success, and rollback permits the waiting caller to become the creator.
4. Keep authorization-before-replay and current actor/object authority checks in the future trusted command; the existing synthetic-writer role check is not a substitute for verified human actor authorization.

Status: MEDIUM / OPEN — evidence/test gap, not a demonstrated duplicate-row defect. The unique idempotency constraint remains a positive structural control.

### MEDIUM — G15-SERIES-LOCK-ORDER-01: Cross-command lock order is not yet specified or testable

Evidence:
- `generate_review_for_offset(...)` locks the Series row with `SELECT ... FOR UPDATE` before reading/creating the Review and generation-command record.
- No Template-backed create, cancellation, replacement, completion or Outbox command exists yet, so there is no shared lock-order contract across those future operations.
- Existing race tests cover only the per-offset generator's Series-row lock. They do not cover generation racing with cancellation/replacement, Template archive/version publication, Student transfer/ownership cutover, or Outbox event append.

Impact: future commands can deadlock or violate state invariants if they acquire Student, Template, Series, Review and Outbox locks in inconsistent order. More importantly, a generator that commits after cancellation or a transfer cutover could violate lifecycle or authorization policy unless the command serialization point is explicitly defined. RF-01 remains the authoritative blocker for transfer-vs-protected-read/delivery ordering; a local Series lock alone cannot solve it.

Required correction:
1. Publish one lock-order matrix for all G15 commands, including Template/Version, Student/ownership authority, Series, Occurrence, Review, idempotency record and Workspace-local Outbox rows.
2. Require create/cancel/replace/complete/generate commands to use compatible ordering and revalidate lifecycle state after acquiring the serialization locks.
3. Add deterministic two-session tests for generate-vs-cancel, concurrent replacement, archive-vs-create, and Outbox append rollback. Add deadlock detection/retry semantics without blind replay of uncertain commits.
4. Explicitly separate local Workspace transaction serialization from Control Plane ownership fencing; do not claim Series locks close RF-01.

Status: MEDIUM / OPEN — future-command architecture and testability gap. No unsupported claim is made that a currently enabled Runtime path can perform these operations.

### Exact-head CI and repository status

- PR #15 head at this review: `e05d7d5a9705f5829cee40f7855651d02c208d62`.
- PR remains Open / Draft / Unmerged; base is `supervisor/phase2-independent-review-2026-12-03`, not `main`.
- No push or pull_request workflow run was returned for exact head `e05d7d5a9705f5829cee40f7855651d02c208d62` when checked. No CI pass is claimed for this head.
- The previous run #1638 belongs to the prior head and was still in progress when last checked; it is not evidence for this commit.

Gate unchanged: G15 NOT ACCEPTED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 SYNTHETIC-ONLY.
