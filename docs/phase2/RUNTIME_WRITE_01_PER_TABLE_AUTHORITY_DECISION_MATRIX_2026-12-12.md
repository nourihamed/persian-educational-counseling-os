# RUNTIME-WRITE-01 — Per-table authority decision matrix

**Date:** 2026-12-12  
**Status:** Supervisor proposal for Product Owner / Platform Security review — NOT APPROVED  
**PR:** #15 (Open / Draft / Unmerged)  
**Boundary:** D-014 synthetic-only; no production grants or real data  
**Related inventory:** `RUNTIME_WRITE_REMAINING_TABLE_AUTHORITY_MATRIX_2026-12-12.md`

## 1. Purpose and decision boundary

The 19 rows below are the original broad-grant targets. A follow-up change has since narrowed `student_plan_versions` UPDATE to `status` and `published_at` only, including when the optional PlanItem extension is absent; its INSERT remains explicitly column-scoped. The other targets still require individual authority review. This document converts the inventory into explicit candidate authority contracts so grants can be narrowed without silently removing product behavior.

This is a proposal, not a grant approval. It does not decide the final business actor for any unresolved command, authorize production writes, or change SQL grants. Where trusted-principal binding is absent, a database function that accepts a caller-supplied membership UUID is not an acceptable substitute.

### Shared controls required for every write path

1. Resolve the acting platform principal from a verified authentication context; never trust a client-supplied `membership_id`, `student_id`, `workspace_id`, or recipient ID as proof of authority.
2. Resolve current Workspace membership and the exact student/counselor assignment at command execution time. Enforce object-level authorization and fail closed on missing, stale, or ambiguous authority.
3. Enforce tenant and student scope in both command logic and database constraints/RLS. Workspace database isolation is not a substitute for counselor-to-student authorization.
4. Use typed commands with allowlisted fields. No generic table-update endpoint or arbitrary JSON patch.
5. Define append-only audit events for create, publish, schedule, enrollment, correction, archive and other consequential transitions. Include actor, subject, command, reason, correlation/idempotency key and timestamps.
6. Make retries idempotent. A replay with a different payload must fail; authorization must be rechecked before returning sensitive prior results.
7. Test both allowed and denied paths, including cross-tenant, cross-student, role inheritance, direct SQL, stale assignment, concurrent transfer/freeze and retry/replay.
8. Keep Runtime, Worker, Exporter, Function Owner, synthetic writers and table owner as separate identities. A service role must not impersonate a human actor.

## 2. Candidate table contracts

| Table | Current Runtime write surface | Candidate write owner and operation | Required field/transition restrictions | Required evidence before grant |
|---|---|---|---|---|
| `program_templates` | INSERT + UPDATE | Candidate: Platform curriculum command for platform-owned templates; Workspace manager/curriculum editor command only for Workspace-owned templates. Runtime direct DML should be removed. | Ownership/source discriminator is not present in this table. Add/approve an ownership model before permitting Workspace edits. Template status transitions draft→published→archived need separate permissions; archive is not delete. | Ownership schema decision; manager/editor role contract; publish/archive audit; cross-Workspace negative tests. |
| `program_versions` | INSERT + UPDATE | Candidate: template author creates draft; separately authorized publisher publishes. Prefer append-new-version, not mutation of published content. | Existing trigger blocks UPDATE/DELETE only when OLD.status is published. Draft edits and publication actor are not independently authorized by that trigger. Keep template ownership consistent; version_no unique per template; immutable after publish. | Actor/publisher matrix; draft-edit column allowlist; publish concurrency test; published immutability tests; audit/idempotency. |
| `student_plans` | INSERT + UPDATE | Candidate: responsible counselor creates/assigns plan through a verified plan command. Student/guardian access should not create or reassign a plan by direct DML. | Student binding should be immutable after creation. Do not allow changing student_id to reassign an existing plan. Plan must remain inside the counselor's current authorized student scope. | Trusted actor binding; responsible-counselor policy; student_id immutability test; cross-counselor and transfer tests. |
| `student_plan_versions` | INSERT (explicit column list); UPDATE(`status`,`published_at`) only | Candidate: dedicated plan command for version creation; separately authorized publication transition. Runtime UPDATE is now column-scoped in the base role bootstrap. | Content, input snapshot, rule version, ownership, approval and identity fields cannot be updated by Runtime. Existing trigger still protects legacy and published rows. INSERT remains direct but explicit-column; actor authorization for creation is not thereby approved. | Column-by-column role tests; positive/negative version tests; publication and migration immutability tests; direct SQL bypass tests; verified author/publisher. |
| `subjects` | INSERT + UPDATE | Candidate: Platform command for platform reference curriculum; Workspace curriculum editor only for approved Workspace-custom subjects. Runtime direct table DML should be removed. | `source_kind` distinguishes platform_reference/workspace_custom, but table grants do not enforce source ownership. Platform references must be immutable to Workspace roles. Subject key uniqueness and grade scope must be preserved. | Product decision on custom curriculum ownership; source-aware RLS/command tests; no cross-Workspace or platform-reference mutation. |
| `chapters` | INSERT + UPDATE | Candidate: Platform curriculum command for reference chapters; Workspace curriculum editor only beneath a Workspace-custom subject. | Parent subject source/ownership must be checked on every command. Existing FK alone does not prevent editing a chapter under a platform-owned subject. Archive referenced nodes; do not cascade-delete. | Parent-source authorization tests; ordering/uniqueness tests; archive/reference tests. |
| `topics` | INSERT + UPDATE | Candidate: Platform curriculum command for reference topics; Workspace curriculum editor only beneath a Workspace-custom chapter. | Parent chapter→subject ownership must be resolved transitively. No moving a topic across unauthorized curriculum trees. Archive referenced nodes. | Transitive ownership tests; ordering/uniqueness; cross-Workspace negative tests. |
| `student_topic_mastery` | SELECT only; Runtime/Worker/Exporter/Function Owner DML revoked in Phase 2 | Candidate: derived assessment/progress command only after Phase 16 defines mastery semantics; no direct Runtime write in Phase 2. | Mastery is a computed educational interpretation, not a counselor-editable arbitrary score. Require provenance, source assessment, calculation version, assessed_at and reproducible derivation before enabling. | Phase 16 approved model; formula/version decision; provenance and recomputation tests. |
| `test_definitions` | INSERT + UPDATE | Candidate: verified counselor/assessment-author command within assigned student/Workspace context; separate publish authority. | Parent definition is not protected by the published-version trigger. Its title, subject, topic, test_kind, scoring policy and author need per-field authority. A published version must not be reinterpreted by later parent-row edits. | Assessment author/publisher role matrix; parent-vs-version immutability contract; audit; cross-student tests. |
| `test_definition_versions` | INSERT + UPDATE | Candidate: test-author command creates draft; publisher command performs draft→published only. | Existing guard protects publication lifecycle and immutable published versions. Verify draft actor and exact mutable columns; version/test parent binding immutable; publication snapshot must be complete and consistent with question membership. | Existing WS-ROLE-15/17 tests plus actor tests, column grants, publication race and immutable-version regression. |
| `test_definition_version_questions` | INSERT + UPDATE | Candidate: test-author command mutates membership/order only while parent version is draft; no writes after publish. | Existing trigger rejects mutation when version is published. Validate question source ownership, topic compatibility, unique item membership/order, and atomic publication consistency. Item-bank ownership is explicitly not modelled yet. | Item source/ownership decision; draft-author authority; published immutability; concurrency and cross-Workspace tests. |
| `exams` | INSERT + UPDATE | Candidate: responsible counselor creates/schedules exam; student-originated exam creation only if a separate PO-approved flow exists. | Student scope must be checked at command time. Exam identity, student binding and scoring-policy snapshot should be immutable after publication/scheduling; rescheduling requires reason and audit. | Counselor/student origin matrix; trusted principal; transfer-freeze; schedule/reschedule/idempotency tests. |
| `classes` | INSERT + UPDATE | Candidate: responsible counselor or authorized class manager command; not a generic Runtime update. | Class subject, kind, title and instructor metadata need role/field constraints. Class ownership must be explicit or resolvable through the student/counselor assignments; the current row has no explicit owner field. | Class ownership model; role matrix; cross-counselor isolation and participant consistency tests. |
| `class_sessions` | INSERT + UPDATE | Candidate: class manager schedules/reschedules; Worker may read only unless a separately approved scheduling job is defined. | Class parent authority required. Validate starts_at<ends_at, timezone_name, reschedule reason, and immutable history/audit of prior times. Prevent edits after attendance/linked execution facts unless correction command is used. | Timezone/reschedule contract; lock/concurrency tests; attendance-linked mutation tests; actor audit. |
| `class_participants` | INSERT + UPDATE | Candidate: class manager enrollment/withdrawal command; student self-enrollment only if explicitly approved and scoped. | Composite (class_id, student_id) relation must be checked against the student’s current Workspace and class owner. State transition enrolled↔withdrawn needs defined re-enrollment policy and timestamps. Do not overwrite historical participation silently. | Enrollment authority decision; transition/audit tests; duplicate/replay and cross-student tests. |
| `counselor_notes` | INSERT + UPDATE | Candidate: verified author creates note; author or currently responsible counselor may append a correction/closure event under explicit policy. Direct content overwrite should be prohibited or versioned. | `private_to_author` vs `workspace_scoped` visibility must be enforced on reads and writes. Author membership must come from verified principal. Transfer must preserve history without exposing prior counselor identity where PO decided so. | Sensitive-data access matrix; note correction/version policy; transfer redaction tests; audit and export denial tests. |
| `private_file_objects` | SELECT only; Runtime/Worker/Exporter/Function Owner DML revoked in Phase 2 | Candidate: dedicated file-ingestion/storage service command; Runtime may request upload through an API but must not directly mutate object metadata. | Quarantine→available requires verified malware/content scan and integrity checks. Object key must never be a URL; encryption key version and storage provider must be controlled. Student/Workspace ownership and transfer freeze must be checked on every read/write/download. | Platform Security approval for storage, scan, encryption/key lifecycle and signed access; file lifecycle and cross-tenant download tests. |
| `notification_preferences` | SELECT only; Runtime/Worker/Exporter/Function Owner DML revoked in Phase 2 | Candidate: self-service preference command; possibly guardian preference command only for verified guardian principal and permitted notification categories. | `platform_user_id` must be derived from authenticated principal, not request payload. Current table has no self-principal RLS policy, so no direct app writes are permitted. Enforce allowed notification_type vocabulary and recipient ownership in a future command. | Verified principal mapping; guardian scope decision; self/cross-user tests; audit of preference changes. |
| `in_app_notifications` | SELECT only; all Runtime/Worker/Exporter/Function Owner DML revoked in Phase 2 | No verified notification creation/recipient command or delivery-state schema exists. Worker retains SELECT only. | Current schema has `read_at` but no explicit delivery state/attempt fields. Until the schema separates immutable recipient/payload, worker delivery metadata and recipient read-state, no application identity may write this table. | Approve delivery-state schema and command owners; then add exact per-column grants and recipient/subject/idempotency tests. |

## 3. Supervisor findings from this pass

### RESOLVED IN SYNTHETIC DRAFT — NOTIFICATION-WRITE-01: notification table write freeze

The base role bootstrap now revokes INSERT/UPDATE/DELETE on `in_app_notifications` from Runtime, Worker, Exporter and Function Owner. Worker is SELECT-only; Runtime retains SELECT but no direct notification creation or recipient-read mutation. This avoids granting Worker writes to `read_at` when the schema has no separate delivery-state/attempt fields and avoids trusting unverified recipient IDs.

Role tests assert SELECT for Runtime/Worker, no table-level DML for Runtime/Runtime login/Worker/Worker login/Exporter/Function Owner, and no per-column INSERT/UPDATE for Runtime/Runtime login/Worker/Worker login. The boundary is temporary fail-closed containment. Re-enable writes only after the notification schema separates immutable intent, worker delivery metadata and recipient read-state, and Platform Security approves verified recipient/actor binding.

### RESOLVED IN SYNTHETIC DRAFT — RW-19-02: student plan version UPDATE surface

The bootstrap now revokes table-level Runtime UPDATE and grants only `UPDATE(status,published_at)`. This is applied immediately after the base broad grant, outside the optional PlanItem extension block, so it remains effective in databases where that extension is not installed. The extension block additionally revokes UPDATE from all other known version columns. Tests assert that both Runtime and Runtime login can update the two publication fields and cannot update any other column. Existing plan workflow tests verify publication, while table-owner tests independently verify the legacy/published immutability triggers.

GitHub Actions run #1312 passed on code commit `1ca2f3b851ddda605190250063db66ce9e7257d3` (34/34 workflow steps). A temporary diagnostic notice was removed afterward; exact-head CI for the final cleaned-up branch head is still required. This closes only the broad UPDATE sub-issue in the synthetic draft. Runtime INSERT remains explicitly column-scoped but its trusted-author/command authority is unresolved, so the `student_plan_versions` row remains within RUNTIME-WRITE-01 scope.


### HIGH — RW-19-03: curriculum source ownership is not enforced by the current broad grants

Subjects distinguish platform reference from Workspace custom, but chapters/topics have only parent FKs and the general Runtime grant can mutate platform-owned curriculum unless another boundary exists. A FK validates existence, not authority.

**Required:** establish ownership propagation and source-aware command/RLS rules; platform reference curriculum must not be mutable by Workspace Runtime. Add cross-Workspace and platform-reference negative tests.

### HIGH — RW-19-04: sensitive notes and file metadata need stronger command boundaries

Counselor notes encode author and visibility; private files encode student, object key, encryption version and quarantine state. Table-level Runtime INSERT/UPDATE is not enough to prove author visibility, upload scanning, key lifecycle or transfer-safe access.

**Required:** verified-principal command paths, field-level ownership, audit, transfer fencing and Platform Security approval for file storage/key/scanning operations.

### MEDIUM — RW-19-05: class ownership and scheduling authority are under-specified

Classes have no explicit owner field in the current schema; sessions inherit a class ID but no counselor authority contract is visible in the table definition. Participant rows need distinct class-manager and possible student self-service permissions.

**Required:** explicit ownership resolution and schedule/reschedule/participant transition contracts before grants are narrowed or approved.

## 4. Execution order (no hidden PO decisions)

1. **Can be implemented after the schema contract is agreed:** notification delivery metadata split and worker column-level grant tests. This changes the schema and therefore requires a focused design review before implementation.
2. **Requires Platform Security / trusted-principal approval:** counselor notes, private files, notification recipient operations, all human-actor commands, class/student cross-object authorization.
3. **Requires Product Owner decision:** ownership/editing of Workspace-custom curriculum; student self-enrollment in classes; who can author/publish test definitions; whether students may originate exams; correction/version semantics for counselor notes.
4. **Requires Phase 16:** student_topic_mastery writes and derived mastery provenance.
5. **Remaining plan-version authority:** UPDATE is narrowed to publication fields; Runtime INSERT still needs a verified-author command/actor contract and regression coverage before it can be approved.

## 5. Test acceptance template

For each table, CI must contain:
- authorized actor can perform the approved command;
- unauthorized role and wrong counselor cannot perform it;
- same Workspace but wrong student cannot perform it;
- another Workspace cannot read or write it;
- direct table DML cannot bypass the command boundary;
- disallowed columns and state transitions fail;
- replay with identical key/payload is idempotent and changed payload fails;
- stale membership/assignment or transfer-freeze is rechecked at execution time;
- audit record is atomic with the mutation;
- concurrent conflicting transitions serialize or fail safely.

## 6. Gate and non-authorization statement

This matrix is a supervisor proposal. It is not a Product Owner decision, Platform Security approval, or production grant authorization. No SQL grant changes are made by this document.

RUNTIME-WRITE-01 remains **HIGH / OPEN** until all 19 tables have approved authority contracts, corresponding least-privilege grants and executable regression tests. PR #15 remains Open/Draft/Unmerged; D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 7. Implementation follow-up — PlanVersion UPDATE least privilege

The base role bootstrap now applies a table-level UPDATE revoke and grants only `status` and `published_at`, regardless of whether the optional PlanItem extension is present. The role test checks every other column for Runtime and Runtime login; the PlanItem test checks the allowed publication columns and denies content/identity/approval columns; migration tests separately exercise Runtime ACL denial and table-owner trigger enforcement for legacy and published rows. Run #1312 passed the functional code head (34/34); a later cleanup removed temporary diagnostic output and requires a final exact-head run.


### RESOLVED IN SYNTHETIC DRAFT — PHASE16-MASTERY-WRITE-01

The base role bootstrap now revokes INSERT/UPDATE/DELETE on `student_topic_mastery` from Runtime, Worker, Exporter and Function Owner while preserving Runtime SELECT. The role test checks table-level and per-column INSERT/UPDATE privileges for both Runtime and Runtime login. This is a fail-closed Phase 2 boundary only; Phase 16 must approve mastery provenance, source assessment, calculation version, recomputation and the authorized writer before writes can be reintroduced.


## 8. Implementation follow-up — notification write freeze

Runtime and Worker are now SELECT-only on `in_app_notifications`; application DML is revoked pending a typed creation/recipient command and explicit delivery-state columns. The schema currently has `read_at` but no delivery metadata, so Worker must not mutate recipient-owned read state or immutable notification payload. Regression coverage checks table-level and column-level denial for Runtime/Runtime login/Worker/Worker login and confirms Runtime/Worker SELECT remains. Exact-head CI is pending for the commit containing this change.


## 2026-12-12 — Notification write freeze exact-head verification

GitHub Actions run #1335 passed on code/test commit `11cb249f15f50d786ab445b47c060b1f23097796` (34/34 workflow steps, no failures). It verifies Runtime/Worker SELECT-only notification access, table-level and per-column DML denial, and the updated WS-ROLE-10 / WS-ISO-09 test expectations. The earlier failure was an obsolete test expecting Worker UPDATE to reach RLS; it has been corrected to assert privilege denial. No notification write grant was restored. Exact-head CI is still required for the documentation-only reconciliation that follows this code/test commit.


### RESOLVED IN SYNTHETIC DRAFT — NOTIFICATION-PREFERENCES-WRITE-01

Runtime/Worker/Exporter/Function Owner INSERT/UPDATE/DELETE on `notification_preferences` are revoked; Runtime and Worker retain SELECT. The table stores `platform_user_id` but does not have a self-principal RLS policy/verified self-service command, so the former Runtime INSERT/UPDATE grant could target another platform user. Role tests assert table-level and per-column DML denial for Runtime/Runtime login/Worker/Worker login and preserve SELECT.

### RESOLVED IN SYNTHETIC DRAFT — FILE-OBJECT-WRITE-01

Runtime/Worker/Exporter/Function Owner INSERT/UPDATE/DELETE on `private_file_objects` are revoked; Runtime SELECT remains. There is no approved ingestion/scanning/key-management writer or object-store client. Existing trigger tests still prove immutability/state transitions under the table owner, but this does not authorize application writes. Platform Security approval for storage, malware scanning, encryption/key lifecycle, signed download and cross-tenant read fencing remains OPEN/HIGH.


## 2026-12-12 — Preference and file-object write-freeze CI result

GitHub Actions run #1348 passed on exact head `9408829e181434451ac471ed842b768df8a5f211` (34/34 workflow steps, no failures). This includes Runtime/Worker/Exporter/Function Owner DML revocation on `notification_preferences` and `private_file_objects`, per-column role assertions, and the disposable transfer-freeze test harness's temporary Runtime UPDATE grant used only to reach the row trigger. The normal bootstrap remains read-only for application identities; the temporary grant exists only in `workspace_freeze_test` and is not part of production or normal role setup.


## 2026-12-12 — Documentation exact-head CI result

GitHub Actions run #1353 passed on exact documentation head `9acf1b9f942fa800306565fadf2f78c411f45e72` (34/34 workflow steps, no failures). This confirms the current state/security/authority reconciliation after the notification, preferences and file-object write freezes. The disposable transfer-freeze test harness's temporary UPDATE grant remains limited to `workspace_freeze_test`; normal role bootstrap continues to deny application DML on private file objects.
