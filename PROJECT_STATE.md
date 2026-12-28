<!-- 2026-12-28 G15 time-of-day source decision and exact-head reconciliation -->
# CURRENT PROJECT STATE — G15 TIME-OF-DAY POLICY UPDATE (2026-12-28)

## Product Owner decision

The Product Owner selected Option A: the exact Published Review Template Version supplies the local time-of-day for every Review occurrence in a Series. The validated Workspace IANA timezone is captured separately at Series creation and is immutable for that Series. Canonical decision: `docs/phase2/G15_TIME_OF_DAY_SOURCE_DECISION_2026-12-28.md`.

## Required implementation contract

- Template-Version local time is immutable after Publish; a later version cannot change existing Series.
- Workspace IANA timezone is captured at Series creation, not stored as Template-Version content.
- Each generated occurrence stores local date/time, IANA timezone, concrete UTC offset, resolved UTC instant and any required DST-fold disambiguation evidence.
- Reject nonexistent DST local times. Reject ambiguous local times unless explicit disambiguation resolves the intended concrete offset/instant.
- Timezone database updates and later Workspace timezone changes never rewrite existing occurrence instants or snapshots.
- Prefer one normalized immutable occurrence row per generated Review, linked one-to-one; do not rely on unchecked parallel arrays.
- Series, all occurrence rows, Reviews, permanent idempotency outcome and relevant Workspace-local Outbox event must commit atomically.
- Full canonical idempotency intent includes exact Template Version, versioned local time, start date, captured Workspace timezone and temporal-rule version, occurrence/cadence inputs, and replacement data.

## Reconciliation and evidence boundary

- The older date-only interpretation in `G15_TIMEZONE_DST_SEMANTICS_DECISION_2026-12-12.md` is explicitly superseded for the current G15 contract and retained only as historical evidence.
- The Template/Series design proposals were aligned with this decision. A first executable Workspace-local structural draft for `review_templates`, `review_template_versions` and `review_template_events` is now present in `workspace_review_templates_draft.sql` and wired to a dedicated synthetic PostgreSQL CI step. It enforces core scope/version/lifecycle invariants, but deliberately exposes no commands/API, actor binding or application grants; FORCE RLS has no policies.
- A new fail-closed structural draft `workspace_review_series_occurrences_draft.sql` now adds an explicit `scheduling_model` (`legacy_date_only` versus `template_versioned`), Template/Version composite FK and immutable Series temporal snapshot fields. It adds normalized `review_series_occurrences` with local date/time, IANA zone, concrete UTC offset, UTC instant, fold choice/evidence, resolver version and tzdb release; `reviews.occurrence_id` is composite-FK linked to the matching Series/Student occurrence. Legacy Series remain explicitly date-only and cannot accept occurrence rows. Occurrence rows reject UPDATE/DELETE/TRUNCATE; DB checks reject UTC/local/offset mismatch and therefore nonexistent local wall times. FORCE RLS has no policies and no application grants.
- The current `start_review_series` command is still the legacy caller-supplied-cadence path. No command yet creates a `template_versioned` Series or its complete occurrence/Review set. Exact Published Template eligibility and snapshot revalidation, resolver proof for DST folds, atomic Series+all occurrences+all Reviews+permanent full-intent idempotency, lifecycle commands and Workspace-local Outbox remain OPEN.
- A dedicated normalized-occurrence CI suite has been added for structural constraints, legacy isolation, spring-forward gap rejection, both explicit fall-back fold instants, immutable rows and FORCE RLS. Its exact-head result is pending. Even a passing suite would not prove command-level DST resolver truth, Template authorization, atomic generation, full-intent idempotency or Outbox/Relay acceptance.

Phase 2 remains **NOT READY**. Phase 3 remains **NOT AUTHORIZED**. D-014 remains **SYNTHETIC-ONLY**. RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 remain CRITICAL / OPEN / BLOCKING. No merge, migration, production grant, deployment, notification delivery or real student/customer data is authorized.

---

<!-- 2026-12-27 G15 notification decisions reconciliation -->
# CURRENT PROJECT STATE — G15 NOTIFICATION POLICY UPDATE (2026-12-27)

## Latest Product Owner decisions now recorded

The Product Owner approved the G15 notification Outbox, delivery, privacy, retry, DLQ, provider and secret-handling policy decisions. Canonical detail:
`docs/phase2/G15_NOTIFICATION_OUTBOX_DELIVERY_DECISIONS_2026-12-27.md`.

Key policy points:
- Series operation + Outbox event must commit atomically; delivery failure never rolls back the committed Series operation.
- Platform-owned shared Outbox; each Workspace-scoped event has validated `workspace_id`; tenant isolation enforced at DB and Worker boundaries.
- Delivery-time revalidation of recipient authorization, current student responsibility and notification preferences; delivery serialized against ownership transfer; fail closed on uncertainty.
- Minimal, fresh, recipient-scoped content; no stale payload, former-counselor identity or unrelated recipient data.
- Suppression is terminal, privacy-safe and minimally audited; detailed audit access is restricted.
- Transient technical failures use configurable bounded exponential backoff and DLQ; only authorized Platform operations may reprocess after full revalidation.
- Delivery idempotency/reconciliation; no unsupported Exactly-once claim.
- Event provider/configuration binding; Secret Manager only; no silent provider switch or secret fallback.

## Evidence boundary and gate

These are Product Owner policy approvals and documentation only. They do not prove Outbox schema, Worker, provider adapter, production Secret Manager, serialization with Control Plane transfer, or delivery implementation/tests. The exact RF-01 delivery/ownership serialization mechanism remains subject to Platform Security approval. Retry values and provider-specific guarantees remain configuration/design work.

Phase 2 remains **NOT READY**. Phase 3 remains **NOT AUTHORIZED**. D-014 remains **SYNTHETIC-ONLY**. No production delivery, real student/customer data, production key/verifier, migration or Runtime/Worker privilege enablement is authorized.

---

<!-- 2026-12-23 exact-head reconciliation -->
# CURRENT PROJECT STATE — PHASE 2 (Supervisor reconciliation, 2026-12-23)

## Latest verified repository and CI facts

- PR #15 is **OPEN / DRAFT / UNMERGED**, `mergeable=false`. Base: `supervisor/phase2-independent-review-2026-12-03`; head branch: `implementation/phase2-supervisor-remediation-2026-12-04`.
- Latest CI-tested SHA before the documentation-only reconciliation: `dbc6658b619543af2dcaed86e1879d9cd244aa6f`.
- GitHub Actions run **#1550** (ID `51291647723`) completed **SUCCESS** on that exact SHA, event `push`, job `postgres-draft-tests`. All 34 workflow steps completed successfully.
- Two subsequent documentation-only commits reconcile `UNRESOLVED_ITEM_REGISTER.md` and this state file; the current PR head after the first reconciliation pass was `9d26f6d7925417e6d3f5111d7de23f366e8af7e7`, and this further register correction advances it again. Exact-head CI for the final documentation head is pending.
- Run #1550 is draft PostgreSQL regression evidence only. It does not prove production verifier/key custody, production API/read mediation, RF-01 read/cutover serialization, or the 93 proposed G17-M01 family acceptance cases.

## Current supervisor gate

- Phase 2: **NOT READY**.
- Phase 3: **NOT AUTHORIZED**.
- D-014: **SYNTHETIC-ONLY**; no real student/customer data.
- RF-01: **CRITICAL / OPEN / BLOCKING**.
- LIFECYCLE-ACTOR-01: **CRITICAL / OPEN / BLOCKING**.
- WS-ISO-01 production principal/verifier trust: **CRITICAL / OPEN / BLOCKING**.
- G-15 Product Owner policy decisions: **APPROVED**; implementation remains incomplete. The current draft still lacks validated/versioned template selection and immutable template-version linkage for Review Series, as well as trusted responsible-counselor binding and event/correction infrastructure.
- G17-M01 policy decisions: Product Owner-approved; implementation/acceptance remains **OPEN**.
- G17-H04: **HIGH / OPEN**; Assignment/Activity append-only correction-event and verified-principal command path remain incomplete.
- RUNTIME-WRITE-01: **HIGH / OPEN**; command-specific actor/object/tenant/column authorization remains unresolved.
- G-16: **DESIGN ONLY / NOT APPROVED**.
- Alembic is the selected migration tool only; WS-MIG-01 remains a mandatory first Phase 3 entry gate, not permission to migrate now.

## G17-M01 executable evidence boundary

The current draft has explicit NULL actor projection for all five Progress source branches. Existing SQL tests verify source structure, selected-student RLS visibility, Runtime denial, and NULL projection. The role-privilege suite additionally checks table-level and column-level DML containment for Runtime, Worker, Exporter and Function Owner identities.

Those tests do **not** implement or prove the Product Owner's positive A3/B1/D3/E2 workflows. The 93 proposed family acceptance cases remain design-only. ExamResult C4 remains no-application-write/fail-closed. Do not infer provenance from technical executor, database role, creator labels or timestamps.

No schema/API/write-grant/production-trust change is authorized by this reconciliation. Keep PR #15 Draft and unmerged, and do not modify `main`.

## G-15 implementation evidence boundary

The Product Owner-approved policy package is recorded in `docs/phase2/PRODUCT_OWNER_APPROVAL_G15_G17_2026-12-12.md`. The current SQL draft implements synthetic-only Review Series creation/generation, idempotency, immutable date/timezone snapshots, and derived `missed` status. It does not yet resolve cadence offsets through a validated/versioned Workspace or counselor template and snapshot the selected template version. It also does not bind the responsible counselor as a verified human principal. Correction/event infrastructure and production execution authority remain disabled. The G-15 draft must remain fail-closed and synthetic-only until those gaps and the independent security blockers are resolved.

## Exact-head CI boundary

Run #1550 verifies only SHA `dbc6658b619543af2dcaed86e1879d9cd244aa6f` and the currently wired PostgreSQL 16 draft workflow. It does not close RF-01, LIFECYCLE-ACTOR-01, WS-ISO-01 production trust, RUNTIME-WRITE-01, G17-H04 or the G17-M01 positive family workflows.

---

<!-- 2026-12-18 exact-head reconciliation -->
# CURRENT PROJECT STATE — PHASE 2 (Supervisor reconciliation, 2026-12-18)

## Latest verified repository and CI facts

- PR #15 is **OPEN / DRAFT / UNMERGED**, with `mergeable=false`. Its base is `supervisor/phase2-independent-review-2026-12-03`, not `main`.
- Reviewed PR head before this documentation reconciliation: `be5fd728e301128bd05fcaeb6a2904f8507509d4`.
- GitHub Actions run **#1546** (ID `50250151661`) completed **SUCCESS** on that exact SHA, event `push`, job `postgres-draft-tests`. All 34 workflow steps completed successfully.
- Run #1546 is draft PostgreSQL regression evidence only. It does not prove production verifier/key custody, production API/read mediation, RF-01 read/cutover serialization, or the 93 proposed G17-M01 family acceptance cases.
- The commit `be5fd728...` itself changes only `docs/phase2/PHASE2_INDEPENDENT_QA_CI_G17_LIFECYCLE_REVIEW_2026-12-18.md`; run #1546 checks the branch tree at that exact commit, not a later commit.

## Current supervisor gate

- Phase 2: **NOT READY**.
- Phase 3: **NOT AUTHORIZED**.
- D-014: **SYNTHETIC-ONLY**; no real student/customer data.
- RF-01: **CRITICAL / OPEN / BLOCKING**.
- LIFECYCLE-ACTOR-01: **CRITICAL / OPEN / BLOCKING**.
- WS-ISO-01 production principal/verifier trust: **CRITICAL / OPEN / BLOCKING**.
- G17-M01 policy decisions: approved by the Product Owner; implementation/acceptance remains **OPEN**.
- G17-H04: **HIGH / OPEN**; Assignment/Activity append-only event ledger and atomic verified-principal command path remain incomplete.
- RUNTIME-WRITE-01: **HIGH / OPEN**; remaining command-specific actor/object/tenant/column authorization remains unresolved.
- G-16: **DESIGN ONLY / NOT APPROVED**.
- Alembic is the selected migration tool only; WS-MIG-01 remains a mandatory first Phase 3 entry gate, not permission to migrate now.

## G17-M01 executable evidence boundary

The current draft has explicit NULL actor projection for all five Progress source branches. Existing SQL tests verify source structure, selected-student RLS visibility, Runtime denial, and the NULL projection. The role-privilege suite additionally checks table-level and column-level DML containment for Runtime, Worker, Exporter and Function Owner identities.

Those tests do **not** implement or prove the Product Owner's positive A3/B1/D3/E2 workflows. The 93 proposed family acceptance cases remain design-only. ExamResult C4 remains no-application-write/fail-closed. Do not infer provenance from technical executor, database role, creator labels or timestamps.

No schema/API/write-grant/production-trust change is authorized by this reconciliation. Keep PR #15 Draft and unmerged, and do not modify `main`.

## Exact-head caveat

This reconciliation is being committed after run #1546. Therefore run #1546 remains evidence for SHA `be5fd728...`, not for the new documentation commit created by this update. A new exact-head Actions result is required before claiming the updated documentation head is CI-verified.

---

# CURRENT PROJECT STATE — PHASE 2 (verified 2026-12-18; exact-head Actions run #1539)

## Authoritative current snapshot

**Gate:** Phase 2 **NOT READY**. Phase 3 **NOT AUTHORIZED**. D-014 synthetic-only remains mandatory; no real student/customer data is permitted.

### GitHub delivery and verification

| Item | Verified state |
|---|---|
| PR #15 | Open / Draft / Unmerged; https://github.com/nourihamed/persian-educational-counseling-os/pull/15 |
| PR #15 head branch | `implementation/phase2-supervisor-remediation-2026-12-04` |
| Latest CI-tested PR head SHA | `7487b436737442f1d0913f4535a9cc702f395f27` (run #1539) |
| PR #15 base branch | `supervisor/phase2-independent-review-2026-12-03`; not `main` |
| Latest completed CI | Actions run #1539 (ID `50126673030`), SUCCESS on SHA `7487b436737442f1d0913f4535a9cc702f395f27`; PostgreSQL 16 `postgres-draft-tests`, 34 steps, zero failed steps |
| PR-event CI for this SHA | No `pull_request`-triggered run returned; the successful run is a `push` event linked by GitHub metadata to PR #15 |
| Mergeability | `false`; no merge/rebase/retarget/force-push authorized or performed |
| `main` | No change is authorized or claimed by this Phase 2 continuation |

Run #1539 verified the exact PR head at the time of that run and the currently wired PostgreSQL 16 draft suites only. It does not execute proposed LA-01..LA-26, the full G17-M01 family acceptance proposals, or the RF-01 complete mediation/read-cutover acceptance suite unless those are explicitly implemented in the workflow. Subsequent documentation-only reconciliation commits have advanced the PR branch beyond the CI-tested SHA; the latest pre-this-update documentation head was `5946600a1d33e7f1d0faa719a8a4f5a657e457b9`. Exact-head CI for the reconciliation commits is not yet verified. No CI run closes unresolved security/domain findings or proves proposed future acceptance cases are implemented.

### Product Owner decisions now approved

The Product Owner approved the recommended G-15 and G-17 policy package on 2026-12-12. The canonical record is `docs/phase2/PRODUCT_OWNER_APPROVAL_G15_G17_2026-12-12.md`.

- **G-15:** responsible-counselor-only Review Series start with mandatory reason; persisted states are scheduled/completed/cancelled and missed is derived read-only; append-only corrections are the target but remain disabled until event infrastructure and trusted actor binding exist; UTC plus immutable IANA timezone/local-date snapshots; no universal hard-coded cadence defaults; mastery interpretation deferred to Phase 16.
- **G-17:** event-specific provenance roles; no interpreted mastery scale before Phase 16; no manual Risk Assessment writes before Phase 16; fail-closed provenance baseline with no actor inference/backfill or new write authority until per-family authority and trusted-principal controls are approved.
- These are product-policy approvals only. They do not authorize SQL/API/runtime writes, production security protocols, migrations, deployment, merge or real data.

### Current blockers

| Finding / workstream | Current status |
|---|---|
| RF-01 authoritative ownership/read fencing | **CRITICAL / OPEN / BLOCKING** — online Control Plane ownership validation is the approved direction; Platform Security protocol, serialization, proof binding, full mediation and executable read-vs-cutover evidence remain open |
| LIFECYCLE-ACTOR-01 | **CRITICAL / OPEN / BLOCKING** — verified actor binding, responsible-counselor scope, reactivation authority and authorization-before-replay remain unresolved; lifecycle EXECUTE stays NOLOGIN synthetic-only |
| WS-ISO-01 / production principal trust | **CRITICAL / OPEN / BLOCKING** — production verifier, key lifecycle and trusted deployment separation remain unapproved |
| RUNTIME-WRITE-01 | **HIGH / OPEN** — least-privilege review remains for Runtime write surfaces; selected unsafe surfaces are fail-closed, but remaining per-table/per-column authority is not approved |
| G17-H04 | **HIGH / OPEN** — immutable Assignment/Activity lifecycle event ledger and atomic verified-principal command path remain unimplemented |
| G17-M01 | **MEDIUM / OPEN** — five-family source provenance is not complete; unknown actor remains NULL |
| G17-H05 | Closed only for the narrow synthetic draft direct-Runtime-DML boundary; this is not full lifecycle authorization or production approval |
| G-15 | Product policy approved; implementation remains incomplete/blocked on trusted actor authority, event/correction infrastructure and remaining acceptance evidence |
| G-16 | **DESIGN ONLY / NOT APPROVED** — no G-16 schema/runtime implementation or executable G-16 acceptance suite; RF-01, trusted principal and transfer-security prerequisites remain open |
| G-26 migrations | Mandatory Phase 3 entry gate; implementation and upgrade/recovery evidence remain absent |

### Operating restrictions

- Keep PR #15 Open / Draft / Unmerged. Do not merge, retarget, rebase or force-push.
- Do not modify `main`.
- Do not enable production Runtime/Worker/Exporter writes, lifecycle commands, protected reads, production verifier/key material, migrations or deployment.
- Keep all undecided Product Owner and Platform Security matters fail-closed; do not infer approval from a green CI run.
- Phase 3 must not start until the independent Phase 2 gate is approved.

---

# CURRENT PROJECT STATE — PHASE 2 (verified update 2026-12-12, G-17 provenance and RF-01 read-path review)

## Latest supervisor work on the implementation branch

- PR #15 remains Open / Draft / Unmerged. Branch: `implementation/phase2-supervisor-remediation-2026-12-04`. No merge, rebase or main update was performed.
- Added `docs/phase2/G17_PROGRESS_PROVENANCE_FIVE_FAMILY_ACCEPTANCE_MATRIX_2026-12-12.md` at commit `ae44e9981333ae1ad5a3629a4150f04b4b9ecf64`.
  - Static schema/view review confirms all five Progress source branches (StudySession, TestAttempt, ExamResult, Review, ClassSessionAttendance) currently emit NULL for `source_actor_membership_id`.
  - Existing creator, timestamp and database-role fields are not evidence of the event's human business actor.
  - The document records per-family source findings and a positive/negative/RLS/revocation/replay/correction acceptance matrix.
  - Exact-head PostgreSQL 16 Actions run #1192 (ID `48983844961`) completed SUCCESS on this exact commit; the job completed 34 steps. This verifies the existing wired draft workflow and consistency checks, not all proposed provenance cases.
- Added `docs/phase2/LIFECYCLE_AUTHORIZATION_REPLAY_ORDERING_FOLLOWUP_2026-12-12.md` at commit `c6950cd9b2f864229f458de74d60f0dec820f5c0`.
  - Static review confirms lifecycle commands accept caller-supplied actor UUIDs without comparing them to verified principal context.
  - Archive lacks responsible-counselor enforcement; Reactivation requesting-actor authority remains unresolved/fail-closed.
  - Both commands check/return idempotent replay before actor authorization. Any future enabled command must authenticate and authorize the current caller before returning a protected replay result.
  - This is a future-boundary design defect; current Runtime/Worker/Exporter ACL containment remains in place. No exploit of a currently reachable Runtime path is claimed.
  - No workflow run was returned for this documentation-only commit at review time; no CI success is claimed for it.
- Added `docs/phase2/RF01_PROTECTED_READ_PATH_INVENTORY_2026-12-12.md` at commit `fbcbe2de0ad699f13402a3378dd74c1818f0658e`.
  - Maps 18 protected read surfaces and 16 proposed test IDs.
  - Distinguishes local RLS/assignment controls and write freeze from missing authoritative Control Plane ownership/read fencing.
  - Marks API/service, storage, signed URL, queue, cache, support and other paths NOT VERIFIED where source evidence was unavailable; does not infer implementation.
  - No workflow run was returned for this documentation-only commit at review time; no CI success is claimed for it.
- PR comments recorded all three deliverables and their evidence boundaries.

## Current findings and gates

- **RF-01 — CRITICAL / OPEN / BLOCKING:** Product Owner selected online authoritative ownership validation (Option A), but Platform Security protocol, consistency/read serialization, principal binding, complete read-path implementation and deterministic tests remain outstanding.
- **LIFECYCLE-ACTOR-01 — CRITICAL / OPEN / BLOCKING:** actor/principal binding, Archive authority, Reactivation authority and authorization-before-replay remain unresolved. Keep lifecycle EXECUTE restricted to the per-Workspace NOLOGIN synthetic identity.
- **G17-M01 — MEDIUM / OPEN:** five-family actor provenance absent; current NULL projection is safe non-inference, not complete provenance.
- **G17-H04 — HIGH / OPEN:** append-only Assignment/Activity event ledger and atomic lifecycle commands remain absent.
- G-15 overall remains OPEN/BLOCKING for unresolved human start/execution/correction, timezone/DST and mastery semantics.
- G-16 remains DESIGN ONLY / NOT APPROVED; no G-16 executable acceptance suite or production read/write implementation is authorized. X-07 Product Owner policy is selected but Security co-approval remains outstanding.

## Restrictions

- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**.
- D-014 synthetic-only. No real student/customer data, production keys/certificates, Runtime/Worker/Exporter production read/write enablement, migrations or deployment.
- No protocol, crypto, trust topology, grants, SQL, schema or runtime behavior was changed in the three latest documentation-only deliverables.
- Green CI for commit `ae44e998...` does not test the proposed G17 provenance matrix as executable cases; commits `c6950cd...` and `fbcbe2d...` have no CI success claim.
- Next dependency for RF-01 is Platform Security's versioned design and approval; no Product Owner decision is currently requested by this read-path inventory.

---

# CURRENT PROJECT STATE — PHASE 2 (verified update 2026-12-12, G15-M03 exact-head CI)

## G-15-M03 — timezone-stable idempotency retry and concurrent race recovery

- Latest reviewed branch commit: `b0453dda7a891642b1cd494fbb3f534dbf7629e5`.
- Exact-head push-triggered PostgreSQL 16 Actions run #1187, ID `48981395920`, completed **SUCCESS** on that exact commit.
- The single `postgres-draft-tests` job completed successfully; all returned test/workflow steps and cleanup steps passed, including step 17 (Workspace draft/schema regression suite) and step 31 (unresolved-register consistency).
- G15-17 verifies same Activity/key/same normalized offsets retry after Workspace timezone change returns the original Series identity and preserves the original timezone/review rows.
- G15-18 verifies changed offsets for the same Activity/key remain rejected after timezone change.
- The unique-violation race-recovery path now compares stable stored request inputs (student + normalized offsets), not a mutable current-timezone fingerprint; it returns the winning immutable Series snapshot.
- **Disposition:** G15-M03 CLOSED WITHIN TESTED DRAFT-SQL SCOPE only. This does not close G-15 overall or authorize production writes.

## G-17 and lifecycle findings remain open

- G17-M01 MEDIUM/OPEN: all five Progress source families still lack verified business-actor provenance; all five projection branches currently emit NULL actor membership. Existing G17 tests exercise StudySession only, not complete five-family provenance/RLS.
- G17-H04 HIGH/OPEN: Assignment/Activity append-only event ledger and atomic lifecycle commands are absent. The Product Owner transition matrix is policy, not implementation.
- LIFECYCLE-ACTOR-01 CRITICAL/OPEN/BLOCKING: lifecycle command actor arguments are not bound to the verified principal and object-level authority is incomplete. Keep NOLOGIN synthetic-only execution.
- RF-01 CRITICAL/OPEN/BLOCKING: authoritative Control Plane ownership/read fencing design and implementation remain outstanding.
- G-15 overall remains OPEN/BLOCKING due unresolved human start/execution/correction, timezone/DST and mastery semantics.

## Gate and restrictions

- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**.
- PR #15 remains Open / Draft / Unmerged. Do not merge, rebase or update `main`.
- D-014 synthetic-only. No real student/customer data, production keys, production grants, Runtime/Worker/Exporter write enablement, migrations or deployment.
- Exact-head CI is evidence for the tested draft SQL only; it is not production readiness or independent phase approval.

---

# CURRENT PROJECT STATE — PHASE 2 (verified update 2026-12-11, RF-01 follow-up)

## RF-01 Platform Security acceptance checklist added

- Added `docs/phase2/RF01_PLATFORM_SECURITY_DESIGN_ACCEPTANCE_CHECKLIST_2026-12-11.md`.
- The checklist operationalizes Product Owner Option A into reviewable Platform Security requirements: authoritative consistency, principal/object/request binding, read-to-check TOCTOU control, fail-closed behavior, complete read-path mediation, audit/operations and mandatory acceptance evidence.
- It deliberately does not choose protocol, topology, signing/key lifecycle, grants, RLS changes or production deployment.
- RF-01 remains CRITICAL / OPEN / BLOCKING until Platform Security approves the concrete design, all read paths are implemented and executable tests plus independent review pass.

## Exact-head CI reconciliation

- GitHub Actions run #1155, ID `48803132875`, completed **SUCCESS** on exact commit `fc08a850d42f7bb398e4bb8ceaf2415100ae4312`.
- Job `postgres-draft-tests` completed successfully; all 34 returned steps completed successfully, including Control Plane regression/concurrency, transfer/outbox/inbox, Workspace freeze/write-barrier, WS-ISO-01, PlanItem, governance ledger, activation/credit/capacity, lifecycle lock-order, role-boundary and repository checks.
- This run tests the existing wired draft workflow at that exact commit. It does NOT implement or execute RF-READ-01..10 and does not close RF-01, X-07, PS-1..PS-8 or any production trust boundary.
- The checklist file was added after the tested commit; therefore run #1155 is not exact-head CI for the checklist commit. The new documentation commit should have its own run if the workflow triggers for it.

## Current gate and restrictions

- PR #15 remains Open / Draft / Unmerged on `implementation/phase2-supervisor-remediation-2026-12-04`; keep it unmerged.
- Product Owner selected RF-01 Option A (online authoritative ownership check for every protected student-data read); concrete Platform Security protocol and implementation remain unapproved.
- X-07 G-16 transfer-data disposition remains unresolved; do not choose A-D on the Product Owner's behalf.
- D-014 synthetic-only. No real student/customer data, production keys, production grants, Runtime/Worker read enablement, migrations or deployment.
- Phase 2 remains **NOT READY**. Phase 3 remains **NOT AUTHORIZED**.

---

# CURRENT PROJECT STATE — PHASE 2 (latest verified snapshot 2026-12-11)

## Product Owner decision — RF-01 / X-06

- On 2026-12-11 the Product Owner selected **Option A: online authoritative Control Plane ownership check for every protected student-data read**.
- Decision record: `docs/phase2/PO_DECISION_RF01_AUTHORITATIVE_ONLINE_READ_FENCE_2026-12-11.md`.
- Required semantics: authoritative current owner/generation at read authorization; proof bound to protected read to prevent TOCTOU; no local-projection, delayed-inbox, caller-supplied-generation, unsigned-receipt, stale-replica or cached-success fallback; deny on authority outage, timeout, ambiguity or invalid proof.
- Platform Security still must approve concrete trust protocol, consistency/serialization, principal/service identity, proof binding, full read-path mediation, audit, outage and operational capacity. This PO choice is not a production implementation or protocol/key/grant approval.
- RF-01 remains CRITICAL/OPEN/BLOCKING until implementation, executable cutover/delayed-inbox/race/outage/read-surface tests and independent review pass. X-07 remains separate and unresolved.
- Latest exact-head CI evidence remains run #1147 (ID `48793998915`) SUCCESS on `ce4e1625f8cbbc50cdd59f31b4d27ac25f8f5596`; subsequent documentation-only commits are not claimed tested by that run.
- PR #15 remains Open/Draft/Unmerged; D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.

---

# CURRENT PROJECT STATE — PHASE 2 (latest verified snapshot 2026-12-11)

## Latest verification — PR #15 and exact-head CI

- Repository: `nourihamed/persian-educational-counseling-os`.
- PR #15: Open / Draft / Unmerged; head branch `implementation/phase2-supervisor-remediation-2026-12-04`; base `supervisor/phase2-independent-review-2026-12-03`.
- The preceding documentation-only PR head before the current state refresh was `3808233d78be51e091d96339a22f0be4adb8d4c7`; this refresh itself advances the branch. Check the live PR head for the current SHA rather than treating a self-referential snapshot as current.
- Latest completed exact-head CI: GitHub Actions run #1147, ID `48793998915`, SUCCESS on parent commit `ce4e1625f8cbbc50cdd59f31b4d27ac25f8f5596`. Job `postgres-draft-tests` completed successfully; all 34 returned steps (including PostgreSQL 16 draft/regression suites and repository/documentation checks) succeeded.
- The current head `3808233d...` changes only `PROJECT_STATE.md` to record the #1147 result and current blockers. No workflow run was returned for this documentation-only commit at the time of this update. Do not describe #1147 as having tested `3808233d...`.
- Run #1147 covers the existing workflow only. It does **not** implement or execute G-16 RF-READ-01..10, prove a trusted ownership-generation read fence, or close RF-01/X-06, X-07, PS-1..PS-8, Lifecycle actor binding, or other open policy/security gates.
- Current critical finding: RF-01 / X-06 remains **CRITICAL / OPEN / BLOCKING**. Workspace transfer freeze is a write barrier, not a read fence; source reads may remain possible after Control Plane cutover until delayed inbox application.
- X-07 remains OPEN/HIGH; no Product Owner transfer-data option A-D is selected. Platform Security co-approval remains required.
- No SQL, schema, RLS, role/grant, API, key, migration, production runtime, or data-boundary change was made. D-014 synthetic-only.
- Phase 2 remains **NOT READY**. Phase 3 remains **NOT AUTHORIZED**. Keep PR #15 Draft and unmerged.


# CURRENT PROJECT STATE — PHASE 2 (verified snapshot 2026-12-11)

## Latest Phase 2 supervisor work — 2026-12-11

- Current PR #15 head at this snapshot: `bbaa7e331b2f0fb7588fd1fb307411b6fdd34892`. PR remains Open / Draft / Unmerged.
- Added X-07 Product Owner decision brief: `G16_TRANSFER_DATA_PRODUCT_OWNER_DECISION_2026-12-11.md`; no option A-D has been selected. G-16 exclusion from manifests remains temporary fail-closed behavior; OWN-24 blocked.
- Added proposed RF-READ-01..10 post-cutover source-read tests to `G16_ACCEPTANCE_TEST_PLAN.md`. These are additional requirements, not executable tests and not included in the original 299 planned IDs.
- Reconciled `PHASE2_GAP_MATRIX.md`, `PHASE2_EXIT_CRITERIA.md`, `UNRESOLVED_ITEM_REGISTER.md`, and `G16_UNRESOLVED_DECISIONS.md` with RF-01 and X-07.
- RF-01 remains CRITICAL / OPEN / BLOCKING: source freeze is write-only; current counselor RLS does not prove Control Plane owner/generation; delayed inbox leaves stale source reads possible. Platform Security must approve a trusted read fence; deny-all fallback until closure.
- X-07 remains OPEN / HIGH; requires PO choice plus Platform Security actor/idempotency/staging approval.
- Latest completed exact-head CI remains run #1139 (ID `48748359470`) SUCCESS on `fd65856e77ef44d7333d4838ff7ecbb72019b1fb`. New documentation commits triggered runs #1140–#1146; at the time of this snapshot run #1146 (ID `48793918927`) was in progress on current head `bbaa7e331b2f0fb7588fd1fb307411b6fdd34892`. Do not claim latest-head CI success until that run completes.
- No SQL, schema, RLS, role, API, key, migration, production runtime, or data-boundary change. D-014 synthetic-only. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.

## Latest X-07 Product Owner decision brief — 2026-12-11

- Added `docs/phase2/G16_TRANSFER_DATA_PRODUCT_OWNER_DECISION_2026-12-11.md` and linked it from `G16_UNRESOLVED_DECISIONS.md`.
- X-07 asks whether transfer includes G-16 definitions + versions + full event ledger (A), derived state only (B), excludes all G-16 data (C), or transfers definitions/versions only (D).
- No option has been selected on the Product Owner's behalf. Current exclusion by absence from the allowlist is temporary fail-closed behavior, not an approved permanent product choice.
- If any G-16 data is transferred, Platform Security must approve cross-Workspace actor identity mapping, idempotency/replay namespace, staging/import trust, immutable provenance, correction-chain integrity and retained-source access.
- Source history retention/access remains subject to Q-020 and the CRITICAL RF-01 post-transfer Read Fencing finding. Excluding G-16 from a manifest does not authorize stale source reads.
- X-07 remains OPEN/HIGH; OWN-24 blocked. X-06/RF-01 remains CRITICAL/BLOCKING. G-16 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## CI evidence — 2026-12-11

- Run #1139, ID `48748359470`, completed SUCCESS on exact PR #15 head `fd65856e77ef44d7333d4838ff7ecbb72019b1fb`; PostgreSQL 16 job and all returned steps succeeded.
- This run verifies that exact head before the X-07 decision-brief documentation commits. The new documentation commits require their own exact-head CI before claiming latest-head CI success.

## Latest independent follow-up — 2026-12-11: G-16 transfer read fencing

- New independent review: `docs/phase2/G16_TRANSFER_READ_FENCING_INDEPENDENT_FOLLOWUP_2026-12-11.md`.
- Finding RF-01: **CRITICAL / OPEN / BLOCKING**. The source freeze is a write barrier, not a read fence. FRZ-21 explicitly proves frozen-student reads remain available. Counselor RLS checks active accepted assignment/membership but does not check transfer freeze or current Control Plane ownership generation. The source is marked ended/fenced only when the ownership-switch inbox event is processed.
- Therefore, after Control Plane N→N+1 cutover and before delayed source inbox application, the old source Workspace may still allow former counselor reads. This violates the transfer contract requiring source reads to fail closed even when outbox delivery is delayed.
- Freeze receipts are unsigned and the local freeze command compares caller-provided generation with local enrollment projection only; it is not proof of current Control Plane ownership.
- Required: Platform Security decision on online authoritative read checks or a signed, bounded-freshness read lease; C deny-all read fallback until approved. Inventory and test SELECT/list/report/export/file/notification/worker paths with inbox delivery withheld after cutover.
- X-06 elevated to CRITICAL/BLOCKING for source-side reads. G-16 remains OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. No SQL/RLS/role/API/key/migration/runtime change was made.

## Latest exact-head CI — 2026-12-11

- Run #1136, ID `48737791214`, completed **SUCCESS** on exact head `f16b1bdbad211167ca4f78e1ae53f5182a3c9d17`.
- This verifies the PostgreSQL 16 draft-test workflow on that exact head. It does not cover the later documentation-only follow-up commit or close RF-01.
- PR #15 remains Open / Draft / Unmerged. Keep it unmerged.

## Authoritative snapshot — current PR #15 work

This snapshot supersedes older current-state headers and conflicting historical status text below. Historical sections are retained as history and must not be used as current evidence.

| Item | Verified state |
|---|---|
| Repository | `nourihamed/persian-educational-counseling-os` |
| PR #15 | Open / Draft / Unmerged |
| PR branch | `implementation/phase2-supervisor-remediation-2026-12-04` |
| PR base | `supervisor/phase2-independent-review-2026-12-03` |
| Substantive documentation/source snapshot | `058ac62b8b51b2637804510a038bc0fc15ecd0a3`; this Project State refresh is the following documentation-only commit. |
| Last completed exact-head CI | Run #1126, ID `48729867486`, exact SHA `67db835b7f3279196264bbb317bcc5c6e300de5b`; PostgreSQL 16 `postgres-draft-tests` SUCCESS. |
| G-16 lock-order evidence | In run #1126 job `149796295090`, the dedicated step explicitly logged PASS for WS-ACT-RACE-01 and LE-1/LE-2/LE-3. Lifecycle containment and role privilege tests also completed successfully. |
| CI boundary | Run #1126 is on the immediately preceding substantive head, not on this state-refresh commit. The state-refresh commit triggers a new exact-head run; do not claim that run green until it completes. |
| Data boundary | D-014 synthetic-only. No real student/customer data. |
| Phase gate | Phase 2 **NOT READY**. Phase 3 **NOT AUTHORIZED**. |

### Current blocker disposition

1. **G-17:** PO transition/actor matrix Option A and overdue read-model Option A are approved at policy level. G17-H01 is closed for canonical draft schema + synthetic regression only; H02 is policy-approved but trusted command boundary and implementation remain open; H03 overdue policy is closed but read-model implementation/tests remain open; H04 append-only Assignment/Activity event ledger/commands/tests remain OPEN/HIGH; M01 typed Progress source/provenance remains OPEN; M02 policy is closed but API/read-model implementation/tests remain open.
2. **G-16:** OPEN/BLOCKING. X-06 ownership-generation currency proof and post-transfer Read Fencing remain unproven; X-03 / PS-1..PS-8 production principal/projection trust channel is absent; X-07 transfer-manifest eligibility and cross-Workspace actor/idempotency mapping remain open; detailed product/technical semantics remain open where not explicitly approved; 299 planned acceptance IDs remain unexecuted (zero G-16 executable acceptance tests). **LE-1/LE-2/LE-3 and G16-M02 are now CLOSED for the named current draft SQL and synthetic lock-order tests only** (follow-up document and run #1126); this does not certify every R-ORD-1..4 obligation or authorize production execution.
3. **Lifecycle trusted command boundary:** OPEN/BLOCKING. Current synthetic executor containment must remain intact. Platform Security must approve a trusted command-execution pattern preserving verified end-user identity without granting Runtime/Worker/Exporter bypass. Lifecycle actor equality, responsible-counselor scope and reactivation authority remain unresolved. Lock-order closure does not close WS-LIFECYCLE-ACTOR-01.
4. **WS-ISO-01:** production verifier/key policy, authenticated adapter, student read scope, worker identity and manager permission vocabulary remain open; test-only principal assertion is not production approval.
5. **G-15:** synthetic schema/idempotency and tested concurrency scenarios have positive CI evidence; remaining human starter/execution/correction/timezone/DST/mastery semantics and production authority remain open/fail-closed.
6. **G-26 migration:** migration framework/version and clean-install/upgrade/recovery/replay/role/RLS/tenant/lock/volume evidence remain later-phase prerequisites; no migration is authorized in Phase 2.
7. **Other PO / specialist inputs:** retention/legal hold/disposition authority, guardian legal authority, ranking/public-result consistency and remaining domain decisions require their named owners; do not infer.
8. **Documentation and CI:** all new documentation addenda preserve historical records and explicitly supersede stale statuses. Every CI claim must be tied to the exact SHA tested; the new state-refresh commit requires its own CI result.

### Operating restrictions

- Keep PR #15 Draft and unmerged.
- No production lifecycle/Review/Progress/Risk/G-16/G-17 writes, production verifier key, production grants, migrations, deployment, or real student/customer data.
- Do not begin Phase 3.
- Do not convert a policy approval into implementation authorization.
- GitHub branch and commit evidence remain authoritative; CI results must always be tied to their exact SHA.

---

# CURRENT PROJECT STATE — PHASE 2 (current snapshot 2026-12-10)

## Current authoritative snapshot — 2026-12-10 (reconciled after G-17 review)

This section supersedes any conflicting historical snapshot below. It is intentionally limited to evidence rechecked on GitHub on this date.

| Item | Verified state |
|---|---|
| PR #15 | Open / Draft / Unmerged |
| PR #15 branch | `implementation/phase2-supervisor-remediation-2026-12-04` |
| PR #15 base | `supervisor/phase2-independent-review-2026-12-03` |
| PR #15 base SHA at review | `421b4f04e6a3478d735af094d13f21ba322384d1` |
| PR #15 head before this snapshot update | `336260f567db409d9b689f236d16299286737568` |
| PR #15 head at state snapshot creation | `eb9569b53f03aa2dd54257e2de5ab0828c9062df` |
| PR #15 head after Lifecycle reinspection | `8da7757e702d3789e8019fef4c7b72d358f3a632` |
| PR #15 head after G-17 design brief and plan reconciliation | `79560079f8891eb696b99d62990bd747abf85b3f` |
| CI run #823 | Success on `8da7757e702d3789e8019fef4c7b72d358f3a632`; one PostgreSQL job, 34/34 steps, no failed steps. This does not cover later documentation-only commits or prove G-17 event implementation. |
| Supervisor review files | `SUPERVISOR_REVIEW.md` and `docs/phase2/SUPERVISOR_REVIEW_2026-12-03.md` restored to the PR base versions on this branch |
| New execution-plan document | `docs/phase2/PHASE2_REMAINING_EXECUTION_PLAN_2026-12-10.md`, present and read back from GitHub |
| CI run #807 | Success on `336260f567db409d9b689f236d16299286737568`; PostgreSQL 16, 34 steps, no failed steps |
| CI run #811 | Success on `eb9569b53f03aa2dd54257e2de5ab0828c9062df`; PostgreSQL 16, 34 steps, no failed steps |
| Refined execution plan | `docs/phase2/PHASE2_REMAINING_EXECUTION_PLAN_2026-12-10.md`; Lifecycle is blocked at principal/execution boundary; G-17 Assignment/Activity event implementation is blocked pending transition/actor/effective-time policy |
| Previous CI #804 | Applies only to `74eefb725701d6f69d1a353365012af5dd9e73fd`; it does not verify later commits |
| Latest implementation CI run #851 | Success on exact tested implementation SHA `adf788457d8bb0350dc1d1ba696647a8acead53f`; one PostgreSQL 16 job, all returned job steps successful. Synthetic suite evidence only. |
| Exact-head CI scope | Includes typed Review/Progress tests, PlanItem authority races, lifecycle containment/lock-order tests and repository checks; does not close G-17 event policy, Lifecycle principal binding, G-16 ownership/read-fencing or production trust boundaries. |
| Latest PlanItem graph CI run #884 | Success on exact tested SHA `e1919a6a53e776338a260d792398eb0ca4bd5c5e`; one PostgreSQL 16 job, 34/34 returned steps successful, including WS-PLAN-01 and both PlanItem race scripts. Synthetic-only. |
| Post-validation PR updates | Subsequent commits after code SHA `377656fdc949fce20834a49aa9450da1048af4bf` update documentation only; no code or test files changed after run #912. PR #15 remains Draft / unmerged. |
| Latest WS-PLAN-01 code-validation CI run #912 | Success on exact code SHA `377656fdc949fce20834a49aa9450da1048af4bf`; PostgreSQL 16, one job, 34/34 steps successful. The subsequent PR head change is documentation-only. |
| WS-PLAN-01 implementation state | Exact 21 PO-approved tuples seeded; 98/98 actor/from/to cases pass (21 accepted, 77 refused; 84 setup transitions); WS-PLN-RACE-01..03 and WS-AUTHZ-RACE assignment/role/membership revocation races pass. Independent Supervisor review passed for the synthetic DB guard. Production caller binding / privileged identity operations and student edit authority remain open; runtime remains NOLOGIN synthetic-only. |
| Latest independent PlanItem review | `docs/phase2/SUPERVISOR_REVIEW_2026-12-10_WS_PLAN_01.md`; PASS for synthetic DB guard only; Phase 2 gate remains NOT READY. |

**Gate:** Phase 2 **NOT READY**. Phase 3 **NOT AUTHORIZED**. D-014 synthetic-only remains mandatory.

### Current review findings requiring implementation/evidence

1. **Lifecycle actor binding:** The branch already has `establish_principal()`, `current_principal_membership()`, and `counselor_is_responsible_for()` in its principal assertion draft. Archive and Reactivation do not yet consume the verified principal; Archive checks only active membership and does not enforce responsible-counselor scope. Reactivation requires an explicit approved authority rule because the archived assignment is ended; do not infer manager or delegated authority.
2. **Lifecycle execution-boundary blocker:** principal establishment is granted to Runtime, but Archive/Reactivation EXECUTE is restricted to the NOLOGIN synthetic identity. The current design does not demonstrate a real caller path that both preserves session_user-bound principal identity and invokes the command without granting Runtime EXECUTE or membership in synth_exec. Platform Security must define and test the trusted command-execution pattern before Lifecycle SQL/grants are changed. Keep current containment intact. See §3.1 of PHASE2_REMAINING_EXECUTION_PLAN_2026-12-10.md.
3. **G-17 raw facts:** `progress_base_facts` currently contains five source families (Study Session, Test Attempt, Exam Result, completed Review, Class Session Attendance). Its source actor is NULL in all five branches. Assignment/Activity completion event history is not yet represented. `ACTIVITY_CLASS_DOMAIN_CONTRACT.md` remains DRAFT / NOT APPROVED; state values exist but transition edges, actor/system authority, and automatic-overdue effective-time semantics are not approved. Design brief: `docs/phase2/G17_ASSIGNMENT_ACTIVITY_SOURCE_EVENT_DESIGN_BRIEF_2026-12-10.md`. No event SQL was added.
4. **WS-PLAN-01 transition graph:** the exact 21 PO-approved tuples are now seeded in the base draft; PLN-H4-05 asserts exact catalog equality; representative approved/denied guard tests and PlanItem status/authority races passed run #884 on `e1919a6a53e776338a260d792398eb0ca4bd5c5e`. Exhaustive guard-path coverage and independent review remain open; runtime remains synthetic-only.
5. **G-16:** the latest reviewed design remains unimplemented; ownership proof and read-fencing decisions remain open. No production verifier, key, or runtime path is authorized.
6. **Evidence discipline:** no test result is inferred from a prior SHA. Exact-head PostgreSQL 16 CI and independent Supervisor review are required for every implementation batch.

### Current operating restrictions

- No real student/customer data, production runtime write path, production verifier key, or deployment.
- No merge, rebase, force-push, or update to `main` is authorized by this snapshot.
- Product Owner, Platform Security, and legal decisions remain with their named owners.
- The 2026-11-22 snapshot below is retained as historical context only; it is not current branch-state evidence.

---

# CURRENT PROJECT STATE — PHASE 2 (2026-11-22 baseline; G-16 addendum 2026-11-23)

## Authoritative current snapshot

**Gate:** Phase 2 **NOT READY**. Phase 3 **NOT AUTHORIZED**. D-014 synthetic-only remains mandatory; no real student/customer data is permitted.

### GitHub baseline at this snapshot (2026-11-22)

| Item | Verified state |
|---|---|
| `main` | `5bb8e4ed07a7c770ecba7c506a1d2c278e36b6d6`; unchanged |
| PR #12 | Open / Draft / Unmerged; head `78155b62f8830fe84c631100ec37bb236e5332e5` |
| PR #14 | Open / Draft / Unmerged; current head `bcb2019383f662ef871ccf124584d37f6946cdc4`; PR description still has stale text saying the PO transition graph is open |
| H-01..H-04 SQL/test source tree | `cad2c0992bda3f1b37e274a14bc4e9c01d5d86cc` |
| Last successful Actions evidence cited for SQL/test tree | Run [45030847506](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/45030847506), PostgreSQL 16.16; steps 15/16/17 and repository checks 30/31 passed |
| Exact PR #14 current-head CI | Not independently established for `bcb2019`; exact-head CI remains required |
| Supervisor documentation branch | `supervisor/phase2-final-reconciliation-2026-11-22`; unmerged and not part of PR #14 |
| Supervisor branch vs PR #14 | Diverged from common base `7ea1918`; at comparison checkpoint `ef366ba`, Supervisor branch was 34 commits ahead and 25 behind PR #14. Compare reports documentation-only file differences. No merge/rebase performed |
| CI on current Supervisor head | No workflow run returned for exact SHA `ef366ba`; documentation-only branch changes are not CI evidence |

The successful Actions run is evidence for the SQL/test source tree at `cad2c099`, not proof of exact current PR #14 or Supervisor-head CI. The Supervisor branch has only documentation changes relative to PR #14's current head; it has not been merged or rebased.

### Independent review of H-01..H-04

| Finding | Current assessment |
|---|---|
| H-01 — RLS fail-open for unclassified roles | **REMEDIATED / CI VERIFIED** on `cad2c099`: mandatory restrictive principal fence, exact bypass allowlist, table/column/PUBLIC/indirect privilege audit, broad-data roles remain RLS-bound |
| H-02 — direct published PlanVersion INSERT | **REMEDIATED / CI VERIFIED**: normalized and legacy direct published INSERT rejected; publication only by guarded normalized draft→published |
| H-03 — PlanItem/publication race | **REMEDIATED / CI VERIFIED**: shared PlanVersion lock; both lock orders and commit/rollback outcomes tested |
| H-04 — incomplete PlanItem transition graph | **FAIL-CLOSED / CI VERIFIED**: base rule table intentionally empty; exact actor/from/to edge required. PO approved exact 21-edge graph on 2026-11-22; implementation and exhaustive tests remain pending |
| F-05 | **ACCEPTED — ARCHITECTURE REVIEW LEVEL**, absent a concrete regression |

These are draft-schema and synthetic-test findings only. They do not approve production verification, runtime writes, API authorization, workers, migrations or deployment.

### Remaining Phase 2 blockers

1. **WS-PLAN-01 implementation:** Product Owner approved the exact 21-edge actor × from_status × to_status matrix on 2026-11-22. Populate only those tuples after implementation review; exhaustively test every approved and denied edge. Until then the base rule table stays empty and fail-closed.
2. **Platform Security / Operations:** PS-1..PS-8 production verifier, cryptography, key management, authenticated private channel, freshness/revocation and trusted test-vs-production deployment separation (M-01). Production verification stays disabled.
3. **Product Owner / qualified Iran legal review:** Q-007 guardian legal authority, age and permission matrix; parent/guardian API and transfer approvals remain fail-closed.
4. **Product Owner / Platform Security / Operations:** Q-020 retention durations, hold/disposition authority and full restore-suppression scope.
5. **Domain integrity:** G-15 Review original-activity link, required fields and duplicate-generation semantics remain open ([proposal](docs/phase2/REVIEW_DOMAIN_G15_PROPOSAL.md)); G-16 Product Owner semantics are recorded and closed for the choices explicitly listed in the [decision record](docs/phase2/PO_DECISION_G16_DAILY_ROUTINE_COUNTERS_2026-11-23.md), with a [schema/acceptance contract](docs/phase2/DAILY_ROUTINE_G16_PROPOSAL.md). G-16 normalized schema, actor enforcement, immutable event ledger, idempotency/concurrency, Platform configuration, timezone edge semantics, remaining numeric/event details and tests are **NOT IMPLEMENTED / BLOCKING**; no G-16 acceptance is claimed. G-17 Phase 2 base-fact vs Phase 16 engine boundary remains open ([proposal](docs/phase2/PROGRESS_RISK_G17_BOUNDARY_PROPOSAL.md)).
6. **Migration:** G-26 has a Supervisor acceptance contract ([contract](docs/phase2/MIGRATION_G26_ACCEPTANCE_CONTRACT.md)); implementation, upgrade/recovery evidence and lock/volume measurement remain absent. Existing SQL remains draft schema.
7. **Policy consistency:** public ranking/result wording conflicts between current canonical docs and a prior PO direction; no individual public result should be implemented until the canonical decision is reconciled.
8. **Documentation:** root ARCHITECTURE/DATABASE/API/ROADMAP current-state headers and PROJECT_STATE top snapshot have been reconciled on the unmerged Supervisor branch; TEST_PLAN, Changelog, decision crosswalk, PR descriptions and SUPERVISOR_REVIEW still require final exact-baseline verification.
9. **PR integration:** G-32 requires Product Owner disposition of PR #8–#11 and explicit merge/order decision for PR #12/#14. No merge, rebase, force-push or main update has been performed.

### Phase-gate and operating restrictions

- Phase 3 is not authorized.
- No production runtime write path, production verifier key, live API/worker deployment or real student data.
- No PO or Platform Security decision is inferred from technical implementation.
- PR #12 and PR #14 remain Draft/Unmerged; this Supervisor reconciliation branch is also unmerged.
- The detailed historical implementation reports below are retained as history. Where they conflict with this top snapshot, this snapshot governs the current status.

---

# HISTORICAL PROJECT STATE SNAPSHOT — 2026-11-18 (superseded by the authoritative 2026-11-22 snapshot above)

**Current phase:** Phase 2 — Database & Domain Model. **Milestone:** all eight implementation batches of the
Supervisor brief attempted, plus the 2026-11-18 Supervisor corrections; a **PROVISIONAL** exit evidence package
prepared for independent review (`docs/phase2/PHASE2_EXIT_PACKAGE_PROVISIONAL.md`).
**Phase 2 gate: NOT READY. Phase 3: NOT AUTHORIZED. D-014 synthetic-only remains in force.**
**Attempting a batch is not acceptance of it.** No batch has been accepted by the Supervisor; this file reports
what was implemented and what the evidence is, not what was approved.

**Branch:** `docs/product-owner-decisions-consolidation-2026-11-07` (PR #12, **Draft, open, unmerged**).
**Commits, kept distinct (verified 2026-11-20 by `git fetch`):**

| Role | SHA |
|---|---|
| Latest implementation / security-reviewed commit | `fe08a77336557a51aca36313230b5e082e5ed3ad` (F-05 follow-up); CI success, runs 44705627331 and 44705633469 |
| Latest documentation commit before this one | `bba728193d8d044bb65c4efe3c33662e8ad686c2` (docs only, no implementation change); CI success, runs [44724614335](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/44724614335) (job 136248754264) and [44724622970](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/44724622970) (job 136248780337) |
| PR #12 head before this commit | `926c061` (gap matrix, decision briefs); CI success, runs 44764360492 and 44764375914. This commit implements the 2026-11-20 decisions on top of it |
| `main` | `5bb8e4ed07a7c770ecba7c506a1d2c278e36b6d6` |

| Item | Status |
|---|---|
| F-05 | **ACCEPTED — ARCHITECTURE REVIEW LEVEL** (`fe08a77`) |
| WS-PLAN-01 | **NOT ACCEPTED / BLOCKING** — decisions A2/B1/C1/D1/E1 implemented 2026-11-20; pending independent review |
| WS-ISO-01 | **CRITICAL / BLOCKING** — decision B (test-only key) implemented 2026-11-20; pending independent review; production fail-closed |
| Phase 2 | **NOT READY** |
| Phase 3 | **NOT AUTHORIZED** |

F-05 acceptance is not approval of WS-PLAN-01 as a whole, of WS-ISO-01, of Phase 2, of production runtime plan-item
writes, or of production writer or migrator privileges.
**Behind `main`:** yes, by two commits — `4004360` (adds `cp_30_role_privilege_tests.sql`, 89 lines) and
`5bb8e4e` (reverts it). Net content difference from the merge base `ba5e9d8` to `main` `5bb8e4e`: **zero
files**. Re-verified 2026-11-18 with `git fetch`. Not rebased, merged or force-pushed (BRANCH-SYNC).

## Evidence at a glance — five kinds, never merged into one

| Kind | What it is | Status |
|---|---|---|
| **GitHub Actions** (independent of the agent) | runs at `fc3416ed`: **43725323633** and **43725318826** (push and pull_request) | **FAILED.** Reported by the Supervisor: every SQL/database step passed; **step 28, the repository secret scan, failed**; step 29, the register consistency check, was **skipped** because it followed a failed step. The agent has no Actions access and did not read those logs. |
| **Actions failure, reproduced locally** | the `fc3416ed` scanner run on the exact `fc3416ed` tree | two findings, both in `docs/phase2/workspace/tests/workspace_operations_tests.sql`: line **165** `[iranian-mobile]` and line **171** `[e164]` — the OPS-17/OPS-18 refusal-test fixtures. Neither is a credential. The Supervisor is asked to confirm these against the CI log. |
| **Local verification** (agent-executed, **not independently reproduced**) | full workflow on a cleared PostgreSQL 16.15 cluster, after `git add`, on the tree of the F-05 follow-up commit (parent `38f2561`) | **25 implementation steps passed, 1067 PASS assertion lines, 0 FAIL** (852 before WS-PLAN-01; the plan step now prints 215: 75 PLN, 3 WS-PLN-RACE, 8 PLN-M migration, 109 F-05 membership, 20 F-05 bootstrap), plus Python verifier tests (15 + 6, OK); secret scan PASS (incl. history content); register check PASS incl. REG-09. Local evidence is **not** CI evidence. |
| **GitHub Actions at `467a0294b03f9ffc494509509f9c0ece595b2bd3`** (independent of the agent) | `postgres-draft-tests`, runs [44362679187](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/44362679187) (job 135008003418) and [44362668276](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/44362668276) (job 135007959995) | **success, both** (2026-11-18 17:50 UTC). Read by the agent from the PR's check-run conclusions; the agent did **not** read the step logs, so per-step PASS counts in CI are not reported here. This is the first Actions success on any SQL change since `ad3bf28`. It is CI evidence for the draft SQL and synthetic suites only — **not** approval of anything. |
| **GitHub Actions at `b51908011404eb79ee01021916ceb2ad34d12200`** | runs 44365217344, 44365200112 | **success, both** (documentation-only commit) |
| **GitHub Actions at `b7d4b2826036a41c05d46dd3f98b4c92c3f769b9`** (the three Supervisor/Product-Owner decision-recording commits) | runs 44369152676, 44369143862 | **FAILED, both.** Reproduced locally as the register check **REG-08**: the §6 classification row for WS-DOM-05 still read `BLOCKING` while the JSON read `LATER_PHASE`. Realigned in the WS-PLAN-01 commit. The check worked as designed. |
| **GitHub Actions at `d75d039919c806a27a7d5b50021af6920fdd5f0c`** (WS-PLAN-01 data model) | runs 44376897878, 44376886372 | **passed**, as reported by the Supervisor. CI passing did not make it acceptable: the Supervisor's review found F-01..F-04, which the tests did not cover. |
| **GitHub Actions at `8df7d5eea03a3712afed00e4e4ef3028ce01c09e`** (F-01..F-04 remediation) | runs [44382515348](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/44382515348) (job 135078318581) and [44383233656](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/44383233656) (job 135080826317) | **success, both.** The Supervisor's review then found F-05. |
| **GitHub Actions at `38f2561412540da15626f2aca2b2f1b6802a2c56`** (F-05 remediation) | runs [44693197767](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/44693197767) (job 136143681714) and [44693205261](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/44693205261) (job 136143703579) | **success, both.** The Supervisor verified the logs; F-05 not closed (owner-role chains). |
| **GitHub Actions at `fe08a77336557a51aca36313230b5e082e5ed3ad`** (F-05 follow-up) | runs [44705627331](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/44705627331) (job 136184380490) and [44705633469](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/44705633469) (job 136184402186) | **success, both.** F-05 accepted by the Supervisor at architecture-review level. |
| **GitHub Actions at this documentation commit** | — | not reported here; it changes no SQL, test or workflow file. |
| **Design-only contracts** | documents under `docs/phase2/**` with no executable test | are **not** implementation evidence anywhere in this file |

**CI step numbers.** GitHub numbering (YAML step + 2, for "Set up job" and "Initialize containers"): counselor isolation is step **15**, PlanItem with its race, migration and F-05 suites step **16**, secret scan step **30**, register check step **31**. The 2026-11-18 handoff said 13 and 14 for the first two; that was wrong (YAML numbering), and the Supervisor's correction is adopted.

### Why the Batch 8 local result was wrong
Batch 8 was reported as passing the secret scan locally. It did not pass in CI. Cause: **the agent ran the
scanner before `git add`**, while the new test file was untracked, and `git ls-files` lists only tracked files —
so the two fixtures were never scanned. The scanner now prints a `WARN SEC-REPO-04` line naming every untracked
file it did not scan, and the operating rule is: repository checks run after `git add`, on the tree that will be
committed. This is recorded as an error in the agent's own verification, not as a scanner defect.

## Completed (implemented, with local evidence; none accepted yet)
Batches 1–8 as recorded in the dated entries below, and on 2026-11-18:
- **Secret scan repaired, not weakened.** The two CI findings were replaced by marked all-zero fixtures under a
  per-line, contact-patterns-only exception. **History CONTENT scanning implemented** (the old docstring claimed
  history coverage it did not have): 1,361 blobs read, 110 contact-shaped fixture strings found and excepted one
  by one by (blob SHA, pattern, SHA-256 of the value) — no credential, key or PEM block anywhere in the history.
  A **Batch 7 scanner defect** was found by its own self-test: the word "synthetic" anywhere on a line exempted
  every pattern on it, including a PEM header. Fixed; regression cases added. CI checkout now uses
  `fetch-depth: 0`, and a shallow clone fails closed.
- **Register check runs on its own.** Both repository checks use `if: !cancelled()`, so a failure in one no
  longer hides the other, while any failed step still fails the job.
- **WS-ISO-01 classified CRITICAL and BLOCKING; its boundary half implemented** (see Blocked).
- **Every register item classified** (32 items): kind, whether code can resolve it, recommended gate impact,
  closure evidence; the checker now requires those fields and that the Markdown table agrees row by row.

## In progress
- The PROVISIONAL exit evidence package, for independent review.

## Blocked — recommended BLOCKING for the Phase 2 gate
- **WS-ISO-01 — CRITICAL, fails open.** The boundary (which students a counselor may reach) is implemented and
  tested (ISO-C1..ISO-54); the caller is **not** bound to a membership, and the shared runtime role still reads
  every student-scoped table in full (ISO-GAP-01..03, printed as OPEN, not PASS). Needs a Platform Security
  decision on caller binding (`docs/phase2/workspace/WS_ISO_01_COUNSELOR_ISOLATION_PROPOSAL.md`).
- **WS-PLAN-01 — decided (Option B, Product Owner, 2026-11-18); data model implemented at `d75d039` and reviewed
  NOT ACCEPTED by the Supervisor; F-01..F-04 remediated at `8df7d5e`; F-05 raised against that and remediated in the
  following commit; still BLOCKING** until CI on that SHA and the Supervisor's independent review confirm it
  (`workspace_plan_items_draft.sql`; PLN-C1..C4, PLN-01..80, WS-PLN-RACE-01..03, PLN-M01..M08, F05-00..16,
  F05-BOOT-01..14; `WS_PLAN_01_MIGRATION_NOTES.md`). No scheduling logic exists.
  - F-05: the privileged identities are checked by **identity**, not membership. The session must BE the role, and the
    role must be unheld, hold nothing and carry no LOGIN/SUPERUSER/CREATEROLE/BYPASSRLS/REPLICATION/CREATEDB/INHERIT.
    This is re-checked on every write. The bootstrap aborts, without repairing, on an unsafe existing role, then
    verifies the whole boundary for its nine-role inventory. A superuser is not accepted as either identity.
    **Open:** who may provision, hold or assume them outside the synthetic test harness (Platform Security /
    Operations).
  - F-05 follow-up: owner roles (table, function, governance) are checked for **transitive** reach from every
    application role, whatever the INHERIT/SET/ADMIN options; all nine roles must match their expected attributes,
    and their memberships must be exactly the three login → service grants (F05-17..23, F05-BOOT-15..20).
  - F-01: the shared runtime can no longer create plan items or status transitions, so it cannot write one in a
    student's or another counselor's name. Writes need a dedicated NOLOGIN synthetic-writer identity, checked by role
    membership. `actor_kind='student'` is refused outright. **No caller binding was invented** — that stays WS-ISO-01.
  - F-02: the runtime cannot name `content_model`; `legacy_json` is accepted only from a NOLOGIN migration identity.
  - F-03: transitions on a draft version's items, and publishing an empty normalized version, are refused pending
    Product Owner decisions. No transition graph is defined.
  - F-04: historical rows are backfilled as `legacy_json`; only new rows default to `normalized`.
- **WS-DOM-05 — decided (Option A): deferred to Phase 7, `LATER_PHASE`, no longer a Phase 2 blocker.** Its four
  governance questions remain open.
- **PR-8-11-DISPOSITION** — four open draft PRs; PR integration NOT READY.
- **M-05, M-06 — now defined by the Supervisor (2026-11-18), MEDIUM Technical Debt / Security Hardening,
  `NON_BLOCKING_TECHNICAL_DEBT`, not implemented.** M-05: reject duplicate JSON object keys at raw ingress, before
  JSONB. M-06: one shared machine-readable canonicalization vector source for SQL and Python.

## Known bugs / defects found and their state
| Defect | Found | State |
|---|---|---|
| Transfer write barrier did not cover five per-student tables reached only indirectly | Batch 5 | fixed (26 → 31 tables), FRZ-01b/01c/18b/18c |
| Transfer write barrier read only the NEW side of an UPDATE — a frozen student's rows could be moved to another student or orphaned with NULL | Batch 8 | fixed (both sides, forward-only owner key), FRZ-38..43; pre-fix function fails FRZ-38 |
| Notification recipient rule accepted ANY active member for a notification about ANY student | 2026-11-18 (introduced in Batch 8) | fixed, OPS-13c / ISO-43 |
| Secret-scan allowlist exempted whole lines containing "synthetic" | 2026-11-18 (introduced in Batch 7) | fixed, SEC-REPO-05 regression cases |
| Secret scan claimed history coverage it did not have | 2026-11-18 (Supervisor) | implemented SEC-REPO-03 |
| Batch 8 reported a local scan PASS that CI failed | 2026-11-18 (CI) | root cause recorded above |
| Counselor-to-counselor isolation not enforced at the database | Batch 6 (measured), reclassified 2026-11-18 | **OPEN, CRITICAL** |
| Runtime could record a plan transition as the student or as another counselor (F-01) | 2026-11-18 (Supervisor, `d75d039`) | fixed for plan tables, PLN-70..76; other runtime write paths naming an actor remain under WS-ISO-01 |
| Runtime could create new `legacy_json` versions (F-02) | 2026-11-18 (Supervisor) | fixed, PLN-28, PLN-75 |
| Privileged plan identities checked by membership; any direct or indirect member passed; bootstrap trusted a pre-existing role (F-05) | 2026-11-19 (Supervisor, `8df7d5e`) | fixed, F05-00..16, F05-BOOT-01..14 |
| `ADD COLUMN ... DEFAULT 'normalized'` would fail or relabel historical rows (F-04) | 2026-11-18 (Supervisor) | fixed, PLN-M01..M08; the old form fails the migration fixture |

## Failed tests
- At `fc3416ed` in GitHub Actions: the repository secret scan (step 28). Register check skipped (step 29).
- At `467a029`: none, locally or in GitHub Actions (both runs succeeded).
- At `b7d4b28`: register check REG-08 (both runs failed), fixed in `d75d039`.
- At `d75d039`: none in GitHub Actions (passed per the Supervisor); the Supervisor's review found F-01..F-04 instead.
- At `8df7d5e`: none in GitHub Actions (both runs succeeded); the Supervisor's review found F-05 instead.
- At `38f2561`: none in GitHub Actions (both runs succeeded); the Supervisor found F-05 not closed (owner-role chains).

## Open questions
32 register items, all classified in `docs/phase2/UNRESOLVED_ITEM_REGISTER.md` §6. 13 can be resolved partly or
wholly by code once their named decision is made; 19 are decisions, Supervisor definitions or operational
dependencies that code cannot close.

## Next actions
1. The Supervisor confirms the CI failure lines above against the log of runs 43725323633/43725318826.
2. ~~F-05~~ — accepted by the Supervisor at architecture-review level (`fe08a77`). WS-PLAN-01 remains BLOCKING.
3. Platform Security decision on WS-ISO-01 caller binding (option B recommended, A fallback).
4. Supervisor independent review of the PROVISIONAL exit package. **The implementation agent does not approve
   the phase.**

---

### Update 2026-11-20 — WS-ISO-01 caller binding (B, test-only key) and WS-PLAN-01 decisions A2/B1/C1/D1/E1 implemented (draft SQL; synthetic)
- **WS-ISO-01** (`workspace_principal_assertion_draft.sql`, `workspace_counselor_rls_draft.sql`):
  - `establish_principal()` verifies inside the database:
    - an HMAC over the exact assertion bytes;
    - the Workspace;
    - not-before, expiry and lifetime;
    - one-time nonce;
    - that the actor is current.
  - The principal lives for one backend, one transaction and one session role.
  - Verification is `disabled` by default, and the key table can hold only synthetic test keys.
  - Row-level security is ENABLED and FORCED on every student-scoped table. Application roles see and write only
    rows of students the verified counselor may reach. Private notes are author-only, and authorship is bound to the
    principal.
  - ISO-GAP-01..03 are now hard assertions.
- **WS-PLAN-01:** guards enforce A2/B1/C1/D1/E1. Every actor and author is the verified principal. The runtime
  transition and item write path is still closed. Refused as undecided (open):
  - a transition to `planned`;
  - a counselor recording a student status;
  - a student recording a counselor status.
- **Controls:** 21 measured negative controls.
- **Local:** 25 steps, 1155 PASS lines, 0 FAIL, 0 OPEN.
- **Open:**
  - PS-1..PS-4 (production verification);
  - PS-5;
  - student read scope;
  - background-job identity;
  - manager vocabulary;
  - Workspace-level notifications, now invisible to application roles.

### Update 2026-11-20 — Phase 2 gap matrix and decision briefs (docs, plus one test-reporting fix)
- **New:**
  - `docs/phase2/PHASE2_GAP_MATRIX.md`: 33 rows, built from the SQL, tests and workflow.
  - `docs/phase2/decisions/WS_ISO_01_PLATFORM_SECURITY_DECISION_BRIEF.md`
  - `docs/phase2/decisions/WS_PLAN_01_PO_DECISION_BRIEF.md` (A–E)
  - `docs/phase2/F05_PRODUCTION_HARDENING_REQUIREMENTS.md`
- **Newly found and registered:**
  - **WS-REV-01:** review records lack the master-prompt §28 fields and duplicate prevention.
  - **WS-MIG-01:** there is no migration framework.
  - Both are recommended `UNKNOWN_UNTIL_DEFINED`, pending the Supervisor's scope call.
- **Test-reporting fix.**
  - The defect: the group line "PASS WS-ROLE-01..19" included WS-ROLE-17, which is reported separately and is SKIPPED
    in the mirror run of step 22.
  - The fix: the line now reads "01..16,18,19", and the skip says it is not counted.
  - No assertion changed.
- **Fresh disposable cluster** (new PostgreSQL 16.15 cluster, local):
  - 25 steps, 1067 PASS lines, 0 FAIL;
  - 3 OPEN (ISO-GAP-01..03);
  - 1 SKIP (WS-ROLE-17 mirror run).
- **Nothing implemented for WS-ISO-01 or WS-PLAN-01.** Both wait for decisions, which have been requested.

### Update 2026-11-20 — F-05 accepted at architecture-review level; documentation reconciled (docs only)
- CI at `fe08a77336557a51aca36313230b5e082e5ed3ad`: runs [44705627331](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/44705627331) (job 136184380490) and [44705633469](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/44705633469) (job 136184402186), both success.
- F-05 accepted by the Supervisor at the current architecture-review level (review of `fe08a77`, 2026-11-20). This is not approval of WS-PLAN-01 as a whole, of WS-ISO-01, of Phase 2, of production runtime plan-item writes, or of production writer or migrator privileges.
- Phase 2: **NOT READY**. WS-ISO-01: **OPEN, CRITICAL**. WS-PLAN-01: **BLOCKING**.
- Open decisions (not made by the implementation agent):
  - who may provision or assume `ws_<key>_synth_plan_writer` and `ws_<key>_plan_migrator` (Platform Security / Operations);
  - a non-superuser provisioning procedure (Platform Security / Operations);
  - production superuser control and audit (Operations / Platform Security);
  - WS-ISO-01 caller binding, with ISO-GAP-01, ISO-GAP-02 and ISO-GAP-03 (Platform Security).
- No SQL, test or workflow file changed in this commit; the F-05 implementation is unchanged.

### Update 2026-11-20 — F-05 follow-up on `38f2561`: owner-role chains (draft SQL; synthetic)
- **Found by the Supervisor:** owner roles were checked only for a direct member, not for a chain.
- **Boundary check.** `plan_identity_boundary_violations()` now:
  - walks every membership chain upward from all nine roles and names any path to an owner or privileged identity;
  - checks expected LOGIN/INHERIT and the five privileged attributes for every role;
  - accepts exactly three memberships: `<x>_login` → `<x>`, without ADMIN.
- **Bootstrap.** It validates every pre-existing application role and aborts on a mismatch; nothing is repaired.
- **Tests:** F05-17..23 and F05-BOOT-15..20. Each shows the real effect of the chain first, for example:
  - replacing `plan_identity_is()`;
  - disabling the guard;
  - an ADMIN-only link used to grant oneself the owner.
- **Measured negative controls:** listed in TEST_PLAN.md.
- **Local:** 25 steps, 1067 PASS lines, 0 FAIL.

### Update 2026-11-19 — Supervisor finding F-05 on `8df7d5e` remediated (draft SQL; synthetic)
- **Scope.** Limited to F-05:
  - No runtime write path enabled and no privilege granted to any runtime role.
  - No caller binding.
  - No Product Owner or Platform Security decision.
  - `SUPERVISOR_REVIEW.md` and `main` untouched. PR #12 not merged, rebased or force-pushed.
- **Mechanism.**
  - `plan_identity_is()` now requires `current_user` to be the recorded role, and the role to have no
    `pg_auth_members` row as role or member and none of the seven attributes.
  - `plan_identity_boundary_violations(inventory)` lists every breach. The bootstrap calls it inside the block that
    writes the identity records.
  - Both functions pin `search_path`.
- **Consequences, stated plainly:**
  - Fixture rows that were written by a superuser are now written as the writer (a superuser is refused).
  - The only way to act as either identity is a superuser session assuming it.
- **Tested on:** PostgreSQL 16.15 locally; CI uses the `postgres:16` image and F05-00 prints its exact version into the log.
- **Local:** 25 steps, 1031 PASS lines, 0 FAIL. Negative controls are listed in TEST_PLAN.md.

### Update 2026-11-18 — Supervisor findings F-01..F-04 on `d75d039` remediated (draft SQL; synthetic)
- Scope limited to the findings, as instructed. No Product Owner or Platform Security decision taken.
  `SUPERVISOR_REVIEW.md` not edited. PR #12 not merged, rebased or force-pushed. `main` untouched. Phase 3 not started.
- Identities: `ws_<key>_synth_plan_writer` (synthetic test writer) and `ws_<key>_plan_migrator` (migration only), both
  NOLOGIN, recorded in `plan_privileged_identities` and checked with `pg_has_role` (superseded by F-05, 2026-11-19: an identity check). No application role is a member.
  An identity holding INSERT but not membership is refused by the triggers (PLN-73..75).
- **Consequence stated plainly:** at schema level no application role can create plan items or transitions now. That
  is the fail-closed outcome F-01 asked for, and it lasts until caller binding exists (WS-ISO-01).
- Local: 25 steps, 938 PASS lines, 0 FAIL. Every new rule has a measured negative control (TEST_PLAN.md).

## Historical reconciliation notes (2026-11-09 onward)

- **Phase 0:** CLOSED; historical documentation foundation.
- **Phase 1:** APPROVED for design/documentation only under D-024. This is not runtime security approval.
- **Phase 2:** **NOT READY.** The Workspace-centric domain model, Control Plane/Workspace split, draft DB functions, per-Workspace roles and synthetic SQL tests are substantially more complete, but important authorization, distributed workflow, operational and independent verification gates remain open.
- **Source of truth:** GitHub. Current work is on PR #12 branch \`docs/product-owner-decisions-consolidation-2026-11-07\`. PR #12 remains OPEN / DRAFT / UNMERGED. No branch changes are in main.
- **PR #8–#11:** Separate open draft PRs; re-fetch and reconcile before any merge. PR #12 does not merge or automatically supersede their Git history. Do not merge any PR without explicit Product Owner instruction.
- **Workspace model:** Organization Workspace or Independent Counselor Workspace is the tenant boundary. Branch is a child of Organization Workspace. Counselor is a Platform User with Workspace membership/assignment, not a tenant root.
- **Control Plane:** owns global student reference, current Workspace owner, ownership generation, global mobile+grade claims, transfer approvals/state and ownership history. Draft SQL includes initial claim admission, HMAC rotation gate and ownership switch.
- **Workspace DB:** owns only Workspace-local educational and operational records, local enrollment projections, capacity and Student Credit ledger. Student Credit uses unit_code CRD; fiat payments/invoices/fees are separate financial records. Draft SQL includes atomic activation + credit debit + capacity reservation + audit event.
- **Security:** Control Plane executor roles and Workspace per-database role/CONNECT boundaries have catalog tests. Production login identities, KMS/HSM, real secret binding, API authorization, object-level access, connection-pool isolation and target-environment verification remain unimplemented/unverified. The previous shared non-login Control Plane function-owner role has been split into transfer, rotation and identity-admission owners; the draft SQL and catalog assertions passed PostgreSQL 16 GitHub Actions run #222 at exact branch HEAD `2f605051440b4198794e710283f0a6d852983316`. Production credentials, KMS/HSM and target-environment verification remain open.
- **Transfer:** MVP direction remains source write-freeze + final snapshot + destination staging/validation + atomic Control Plane ownership switch. Three cumulative approvals remain mandatory. Approval identity/authority and distributed Saga contracts are now documented in `docs/phase2/control_plane/TRANSFER_APPROVAL_IDENTITY_AUTHORITY_CONTRACT.md` and `docs/phase2/transfer/CROSS_WORKSPACE_TRANSFER_SAGA_CONTRACT.md`. The DB switch is not a cross-database atomic transaction; trusted verifier, append-only re-approval schema, durable publisher/consumer, freeze/drain, staging importer and crash recovery remain unimplemented.
- **Initial identity admission:** cp_07 defines atomic student/ownership/claim/contact-index/alias admission, idempotency and active/retiring HMAC alias coverage. Contact-change/reverification design contract is now documented in `docs/phase2/control_plane/CONTACT_CHANGE_REVERIFICATION_CONTRACT.md`; SQL function, proof verifier, API and executable tests remain unimplemented. Database tests cannot prove that trusted service HMAC values derive from the same canonical E.164.
- **Tests:** superseded by the "Verification status at this HEAD" table above. For history: run #231 covered PR #12 HEAD `2104eea56806a6f82b405090bc9cbfbd675d2aec` and run #336 covered SHA `52bd0347b3aba4f816d996065122ed0d362bae5f`; both predate the Control Plane executor-identity fix, the per-recipient Saga delivery redesign and the credit entitlement work, so neither covers the current schema. Do not cite them as evidence for this HEAD. All draft-SQL evidence is synthetic (D-014) and is not API, runtime or production approval.
- **Crosswalk:** D-028 onward are NOT assigned. Any proposed D-028…D-062 sequence remains withdrawn pending collision-free crosswalk and individual PO approval. OQ-A through OQ-G/OQ-F1..F3 are accepted at policy/direction level; Q-007 remains open for detailed legal/age-based authorization.
- **Real data:** Prohibited under D-014. Synthetic data only until independent tenant isolation/auth/RLS/migration/backup/restore/file/API tests pass and the Product Owner gives explicit written approval.
- **Phase 3:** Not authorized. Do not start Phase 3 or merge PRs based on documentation or draft SQL creation alone.

### Update 2026-11-14 — approved Product Owner decisions implemented (draft SQL)

- **Decisions implemented:** PD-2026-11-13-A (fixed assessment question set), B (specialized entities plus a shared Activity layer), C (approval separation with the exception disabled and fail-closed), D (7-day credit return window, student-bound reserved credit, reactivation only inside the original period), F (MEDIUM scope allocation). See `docs/phase2/IMPLEMENTATION_RESPONSE_2026-11-14.md`.
- **Last open HIGH closed at the schema level:** the Saga outbox envelope, delivery state/lease/dead-letter/re-drive, and the Workspace inbox with generation fencing are now reconciled with the Control Plane DDL and tested. The **service-level** Saga behaviour (freeze/drain, snapshot, staging, dispatcher crash, chaos, drift repair) remains SPEC-ONLY.
- **Signature change:** `activate_student_enrollment()` takes a seventh parameter, the entitlement period end. Every call site, grant and role assertion was updated. The database chooses no entitlement duration.
- **New open questions:** OQ-CRD-1 (window semantics — **RESOLVED by the Product Owner on 2026-11-14**: exact 168-hour interval, inclusive boundary), OQ-CRD-2 (reserved credit after the period ends — OPEN), OQ-CRD-3 (source of the entitlement duration — OPEN), OQ-SAGA-1 (signed wire format — OPEN), OQ-SAGA-2 (quarantine resolution — OPEN), OQ-ASM-1 (item bank — OPEN). None was decided by the implementation.
- **Still open, unchanged:** Q-007, Q-020, PS-1..PS-8, the transfer exception approval authority, OQ-D/OQ-E numeric objectives, M-05 and M-06 definitions, disposition of PR #8–#11, and bringing PR #12 up to date with `main`.
- **Last local verification:** PostgreSQL 16.15, cleared cluster, all 18 runnable workflow steps passed (476 PASS assertion lines) plus the Python verifier unit tests. **CI for the pushed commit is NOT verified by the implementation agent** — this session has no GitHub Actions access.

### Update 2026-11-14 (second) — Supervisor findings C-01 and H-01..H-06/M-01 remediated on head `8abbbe3`

- **C-01 was a real defect, not a theoretical one.** One delivery row per event meant the first recipient's acknowledgement stopped retries for the other Workspace. Delivery is now per declared recipient and an event is complete only when every required recipient has acknowledged. See `cp_12_saga_outbox_delivery.sql` and SAGA-R01..R32.
- **Two paths are now deliberately fail-closed, and both are tested as such:** activation cannot establish an entitlement period (OQ-CRD-3) and the inbox cannot apply an event without a verified transport (OQ-SAGA-1, PS-1..PS-4/PS-6). The operational identities hold those entry points and are refused by them. The working application logic lives behind dedicated synthetic identities (`ws_<key>_synth_exec`, `ws_<key>_synth_inbox`) used only by the synthetic suites under D-014.
- **Reactivation** now requires a real counselor role and binds the counselor to the idempotent command.
- **The credit reversal window** is decided from a wall clock read after the entitlement lock; the regression test's sensitivity was verified against the pre-fix code.
- **Status per exit item** is now labelled DONE / PARTIAL / NOT IMPLEMENTED / DEFERRED in `docs/phase2/PHASE2_EXIT_CRITERIA.md` section 3. Saga service behaviour is PARTIAL with the section-10 items NOT IMPLEMENTED; nothing in the lifecycle or Saga work is described as complete.
- **Last local verification:** PostgreSQL 16.15, cleared cluster, all 18 runnable workflow steps passed (504 PASS assertion lines) plus the Python verifier unit tests. **CI on the final HEAD of this batch is NOT verified by the implementation agent.**
- **Still open, unchanged:** Q-007, Q-020, OQ-CRD-1/2/3, OQ-SAGA-1/2, OQ-ASM-1, PS-1..PS-8, OQ-D and OQ-E numeric objectives, the transfer exception approval authority, M-05 and M-06 definitions, disposition of PR #8–#11, and bringing PR #12 up to date with `main`.

### Update 2026-11-14 (third) — OQ-CRD-1 resolved, exact boundary under test

- **OQ-CRD-1 is RESOLVED** (Product Owner, 2026-11-14): the credit reversal window is an exact 168-hour interval from the stored activation timestamp, boundary **inclusive**. Recorded in `DECISION_LOG.md` as a 2026-11-14 clarification without a new D-number, and in `OPEN_QUESTIONS.md` as RESOLVED.
- The rule now lives in `credit_reversal_window_end()` / `credit_reversal_eligible()`. CRD-32..CRD-38 test it with explicit timestamps, including **equality at the deadline**, four time zones, and the absence of a second copy of the interval inside the command. The command's post-lock `clock_timestamp()` read and WS-CRD-LOCK-01/02 are unchanged.
- **OQ-CRD-2 and OQ-CRD-3 remain OPEN.** The production-intended activation path remains fail-closed, and nothing about an expired reserved entitlement was decided or implemented.
- Previous reviewed HEAD `14c76fd` had two successful PostgreSQL 16 CI runs (`43502040401`, `43502032586`). CI for the HEAD produced by this batch is **NOT VERIFIED by the implementation agent**.
- No security boundary was weakened: per-recipient outbox delivery and acknowledgement, fresh timestamp reads after row locks, the fail-closed activation and inbox paths, and D-014 synthetic-only all remain in force.

**Current Gate: NOT READY.** This PR is a draft design/schema delivery vehicle, not phase approval.

---


---

# CURRENT SUPERVISOR WORK ADDENDUM — 2026-11-10

The following design contracts were added on the Phase 2 work branch:
- `docs/phase2/control_plane/CONTACT_CHANGE_REVERIFICATION_CONTRACT.md` — mobile change proof, idempotency, HMAC alias coverage and atomicity.
- `docs/phase2/transfer/TRANSFER_APPROVAL_IDENTITY_AUTHORITY_CONTRACT.md` — trusted principal, authority evidence, exact-case binding, revocation and cutover revalidation.
- `docs/phase2/transfer/TRANSFER_SAGA_OUTBOX_INBOX_RECOVERY_CONTRACT.md` — cross-DB freeze/barrier, snapshot/staging, outbox/inbox, retries and forward-only recovery.
- `docs/phase2/workspace/WORKSPACE_GOVERNANCE_EVENT_CONTRACT.md` — append-only membership/guardian governance events and projection controls.

These are design/acceptance contracts only. No mobile-change SQL/API/verifier, transfer approval verifier/event-schema replacement, distributed Saga workers/controllers, or Workspace governance event schema/command functions have been implemented by these documentation commits. The latest CI for the new branch HEAD is not verified. The latest known successful CI evidence remains limited to its exact earlier SHA and test tree.

The transfer SQL currently accepts three distinct approval kinds when reference strings are non-empty and timestamps valid; this does not prove identity/authority. The Workspace role scalar has been removed, but role grant/revoke event audit and direct-DML controls remain open. Guardian relationship/permission evidence remains mutable and Q-007 remains open.

**Gate remains NOT READY.** D-014 synthetic-only remains in force. PR #12 remains unmerged; no main writes, no Phase 3.

# HISTORICAL ADDENDUM
 — D-023 PRODUCTION / BACKUP INDEPENDENCE TARGET (superseded by D-024) (2026-10-23)

- **Product Owner decision:** target Level 3 infrastructure and administrative independence for production cells, plus Level 4 independent administrative/control boundary for critical backups and recovery. See DECISION_LOG.md D-023.
- **Meaning:** the levels are project-specific targets, not evidence that any provider or deployment meets them. A shared host/account with multiple VMs or Compose stacks is not by itself sufficient. Backup data, keys and deletion/retention controls must be outside ordinary production-account control.
- **Remaining work:** Q-023 remains OPEN until a real hosting candidate is shown to meet this target and the architecture-level host/network/admin trust boundary and provider-global residual are independently reviewed. Vendor, price and capacity measurements may be deferred; the security target may not.
- **Unchanged:** D-020 Alt-5, D-014 prohibition on real student data, Phase 1 NOT READY / NOT APPROVED, Phase 2 NOT STARTED / NOT AUTHORIZED. No code, infrastructure or tests are claimed as created or run.

---

# HISTORICAL SUPERVISOR ADDENDUM (superseded by D-024) — D-022 Q-023 DEFERRAL (2026-10-23)

- **Product Owner decision:** final hosted topology/provider selection is deferred until hosted deployment planning. Continue local-first development only under D-021's restrictions (synthetic data, local-only services, no production secrets).
- **Independent gate impact:** this deferral is not a security waiver. Q-023 remains OPEN and remains a Phase 1 blocker because the Alt-5 cell hosting and administrative compromise boundaries are not yet sufficiently resolved and independently accepted. The exact vendor/pricing/capacity may be deferred; the architecture-level trust boundary may not be silently dropped.
- **Unchanged:** D-020 Alt-5 cell requirements; D-014 real-student-data prohibition; Phase 1 NOT READY / NOT APPROVED; Phase 2 NOT STARTED / NOT AUTHORIZED. No code, infrastructure, or tests are claimed as created or run by this decision.

---

# HISTORICAL PROJECT-STATE SNAPSHOT — superseded by the current status at the top of this file
## Operational Memory — historical snapshot; not authoritative current status

Last Updated: 2026-10-23 (D-021 local-first development direction recorded; Q-023 server topology remains open)
### Current development strategy — D-021

The Product Owner has chosen local development on their own laptop first, with server deployment to be considered when the product reaches an agreed demonstrable stage. See `docs/phase1/LOCAL_DEVELOPMENT_AND_LATER_DEPLOYMENT.md`. Local development should use synthetic data, keep services local-only, protect secrets, and must not be treated as proof of Alt-5 tenant isolation or production readiness.

This does **not** waive phase gates: Phase 1 remains NOT APPROVED / NOT READY, Phase 2 is not authorized until Phase 1 is approved, and real student data remains prohibited under D-014. Q-023 remains open for the eventual server topology; it need not be prematurely chosen just to document the local development workflow, but it remains a target-architecture gap for Phase 1/pilot readiness.

### Current hosting/cell compatibility finding (Q-023)

D-011's original hosting objective remains a product objective, but a single shared VPS must not be treated as an adequate Alt-5 cell boundary against host/root compromise. D-020 requires a separate PostgreSQL cluster/instance and network boundary per cell; D-023 additionally requires Level 3 administrative independence and Level 4 independently controlled critical backups. Provider comparison/selection is deferred until hosted deployment planning as directed by the Product Owner. Q-023 remains OPEN under D-023; see `docs/phase1/HOSTING_CELL_COMPATIBILITY_REVIEW.md`.

D-017's previous global connection arithmetic is an estimate from the earlier topology, not capacity evidence for Alt-5. Per-cell connection and cost budgets remain unmeasured. No vendor, price, host topology, capacity, implementation, infrastructure, or test execution is claimed. Phase 1 remains NOT READY / NOT APPROVED; Phase 2 and real student data remain prohibited.


### HISTORICAL SNAPSHOT — SUPERSEDED BY CURRENT SUMMARY ABOVE (2026-10-24)

**Phase 0 — Product & Business Model Foundation:** recorded as approved by the Product Owner on 2026-10-14 and merged via PR #1. This is a historical project decision; this update does not re-audit the full Phase 0 history.

**Phase 1 — Architecture & Multi-Tenancy:** **NOT APPROVED; supervisor re-review required.** PR #3 (`docs/phase1-tenant-isolation-design` → `main`) remains the delivery vehicle and must be checked live for current head/status. The prior independent review snapshots are historical; current live HEAD must be re-fetched for each review. D-020 has since changed the design, test contracts, and status documentation. No approval is implied by those edits.

- **Current gate:** NOT READY / NOT APPROVED. Q-022 is RESOLVED by D-020: Alt-5 hybrid isolation cells selected, with proposed max two tenants/cell for initial pilot, subject to measured capacity/cost. The normative design, authorization contract, and active test catalog have been rewritten for Alt-5 and require independent re-review. The design now requires a separate database and tenant-specific credential per tenant within each cell; shared cell-level compromise remains a distinct residual. Do not merge PR #3 as if approved.
- **Scope:** design/documentation only. No Phase 1 application code, migrations, database roles, grants, RLS policies, infrastructure, or tests have been created or executed.
- **Prior Option C design:** no longer accepted as sufficient for the selected risk tolerance. D-019 requires a stronger architecture; Q-022 is resolved by D-020 (Alt-5 hybrid cells; maximum two tenants/cell proposed, capacity/cost unmeasured). The prior design is retained for comparison only and must not be implemented unless superseded by a new explicit decision.
- **Prior Option A/GUC and Option C mechanisms:** historical comparison only; neither is the current selected architecture. Q-022 is resolved; the new Alt-5 normative design supersedes the old mechanism.
- **Option D:** not selected and NOT SELECTION-READY.
- **D-017 / Q-016:** pilot uses direct PostgreSQL connections, bounded pool size 1 per tenant per application process; transaction pooling deferred pending a separate decision and compatibility validation.
- **A1 cap:** 10 tenants is provisional, not capacity evidence. Capacity remains ESTIMATE — NOT MEASURED.
- **Q-020:** retention duration and named responsible persons remain unresolved; no automatic tenant-role deletion.
- **Q-021 / D-019:** Product Owner selected option B on 2026-10-23: require stronger architecture; no acceptance of K-L-N/K-O residual risks. Q-022 was subsequently resolved by D-020 (Alt-5). D-009's shared-database mechanism is historical and not the active topology, while the tenant-isolation requirement remains mandatory.
- **Active Alt-5 test contracts:** 46 specifications; 0 implemented; 0 executed; 0 passing. The prior 123-contract catalog is archived for historical traceability and is not current acceptance evidence. All active contracts remain NOT-RUN; environment-only evidence remains unavailable until the relevant implementation/target environment exists.
- **CI:** no successful run has been established as evidence for the current corrected head. Absence of a run is not success.
- **D-014 real-data gate:** real student data remains PROHIBITED until required implementation security tests pass, blocking findings are fixed, capacity and pool limits are measured on the target host, independent implementation review is complete, and the Product Owner gives written approval.
- **Phase 2:** NOT STARTED and NOT AUTHORIZED.

### Decisions affecting Phase 1

- D-013: platform-admin access in MVP is limited, audited, read-only; no BYPASSRLS role and no platform writes.
- D-014: no real student data until the full pilot gate is met.
- D-015: design-selection and pilot-validation criteria are separate; later-phase execution evidence is not a substitute for design review.
- D-016: historical prior direction was Option C; D-019 required stronger architecture and D-020 selected Alt-5. Option D remains unselected; no shared-role fallback is authorized.
- D-017: direct per-tenant connections and size-1 pools for pilot; 10-tenant cap provisional.
- D-018: emergency stop/rollback runbook remains draft and must be exercised before pilot.

### Historical next-action snapshot (superseded by the current Phase 1 gate above)

The former pending action was to independently review the Alt-5 design and test catalog. That design-only review was subsequently completed and recorded under D-024; the current active catalog contains 51 specifications. Q-023 remains a pre-hosting gate, Phase 2 requires separate Product Owner authorization, and real student data remains prohibited under D-014.

---

> **Historical-record boundary:** Sections below this point preserve earlier phase snapshots, checklists and process notes. They are not the live project status and may contain statements that were accurate at the time but are now superseded. Use the current summary at the top of this file for present status.

### Historical phase snapshot (Phase 0, as recorded at the time)
**PHASE 0 — Product & Business Model Foundation — FORMALLY CLOSED by Product Owner on 2026-10-14; PR #1 merged on 2026-10-14**

Authorized by: project owner.
Scope authorized: documentation foundation only. Explicitly NOT authorized: backend code, frontend code, database migrations, authentication, billing implementation, Telegram, SMS, AI, Planning Engine, or any other application feature.

**Phase 0 was formally approved/closed by the Product Owner on 2026-10-14**, following the Supervisor's `APPROVED` documentation/architecture gate. This closure applies to the Phase 0 documentation foundation only; it does not imply runtime security approval or Phase 1 authorization. PR #1 was subsequently merged on 2026-10-14.

### Current Milestone
Pull Request **#1** (`docs/phase0-correction-pass-3` → `main`) was merged on 2026-10-14 using squash merge. GitHub reports merge commit `d68fde54b4e4c86642b74c3bf1ef20fe18edf12b`. Its scope was documentation-only (15 foundation documents); the Supervisor gate was `APPROVED` for documentation/architecture readiness and the Product Owner closed Phase 0 on 2026-10-14. Phase 1 remains not started and not authorized.

### Phase 0 Documentation-Readiness Checklist
This is the checklist `DEVELOPMENT_GUIDE.md` refers to as Phase 0's Definition of Done. Documentation readiness, Supervisor gate status, Product Owner closure, and PR merge are distinct states. Each checked item states the evidence for it; nothing is checked without one.

- [x] All 15 foundation documents present in the repository (14 core + `SUPERVISOR_REVIEW.md`) — verified by repeated `git`/GitHub API file listings across correction rounds (see `CHANGELOG.md`).
- [x] Full cross-document contradiction check after the latest review findings — completed in the 2026-10-13 Supervisor pass across all 15 foundation documents. Six current-state inconsistencies were corrected in `PRODUCT_REQUIREMENTS.md`, `PROJECT_SCOPE.md`, `OPEN_QUESTIONS.md`, `README.md`, `ROADMAP.md`, and this document / `SUPERVISOR_REVIEW.md`. Historical `CHANGELOG.md` entries remain as historical records and are not treated as current operational instructions. This check covers documentation consistency only, not runtime implementation or security.
- [x] No application code, database migration, API endpoint, or automated test exists anywhere in the repository — verified by directory listing (`backend/frontend/tests/scripts/deployment` contain only `.gitkeep`) each round.
- [x] All 15 foundation-document changes from `docs/phase0-correction-pass-3` were merged into `main` through PR #1 on 2026-10-14 (squash merge commit `d68fde54b4e4c86642b74c3bf1ef20fe18edf12b`).
- [x] Independent Supervisor Review and final live follow-up through 2026-10-14 recorded in `SUPERVISOR_REVIEW.md`; the documentation gate is `APPROVED`, limited to Phase 0 documentation/architecture readiness, and does not authorize Phase 1.
- [x] Explicit Product Owner confirmation that Phase 0 documentation is ready to close — **confirmed on 2026-10-14** in the conversation. PR #1 was merged separately; neither action establishes runtime implementation or security verification.
- [x] PR #1 merged into `main` on 2026-10-14; verified live via GitHub PR metadata (`merged: true`, state `closed`).

### Overall Progress
Documentation foundation: present on `main`; PR #1 corrections were merged in squash commit `d68fde54b4e4c86642b74c3bf1ef20fe18edf12b`.
Implementation: 0% (by design — no application code exists).

### Commit and review tracking — keep these states separate
1. **PR #1 merge commit:** `d68fde54b4e4c86642b74c3bf1ef20fe18edf12b` (verified from live PR metadata). This is the PR's squash-merge commit; it is not a claim that `main` has not advanced since then. Verify the live `main` HEAD before relying on a current branch tip.
2. **PR #1 status:** closed and merged. Its historical head was `b2b7f67c7024292c9357617482d16b69b0091b09`; its changes were incorporated into `main` by the squash-merge commit above. Use GitHub for current refs and full history.
3. **Claude authorship/read history:** do not infer that Claude read or authored the `main` HEAD merely because that SHA was verified. Attribute authorship/review only from commit metadata and recorded session evidence; when the precise latest Claude-reviewed/authored commit is not verified, state that it is not established.
4. **Supervisor review and gate:** the documentation gate is `APPROVED`, and the Product Owner formally closed Phase 0 on 2026-10-14. PR #1 is merged; authorization of Phase 1 remains a separate decision.

### Repository Status (GitHub)
- Repository: `https://github.com/nourihamed/persian-educational-counseling-os` — currently **private**. Visibility was toggled public→private during this session by the project owner; treat current visibility as private unless re-verified.
- PR #1 (`docs/phase0-correction-pass-3` → `main`) was merged on 2026-10-14. The merged changes are now part of `main`; the PR is closed. Phase 0 is formally closed. Phase 1 remains unauthorized.
- A detailed, tested-only, environment-separated breakdown of GitHub access is maintained in `OPEN_QUESTIONS.md` Q-011. Summary only (see that file for the full breakdown and caveats):
  - **Claude's environment, this session, via the connected OAuth-based GitHub connector ("Claude" App):** Read tested — succeeded once while the repository was temporarily public, failed (`404`) while private. Write tested — failed once while public (`403 Resource not accessible by integration`); not re-tested while private.
  - **Claude's environment, this session, via a manually supplied, short-lived Personal Access Token pasted into the conversation by the project owner:** Read tested — succeeded (repeatedly). Write tested — succeeded (two pushes to `main`, one push to this branch, one Pull Request created via the GitHub REST API). The project owner was asked to revoke this token after use each time it was supplied.
  - **The Supervisor's connected GitHub tooling (this environment, tested 2026-10-12):** Read and write both succeeded against this private repository. The Supervisor created an isolated test branch from the PR #1 head, created a test file, read it back, deleted it, and verified the file was absent afterward. No application code was added and neither `main` nor PR #1 was modified by that test. The test branch inherits the PR's documentation commits plus test commits and must not be merged or used as a delivery branch. This confirms access in this session only; persistence and reliability across future sessions remain unproven. These results do not change the historical results recorded for Claude's separate environment.
- The two commits currently on `main` (`bd24cf8d...`, `994d4529...`) and branch commits made before the Supervisor's 2026-10-12 write test were recorded as using the manual-token path in the prior session. This correction round is being committed through the Supervisor's connected GitHub tooling. Do not rely on a specific SHA in this file as the latest branch commit; use the live PR #1 head.

### Completed
- [x] 14 foundation documents authored (PRODUCT_REQUIREMENTS, PROJECT_SCOPE, ARCHITECTURE, DATABASE, API, ROADMAP, PROJECT_STATE, DECISION_LOG, OPEN_QUESTIONS, TEST_PLAN, SECURITY, CHANGELOG, DEVELOPMENT_GUIDE, README)
- [x] `SUPERVISOR_REVIEW.md` established as the review record (15th document); formal Supervisor Review with `CONDITIONAL PASS` recorded on 2026-10-12
- [x] Two commits landed on `main` via manual token-based push: `bd24cf8d...` (initial foundation) and `994d4529...` (first correction pass)
- [x] Internal consistency review across documents (naming collision found and recorded: "Plan" — see `DECISION_LOG.md` D-006)
- [x] A second internal consistency issue found and resolved: `PROJECT_SCOPE.md` contained two self-contradictory statements about whether Program Template/Student Plan versioning exists in MVP at all or is deferred entirely to Phase 15, while `ARCHITECTURE.md`/`DATABASE.md` described versioning as a standing architectural principle with no phase qualifier, and `ROADMAP.md` only mentioned "Versioning" under Phase 15. Resolved by proposing a documented MVP Versioning Policy (`DECISION_LOG.md` D-008: minimum viable, auditable versioning is in MVP; only advanced version-management tooling is deferred to Phase 15+) and updating `PROJECT_SCOPE.md`, `ARCHITECTURE.md`, `DATABASE.md`, `ROADMAP.md`, `API.md`, `SECURITY.md`, `TEST_PLAN.md`, `PRODUCT_REQUIREMENTS.md` to be internally consistent with that proposal. **D-008 was initially Proposed and is now Accepted by explicit Product Owner confirmation on 2026-10-10** — see `OPEN_QUESTIONS.md` Resolved / Closed, Q-012.
- [x] Confirmed no production feature implemented in any commit so far

### In Progress
- No application implementation is currently authorized or recorded as in progress.
- PR #1's documentation corrections have been merged into `main`; the follow-up post-merge reconciliation is tracked separately in its own branch/PR.
- Phase 1 has not started and remains unauthorized.

### Blocked
- No active merge blocker remains for PR #1; GitHub confirms it is merged and closed.
- Phase 0 was formally closed by the Product Owner on 2026-10-14. The merge does not authorize Phase 1.
- Cross-session reliability of the Supervisor's connected GitHub access is not yet established. Read/Write succeeded in the 2026-10-12 session; verify access at the start of future sessions until repeated success establishes reliability. Historical Claude-environment results remain separate (see Q-011).
- Historical Phase 1 record: Phase 1 remains NOT APPROVED until the independent review of the actual pushed PR head and Product Owner acceptance. No later document-readiness statement overrides the current gate above. Phase 2 is not started or authorized. Q-001, Q-002, Q-010, and Q-012 decisions remain recorded in `DECISION_LOG.md` / `OPEN_QUESTIONS.md`.

### Known Bugs
— None (no application code exists)

### Failed Tests
— None (no tests exist yet; Phase 0 is documentation-only)

### Open Questions
See `OPEN_QUESTIONS.md` for full detail. The following remain open: **Q-004** (which Iranian payment gateway for the future Phase 22 integration), **Q-005** (Telegram Bot setup), **Q-006** (SMS provider), **Q-007** (Parent default access level), **Q-008** (default calendar/timezone handling), and **Q-009** (initial Risk Engine sophistication). Q-001 (tenant isolation mechanism), Q-002 (MVP boundary), Q-003 (MVP billing depth, resolved under D-010), and Q-010 (Pilot hosting approach) were resolved by explicit Product Owner decisions on 2026-10-12. **Q-011** (GitHub repository access) remains open/qualified, not resolved. **Q-013** was resolved by Product Owner decision D-012 on 2026-10-13: platform-owned `ProgramTemplate` and `ProgramVersion` rows are out of MVP; MVP supports tenant-owned templates and versions only. **Q-012** (MVP Versioning Policy, D-008) is resolved and recorded in the Resolved / Closed section of `OPEN_QUESTIONS.md`.

### Last Verified Commit

**Live source of truth — read this first:** repeatedly re-embedding a "complete" branch commit list in this file has gone stale multiple times on this long-running branch, because the list is necessarily one commit behind the moment it is written (see structural note below). This section no longer attempts to maintain that list. Instead:
- **For the current `main` HEAD, right now:** check the repository's `main` ref or run `git log -1` against the real repository. PR #1 is closed/merged; its URL is retained for historical review: `https://github.com/nourihamed/persian-educational-counseling-os/pull/1`.
- **For the complete, per-commit history of what changed and when:** see `CHANGELOG.md` for dated, human-readable summaries of correction passes (append-only, but some entries group multiple commits and are not a one-entry-per-commit ledger). For the authoritative per-commit history, authorship, timestamps, and exact diffs, use the live GitHub commit history / `git log`.
- `main` (`https://github.com/nourihamed/persian-educational-counseling-os/tree/main`) now contains the PR #1 changes through squash merge. The source branch and PR remain part of the historical record.

**Last independently verified snapshot** (a historical fact about one specific point in time — not a claim about the current state; it goes stale the moment any new commit lands on either ref, exactly like the list it replaces would have, but it does not pretend otherwise):
- **Historical note:** the values below are preserved from an earlier version of this file as a prior snapshot. They were not re-verified as current during the 2026-10-12 Supervisor review; consult the live PR and `main` refs for current values.
- `main` HEAD at that moment: `994d4529c20c4a330bd843bd3ca1a7c9ed1f75ec`.
- This branch's HEAD at that moment: `119b18dacd099ade26c349b4d6bf4d7cf12f058f`.
- Branch-vs-`main` relationship at that moment: **18 commits ahead, 0 behind** — `main` a clean ancestor of the branch, no divergence.
- **This commit's own SHA is not recorded here and will not be**, for the structural reason below — check GitHub for the actual current value.

**Structural note — why no SHA for "this commit" ever appears here:** this file is part of every commit that edits it, so it can never truthfully state "the current HEAD is `<SHA>`" while being written — the SHA depends on this file's final content, which doesn't exist as a hash until after the commit is made. Any attempt to name it would be a guess presented as a fact.

**What is and isn't established by any of the above:** commit existence and current refs must be verified against GitHub. The Supervisor's final documentation gate is `APPROVED`, the Product Owner formally closed Phase 0 on 2026-10-14, and PR #1 was merged on that date. Phase 1 has not been authorized; it does not follow automatically from phase closure or PR merge.

### Last Test Result
— N/A (Phase 0 is documentation-only; `TEST_PLAN.md` defines future test strategy, nothing to run yet)

### Next Actions
1. **PR #1 (`docs/phase0-correction-pass-3` → `main`) was merged on 2026-10-14** by squash merge, commit `d68fde54b4e4c86642b74c3bf1ef20fe18edf12b`. The live PR state is closed and merged; no further merge action is pending for PR #1.
2. Q-011 remains open only for the operational decision and repeatability across sessions: the Supervisor's connected GitHub integration passed a read/write test on 2026-10-12, but persistence has not yet been established. Keep future work on isolated branches and verify access at the start of each session until reliability is demonstrated — see `OPEN_QUESTIONS.md` Q-011.
3. The Product Owner confirmed formal Phase 0 closure on 2026-10-14. PR #1 is now merged; neither closure nor merge authorizes Phase 1.
4. Q-001 (tenant isolation), Q-002 (MVP scope), Q-003 (MVP billing depth under D-010), and Q-010 (Pilot hosting) were decided by the Product Owner on 2026-10-12 and moved to Resolved/Closed. Those earlier product decisions were separate from phase closure; Phase 0 was subsequently formally closed on 2026-10-14. They do not authorize Phase 1.
5. Phase 1 may begin only after the Product Owner separately authorizes it and its required workflow/gates are satisfied. PR #1 is already merged and is no longer a pending prerequisite.


## Phase 2 policy and operational contract updates (2026-11-09)

- Added provider-neutral operational resilience/backup/restore contract; RPO/RTO, replication mode, retention durations, failover mode, provider and measured capacity remain unresolved.
- Added category-based retention/legal-hold implementation contract; no numeric periods or legal compliance are claimed.
- Added Q-007 parent/guardian authority matrix template; high-level per-child/per-permission policy is accepted, but Iran-specific age/legal evidence and dispute rules remain open.
- Added independent Workspace domain schema review; HIGH findings WS-DOM-01..03 and MEDIUM WS-DOM-04..09 remain unresolved.
- All new contracts are design-only. No runtime API, proof verifier, Saga worker, deletion job, KMS/HSM, backup/restore or failover control is implemented by these commits. Phase 2 remains NOT READY.


## Phase 2 exit gate matrix (2026-11-09)

The authoritative Phase 2 design/schema exit criteria and evidence matrix is now `docs/phase2/PHASE2_EXIT_CRITERIA.md`. It separates Phase 2 design/schema obligations from later runtime/production gates, lists current HIGH/MEDIUM blockers, preserves unresolved PO/legal decisions and prohibits treating draft contracts as implementation evidence. Current gate remains NOT READY.


## Phase 2 unresolved decision register (2026-11-09)

`docs/phase2/PHASE2_OPEN_DECISIONS.md` consolidates remaining PO/legal/security/operations inputs, recommended safe defaults and sequencing. It explicitly preserves Q-007, Q-020/OQ-F2, OQ-D/OQ-E and other policy values as unresolved; no numbers or legal rules are inferred.


## Educational domain design contracts (2026-11-09)

Added assessment, deterministic planning and curriculum domain contracts under `docs/phase2/workspace/`. These define versioned assessment/score integrity, normalized planning inputs and explicit PlanItems, and Grade → Subject → Book/Edition → Chapter → Topic → Subtopic ownership/versioning. The current SQL skeleton remains incomplete relative to these contracts; no implementation or test pass is claimed.


## Activity, Student Credit and capacity design contracts (2026-11-09)

Added `ACTIVITY_CLASS_DOMAIN_CONTRACT.md`, `STUDENT_CREDIT_COMMERCIAL_LIFECYCLE_CONTRACT.md` and `CAPACITY_LIFECYCLE_CONTRACT.md`. These specify typed activity/class relationships, the CRD-vs-fiat commercial ledger boundary and lifecycle-safe capacity reservations. Product decisions on refund policy, suspension capacity, class scope and numeric limits remain open; SQL/service implementation and associated tests remain incomplete.


## Workspace authorization privilege correction (2026-11-09)

The Workspace provisioning draft now grants runtime SELECT-only access to membership, role, permission, branch, counselor assignment and guardian relationship/permission tables. The activation function owner is also read-only on these authorization sources. Its DML grants are narrowed to activation needs and column-level lock-only grants; wallet identity is immutable. Catalog tests assert these boundaries. A dedicated audited authorization-management workflow and append-only grant/revoke events remain absent, so authorization changes are fail-closed/unavailable through runtime. Fresh CI for the current branch tree is not verified.


## Workspace governance projection materializer — 2026-11-10

Extended the Workspace governance event draft so supported role, permission and membership lifecycle events update their current-state projections in the same transaction as the append-only event. Membership suspension/end removes active role and permission projections. Idempotent replay is stable even after the original actor becomes suspended; mismatched replay intent is rejected. Guardian changes fail closed pending Q-007 and trusted legal verification.

Provisioning now creates a dedicated non-login per-Workspace `governance_owner`, transfers the projection materializer to it, and grants only the required ledger/role/permission/membership DML. Runtime, worker, exporter and activation function owner have no execute/event-ledger access. No application role is granted execute.

CI run #474 passed the previous event-ledger-only revision. The new projection/owner changes have been committed to the work branch and require a fresh CI run before they are considered verified. The materializer is not a trusted authorization service: authentication/authority references are not cryptographically verified, role-grantability/self-escalation policy is not enforced, and no API adapter exists. WS-DOM-02 remains HIGH/partially remediated; WS-DOM-03 remains HIGH. Phase 2 remains NOT READY. D-014 synthetic-only remains in force.


## Workspace governance projection verification — 2026-11-10

Latest CI run #519 passed all 13 steps on commit `d45753924513f9920f714b966361b9697e8264d5`:
- Control Plane regression and global identity race tests;
- Workspace schema and governance event/projection tests;
- atomic activation, credit and capacity rollback;
- concurrent activation and final-capacity-slot race;
- per-Workspace role provisioning and cross-database denial.

Governance SQL tests now verify transactional role/permission projections, membership lifecycle transition constraints, no stale grants after reactivation, end timestamp, idempotent replay after actor suspension, and denial of application-role access to the materializer. The dedicated governance owner is non-login and least-privileged.

This remains a tested draft, not an approved production implementation. No application role has EXECUTE; cryptographic authority verification, role grantability/self-escalation policy, API adapter/object authorization, guardian legal policy (Q-007), and service-level concurrency tests remain open. Phase 2 remains NOT READY; D-014 synthetic-only remains in force.


## Trusted governance assertion contract — 2026-11-10

Added `docs/phase2/workspace/WORKSPACE_GOVERNANCE_AUTHORIZATION_ASSERTION_CONTRACT.md` as the next design target. It specifies signed assertion claims, exact actor/Workspace/target/action/scope/policy/payload binding, single-use replay prevention, verifier receipt, atomic command handoff, anti-escalation controls and privilege boundaries. No verifier, receipt schema, adapter credential, API or application EXECUTE grant has been implemented.

Product Owner approved the MVP role grantability matrix on 2026-11-10; see `docs/phase2/workspace/PO_DECISION_ROLE_GRANTABILITY_MATRIX_2026-11-10.md`. Organization Manager may invite/activate/revoke counselor memberships only in its own Workspace; Counselor has no delegation; Branch Manager is operational-only within assigned Branch; other staff are operational-only with no delegation; Platform Admin has narrow Governance authority only, including the previously accepted Organization Manager appointment approval, with no general Workspace write or student-data access. Deny-by-default, no self-grant, no privilege escalation, exact-scope enforcement and revocation freshness are mandatory. This closes the Product Owner policy decision only: trusted verifier/adapter, receipt schema, API authorization and executable tests remain unimplemented. Q-007 remains open. WS-DOM-02/03 remain HIGH; Phase 2 NOT READY.

## Issue #13 status (2026-11-10, implementation agent; not a supervisor review)
- Implemented as synthetic drafts: governance proof receipts, verifier and adapter identities, atomic consume-and-apply, verifier interface contract with fail-closed production path.
- Executed locally: receipt suite, concurrency checks, verifier unit tests, governance suite (see evidence). Not executed: GitHub Actions for the commit; full RBAC matrix; revocation freshness (not implemented).
- Open: Platform Security questions PS-1..PS-8 in OPEN_QUESTIONS.md. Phase 2 gate: NOT READY pending independent Supervisor review. Phase 3: not started. Real student data: prohibited (D-014).

## Issue #13 corrective patch (2026-11-11, implementation agent; not a supervisor review)
- Scope: review findings M-01 (retry after expiry), M-02 (state and metadata integrity), M-03 (canonical payload contract v1), M-04 (evidence reconciliation).
- Local draft results for the exact patch: receipt suites, integrity suite, canonical vectors, concurrency (RR-01, RR-02, RR-03), verifier unit tests and canonical unit tests passed in local runs. See TEST_PLAN.md for per-test status and the evidence reference.
- Not implemented: production cryptographic verifier and policy (deferred, PS-1..PS-8), mTLS, revocation freshness across services, production migrations.
- Phase 2 gate: NOT READY pending independent supervisor review. Phase 3: not started. Real student data: prohibited (D-014). PR #12: Draft, open, not merged.

## H-03 status (head 70e37d7, implementation agent; not a supervisor review)
- Implemented as draft: insert guard, consume-only transition, audited revocation, consistent consumed retry, verifier_rt negative tests.
- Executed: full workflow steps 02 to 12 locally on PostgreSQL 16.15 (all pass); GitHub Actions postgres-draft-tests success for 70e37d7 (runs 43158838826, 43158833101).
- Not implemented: production verifier and cryptography (PS-1 to PS-8 deferred), mTLS, revocation policy and propagation, owner/superuser controls.
- Phase 2 gate: NOT READY pending independent Supervisor review. Phase 3: not started. Real data: prohibited (D-014). PR #12: Draft, open, unmerged.

## H-03 corrective status (implementation agent; not a supervisor review)
- Supervisor HIGH finding addressed: consume-only transition no longer depends on the custom session setting. Authorisation is a transaction-scoped grant writable only by the consume definer role.
- Executed locally: receipt_10 (44), receipt_30 (21), receipt_40 (17), receipt_50 (21), race RR-01..RR-03, verifier (15) and canonical (6) unit tests; full workflow steps 02 to 12 on a fresh PostgreSQL 16.15 database: ALL PASS.
- Pending: push, GitHub Actions run for the corrective commit, independent Supervisor review.
- Open: M-05 and M-06 (residual; definitions not in the implementation record). Revocation policy and propagation: deferred. Production verifier and cryptography (PS-1 to PS-8): deferred.
- Phase 2 gate: NOT READY. Phase 3: unauthorized. Real data: prohibited (D-014). PR #12: Draft, open, unmerged.

## Exit-findings batch status (2026-11-13, implementation agent; not a supervisor review)
- Implemented as drafts with executable tests: WS-DOM-01 (assessment reconciliation), WS-DOM-03 (guardian event history), Control Plane approval/revocation events. WS-DOM-02: evidence offered, no new code.
- Details and limits: `docs/phase2/IMPLEMENTATION_RESPONSE_2026-11-13.md`; per-test status: `TEST_PLAN.md`.
- Still open against `docs/phase2/PHASE2_EXIT_CRITERIA.md`: approval-recording command, contact-change schema, Saga event schema reconciliation, Workspace lifecycle/capacity transitions, WS-DOM-04 remainder, MEDIUM items, PR #8–#11 disposition, PR #12 behind main, M-05/M-06 definitions, all Product Owner / Platform Security decisions.
- Phase 2 gate: NOT READY. Phase 3: unauthorized. Real data: prohibited (D-014). PR #12: Draft, open, unmerged.

## Exit-findings second batch (2026-11-13, implementation agent; not a supervisor review)
- Fixed a HIGH defect: Control Plane commands were unusable under their executor roles (deferred triggers ran as the caller). Now covered by `cp_45`.
- Implemented as drafts with tests: contact change (`cp_08`, `cp_09`, `cp_40`, `cp_46`), Workspace archive with capacity release.
- Open: Saga outbox/inbox reconciliation, approval-recording command, reactivation and policy-dependent capacity rows, WS-DOM-04 remainder, MEDIUM items, M-05/M-06, PR #8–#11, PR #12 behind main, all Product Owner / Platform Security decisions.
- Phase 2 gate: NOT READY. Phase 3: unauthorized. Real data: prohibited (D-014). PR #12: Draft, open, unmerged.

## Update 2026-11-14 (fourth) — Batch 1: source transfer freeze and database write barrier

- **A real enforcement gap was found and closed.** Before this commit the Control Plane recorded that a
  source freeze had happened (`transfer_cases.source_freeze_token`, `source_frozen_at`) and the Workspace
  database enforced **nothing**: `grep -rn "freeze\|frozen\|drain" docs/phase2/workspace/*.sql` returned 0
  matches. A source Workspace could keep writing a student's data straight through cutover, so the final
  snapshot could miss writes taken after it. The database half of the OQ-E freeze boundary is now
  implemented in `docs/phase2/workspace/workspace_transfer_freeze.sql`.
- **What is enforced:** a durable freeze record (unique per token and per student/case/source generation);
  a write barrier trigger on **all 26** student-scoped tables, which binds every writer including the
  Workspace runtime role and the SECURITY DEFINER commands because it is a row trigger and not a privilege
  check; an **in-flight transaction barrier** (`FOR SHARE` on the student row inside
  `assert_student_not_frozen`, plus `FOR UPDATE` on the student and all its enrollments in the freeze
  command) with the closing transaction id recorded as `barrier_watermark_txid`; token-bound idempotency;
  unfreeze only before the ownership switch; and a **permanent fence** once the source has observed the
  switch, applied by the inbox projection under a transaction-scoped bypass.
- **A second gap was found while testing it.** `counselor_assignments`, `activation_command_log` and
  `archive_command_log` are student-scoped only through `enrollment_id` and were therefore unprotected by
  the first version of the barrier. The barrier trigger now takes a key-kind argument and resolves the
  student through the enrollment. Coverage went from 23 tables to 26; FRZ-01 asserts the count from the
  catalog rather than from a list in the test.
- **Test evidence:** `workspace_transfer_freeze_tests.sql` FRZ-01..FRZ-37 (37 assertions, 36 PASS lines —
  FRZ-26 and FRZ-27 share one line) and `workspace_freeze_barrier_race.sh` WS-FRZ-BARRIER-01..04 in two
  modes (8 PASS lines). Both are wired into `.github/workflows/phase2-schema-tests.yml` as two new steps,
  taking the workflow from 18 to 20 runnable steps.
- **The race test's sensitivity was verified, and the first version of it was not sensitive.** Removing the
  `FOR SHARE` lock from `assert_student_not_frozen` leaves the `fk` mode passing, because PostgreSQL's own
  foreign-key row lock blocks the freeze for any table with a foreign key to `students`. The `nofk` mode
  writes `class_session_participants`, which is student-scoped but references `class_participants` instead
  of `students`, and that mode **fails** without the barrier. Both modes are run; only `nofk` is evidence.
- **What is NOT claimed.** "Reject new writes, background jobs, file mutations, imports" also covers API,
  worker, import and export surfaces that **do not exist in this repository** (`backend/`, `frontend/`,
  `scripts/`, `tests/` contain only `.gitkeep`). What is claimed is that any surface which reaches this
  database is refused. The outstanding-work count is reported *by the caller*; the database only refuses to
  record a final barrier when it is non-zero, which is not evidence that the controller counted correctly.
  No freeze duration, drain timeout or acceptance threshold is invented. The freeze receipt is not signed
  (OQ-SAGA-1, PS-1..PS-4).
- **A standing claim in this document was false and has been corrected.** "PR #12 behind main" was repeated
  in several entries above and in earlier implementation reports. Measured on 2026-11-14: `main` is at
  `ba5e9d8a9577e5b87e2fc27caaf0bfb07f929114` and `git merge-base --is-ancestor ba5e9d8 HEAD` exits 0, so the
  PR #12 branch already contains all of `main` and there is nothing to synchronize. The historical entries
  above are left unedited as a record; this entry supersedes them on that point. See
  `docs/phase2/UNRESOLVED_ITEM_REGISTER.md`, item BRANCH-SYNC.
- **New:** `docs/phase2/UNRESOLVED_ITEM_REGISTER.md` and `docs/phase2/unresolved_items.json` are the
  mandatory unresolved-item register covering Q-007, Q-020, OQ-CRD-2/3, OQ-SAGA-1/2, OQ-ASM-1, OQ-D, OQ-E,
  PS-1..PS-8, M-05, M-06, WS-DOM-02, the transfer exception approval authority, the PR #8–#11 disposition and
  branch synchronization. Nothing in it is decided by the implementation.
- **Local verification:** PostgreSQL 16.15, cleared cluster (0 leftover databases, 0 leftover roles), all 20
  runnable workflow steps passed, 557 PASS assertion lines, 0 FAIL, plus the Python verifier unit tests.
  **GitHub Actions at this HEAD: NOT RUN.** The agent has no Actions access and cannot read job logs.
- **Still open, unchanged:** Q-007, Q-020, OQ-CRD-2/3, OQ-SAGA-1/2, OQ-ASM-1, PS-1..PS-8, OQ-D and OQ-E
  numeric objectives, the transfer exception approval authority, M-05 and M-06 definitions, and the
  disposition of PR #8–#11.
- Phase 2 gate: **NOT READY** pending independent Supervisor review. Phase 3: unauthorized. Real data:
  prohibited (D-014). PR #12: Draft, open, unmerged. **This entry is not approval of anything.**

## Update 2026-11-14 (fifth) — Batch 2: clock discipline at security decision points

Batch 1 was pushed as `cc8cd6449223943cbc6e360e677f4cb2ba37090f` (verified against the repository:
15 files, +1874/−11, parent `ad3bf28`, PR #12 still Draft/open/unmerged). Its GitHub Actions result has
**not** been reported to the implementation agent.

- **One defect found three times, each instance demonstrated before being fixed.** In PostgreSQL `now()`,
  `transaction_timestamp()` and `CURRENT_TIMESTAMP` return the **transaction start** time and do not
  advance. Any expiry, freshness or authorization decision made from them can be defeated simply by
  holding a transaction open.
  1. **`consume_governance_receipt_and_apply()`** — the governance proof-receipt validity window. A receipt
     with a two-second lifetime was **consumed and applied four seconds after expiry**, ending up
     `consumed` with a governance event attached. This mattered more than an ordinary off-by-one: the
     expiry window is the **only** freshness control this database has, because revocation propagation
     across service handoffs is PS-8 and deferred. The existing RC-21/RC-22 missed it because their
     receipts were already outside the window when the transaction began, which `now()` handles correctly.
  2. **`change_student_mobile_contact()`** — the one-time contact-change proof window. Same shape. This
     proof authorizes changing a student's **global** contact identity, so its expiry is the whole point
     of it being one-time.
  3. **`guardian_permissions_effective`** — the view whose own comment states it is "the ONLY read shape
     that may be used for a guardian access decision". With `now()`, a permission that expired during a
     transaction still read as effective, and that stale read *was* the access decision.
- **Fix:** each site reads `clock_timestamp()` once, after the relevant row lock — the pattern the H-01
  remediation established for the credit reversal window. `archive_student_enrollment()` and
  `change_student_mobile_contact()` now also write their stored timestamps from that same `v_now`, so the
  audit time equals the decision time. **No clock-skew tolerance was introduced:** PS-5 is deferred and
  none is invented.
- **A guard against a fourth instance.** Because three independent instances existed, fixing them is not
  enough. `docs/phase2/workspace/tests/workspace_clock_discipline_tests.sql` CLK-01 scans the **catalog** —
  every SECURITY DEFINER function and every view — and fails **by name** on any transaction-start clock,
  with one reviewed allowlist entry (`append_workspace_governance_event`, which writes a stored value and
  decides nothing). CLK-02 narrowly pins the previously defective windows so an over-broad allowlist edit
  still fails. CLK-03 is behavioural, because a static check alone would miss a view rewritten to compare
  against a column holding a stale value.
- **Every new test was shown to FAIL against the pre-fix code.** RC-FRESH-01 fails with `v_now := now()`;
  CC-FRESH-01 fails with the pre-fix contact-change command; CLK-01 fails naming
  `view guardian_permissions_effective` with the pre-fix view. Sensitivity is measured, not assumed.
- **New tests:** `receipt_60_freshness_tests.sql` RC-FRESH-01..04 (5 PASS lines),
  `cp_47_freshness_tests.sql` CC-FRESH-01..03 (3), `workspace_clock_discipline_tests.sql` CLK-01..03 (3).
  The workflow goes from 20 to 21 implementation test steps plus the documentation check.
- **Batch 2 status against the Supervisor brief:** the proof-receipt boundary, `verifier_rt` narrow
  registration, independent binding revalidation at the command boundary, atomic consumption with event
  append and projection update, replay protection and idempotency, and the negative/tampering/claim
  mismatch/revocation/concurrency tests were **already implemented** in earlier work (RC-01..31, M01/M02
  series, RR-01..03). This batch adds the freshness dimension that was missing and fixes what it found.
  **Still NOT IMPLEMENTED and not claimed:** the authenticated private service channel (PS-6), production
  signature verification (PS-1..PS-4, verifier stays fail-closed), and end-to-end revocation freshness
  (PS-8, no services exist).
- **Local verification:** PostgreSQL 16.15, cleared cluster (0 leftover databases, 0 leftover roles), all
  21 implementation test steps passed, **568 PASS assertion lines**, 0 FAIL, plus the Python verifier unit
  tests, plus the documentation consistency check reported separately. **GitHub Actions at this HEAD:
  NOT RUN.**
- **Still open, unchanged:** Q-007, Q-020, OQ-CRD-2/3, OQ-SAGA-1/2, OQ-ASM-1, PS-1..PS-8, OQ-D and OQ-E
  numeric objectives, the transfer exception approval authority, M-05 and M-06 definitions, and the
  disposition of PR #8–#11. See `docs/phase2/UNRESOLVED_ITEM_REGISTER.md`.
- Phase 2 gate: **NOT READY** pending independent Supervisor review. Phase 3: unauthorized. Real data:
  prohibited (D-014). PR #12: Draft, open, unmerged. **This entry is not approval of anything.**

## Update 2026-11-14 (sixth) — Batch 3: Student Credit lifecycle verified item by item

Batch 2 was pushed as `7da927dea352f290dbe1583be51c723b1d228363` (verified: 14 files, +858/−14, parent
`cc8cd64`). Its GitHub Actions result has **not** been reported to the implementation agent.

Batch 3 asked for **verification** of thirteen credit-ledger properties rather than new features. Each was
checked against what the tests actually assert. Full matrix:
`docs/phase2/IMPLEMENTATION_RESPONSE_2026-11-14.md` section 8.

- **Three properties had no test at all**, including the most important one: *"no negative or inconsistent
  spendable balance."* The guard enforcing it existed and worked — a probe confirmed it refuses an
  over-debit — but **nothing in the suite ever exercised that branch.** CRD-27 tested the balance
  *identity*, which is a different claim: an identity can hold perfectly while the balance is negative.
  Now covered serially (CRD-39/40/41, including a control that exactly the available balance *is*
  accepted) and concurrently (WS-CRD-LAST-01..05).
- **Defect 1 — a compensating reversal could name the wrong student.** The guard checked the wallet, the
  amount and single use, but not the student. Demonstrated: a reversal naming a different student was
  accepted (`student_matches_debit = f`). Severity **MEDIUM**, stated precisely: no application role holds
  INSERT on the ledger — CRD-46c/46d now prove it — so it was not reachable from the runtime. It still
  mattered because the brief requires the tie to the student explicitly, the balance arithmetic reads
  `student_entitlements` so the numbers would have agreed while the attribution was wrong, the ledger is
  **append-only** so a wrong attribution could never be corrected, and OQ-CRD-2 will read that attribution.
  Fixed; CRD-42/43.
- **Defect 2 — the ledger guard existed twice and the weak copy was reachable.** A weak copy sat beside the
  table in `workspace_schema_draft.sql` (no wallet lock, **no balance check**) and a strong
  `CREATE OR REPLACE` copy in `workspace_activation_transactions.sql`. The strong copy won in the normal
  load order, so no previous credit result was wrong — but one CI step loads the schema draft **without**
  the activation file, so the weak path was live, and a maintainer hardening the obvious copy would have
  edited dead code. Consolidated into one definition in the file that creates the table; CRD-47 asserts
  from the catalog that exactly one guard exists and still carries the balance check, the student binding
  and the row lock.
- **Also newly covered:** append-only on UPDATE as well as DELETE (CRD-44/45 — CRD-05 covered DELETE only),
  negative grants and unknown wallets (CRD-46/46b), and direct ledger writes by the runtime and worker
  roles (CRD-46c/46d).
- **Every new test was measured against a control.** Student binding removed → CRD-42 fails. Weak duplicate
  guard restored → CRD-39 fails. Wallet row lock removed → WS-CRD-LAST-02/03/04/05 fail with measured
  `debits=2 ledger=-1 available=-1 entitlements=2 capacity=2`. The pre-existing credit suite is unchanged
  at 43 PASS lines, exit 0.
- **A trap is recorded in the race script**, because it had already cost this project once: in the no-lock
  control the "second activation is blocked" observation **still appears**, since the activation command
  takes other row locks and B blocks on those regardless. That observation proves only that the sessions
  overlapped; the outcome assertions are the evidence. The first version of the Batch 1 barrier race was
  worthless for exactly this reason.
- **OQ-CRD-1 was not reopened** (resolved; CRD-32..38 unchanged). **OQ-CRD-2 and OQ-CRD-3 were not
  decided:** nothing expires, extends, forfeits or automatically returns a reserved entitlement, and the
  production activation path stays fail-closed on the entitlement period.
- **Local verification:** PostgreSQL 16.15, cleared cluster (0 leftover databases, 0 leftover roles), all
  21 implementation test steps passed, **585 PASS assertion lines**, 0 FAIL, plus the Python verifier unit
  tests, plus the documentation consistency check reported separately. **GitHub Actions at this HEAD:
  NOT RUN.**
- Phase 2 gate: **NOT READY** pending independent Supervisor review. Phase 3: unauthorized. Real data:
  prohibited (D-014). PR #12: Draft, open, unmerged. **This entry is not approval of anything.**

## Update 2026-11-15 — Batch 4: assessment, exam and analysis model (re-verified before commit)

Batch 3 was pushed as `db94176f588ef1fed5de26360fa9399eeac21efd` (verified: 11 files, +751/−70, parent
`7da927d`). Its GitHub Actions result has **not** been reported to the implementation agent.

**A process note that belongs in the record.** The Batch 4 schema, tests and section 9 of
`IMPLEMENTATION_RESPONSE_2026-11-14.md` were written on 2026-11-14 at 22:46 but were **never committed**
before the session paused. They were found as uncommitted working-tree changes on 2026-11-15. Rather than
trusting those notes, the entire workflow was re-run from a cleared cluster and the documented controls
were re-executed. That re-verification reproduced the main evidence and **found one claim in those notes to
be false** (below), which is the reason for not taking them at face value.

- **Four of the brief's eight items were already implemented**, and each was verified by probe rather than
  by reading documentation: the immutable published question set and order, normalized membership and
  ordering, responses bound to the exact version by two composite foreign keys (declaratively, with no
  trigger), and the attempt's scoring snapshot equalling the published version's. Probing also confirmed
  that **publishing a `per_attempt` version is refused**, so adaptive delivery is genuinely disabled for
  MVP rather than merely discouraged by a comment — and that a submitted attempt's responses are immutable,
  which is what makes a score's inputs unable to drift.
- **Four things were missing and were built:** an explicit scoring `algorithm` and positive integer
  `algorithm_version` required in every policy snapshot (previously `{}` published successfully, so a
  historical score was unattributable); `exam_definition_versions` with per-subject question counts;
  `exam_subject_results` reconciled against the aggregate by a deferred constraint trigger; and append-only
  `test_analysis_versions`, which gives a reclassification somewhere to go now that submitted responses are
  immutable.
- **A false claim in the 22:46 notes, corrected.** They stated that removing `COALESCE(..., false)` from
  `scoring_policy_is_well_formed()` made the suite fail. It does **not**: with the
  `length(btrim(COALESCE(p->>'algorithm','')))>0` conjunct still present the chain evaluates to `false`
  rather than NULL, because `NULL AND false` is `false`. Measured: the predicate returned `false` for `{}`
  and the suite passed. The control that actually isolates the trap is a **type-comparison-only** predicate,
  against which EXM-42 fails naming "empty object, no algorithm_version, no algorithm" and EXM-01 fires
  first in the full suite. Both the narrative and the evidence table now say this.
- **A second control was also invalid and is recorded as such.** Dropping the reconciliation trigger breaks
  EXM-26's own setup, because the test runs `SET CONSTRAINTS exam_results_reconcile_trg IMMEDIATE` to
  observe the deferred check. Neutralising the trigger **body** instead is the valid control, and EXM-26
  then fails with the exact expected message.
- **The two facts the predicate defends against were measured, not recalled:**
  `jsonb_typeof('{}'::jsonb -> 'algorithm') = 'string'` is **NULL**, and a `CHECK` constraint whose
  expression is NULL **accepts** the row.
- **A stale exit-criteria row was corrected.** `PHASE2_EXIT_CRITERIA.md` said "Per-subject exam results and
  the custom error taxonomy — **NOT IMPLEMENTED**". Per-subject exam results **are** implemented, so that
  row understated the project to a reviewer. It is now split into what is done and what genuinely is not:
  the custom error taxonomy table, rank/percentile/cohort comparison, and scoring formulas (absent by
  design).
- **OQ-ASM-2 was added to the unresolved-item register** (which algorithm names are permitted, and how
  versions are governed). The shape is enforced; the value set deliberately is not. Nothing about scoring
  behaviour was decided.
- **Local verification:** PostgreSQL 16.15, cleared cluster (0 leftover databases, 0 leftover roles), all
  21 implementation test steps passed, **627 PASS assertion lines** (step 11 rose from 116 to 158, which is
  exactly the 42 EXM assertions), 0 FAIL, plus the Python verifier unit tests, plus the documentation
  consistency check reported separately. **GitHub Actions at this HEAD: NOT RUN.**
- **Still open, unchanged:** Q-007, Q-020, OQ-CRD-2/3, OQ-SAGA-1/2, OQ-ASM-1, OQ-ASM-2, PS-1..PS-8, OQ-D and
  OQ-E numeric objectives, the transfer exception approval authority, M-05 and M-06 definitions, and the
  disposition of PR #8–#11. The register now carries 24 items.
- Phase 2 gate: **NOT READY** pending independent Supervisor review. Phase 3: unauthorized. Real data:
  prohibited (D-014). PR #12: Draft, open, unmerged. **This entry is not approval of anything.**

## Update 2026-11-15 (second) — Batch 5: curriculum, plan and activity domain

Batch 4 was pushed as `0b5a6443f883f8dfe056248f1d3741cd36e244d6` (verified, parent `db94176`). Its GitHub
Actions result has **not** been reported to the implementation agent.

- **Five per-student tables had no transfer write barrier.** The Batch 1 barrier derived its table list
  from a **column scan** — anything carrying `student_id` or `enrollment_id` — which by construction cannot
  see a table whose ownership runs through another table. Batch 1 was already caught by this once
  (`counselor_assignments` and the two command logs, FRZ-18) and the fix then added an `enrollment`
  resolution path **without asking what else the scan was blind to**. Auditing reachability from the
  catalog found: `student_plan_versions` (via `student_plans`), `test_responses` (via `test_attempts`),
  and `guardian_permissions`, `guardian_link_events` and `guardian_permission_events` (via the guardian
  link, the last of those two hops out). While a student was frozen, their plan versions, test responses
  and **guardian authority** could all still be written through cutover — so the destination Workspace
  would import a different authority set than the source froze. Coverage went from **26 tables to 31**.
- **The audit is now a test, which is the part that matters.** FRZ-01 asks "does every table in the
  coverage view have a trigger?", which cannot catch a table missing from the view. **FRZ-01b** asks the
  opposite question from the catalog — which tables have a foreign key into a per-student table and carry
  no barrier — and fails **by name**. Its eleven reviewed exclusions each state one of only two valid
  reasons: the table is **shared** between students, or it must be writable **while** frozen because it is
  part of the freeze machinery (`workspace_inbox_events` is in that group, and not as a technicality: the
  inbox projection is what *applies* the fence). FRZ-01b found the three guardian tables as soon as it was
  written, after the first two had been fixed by hand.
- **FRZ-18b/18c test the new paths behaviourally**, because a two-hop lookup that silently returned NULL
  would leave the barrier open while still reporting as covered — `assert_student_not_frozen()` returns
  early for a NULL student.
- **Subtopics built; the rest scoped out by the Product Owner.** Both `CURRICULUM_DOMAIN_CONTRACT.md` and
  `DETERMINISTIC_PLANNING_DOMAIN_CONTRACT.md` are marked **DRAFT / NOT APPROVED**, and the brief says to
  resolve them "only to the extent already approved". The scope question was **put to the Product Owner
  rather than decided**, and the answer on 2026-11-15 was **subtopics only**. `subtopics` is built, ordered
  within its parent, archivable rather than deletable, and tested (CUR-01..CUR-10).
- **Deletion behaviour is now asserted rather than assumed.** There is **no `ON DELETE` action anywhere**
  in the Workspace schema, so every foreign key restricts — but nothing checked it. CUR-09 fails if any
  foreign key in the schema has a non-default delete action, because a cascade or set-null would destroy
  the educational history the curriculum contract requires be preserved.
- **Verified without change:** ProgramTemplate and plan versioning with publication immutability on both
  UPDATE and DELETE; Activity's typed source columns with composite foreign keys and the kind/source
  agreement CHECK (no polymorphic reference anywhere); and the Class/ClassSession/ClassParticipant chain,
  where `class_session_participants` carries composite foreign keys to both the session's class and the
  class participant, so cross-class and cross-student rows are refused declaratively.
- **Two register items added, with options and recommendations, decided by nobody here:** **WS-DOM-05**
  (Book/Edition, curriculum successor mapping, content ownership, subtopic mastery — recommendation: Phase 7)
  and **WS-PLAN-01** (normalized `plan_items` instead of the opaque `plan_content` blob, which is the exact
  shape the planning contract rejects — recommendation: data model in Phase 2, engine in Phase 12, the
  split that already worked for Activity). The register now carries **26 items**. CUR-10 asserts the
  Book/Edition tables are absent so the gap stays explicit and dated.
- **Local verification:** PostgreSQL 16.15, cleared cluster (0 leftover databases, 0 leftover roles), all
  **22** implementation test steps passed, **641 PASS assertion lines**, 0 FAIL (curriculum 10 new; the
  freeze step rose from 36 to 40), plus the Python verifier unit tests, plus the documentation consistency
  check reported separately. **GitHub Actions at this HEAD: NOT RUN.**
- **Still open, unchanged:** Q-007, Q-020, OQ-CRD-2/3, OQ-SAGA-1/2, OQ-ASM-1/2, WS-DOM-05, WS-PLAN-01,
  PS-1..PS-8, OQ-D and OQ-E numeric objectives, the transfer exception approval authority, M-05 and M-06
  definitions, and the disposition of PR #8–#11.
- Phase 2 gate: **NOT READY** pending independent Supervisor review. Phase 3: unauthorized. Real data:
  prohibited (D-014). PR #12: Draft, open, unmerged. **This entry is not approval of anything.**

## Update 2026-11-15 (third) — Batch 6: adversarial privilege review

Batch 5 was pushed as `4306d5660647bc71fcb947081d4d94e008b95fed` (parent `0b5a644`). Its GitHub Actions
result has **not** been reported to the implementation agent.

Batch 6 is an adversarial review. The assertions in `workspace_privilege_hardening_tests.sql` interrogate
the **catalog** and state properties that must hold for **every** SECURITY DEFINER function and **every**
role, rather than checking a list of remembered names — because reading the SQL is exactly how the first
finding below survived several previous passes.

- **Finding 1, fixed: a SECURITY DEFINER function was owned by a superuser.**
  `receipt_consume_grant_guard()` is created in `receipt_01_schema_draft.sql`, **before**
  `receipt_02_roles_draft.sql` creates the role that should own it, so it inherited the loader's identity —
  `postgres` — and nothing reassigned it. A SECURITY DEFINER function owned by a superuser executes **as
  superuser**.
  **Severity MEDIUM, measured not asserted:** it returns `trigger` and PostgreSQL refuses to call a trigger
  function directly; its body reads one schema-qualified table and raises; and shadowing an unqualified
  name would need `CREATE` on a schema on its path, which the review **measured** that neither `PUBLIC`
  nor any application role has. It was unnecessary privilege and a deviation from this project's own rule
  that every definer function is owned by a dedicated NOLOGIN role. Ownership is now reassigned and its
  search_path tightened from `pg_catalog, public` to `pg_catalog, pg_temp`.
- **A finding deliberately not inflated.** Two definer functions still carry `public` on their search_path.
  The first instinct was to call that a vulnerability; the measurement says it is not exploitable here,
  because no application role can `CREATE` in `public`. So SEC-02 was split: SEC-02 requires a pinned
  search_path, **SEC-02b asserts the precondition that actually carries the weight** (no `PUBLIC` and no
  application role may `CREATE` in `public`, which if it ever changed would make every such function
  exploitable at once), and SEC-02c reports the remaining two as a NOTICE tracked as hardening and
  explicitly **not** claimed as fixed. Claiming a vulnerability that cannot be exercised would mislead a
  reviewer as much as hiding one that can.
- **Finding 2, NOT fixable in a batch: counselor-to-counselor isolation is not enforced.** The brief
  requires that no counselor may access another counselor's students, even within the same Organization.
  **Measured:** no row-level security on any table, and the Workspace runtime role holds `SELECT` on **47
  tables in full**. Isolation in this design is **per-Workspace** — one database per Workspace with no
  cross-database grants, which the cross-database denial step does test — so every counselor inside a
  Workspace shares one runtime identity. This is an architecture decision nobody has made, so it is
  recorded as **WS-ISO-01** with four options and a recommendation (row-level security keyed to the
  responsible counselor assignment — noting the session identity must **not** come from a GUC the
  application sets, because this project already rejected session GUCs as an authorization mechanism in
  finding H-03). **SEC-10 asserts the negative result as a test rather than prose** and fails if the
  situation changes in either direction, so the record cannot silently rot.
- **No further defects found.** No unpinned definer search_path; no definer owner that can log in; no table
  owned by an application role; no Workspace role with superuser/createrole/createdb/bypassrls; no table
  privilege held by `PUBLIC`; no unexpected PUBLIC execute; every table has a primary key; no foreign key
  with a cascade or set-null; no polymorphic reference without integrity.
- **SEC-08 records a limitation instead of hiding it.** Every guard here is a trigger or a CHECK, and a
  table owner can disable triggers. SEC-08 asserts the owner **can** do so, so nobody later mistakes the
  write barrier for something that binds the owner. Containing that identity is operational credential
  control, outside the database.
- **Not claimed:** object-level authorization, IDOR and uniform-404 behaviour (API properties, no API
  exists); background-job tenant context (nothing runs as the worker role); file and notification
  ownership (neither subsystem exists); RLS policies and therefore RLS bypass testing — the absence is the
  finding.
- **Local verification:** PostgreSQL 16.15, cleared cluster (0 leftover databases, 0 leftover roles), all
  22 implementation test steps passed, **653 PASS assertion lines**, 0 FAIL (the governance receipt step
  rose from 111 to 123, which is exactly the 12 SEC assertions), plus the Python verifier unit tests,
  plus the documentation consistency check reported separately. **GitHub Actions at this HEAD: NOT RUN.**
- **Sensitivity measured:** with the `ALTER FUNCTION ... OWNER TO` line removed, the owner is `postgres`
  again and **SEC-01 fails** naming the function (exit 3).
- The register now carries **27 items** (WS-ISO-01 added).
- Phase 2 gate: **NOT READY** pending independent Supervisor review. Phase 3: unauthorized. Real data:
  prohibited (D-014). PR #12: Draft, open, unmerged. **This entry is not approval of anything.**

## Correction 2026-11-15 — "PR #12 is not behind main" was WRONG and is retracted

An earlier entry in this document, and the BRANCH-SYNC item in
`docs/phase2/UNRESOLVED_ITEM_REGISTER.md`, stated that the PR #12 branch was **not** behind `main` and
marked the original claim as "factually corrected". **That retraction was itself wrong.** The original
claim was right: the branch **is** behind `main`.

**The error.** `main`'s tip was read from the `base.sha` field of the open pull request objects. That field
records the base commit **as it stood when each PR was created** (`ba5e9d8`), not `main`'s current tip.
Four PRs all reporting the same value looked like corroboration; it was one stale value four times.

**Measured correctly on 2026-11-15:**

```
main tip:                                    5bb8e4ed07a7c770ecba7c506a1d2c278e36b6d6
merge base with the PR #12 branch:           ba5e9d8a9577e5b87e2fc27caaf0bfb07f929114
git merge-base --is-ancestor 5bb8e4e HEAD -> fails (the branch does NOT contain main)

on main, not on the branch:
  4004360  test(phase2): verify claim admission executor is isolated  (added cp_30_role_privilege_tests.sql)
  5bb8e4e  revert: remove accidental malformed Phase 2 test from main (removed it again)

git diff ba5e9d8 5bb8e4e  ->  0 changed files
```

**Both halves matter.** The branch is behind by **two commits**, and the **net content difference is zero**,
because `main` added a file and then reverted it. Nothing from `main` is missing from the branch, and
merging `main` would bring no file changes. The branch's own
`docs/phase2/control_plane/tests/cp_30_role_privilege_tests.sql` was written independently here and is
unaffected by either commit.

No rebase, merge or force-push has been performed. The recommendation is to resolve this together with the
PR #8–#11 disposition, which will move `main` anyway. **Every earlier statement in this document that the
branch is "not behind main" is superseded by this entry.**

## Update 2026-11-15 (fourth) — Batch 7: contact identity, HMAC rotation and concurrency

Batch 6 and the branch-synchronization retraction were pushed as `b095dbc7` and `65b5f735`. Their GitHub
Actions results have **not** been reported to the implementation agent.

- **The two races the brief listed as NOT RUN are now run, and they pass.** Both serializations were
  designed in and documented in comments, and neither had ever been executed — a comment claiming mutual
  exclusion is not evidence of it.
  - **Race A:** a contact change holding `FOR SHARE` on `identity_write_gate` blocks
    `begin_identity_hmac_rotation()`, which takes `FOR UPDATE` on the same row. Without it, a contact
    change could write an identity alias at a key version the rotation is retiring.
  - **Race B:** a contact change holding `FOR UPDATE` on the student's `student_ownership` row blocks
    `switch_student_ownership()`. Afterwards the generation advances 1 → 2, ownership moves to the
    destination, and a contact change citing the pre-switch generation is refused. Without it, the
    globally unique contact identity could be written against an owner and generation that no longer hold.
  - Coordination is deterministic: the first session waits for an explicit go signal, sent only after the
    driver has **observed** the second blocked in `pg_stat_activity`, and the first is signalled to commit
    rather than killed. **Sensitivity measured:** removing the gate lock fails race A; removing the
    ownership lock fails race B.
- **A defect I nearly reported that was my own test's fault.** The first version of race B shared a
  database with race A and reported that the ownership switch **did not block** — which reads exactly like
  a missing lock. Diagnosing before reporting showed race B had reused a proof bound to a *different*
  student; the command correctly refused it, the transaction aborted, its locks were released, and the
  switch then ran unblocked. `change_student_mobile_contact()` does take `FOR UPDATE` on
  `student_ownership`. The fix was **isolation, not a weaker assertion**: each race now runs in its own
  fresh database, and the reason is written into the script.
- **Two confidentiality tests were wrong first and the schema was right.** CID-03 initially banned every
  text column on the key-version tables and flagged `mobile_encryption_key_versions.key_manager_ref` —
  which is a non-secret KMS/HSM identifier, exactly the external-custody shape the register recommends for
  PS-3. CID-05 initially looked for fingerprint uniqueness on `student_contact_index`, which deliberately
  has none: it answers what a student's contact is, not who owns a contact. The real rule is a partial
  unique index on `enrollment_claim_identity_aliases` over `(key_version, mobile_hmac, grade_key)` across
  `active` **and** `transfer_pending` claims — so two students **can** share a fingerprint in the contact
  index, and what they cannot do is hold live claims on it in the same grade under the same key. Both
  tests were corrected to assert the real design, and that design is now stated in the test rather than
  left to be inferred.
- **No key material and no plaintext contact in the database** (CID-01..CID-04), and **no secret material
  in the repository**: the new `check_no_secret_material.py` scanned 147 tracked files and 186 paths ever
  added in Git history with no findings, and was verified sensitive by planting a fake Iranian mobile
  number and a fake API key (all three expected findings fired). It is reported as a **repository check,
  never as implementation evidence**, and states its own limit: a pattern scan proves the absence of known
  shapes, not the absence of secrets.
- **Local verification:** PostgreSQL 16.15, cleared cluster, all 22 implementation test steps passed,
  **749 PASS assertion lines**, 0 FAIL. **Read that number carefully:** only **12** of the increase from
  653 are new assertions (6 CID-RACE + 6 CID). The rest of the contact step's rise from 51 to 147 is
  `cp_30` and `cp_40` **re-running** in the two isolated race databases, which is repeated execution of
  existing coverage and not new coverage. Plus the Python verifier unit tests, and two checks reported
  separately and explicitly not counted as implementation evidence (the register consistency check, 6
  lines, and the repository secret scan, 2 lines).
- **A local harness limitation, recorded.** The repository secret scan initially reported FAILED in the
  local runner, because that runner executes every step as the `postgres` user and Git refuses a
  root-owned repository to another user (`dubious ownership`). The check itself is correct — it
  **fails closed** when it cannot scan, rather than passing silently — and it passes when run as the
  repository owner, which is how CI runs it. The local runner now runs database-free steps as the owner.
- **GitHub Actions at this HEAD: NOT RUN.**
- Phase 2 gate: **NOT READY** pending independent Supervisor review. Phase 3: unauthorized. Real data:
  prohibited (D-014). PR #12: Draft, open, unmerged. **This entry is not approval of anything.**

## Update 2026-11-15 (fifth) — Batch 8: files, notifications, retention and operational contracts

Batch 7 was pushed as `d6d81f8b32719a0f9f3d8316c866e4625d361f8e` (verified against the local commit: same
message, 9 files, +894/−1). Its GitHub Actions result has **not** been reported to the implementation agent.

- **The most important finding of this batch is a defect in Batch 1's own work: the transfer write barrier
  only looked at ONE SIDE of an `UPDATE`.** It resolved the student from `NEW` on `INSERT` and `UPDATE` and
  from `OLD` only on `DELETE`, so an `UPDATE` that **rewrote the ownership column** was checked against its
  destination. With a student frozen, all three of these were **ACCEPTED** on a loaded database: moving the
  frozen student's file to another student, moving their study session, and setting the file's owner to
  `NULL` (which worked because `assert_student_not_frozen(NULL)` returns, making a NULL destination a
  universal escape). `DELETE` was refused throughout, which is why the gap survived two audits.
  **What it cost:** rows could **leave** a frozen student's dataset after the barrier watermark, so the
  snapshot the destination Workspace imports is not the snapshot the source froze — and nothing downstream
  would notice, because the source's own tables remain self-consistent. It applied to all 31 guarded tables.
  **Fixed in one function**, so all of them are covered at once: an `UPDATE` is asserted against the OLD
  owner as well as the NEW one, and the ownership key is **forward-only** (`NULL → value` allowed;
  `value → other value` and `value → NULL` refused for every writer, frozen or not — nothing in the
  repository re-points a guarded row, which was grepped before the decision). **Measured:** reverting to
  the old shape drops the freeze suite from 46 to 40 PASS and fails at FRZ-38.
- **Notifications could not be fenced at all, because the table had no reference to a student.** Four
  contracts require the opposite. `student_id` is now on `in_app_notifications`, declared in the schema
  draft rather than the new operations draft **so the catalog-driven barrier installation picks it up
  automatically** — barrier coverage is now **32 tables, zero holes**. Recipient isolation is enforced at
  insert: an **active** member of this Workspace, the student the notification is about, or a **verified,
  unrevoked guardian of that student**. The case that matters: the same guardian, verified for student A,
  is **refused** as a recipient for student B. A plaintext contact number is refused anywhere in the
  payload at any depth. Recipient, subject and payload are immutable once written; only `read_at` may be
  set, once. **Delivery-time re-authorization is NOT implemented** — it needs a worker, and none exists
  (OPS-NOTIF-DELIVERY).
- **`legal_holds` failed OPEN and was inert.** An unrestricted polymorphic `(entity_type, entity_id)` with
  no integrity, mutable, deletable, no grants to any application role, and consulted by nothing: a hold on
  a mistyped id silently protected nothing while the register said the data was held. Now the polymorphic
  reference is enforceable through a reviewed `retention_entity_types` registry whose entries must name a
  real table and a real **uuid** key (checked against the catalog), a hold whose target does not resolve is
  refused, placement is immutable, release is one-way, and the record can be neither deleted nor truncated.
- **A retention policy model existed only in prose.** Built: the nine categories transcribed from
  `docs/phase1/DATA_RETENTION_SCHEDULE_DRAFT.md` §1, each with one immutable `needs_decision` version and
  a **NULL duration**, because not one period in that document is approved (Q-020). A policy cannot become
  `approved` by an `UPDATE`, only as a new version, and never without a duration, an action, an approval
  reference and an effective date. One gate, `assert_destructive_disposition_allowed()`, refuses with five
  distinct named reasons — non-destructive action, unregistered entity type, missing target, **any** live
  legal hold, no approved policy effective — and reads `clock_timestamp()`, not a transaction-start clock.
  **Today the last reason alone refuses everything, which is exactly what the contract requires** while the
  period is undecided: an unresolved duration must block destructive disposition and must mean neither
  "delete now" nor "keep forever".
- **The gate is shown to discriminate, not merely to raise.** A gate that always failed would pass every
  refusal test and be worthless, so OPS-48 inserts a **synthetic** approved policy (its `approval_ref` reads
  `SYNTHETIC-TEST-FIXTURE-NOT-A-PRODUCT-OWNER-DECISION`), shows the gate then **allows**, then shows a hold
  override it, then shows two conflicting approved policies fail closed on ambiguity. OPS-40 asserts that
  **the drafts themselves approve nothing**, so the fixture cannot drift in.
- **No authority was invented.** No application role can write `legal_holds`, and **nobody** — not `PUBLIC`,
  runtime, worker or exporter — may execute the gate. OPS-50 and OPS-51 assert both from the catalog, so a
  later grant fails the suite rather than passing silently. Registered as **OPS-HOLD-AUTH** and
  **OPS-DISP-AUTH**; completeness of erasure beyond the primary row is **OPS-RETENTION-SCOPE**.
- **A finding deliberately not inflated.** 23 tables claim append-only or immutable semantics through row
  triggers and **none refused `TRUNCATE`**, which a row trigger never sees. Statement-level guards are
  installed, catalog-driven, 31 tables covered with zero holes. **But it was not reachable:** measured,
  `TRUNCATE` is held only by the NOLOGIN table owner — runtime, worker and exporter hold none on any table.
  So this is **hardening, not a fixed vulnerability**, and OPS-64 asserts that measurement so the claim
  cannot quietly become wrong. Two of the three behavioural TRUNCATE tests are also partially **masked** and
  say so: a plain `TRUNCATE` of a referenced table is refused by PostgreSQL before any trigger runs, so
  `CASCADE` is used where a foreign key exists; `audit_events` is referenced by nothing, which makes OPS-61
  the sensitive one.
- **Local verification:** PostgreSQL 16.15, cleared cluster, **23 implementation test steps, all passed,
  808 PASS assertion lines, 0 FAIL**, plus the Python verifier tests (15 and 6, `OK`). **All 59 new lines
  are new assertions** — the new operations step contributes 53 and the freeze suite rises from 40 to 46,
  and nothing else moved, so there is no re-run inflation in this number. Two checks are reported
  separately and are **not** implementation evidence: the register consistency check (31 items) and the
  repository secret scan.
- **Sensitivity measured for every new guard**, by neutralising it and re-running: the pre-Batch-8 barrier
  fails FRZ-38; stubbing the recipient check fails OPS-13; stubbing the payload scan fails OPS-17; stubbing
  the hold resolver fails OPS-30; dropping the audit TRUNCATE guard fails OPS-60; removing the gate's hold
  check fails OPS-47.4.
- **GitHub Actions at this HEAD: NOT RUN.** The agent has no Actions access; `b095dbc7` and `d6d81f8b` still
  have no reported result.
- Phase 2 gate: **NOT READY** pending independent Supervisor review. Phase 3: unauthorized. Real data:
  prohibited (D-014). PR #12: Draft, open, unmerged. **This entry is not approval of anything.**

## Correction 2026-11-18 — the Batch 8 entry above overstated its repository-check result

The Batch 8 entry says two repository checks were "reported separately" alongside an all-passing local run.
The secret scan **did not pass in CI**: GitHub Actions runs **43725323633** and **43725318826** at `fc3416ed`
failed at step 28 (reported by the Supervisor), with the register check skipped at step 29. Reproduced
locally on the exact tree: `workspace_operations_tests.sql` lines 165 and 171, the OPS-17/OPS-18 fixtures.
The local "pass" came from running the scanner before `git add`. The entry above is left as written, because
rewriting a dated record to agree with later evidence is exactly what this file must not do; the current
status is at the top of the file. The Batch 8 SQL/database results were not affected: every database step
passed in both Actions runs.


---

## Supervisor reconciliation addendum — 2026-12-03

**Current gate:** Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only remains mandatory.

**Verified GitHub state**
- main: 5bb8e4ed07a7c770ecba7c506a1d2c278e36b6d6 (unchanged).
- PR #12: open/draft/unmerged; recorded head 78155b62f8830fe84c631100ec37bb236e5332e5.
- PR #14: open/draft/unmerged; head bcb2019383f662ef871ccf124584d37f6946cdc4.
- G-16 branch: design/g16-daily-routine-counters-2026-11-24 at 909b76c209b007eadcefa82d221e426befefe265; Revision 3, not Revision 4.
- Supervisor review branch: supervisor/phase2-independent-review-2026-12-03. No merge or main update was performed.

**Latest CI evidence**
PR #14 exact head bcb2019383f662ef871ccf124584d37f6946cdc4 passed Actions run 45033036753 (#702), PostgreSQL 16. The reviewed Workspace SQL file blobs match those on the G-16 branch. The suite did not test lifecycle actor impersonation or cross-counselor archive/reactivation.

**New CRITICAL finding**
The Workspace runtime role can execute SECURITY DEFINER archive/reactivation functions that trust caller-supplied actor membership IDs without binding them to the verified principal or checking the target student's responsible-counselor scope. Immediate runtime containment and full remediation are required.

**Other phase blockers**
- G-16 Revision 3 remains not approved: ownership-generation proof, Read Fencing, LE-1/LE-2/LE-3 and X-05/X-06/X-07 remain open.
- WS-AUTHZ-RACE-01 remains contained only while plan writes are NOLOGIN synthetic-only.
- WS-REV-01 is a Phase 2 schema blocker: implement approved G-15 Review fields and duplicate-generation invariant.
- WS-MIG-01 is deferred to the first mandatory Phase 3 task: Alembic and migration safety must be proven before runtime implementation/deployment.
- WS-ISO-01 production verification remains fail-closed pending Platform Security decisions.
- Product Owner/legal/Platform Security dependencies remain open as listed in the unresolved-item register.

**Recommendation:** do not approve Phase 2, do not start Phase 3, do not enable runtime lifecycle/plan/G-16 writes, and do not use real student data.


**Lifecycle containment follow-up (2026-12-03):** Supervisor branch changes revoke runtime/application EXECUTE on archive/reactivation SECURITY DEFINER functions and grant only the dedicated NOLOGIN synthetic identity. Runtime-denial and catalog assertions plus synthetic test-call changes are present. Actions #709 failed at INB-16 before follow-up test fixes; no exact-head CI run has been observed after those fixes. Status: implemented, not CI-verified. Do not merge/deploy. Full principal and object-level authorization remains open.


**G-17 decision record (2026-12-03):** Product Owner Option A approval from 2026-11-22 is now formalized in docs/phase2/PO_DECISION_G17_PROGRESS_RISK_BOUNDARY_2026-12-03.md. Phase 2 must persist typed, validatable, reportable and auditable Progress base facts; Phase 16 owns formulas/indicators/thresholds/Risk Engine. Current opaque progress_snapshots.metrics JSONB remains a blocker. Mastery scales and manual Risk Assessment permission remain open; risk writes fail-closed.


## Supervisor branch snapshot — 2026-12-03

- Independent Supervisor branch: `supervisor/phase2-independent-review-2026-12-03`.
- The branch was 39 commits ahead of G-16 Revision 3 base `909b76c209b007eadcefa82d221e426befefe265` at the last full reconciliation. Read the exact current head from the GitHub branch ref; this state document deliberately avoids a self-staling head SHA.
- Branch contains dated Supervisor review, updated Phase 2 exit criteria/gap matrix/register, G-15 and G-17 PO decision records, and a lifecycle runtime-EXECUTE containment patch with test changes.
- Exact-head CI/status: none observed. The earlier run #709 on `91a0cd1` failed at INB-16 before follow-up test fixes; final branch is not CI-verified.
- Register: 37 items; Markdown/JSON classification rows manually reconciled with no mismatches. Repository CI consistency check still needs exact-head execution.
- G-15 and G-17 Product Owner decisions are recorded in DECISION_LOG.md and dedicated decision files. Their schema implementation remains open.
- No PR was opened, no merge/rebase/force-push performed, main unchanged, PR #12/#14 untouched.
- Gate remains Phase 2 NOT READY / Phase 3 NOT AUTHORIZED / D-014 synthetic-only.


## Implementation follow-up — 2026-12-04

Current implementation branch: `implementation/phase2-supervisor-remediation-2026-12-04`. Draft review PR #15 targets the Supervisor review branch, not main.

Implemented synthetic-only work:
- G-15 Review Series/Review schema and idempotent generation; immutable history.
- G-17 read-only typed Progress projection; legacy Progress snapshot and Risk Assessment writes fail closed.
- WS-AUTHZ-RACE-01 K1-K4 authorization locking and revocation/append-first race tests.
- LE-1/LE-2/LE-3 student-first lifecycle lock ordering and wrapper pre-lock removal.
- Tests are wired into the PostgreSQL 16 workflow.

Actions run #788 has passed the G-15/G-17, PlanItem authorization race and LE-1/LE-2/LE-3 steps at the last observed point; the overall run is still in progress. Do not record full CI green until final conclusion is successful.

Open blockers: full lifecycle principal binding/object authorization (CRITICAL); G-16 ownership-generation proof and Read Fencing; production WS-ISO-01 verifier/key approval; G-15 starter/correction policy; G-17 source actor provenance/mastery/manual-risk policy. D-014 synthetic-only. Phase 2 remains NOT READY; Phase 3 NOT AUTHORIZED. Main, PR #12 and PR #14 remain untouched.

## Final CI reconciliation — 2026-12-04

Full PostgreSQL 16 workflow run **#797** succeeded on implementation commit `787ce67f40154b6a0637705118dab94c57bcce93`. It covered the Control Plane and transfer suites, Workspace RLS/tenant isolation, write-barrier races, WS-PLAN-01, G-15/G-17 domain tests, PlanItem authorization revocation races, LE-1/LE-2/LE-3 lifecycle lock ordering, Student Credit entitlement lifecycle and the credit lock-boundary race.

The only change after that tested commit is test-script cleanup (removing an unused role variable and clarifying that the credit lock probe must use the NOLOGIN synthetic executor). Exact-current-head run **#798** is pending; do not label the current head green until it completes.

**Gate remains Phase 2 NOT READY / Phase 3 NOT AUTHORIZED.** CI success verifies the synthetic test suite, not production readiness.

Implementation branch: `implementation/phase2-supervisor-remediation-2026-12-04`. Draft PR #15 targets the Supervisor review branch; main, PR #12 and PR #14 remain untouched. The full PostgreSQL 16 suite passed as run #797 on commit `787ce67f40154b6a0637705118dab94c57bcce93`; exact-current-head run #798 is pending. Phase 2 remains NOT READY and Phase 3 NOT AUTHORIZED.

## Product Owner decision update — 2026-12-10 (G-17 event history)

The Product Owner approved permanent append-only event history for Assignment and Activity state changes: each state change is a distinct event; corrections and reversals append a new event; existing events are never updated, deleted, or overwritten. The decision is recorded in DECISION_LOG.md and the G-17 source-event design brief.

This resolves event-history mutability only. Assignment/Activity transition edges, per-edge actor permissions, trusted member and worker/system identity, reason-code requirements, and automatic-overdue effective-time semantics remain open. G17-1 remains BLOCKED; no event SQL or runtime write path is authorized. The current five-family Progress projection remains incomplete. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## Product Owner decision update — 2026-12-10 (G-17 overdue)

The Product Owner decided that `overdue` is derived, not an independently persisted Assignment/Activity state-transition event. Passing a due time alone must not append an event or mutate the source lifecycle state; the read/report layer may derive the overdue indication from due-time data and an explicit reference time.

The existing schema includes `overdue` in its state enumeration. This is a known contract/schema discrepancy requiring explicit reconciliation and historical-data migration policy; do not silently remove or reinterpret it. Exact comparison boundary, timezone/DST, eligible underlying states, changed/missing due dates, deferrals/pauses/cancellations and reference-time authority remain open. G17-1 remains BLOCKED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## 2026-12-10 — G-17 overdue schema experiment (WITHDRAWN)

A temporary Option A implementation experiment removed `overdue` from persisted Assignment/Activity state checks and the Activity due-date partial index, with tests G17-OVERDUE-01..03. It was reverted because the user's Option A approval authorized continued Phase 2 execution, not selection of this separate schema option. The implementation report is now a withdrawn-experiment note. The current schema retains `overdue`; schema options A/B remain undecided. CI run #946 tested only the withdrawn experiment and is not current-schema evidence.

## 2026-12-10 correction — G-17 overdue schema decision remains open

The earlier Option A interpretation was too broad: the user's Option A accepted continued Phase 2 execution, not the separate G-17 overdue schema option. The temporary schema/index changes and related test assertions were reverted. Current schema again retains the existing overdue state values and due-index predicate. The proposal remains pending explicit Product Owner selection. CI run #946 belongs to the withdrawn experiment and is not evidence for the current schema. Phase 2 remains NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## 2026-12-10 — G-16 independent review

G-16 revision 3 was independently reviewed and is DESIGN ONLY / NOT APPROVED. The review is `docs/phase2/G16_INDEPENDENT_REVIEW_2026-12-10.md`. The design is a sounder specification, but no G-16 SQL/schema, functions, roles/grants, API, migration or executable tests exist; the 299 planned test IDs have not been executed. Ownership-generation currency proof and post-switch Read Fencing (X-06), Platform projection/principal trust (X-03 / PS-1..PS-8), transfer manifest semantics (X-07), PO decisions and legacy lock-order exceptions remain open. No G-16 production read/write path or real student data is authorized. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-10 — G-17 and Lifecycle independent reviews

Two independent reviews were added on the implementation branch: `docs/phase2/G17_INDEPENDENT_REVIEW_2026-12-10.md` and `docs/phase2/LIFECYCLE_AUTHORIZATION_INDEPENDENT_REVIEW_2026-12-10.md`. G-17 remains blocked: overdue schema reconciliation A/B is not selected; Assignment/Activity transition matrices, actor/worker authority and effective-time rules remain unresolved; no event ledger or runtime command is implemented. Lifecycle privilege containment remains deliberately fail-closed, but caller-supplied actor UUIDs are not bound to `current_principal_membership()`, Archive lacks responsible-counselor authorization, Reactivation authority remains a PO decision, and no real authenticated Runtime/broker command path is proven. Do not grant Runtime EXECUTE. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-10 — Exact-head G-15/G-16 QA follow-up

PR #15 HEAD `cb87f22522167223df71fa047b9411114651b507` passed GitHub Actions run #1061 (`48623682156`), PostgreSQL 16. The run log explicitly records PASS for G15-01..16, G17-01a..05, and the wired G15 race suite; G15-M01 Activity-scoped idempotency and G15-M02 tested concurrency scenarios are closed. G-15 remains open for other human actor/policy gates; no production Review write authority is approved. G-16 remains documentation-only: 299 planned acceptance IDs, zero executable G-16 tests, no SQL/runtime implementation. G-17 Assignment/Activity event history and policy remain blocked. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-10 — G15-M02 concurrency closure

PR #15 exact HEAD `8843aa16953d4c7dda4fb98dea6b328c7b9f1db8` passed GitHub Actions run #1042 (`48610738567`). Four new G-15 two-session assertions passed: same-key replay, alias-key generation, rollback recovery, and a measured no-lock negative control. G15-M02 is closed for the tested scenarios. G15-M01 Option A is selected and implemented; exact-head CI verification pending. G-16 remains design-only with 299 planned acceptance IDs and zero executable G-16 tests. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-10 — Post-G15/G17 exact-head verification update

PR #15 exact HEAD `cb87f22522167223df71fa047b9411114651b507` passed PostgreSQL 16 Actions run #1061 (`48623682156`). G15-M01/M02 are closed for the tested scenarios. G17-01a..05 also passed: the existing five-family typed read-only Progress projection respects the tested assigned-student boundary, hides an unassigned student's source session through RLS, and keeps Runtime writes to legacy Progress/Risk disabled. This is not an Assignment/Activity event ledger and does not resolve G-17 overdue schema reconciliation, transition matrices, actor/worker authority, effective-time policy, or historical provenance. G-16 remains design-only. Lifecycle trusted command boundary and actor authorization remain blocked. PR #15 remains Draft/unmerged; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-10 — G-17 overdue schema Option A execution

The Product Owner explicitly selected Option A for the G-17 overdue schema reconciliation. The canonical Workspace draft schema now excludes `overdue` from persisted `activities.state` and `assignments.state`; `activities_student_due_idx` now covers only `planned` and `in_progress`. Regression assertions G17-OVERDUE-01..03 were added to `docs/phase2/workspace/tests/workspace_activity_source_tests.sql`.

The implementation is schema/test draft work only. Exact-head PostgreSQL 16 CI is pending; historical run #946 applies to a withdrawn experiment and is not evidence for this branch. G17-H01 is remediated at draft-schema level pending CI and independent review. Transition matrices, actor/worker authority, overdue boundary/timezone/eligible-state/as_of semantics, Assignment/Activity event history, and Progress source provenance remain open. No production migration, runtime write path, worker, production verifier, or real student data is authorized.

**Current gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.


## Run #1082 exact-head verification — 2026-12-11

GitHub Actions workflow run **#1082** (run ID `48629267389`) completed with **SUCCESS** on exact commit `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`. The `postgres-draft-tests` job completed successfully, including step 17, **Apply Workspace draft and run schema regression suite**. This verifies that the current Workspace draft schema and the wired schema regression suite execute successfully on PostgreSQL 16 at that exact commit. The run did not execute a separate G-17 Assignment/Activity event-ledger suite because no such event implementation exists. G17-OVERDUE-01..03 are part of the Activity source test suite wired by the schema/source test step; the workflow step passed.

**G17-H01:** schema-level reconciliation is now implemented and CI-verified on the exact commit; pending independent static review only. No production migration or retained legacy data conversion is covered.

**Current gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.

## 2026-12-11 — G17-H01 independently closed for draft-schema scope

Exact-head PostgreSQL 16 Actions run #1082 (`48629267389`) passed on code commit `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`. The full job succeeded, and its log explicitly records G17-OVERDUE-01..03 PASS plus the Activity source integrity suite completion. Independent static review confirmed the CHECK constraints, partial index predicate and regression assertions. G17-H01 is CLOSED for draft-schema/synthetic-test scope only; no production migration or retained legacy-data conversion is covered.

Remaining G-17 blockers are transition/actor/worker authority, overdue calculation and `as_of` semantics, append-only Assignment/Activity event implementation, actor provenance and final read-model/API contract. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.

## 2026-12-11 — G-17 transition policy decision prepared

A non-binding Product Owner decision brief is available at `docs/phase2/G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`. It proposes an MVP transition graph and actor matrix for Assignment and Activity. It is not approved and grants no runtime authority. G-17 event SQL remains blocked until Product Owner policy approval and separate Platform Security approval of the trusted command boundary. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## Product Owner decision update — 2026-12-11 (G-17 transition and actor matrix)

The Product Owner explicitly approved Option A in docs/phase2/G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md. The exact Assignment/Activity MVP transition edges and actor permissions in §§2–4 are now accepted as policy; unlisted transitions remain denied. Parent/guardian and Worker/system have no state-changing authority in MVP. Actor identity must be derived from the verified authenticated principal, and counselor responsibility/student self-scope must be checked at command time.

This approval is policy-only. It does not authorize event SQL/schema implementation, API writes, Worker writes, runtime grants, production trust keys, migrations, deployment or real student data. Platform Security must separately approve the trusted command boundary. Correction/reversal authority, review outcome vocabulary, reschedule/defer/carry-forward/pause semantics, overdue boundary/timezone/eligible-state/as_of rules, trusted principal/broker/Worker identity and historical backfill remain unresolved and fail-closed.

**Current gate remains:** G-17 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. PR #15 remains Open/Draft/Unmerged; no merge, rebase or main update was performed.


## 2026-12-11 — Phase 2 execution update after G-17 transition matrix approval

The Product Owner approved Option A for the G-17 Assignment/Activity transition and actor matrix. The approved policy and limits are recorded in `docs/phase2/G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`; unlisted edges remain denied, parent/guardian and Worker/system have no state-changing authority, and actor identity must come from the verified principal.

Supervisor reconciled the remaining execution plan, G-17 independent review, gap matrix and exit criteria. The shared Platform Security trusted-command brief was extended to cover G-17 and Lifecycle without conflating their business authorization policies. A separate Product Owner decision brief was created for overdue read-model semantics: `docs/phase2/G17_OVERDUE_READ_MODEL_POLICY_DECISION_2026-12-11.md` (recommendation only; awaiting Product Owner decision).

**Current blockers:** Platform Security trusted command boundary; overdue read-model/time semantics; G-17 append-only Assignment/Activity event implementation and acceptance suite; G-16 ownership-generation/read fencing; WS-ISO-01 production trust decisions; Lifecycle actor binding/reactivation authority; remaining G-15 and retention/legal decisions; final documentation/PR integration. No SQL event implementation, API/Worker write, runtime grant, production key, migration, deployment or real data is authorized.

**Evidence note:** GitHub Actions returned no workflow run for the then-current PR #15 head `8bd49982158aef0b40b658857ef1e5f5e17728a` (neither pull_request nor push event). Subsequent commits in this update are documentation-only and have no exact-head CI evidence yet. PR #15 remains Open/Draft/Unmerged; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-11 — Product Owner approval of G-17 overdue read-model policy

The Product Owner selected **Option A** and approved the deterministic read-only overdue policy documented in `docs/phase2/G17_OVERDUE_READ_MODEL_POLICY_DECISION_2026-12-11.md`. The policy decision is closed: strict `due_at < as_of`; Assignment eligible states `assigned/in_progress`; Activity eligible states `planned/in_progress`; null due date and terminal/submitted/cancelled excluded; instant-based comparison; explicit timezone/DST handling; auditable due-date edits; immutable historical report `as_of` and due-date basis; no inferred deferral/pause/carry-forward/reschedule; live query uses one trusted server/database reference instant; unresolved due time is not-calculable.

This is policy approval only. G-17 remains OPEN/BLOCKING pending Platform Security trusted command-boundary approval, append-only Assignment/Activity event schema/commands, executable PostgreSQL 16 acceptance tests, actor provenance, complete typed Progress source coverage and independent review. No production write path, key, grant, migration, deployment or real data is authorized. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

**Latest exact-head CI before this documentation update:** Actions run #1108 (run ID `48652080720`) succeeded on commit `73d636a1d7caf0b75a7afce1c3c1493a4a3fdf56`; PostgreSQL draft-test job completed all returned steps successfully. This CI result predates the documentation commits made to record this PO decision and must not be represented as exact-head CI for the resulting documentation head.


## 2026-12-11 — Latest G-17 policy and design reconciliation snapshot

**Latest verified PR #15 head at this snapshot:** `bc2210ebd97f9abd16fcf7c6c83b5fa383dc2016`. PR #15 remains Open / Draft / Unmerged, base `supervisor/phase2-independent-review-2026-12-03`; no merge, rebase or main update was performed.

### G-17 disposition after Product Owner decisions
- **H01:** CLOSED for canonical draft schema and synthetic PostgreSQL regression scope only; run #1082 on `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778` passed G17-OVERDUE-01..03. No production migration or retained historical-data conversion review.
- **H02:** PARTIALLY RESOLVED at policy level. Product Owner-approved Assignment/Activity transition and actor matrix is recorded in `G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`. Trusted command boundary, principal binding, object-scope checks and implementation tests remain open.
- **H03:** CLOSED at policy level only. Product Owner approved Option A for deterministic derived overdue semantics in `G17_OVERDUE_READ_MODEL_POLICY_DECISION_2026-12-11.md`. No overdue read-model/API implementation or test acceptance exists.
- **H04:** OPEN/HIGH. No append-only Assignment/Activity event tables, authorized command implementation or event acceptance suite.
- **M01:** OPEN. Typed Progress projection remains five-family; Assignment/Activity event provenance and complete source coverage are absent.
- **M02:** Policy closed; implementation open. Live `as_of`, immutable historical report basis and derived-only semantics are decided; API/read-model contract and tests remain absent.

The source-event design brief and independent review were reconciled in commits `874a376092457dfee8a55d98e31fbbf15559e4ac` and `bc2210ebd97f9abd16fcf7c6c83b5fa383dc2016`. They explicitly preserve the no-Worker/system-write rule, prohibit synthetic overdue events, and retain unresolved gates for Platform Security trusted command boundary, effective-time semantics, reason-code vocabulary, due-date edit authority/history, correction/reversal authority, append-only typed events, atomic commands and PostgreSQL 16 acceptance tests.

### CI evidence
- Run #1108 (run ID `48652080720`) succeeded on pre-documentation commit `73d636a1d7caf0b75a7afce1c3c1493a4a3fdf56`.
- Run #48728297313 was still in progress at last poll; it was triggered on the preceding documentation commit, not the current head.
- A new push run #48728500437 was queued for current head `bc2210ebd97f9abd16fcf7c6c83b5fa383dc2016`; no conclusion is claimed until it completes.

**Gate remains:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. No event SQL, API/Worker writes, Runtime grants, production keys, migrations, deployment or real student data are authorized.


## 2026-12-11 — X-07 Product Owner policy decision recorded

The Product Owner selected transfer of the student's complete G-16 historical record to the destination counselor during counselor-to-counselor transfer, while concealing the previous counselor's identity from the destination counselor. Workspace A is Counselor A's Workspace; Workspace B is Counselor B's Workspace.

Ownership transfer and history transfer are separate. After authoritative ownership cutover, the former counselor must lose protected read access regardless of history transfer. The destination counselor may see a neutral historical actor category, but not the former counselor's identifying details; historical actions must not be attributed to the new counselor. Original source attribution may be retained only in a separately protected, audited Platform provenance record.

Recorded in:
- docs/phase2/G16_TRANSFER_DATA_PRODUCT_OWNER_DECISION_2026-12-11.md
- docs/phase2/G16_UNRESOLVED_DECISIONS.md
- DECISION_LOG.md

**Disposition:** Product policy direction selected; Platform Security co-approval and technical acceptance remain OPEN. This does not authorize implementation, transfer importer, runtime writes, production grants/keys, migration, deployment or real data. The decision covers G-16 only, not all educational history. OWN-24 remains blocked; X-06/RF-01 remains CRITICAL/BLOCKING; G-16 remains OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-11 — X-07 Platform Security acceptance package added

Added docs/phase2/G16_X07_PLATFORM_SECURITY_DESIGN_ACCEPTANCE_CHECKLIST_2026-12-11.md to translate the Product Owner's counselor-to-counselor G-16 history-transfer policy into a versioned Platform Security handoff. It defines destination field allowlisting and former-counselor identity concealment, separately protected Platform provenance, ownership/read-fencing invariants, staging/import integrity, disclosure-surface inventory and proposed executable acceptance cases.

The checklist is requirements-only. Its X07 test IDs are not implemented or executed. The existing transfer Saga remains DRAFT / NOT APPROVED; the Workspace inbox production-intended path remains fail-closed pending approved transport identity; source freeze is a write barrier, not a read fence. RF-01 authoritative read fencing remains a separate CRITICAL/BLOCKING prerequisite.

**Exact-head CI evidence before this checklist commit:** run #1162 (ID 48859629276) succeeded on commit 3b50aec60c701b3edf00cd59c97133d9ec9bc924. It covered the existing wired Phase 2 draft workflow only and did not execute X-07 checklist cases. New documentation commits require their own exact-head workflow check; even a green draft workflow does not close X-07.

**Disposition:** X-07 Product Owner policy selected; Platform Security co-approval and implementation acceptance OPEN. OWN-24 blocked. G-16 OPEN/BLOCKING; RF-01 CRITICAL/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.


## 2026-12-11 — RF-01 independent source review confirms critical stale-read gap

Added `docs/phase2/RF01_INDEPENDENT_SOURCE_REVIEW_2026-12-11.md` after static inspection of the current Workspace authorization and transfer SQL.

Finding RF01-SRC-01 is **CRITICAL / OPEN / BLOCKING**:
- `counselor_may_access_student` in `workspace_counselor_scope_draft.sql` authorizes via active accepted counselor assignment, active membership and counselor role. It does not check authoritative Control Plane ownership or generation.
- `iso_principal_may_reach` and generated restrictive RLS policies delegate to that local predicate. They bind the check to the verified Workspace principal and row's student, but do not establish current global ownership.
- `assert_student_not_frozen` is a write barrier, not part of the read predicate.
- `workspace_inbox_projection.sql` ends source assignments and advances the local generation only when the delayed inbox event is applied.
- FRZ-21 in `workspace_transfer_freeze_tests.sql` explicitly confirms reads of a frozen student still work.

This establishes the architecture gap: after the Control Plane ownership switch and before source inbox application, the old local active assignment can continue to authorize the former counselor. This is a static source finding, not a claim of a production exploit; no fresh DB execution was performed for this review.

The new report requires Platform Security to approve an exact cutover/read serialization design before implementation. RF-01 remains CRITICAL/BLOCKING; G-16/X-07 remain separate; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. PR #15 remains Open/Draft/Unmerged. No protocol, grants, production keys, migration, deployment or real data authorized.


## 2026-12-12 — Independent register reconciliation and exact-head CI

The Phase 2 unresolved-item register and its machine-readable twin were reconciled against later Product Owner decisions and verified evidence. Historical entries are retained but explicitly superseded where applicable.

- G-17 overdue schema reconciliation: Product Owner Option A is selected and implemented for canonical draft schema only; G17-OVERDUE-01..03 passed run #1082 on exact SHA `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`. Retained historical-data conversion and production migration remain out of scope.
- X-07: Product Owner policy is selected — transfer complete G-16 history, conceal former counselor identity from destination counselor, preserve original attribution only in restricted audited Platform provenance. Platform Security co-approval and implementation acceptance remain OPEN.
- G16-M02: LE-1/LE-2/LE-3 are closed only for the named current draft SQL and synthetic tests; run #1126 passed on exact SHA `67db835b7f3279196264bbb317bcc5c6e300de5b`. This does not close WS-LIFECYCLE-ACTOR-01 or broader R-ORD obligations.
- RF01-SRC-01 remains CRITICAL/OPEN/BLOCKING. The source-side delayed-inbox stale-read gap is a static architectural finding; no fresh DB execution or production exploit is claimed.
- G-16 remains design-only: 299 planned acceptance IDs, zero executable G-16 acceptance tests, no SQL/schema/runtime/API/migration implementation.
- PR #15 exact HEAD `fc221205e3c2472f9d0ec1d714af341346a563b7` passed push-triggered PostgreSQL 16 Actions run #1169 (ID `48863819248`), one job and 34/34 steps successful, including unresolved-item register consistency. No matching `pull_request` run was found; RF-READ-01..10 and X-07 checklist cases were not executed by this workflow.

**Current gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only. No merge, rebase, `main` update, production keys/grants, migration, deployment or real student data.


## 2026-12-12 — G-17 Progress provenance and Lifecycle authorization source review

Added `docs/phase2/G17_LIFECYCLE_INDEPENDENT_SOURCE_REVIEW_2026-12-12.md` after static inspection of the current PR #15 SQL, schema and tests.

- **LIFECYCLE-ACTOR-01 — CRITICAL / OPEN / BLOCKING:** archive and reactivation SECURITY DEFINER functions accept caller-supplied actor membership UUIDs. Archive verifies only active membership; it does not check counselor role or responsible-counselor scope. Reactivation verifies the proposed counselor's role but does not bind the actor UUID to `current_principal_membership()` or prove actor authority. NOLOGIN-synthetic-only EXECUTE containment is present, but LCP-08/LCP-09 prove privilege containment/function-body entry, not authenticated business-actor equality or object-level authorization. No production exploit or successful application invocation is claimed.
- **G17-M01 — MEDIUM / OPEN:** all five `progress_base_facts` UNION branches set `source_actor_membership_id` to NULL. The reviewed source tables do not currently carry actor membership fields for StudySession, TestAttempt, ExamResult, Review or ClassSessionAttendance. G17 tests exercise the StudySession family only; they do not prove actor provenance or full five-family RLS/source-integrity coverage.
- **G17-H04 — HIGH / OPEN:** the reviewed schema contains current-state Assignment/Activity rows but no append-only Assignment/Activity event ledger or atomic lifecycle commands. The PO transition matrix is policy, not implementation.

No fresh PostgreSQL execution was performed for this static review. Existing containment and Progress CI results remain limited to their documented synthetic test scope. Preserve the NOLOGIN synthetic-only boundary; do not grant Runtime/Worker/Exporter EXECUTE or add an API write path before Platform Security approval and complete actor/object-scope tests.

**Gate remains:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.


## 2026-12-12 — Machine-readable unresolved-register metadata QA

A follow-up QA pass parsed `docs/phase2/unresolved_items.json` as JSON and verified 38 unique item IDs (no duplicates). It found a stale generated-by reference to the prior PR #15 HEAD and an accidental literal `undefined` prefix in the top-level `supervisor_decision` value. Both were corrected in commit `023f7ed5ccc4f8e5a94d7e28eecf1c229fb0cdcf`. The top-level G-17 disposition now distinguishes approved Product Owner policy from still-open event-ledger/command and overdue read-model implementation/tests. JSON parsing was re-run before commit; exact-head Actions validation is pending for the resulting branch head.

This is documentation metadata QA only. It does not close any G-17, G-16, RF-01 or lifecycle security finding. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 remains Open/Draft/Unmerged; D-014 synthetic-only.


## 2026-12-12 — G-15 machine-readable register reconciliation

A cross-check of `docs/phase2/UNRESOLVED_ITEM_REGISTER.md` against `docs/phase2/unresolved_items.json` found that JSON item `WS-REV-01` still carried the superseded 2026-12-10 pre-remediation wording for G15-M01 and G15-M02, even though the Markdown register and `G15_INDEPENDENT_REVIEW_2026-12-10.md` record both as closed for tested scenarios. The JSON item was reconciled in commit `d8b90281932078320ca1ac79b02b2ea6118a26f8`: M01 now reflects Activity-scoped idempotency Option A and exact run #1061 evidence; M02 reflects the deterministic two-session race harness and exact runs #1042/#1061. WS-REV-01 remains OPEN/BLOCKING for unresolved G-15 product semantics and production authority. No production Review writes are authorized.

This was a documentation consistency correction, not new implementation or fresh database execution. Exact-head CI for the updated register remains to be verified. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.


## 2026-12-12 — Register status alignment: WS-MIG-01

A status cross-check between the Markdown register and its JSON twin found one mismatch: `WS-MIG-01` was marked OPEN in the Markdown summary table but DEFERRED in the machine-readable record. The underlying decision is Option B: migration framework work is not a Phase 2 exit deliverable, but Alembic and migration-safety proof are mandatory before any Phase 3 runtime/schema deployment. The Markdown summary row was aligned to DEFERRED with the explicit Phase 3 entry-gate condition in commit `5fd636f509627373c202f0ad5e2699ec96651a14`. This does not authorize Phase 3 or runtime work.


---

## 2026-12-12 — G17-H05 Runtime direct lifecycle-write gap

Static review at PR #15 head `bef484b3b4ab2876921cae25bc5429d4809d592f` found a concrete privilege gap. `workspace_roles_setup_draft.sql` lines 139–143 grants table-level `SELECT,INSERT,UPDATE` on both `activities` and `assignments` to the general Runtime role. Their `state` columns hold the G-17 lifecycle state. The reviewed schema has no Assignment/Activity lifecycle event tables or state-transition guards; the Activity immutability trigger protects only student_id and activity_kind. This leaves a direct DB UPDATE path that can bypass the approved actor/from/to matrix and event history, subject to row-level scope policies. It is not proof of an exposed HTTP endpoint or deployed exploit.

Finding recorded in `docs/phase2/G17_H05_RUNTIME_LIFECYCLE_DIRECT_WRITE_FINDING_2026-12-12.md` at commit `e415ae88831ba719ddfcd765623c153ae47261b0`. G17-H05 is HIGH/OPEN and strengthens the existing LIFECYCLE-ACTOR-01 CRITICAL/BLOCKING and G17-H04 HIGH/OPEN blockers. Required remediation includes removing broad Runtime UPDATE for lifecycle-bearing columns, mapping legitimate non-lifecycle writes, trusted command/principal boundary, immutable events, and direct DB negative tests. No SQL/grants/schema/API were changed.

### Exact-head CI

Actions run #1199 (ID `48985358942`) completed SUCCESS on exact PR #15 head `bef484b3b4ab2876921cae25bc5429d4809d592f`; the single PostgreSQL draft-test job and all 34 returned steps succeeded. This verifies the existing wired draft workflow only; it does not execute the newly proposed G17-H05 direct-state-write negative tests or close G17-H05/LIFECYCLE-ACTOR-01/G17-H04/RF-01. The finding document was committed after this run, so run #1199 is not exact-head CI for that new document.

**Gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only. No production writes, keys/grants, migration, deployment or real data.


### 2026-12-12 — G17-H05 least-privilege acceptance matrix

Added `docs/phase2/G17_H05_RUNTIME_LIFECYCLE_HARDENING_TEST_MATRIX_2026-12-12.md` at commit `2d1fbf8d34eca82f1a4a46d2cb3d29fd284aba2b`. The matrix clarifies that `activities` and `assignments` are included in the dynamic student-scoped catalog: RLS and the transfer barrier restrict which student row is reachable, but do not prevent an authorized Runtime principal from changing lifecycle state on a row it may access. It defines a least-privilege target and 24 proposed database acceptance tests covering effective column privileges, direct UPDATE denial, alternate function/view paths, role graph, append-only events, approved edges, actor binding, idempotency/revocation, concurrency, atomicity and transfer cutover. These are proposals, not implemented/executed test IDs. Due-date edit authority remains unresolved; no due-date write is assumed legitimate.

CI #1202 (run ID `48987177965`) succeeded on parent commit `17e2a1c7a4c9565365286e64473d2908286bcbcf` (34/34 steps). It is not exact-head CI for the new matrix document. No SQL, API, grants or migrations changed. G17-H05 HIGH/OPEN; LIFECYCLE-ACTOR-01 CRITICAL/OPEN/BLOCKING; G17-H04 HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


### 2026-12-12 — G15-M03 status reconciliation

A stale G15_TIMEZONE_IDEMPOTENCY_INDEPENDENT_FOLLOWUP_2026-12-12.md still described G15-M03 as OPEN. Current source and test blobs at review head 4482a2e are identical to the files at exact tested commit b0453dda; Actions run #1187 (48981395920) succeeded and logs explicitly PASS G15-17 and G15-18. G15-M03 is therefore CLOSED for the timezone-stable same-key replay scenarios. Reconciliation: docs/phase2/G15_M03_STATUS_RECONCILIATION_2026-12-12.md (commit efdbb2c). G-15 remains OPEN/BLOCKING for other human authority/policy items; no production write authority is approved. Historical report retained as historical evidence.


### 2026-12-12 — G-16 status reconciliation

G16_INDEPENDENT_REVIEW_2026-12-10.md contains a stale LE-1/LE-2/LE-3 OPEN/remediation statement. The later G16_LOCK_ORDER_REVIEW_FOLLOWUP_2026-12-11.md supersedes it for the specific current draft lock-order behavior and tests: LE-1..LE-3 CLOSED within that narrow scope; LE-3 resolver remains fail-closed; no production/runtime authorization follows. Current repository tree confirms G-16 remains design-only: no G-16 SQL implementation or executable G-16 acceptance test file; only the 299-ID plan exists. RF-01/X-06, X-03/PS-1..PS-8, G16-H03 and X-07 Platform Security acceptance remain open. See docs/phase2/G16_STATUS_RECONCILIATION_2026-12-12.md (commit 64f01ac). G-16 NOT APPROVED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-12 — Runtime domain write-grant inventory

Static review of the exact PR #15 head `d9f79b5c30ad72662b2b0818c8edc3d54e6bfd02` found that the initial general Runtime grant still provides table-level SELECT/INSERT/UPDATE across a broad educational domain table set. Later blocks narrow selected objects, but `workspace_role_privilege_tests.sql` does not establish an exhaustive per-table/per-column Runtime allowlist for all remaining broad-granted tables. In addition to the already confirmed G17-H05 Assignment/Activity lifecycle-state gap, the grant surface includes assessment attempts/responses/results, class participation/attendance, DailyRoutine, Risk/Progress, counselor notes, study sessions, mastery and file/notification metadata. These are review targets, not a claim that every grant is necessarily exploitable. Added `docs/phase2/RUNTIME_DOMAIN_WRITE_GRANT_INVENTORY_2026-12-12.md` at commit `6f6488112c0869486a69a25d21e0b166026a8014`. Proposed RUNTIME-WRITE-01..10 are not executable tests. No SQL, schema, API or grants changed. New inventory: HIGH/OPEN. Existing G17-H05 HIGH/OPEN, LIFECYCLE-ACTOR-01 CRITICAL/OPEN/BLOCKING, G17-H04 HIGH/OPEN and RF-01 CRITICAL/OPEN/BLOCKING remain. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.


## 2026-12-12 — RF-01 service implementation evidence boundary

Recursive tree inspection at PR #15 head `3ad83b4cde651a288cb447ae61e41b6553e26b83` found `backend/.gitkeep` only under backend and `deployment/.gitkeep` only under deployment; executable API/service, storage, signed-URL, notification, export, cache/search and worker code is not present in this repository tree. This does not establish that no external/deployed service exists; it means its read paths cannot be independently verified from the current GitHub Source of Truth. Added `docs/phase2/RF01_IMPLEMENTATION_EVIDENCE_BOUNDARY_2026-12-12.md` at commit `43bd9defb9425037a60c8f90a8269a6dc5b8df69`. RF01-SRC-02 CRITICAL/OPEN/BLOCKING. The existing RF01 read-path inventory is requirements/design evidence, not implementation evidence. No SQL/API/grants/runtime behavior changed. RF-01 remains CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.


## 2026-12-12 — Exact-head Supervisor review at c3f8ef2

Added `docs/phase2/EXACT_HEAD_SUPERVISOR_REVIEW_2026-12-12_C3F8EF2.md` at commit `b50eeb99c4bd5e1626bd344ed9fad953e10862ca`. The review revalidated PR #15 exact head `c3f8ef2c6b7dc06612f7f1f33a879035411b9558`, rather than relying on prior-head evidence. Exact-head push Actions run #1217 (ID `48988995696`) succeeded; all 34 returned steps in the single PostgreSQL draft-test job passed, including register consistency. No matching pull_request event run was found. The green workflow covers only existing wired draft tests; it does not execute proposed G17-H05/RUNTIME-WRITE matrices, G-16's 299 planned IDs, RF-01 service/read-path tests or production trust boundaries.

At exact head, the broad general Runtime table-level SELECT/INSERT/UPDATE grant remains. The privilege test suite is targeted, not an exhaustive per-table/per-column allowlist. Lifecycle principal binding/replay-order defects remain contained by NOLOGIN synthetic-only execution but are not repaired. RF-01 cannot be independently verified end-to-end because backend/deployment service source is absent from this repository tree. G-16 remains design-only with zero executable G-16 tests. G17-H04/H05, G17-M01, LIFECYCLE-ACTOR-01, RF-01 and the wider Runtime write-grant assurance gap remain open at their recorded severities. G15-M03 remains closed only for the tested timezone-stable replay cases; other G-15 policy blockers remain.

No SQL, schema, API, grants, migrations, production keys, deployment or runtime behavior changed. PR #15 remains Open/Draft/Unmerged; D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-12 — Platform Security approval package prepared

Added `docs/phase2/PLATFORM_SECURITY_APPROVAL_PACKAGE_2026-12-12.md` at commit `db1fd71b35656ef71be3df0819ad4c2336975615`. It consolidates the approval boundaries for RF-01 authoritative ownership/read serialization, WS-ISO-01 trusted principal and lifecycle actor binding, and G-16 history-transfer confidentiality. It deliberately does not choose cryptography, key custody, mTLS/CA, topology, freshness windows or DB API on behalf of Platform Security. It specifies the required threat model, code-path mapping, negative/race tests, evidence and formal approval record. This is a review handoff, not an approval and not implementation authorization. Existing containment and D-014 synthetic-only restrictions remain.


## 2026-12-12 — Remaining G-15/G-17 Product decision briefs

Added `docs/phase2/G15_REMAINING_PRODUCT_DECISIONS_BRIEF_2026-12-12.md` (commit `4b7dc3850d83255b4bf2ae0f9963f5a3dad439a3`) and `docs/phase2/G17_PROGRESS_PROVENANCE_PRODUCT_DECISIONS_BRIEF_2026-12-12.md` (commit `00cb4b99086146203e973fbf3292b1f7578510ca`). These consolidate only still-open Product Owner choices, separate already-approved decisions from unresolved policy, and provide recommended options without recording them as approved. G-15 covers Review-start authority/reason, execution status, correction/cancellation/rescheduling, DST/local-time, cadence defaults/versioning and mastery representation. G-17 covers actor meaning across StudySession/TestAttempt/ExamResult/Review/Class Attendance, event-specific provenance, mastery interpretation and manual counselor Risk Assessment before Phase 16. No schema, SQL, API, grant, migration or runtime behavior changed. No PO decision is inferred. Existing fail-closed and D-014 synthetic-only boundaries remain.


## 2026-12-12 — Product Owner approval of G-15/G-17 policy package

The Product Owner explicitly approved the recommended option package in `G15_REMAINING_PRODUCT_DECISIONS_BRIEF_2026-12-12.md` and `G17_PROGRESS_PROVENANCE_PRODUCT_DECISIONS_BRIEF_2026-12-12.md`. The authoritative decision record is `docs/phase2/PRODUCT_OWNER_APPROVAL_G15_G17_2026-12-12.md`.

- **G-15:** G15-PO-01 Option A (responsible counselor only; mandatory reason); G15-PO-02 Option C (missed is derived read-only); G15-PO-03 Option A as target append-only correction/event model, but retain Option C as the safe implementation boundary until event infrastructure and trusted actor boundary exist; G15-PO-04 Option A (UTC + immutable IANA timezone/local-date snapshots), with exact DST gap/fold rule still a technical/Platform Security prerequisite; G15-PO-05 Option A (no universal hard-coded offsets; validated versioned template and immutable snapshot); G15-PO-06 Option C (defer mastery interpretation to Phase 16).
- **G-17:** G17-PO-01 Option A (event-specific provenance roles; Option C acceptable for strictly read-only projection where actor details are not required); G17-PO-02 Option C (defer mastery to Phase 16); G17-PO-03 Option A (no manual Risk Assessment writes before Phase 16); G17-PO-04 approved only as a fail-closed baseline (no actor inference/backfill/new write authority until per-family authority matrix and trusted principal verification are approved). Per-family authority details remain unresolved.
- The previous “recommendations are not approvals” status in the two briefs is superseded by this explicit PO approval record. This is policy approval, not technical/security approval or implementation authorization.
- No SQL/schema/API/grants/runtime behavior, migration, deployment or production keys changed as part of this decision record. D-014 synthetic-only remains.
- RF-01, WS-ISO-01, LIFECYCLE-ACTOR-01, G17-H04/H05, RUNTIME-WRITE-01 and Platform Security dependencies remain open. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged.

## 2026-12-12 — G-15/G-17 policy implementation and exact-head verification

**Product Owner policy:** G-15 and G-17 recommended policy packages approved 2026-12-12. Authoritative decision: `docs/phase2/PRODUCT_OWNER_APPROVAL_G15_G17_2026-12-12.md`.

### Implemented in Phase 2 draft SQL and tests
- G-15 Review Series requires a normalized non-empty start reason code; the code is stored and included in the idempotency fingerprint. Human responsible-counselor authorization remains synthetic-only pending trusted-principal binding.
- Persisted Review state is now only `scheduled`, `completed`, `cancelled`. A security-invoker `review_effective_status` view derives `missed` read-only: Series rows after their immutable local due date; legacy rows after their absolute `scheduled_at` instant.
- Current G-15 scheduling is date-only. UTC instant -> immutable IANA timezone/local-date snapshot and calendar-day offsets are deterministic; no local wall-clock-to-instant conversion exists. DST gap/fold policy is not applicable to this MVP. Future time-of-day scheduling requires a separate PO/Platform Security decision.
- Workspace role bootstrap revokes INSERT/UPDATE/DELETE from application roles on 11 fail-closed tables: `activities`, `assignments`, `study_sessions`, `test_attempts`, `test_responses`, `exam_results`, `class_session_participants`, `reviews`, `daily_routines`, `progress_snapshots`, `risk_assessments`. Required SELECT access remains subject to existing RLS/security-invoker boundaries.
- G-16 DailyRoutine remains design-only and receives no Runtime DML. G-17 five-family source facts and Activity/Assignment lifecycle rows remain read-only to application identities until authority matrices and trusted-principal commands are approved.
- Disposable CI databases use explicitly documented test-only grants to exercise transfer-freeze locking and WS-ISO row-level security independently of normal Runtime ACL denial. Those grants do not modify the Workspace bootstrap.

### Exact-head evidence
- GitHub Actions run **#1271**: SUCCESS on code commit `bf7bc128cad4f1a08ab66d898ecb72b1106fa658`.
- PostgreSQL 16 workflow passed, including Workspace draft schema regression, G-15/G-17 tests, WS-ISO-01 test-only principal/RLS tests, transfer-freeze tests and both in-flight barrier race modes, PlanItem tests, governance, activation/archive/credit, role/cross-database tests and clock discipline.
- Secret/key-material repository check and unresolved-register consistency check also passed. These checks are not evidence of production verifier readiness.

### Finding status
- **G17-H05:** direct Runtime Activity/Assignment lifecycle DML gap closed in the synthetic draft role boundary and tested. This is a narrow closure only; it does not close G17-H04 or authorize a production command path.
- **G17-H04:** HIGH / OPEN — immutable lifecycle event ledger and atomic verified-principal command path remain unimplemented.
- **G17-M01:** MEDIUM / OPEN — per-family provenance role mapping and source evidence remain unresolved; unknown actors remain NULL.
- **RUNTIME-WRITE-01:** HIGH / OPEN — broad Runtime grants outside the 11 explicitly fail-closed tables still require a complete per-table/per-column authority matrix.
- **LIFECYCLE-ACTOR-01:** CRITICAL / OPEN / BLOCKING.
- **RF-01:** CRITICAL / OPEN / BLOCKING.
- **G-16:** DESIGN ONLY; Platform Security co-approval and trusted principal/read-fence prerequisites remain open.

**Gate remains:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only. No production keys, migration, deployment, real data or production Runtime/Worker/Exporter writes were enabled.

## 2026-12-12 — RUNTIME-WRITE-01 expanded inventory

Created `docs/phase2/RUNTIME_WRITE_REMAINING_TABLE_AUTHORITY_MATRIX_2026-12-12.md` to enumerate the 19 remaining targets from the original Runtime table-level write grant after the 11-table fail-closed overlay. The matrix distinguishes known guards (e.g. published Test Definition immutability, file ownership and student transfer barriers) from unverified per-table/per-column actor authority.

Added a catalog-driven diagnostic to `workspace_role_privilege_tests.sql`. PostgreSQL 16 CI now emits table-level Runtime write privileges and column-only INSERT/UPDATE grants for every public base/partitioned table. This is diagnostic evidence, not an allowlist and not approval for any write.

**RUNTIME-WRITE-01 remains HIGH / OPEN.** No additional grants were changed. Each remaining table still requires a reviewed actor/tenant/column/correction/audit contract before least-privilege remediation. See the matrix document. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.



## 2026-12-12 — RUNTIME-WRITE-01 effective application identity coverage

The PostgreSQL 16 role privilege test was expanded after the initial Runtime-only diagnostic:

- It now fails if any of the 11 explicitly protected source/lifecycle tables retain INSERT/UPDATE/DELETE for Runtime, Runtime login, Worker, Worker login, Exporter, Exporter login or Function Owner.
- It emits effective table-level and column-only write privileges for all seven identities across public base/partitioned tables. This reports inherited login-role privileges as well as group-role and Function Owner privileges.
- The report remains diagnostic; it does not approve any of the 19 remaining Runtime targets or establish their actor/column authority.

This change does not add or remove any grant. Exact-head PostgreSQL 16 CI subsequently passed in Actions run #1280 on commit `c0d76f9179b63850e01c71d5913f472a06509669` (34/34 workflow steps, no failures). RUNTIME-WRITE-01 remains HIGH/OPEN; RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged.


## 2026-12-12 — Protected-table column-grant assertion follow-up

A second-pass review found that table-level effective privilege checks alone could miss surviving column-only INSERT/UPDATE grants on a protected table. The test now checks every column of each of the 11 protected tables for all seven identities (Runtime, Runtime login, Worker, Worker login, Exporter, Exporter login, Function Owner), in addition to table-level INSERT/UPDATE/DELETE.

This changes tests only; no grants were changed. The preceding all-identity table-level audit passed in Actions run #1280 on `c0d76f9179b63850e01c71d5913f472a06509669`. The new column-level assertions passed exact-code-head CI run #1286 on `872f747d05907cdad9880f025d25cd4b214a7b84` (34/34 workflow steps, no failures). Exact-head CI is still required for the later documentation-only reconciliation.

RUNTIME-WRITE-01 remains HIGH/OPEN for the 19 remaining Runtime grant targets. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; G17-H04 HIGH/OPEN; G17-M01 MEDIUM/OPEN; G-16 design-only. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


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


## 2026-12-13 — G-17 five-family projection assertions: exact-head CI verified

- Test-only commit: `a91f9be49e54c3f7737ba608a5a7c03051b47be2` (portable source-table regex in `docs/phase2/workspace/tests/workspace_review_progress_tests.sql`). No production SQL, schema, API, grants, runtime behavior, migrations or deployment changed.
- Exact-head PostgreSQL 16 GitHub Actions run #1361 (ID `49147533167`) completed **SUCCESS** on this commit. The `postgres-draft-tests` job completed all 34/34 steps; no failed steps.
- G17-23 asserts that `public.progress_base_facts` contains exactly five `UNION ALL` source branches. G17-24 asserts each branch explicitly projects `NULL::uuid` for `source_actor_membership_id`, preventing unsupported human-actor inference. G17-25 asserts that the five branches bind to the expected source tables: `study_sessions`, `test_attempts`, `exam_results`, `reviews` and `class_session_participants`.
- Evidence boundary: these are structural/catalog-level regression assertions. They do not implement or prove event-level human actor provenance, trusted principal binding, complete RLS behavior for all five families, or the G17-H04 append-only Assignment/Activity event ledger. G17-M01 remains MEDIUM/OPEN and G17-H04 remains HIGH/OPEN.
- G-15 clarification: the current approved MVP is calendar-date-only. It captures a UTC instant and immutable IANA timezone/local-date snapshot but does not accept local wall-clock input; therefore DST gap/fold resolution is not applicable to this MVP. Any future time-of-day scheduling requires a separate PO and Platform Security/architecture decision. G15-M03 remains CLOSED only within the tested timezone-stable same-key replay scope; G-15 overall remains OPEN/BLOCKING for other authority/event/correction requirements.
- PR #15 remains Open/Draft/Unmerged; no merge, rebase, retarget, force-push or `main` modification was performed. D-014 synthetic-only remains mandatory. RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 remain CRITICAL/OPEN/BLOCKING; RUNTIME-WRITE-01 remains HIGH/OPEN; G-16 remains DESIGN ONLY / NOT APPROVED; G-26 migration evidence remains a mandatory Phase 3 entry gate.
- **Gate:** Phase 2 **NOT READY**. Phase 3 **NOT AUTHORIZED**. Green exact-head CI is not production authorization or independent phase approval.


## 2026-12-13 — G-17 five-family projection assertions: distinct-source hardening and CI reconciliation

- Follow-up independent review found that the initial G17-25 assertion could pass if five branches repeated one or more approved source tables. The assertion was strengthened to require **five distinct approved source tables** across the five UNION ALL branches.
- Test-only commit: `9c5a044d7a446c6c204f98ff339f20b94d202bd8`, changing only `docs/phase2/workspace/tests/workspace_review_progress_tests.sql`. No production SQL, schema, API, grants, runtime behavior, migrations or deployment changed.
- Exact-head PostgreSQL 16 Actions run #1363 (ID `49148114403`) completed **SUCCESS**, with all 34/34 workflow steps passing.
- The preceding Project State reconciliation commit `2e2d5e6272a3532716e1a7a0ebf2668ca23d1509` was verified by Actions run #1362 (ID `49148089471`), also **SUCCESS**, 34/34 steps.
- G17-23/24/25 remain structural assertions only: five branches exist, each explicitly leaves `source_actor_membership_id` NULL, and each maps to a distinct expected source family. They do not prove verified human actor provenance, event-level attribution, five-family RLS behavior, or the G17-H04 append-only lifecycle ledger.
- G17-M01 remains MEDIUM/OPEN; G17-H04 remains HIGH/OPEN. RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 remain CRITICAL/OPEN/BLOCKING; RUNTIME-WRITE-01 remains HIGH/OPEN; G-16 remains DESIGN ONLY / NOT APPROVED; G-26 migration evidence remains a mandatory Phase 3 entry gate.
- PR #15 remains Open/Draft/Unmerged. No merge, rebase, retarget, force-push or `main` modification was performed. D-014 synthetic-only remains mandatory.
- **Gate:** Phase 2 **NOT READY**. Phase 3 **NOT AUTHORIZED**. Green CI does not authorize production operations or independently approve the phase.


## 2026-12-14 — G17-26 actor projection target assertion: exact-head CI verified

- Independent review found that G17-24 checked the final `NULL::uuid` projection in each source branch but did not independently bind that final expression to the intended actor column.
- Added G17-26 to `docs/phase2/workspace/tests/workspace_review_progress_tests.sql`. The catalog assertion verifies that `public.progress_base_facts.source_actor_membership_id` exists, is UUID-typed, and is the final output column of the view. Together with G17-24, this binds the per-branch NULL projection to the named actor field.
- Test-only commit: `4fc04a33d7e07808dedaa48024f4508836215fd5`. No production SQL, schema, API, grants, runtime behavior, migrations or deployment changed.
- Exact-head PostgreSQL 16 GitHub Actions run #1366 (ID `49150526775`) completed **SUCCESS** on this commit. Job `postgres-draft-tests` completed all 34/34 steps; no failures.
- Evidence boundary: G17-26 is a structural catalog assertion. It does not establish trusted human actor provenance, event-level attribution, five-family RLS, or the G17-H04 append-only lifecycle ledger. G17-M01 remains MEDIUM/OPEN and G17-H04 remains HIGH/OPEN.
- RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 remain CRITICAL/OPEN/BLOCKING; RUNTIME-WRITE-01 remains HIGH/OPEN; G-16 remains DESIGN ONLY / NOT APPROVED; G-26 migration evidence remains a mandatory Phase 3 entry gate.
- PR #15 remains Open/Draft/Unmerged. No merge, rebase, retarget, force-push or `main` modification was performed. D-014 synthetic-only remains mandatory.
- **Gate:** Phase 2 **NOT READY**. Phase 3 **NOT AUTHORIZED**. Green exact-head CI is not production authorization or independent phase approval.


## 2026-12-14 — G17 five-family behavioral RLS and write-boundary verification

- Synthetic fixtures were added for the five Progress source families: `study_sessions`, `test_attempts`, `exam_results`, `reviews` and `class_session_participants`. The Test Definition Version fixture follows the actual guarded lifecycle: draft creation, ten ordered question rows, then publication; it does not bypass the publication guard.
- Under verified counselor A and B principals, direct SELECT assertions verify own-student visibility and reciprocal hiding of the other counselor's rows for the five source families. The principal-free case also asserts that none of the five families is visible. These are PostgreSQL RLS behavioral tests in the synthetic CI database, not proof of production trusted-principal issuance or RF-01 cutover serialization.
- The role privilege suite asserts that Runtime, Worker and Exporter logins have no direct INSERT/UPDATE/DELETE on the four newly added source families. StudySession uses a documented test-only grant in the disposable isolation harness so its row-level behavior can be exercised; this is not a production or normal role-bootstrap grant. The test explicitly accounts for that harness exception.
- Fixture correction history: the first attempt failed because the Test Definition Version was not published; the second failed because the version guard requires draft-first creation and a complete ordered question set; the third failed on mismatched VALUES arity for the B class participant. These were corrected without weakening the guards or assertions.
- Exact-code PostgreSQL 16 Actions run #1373 (ID `49166797788`) completed SUCCESS on commit `94311396bd246016c5d9a32eec5a6b0c2281fe9f`, 34/34 steps. It verifies the draft-first/publish fixture and behavioral assertions.
- A follow-up test-harness ACL assertion was corrected to account for the explicitly scoped StudySession Runtime INSERT+UPDATE grant. Exact-current-head Actions run #1376 (ID `49328381770`) completed SUCCESS on branch head `4507d3e3c811cfd0bf9e359856043b926f52214d`, 34/34 steps, no failures.
- Evidence boundary: this closes the current synthetic five-family SELECT RLS regression coverage and verifies the narrow test harness ACL contract only. It does not establish production principal authenticity, complete runtime least privilege, event-level human actor provenance, G17-H04 lifecycle ledger, RF-01 online ownership/read fencing or lifecycle command authorization. RUNTIME-WRITE-01 remains HIGH/OPEN; G17-H04 HIGH/OPEN; G17-M01 MEDIUM/OPEN; RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 remain CRITICAL/OPEN/BLOCKING. G-16 remains DESIGN ONLY / NOT APPROVED. G-26 migration/upgrade/recovery evidence remains a mandatory Phase 3 entry gate.
- PR #15 remains Open/Draft/Unmerged and targets `supervisor/phase2-independent-review-2026-12-03`; no merge, rebase, retarget, force-push or `main` modification was performed. D-014 synthetic-only remains mandatory.
- **Gate:** Phase 2 **NOT READY**. Phase 3 **NOT AUTHORIZED**. Green exact-head CI is not production authorization or independent phase approval.


## 2026-12-15 — Independent G17 five-family RLS review and exact-head CI

- Added the independent Supervisor review addendum in `SUPERVISOR_REVIEW.md` at commit `0b701489de133c4c1e888b7f373700fd72d4e300`.
- Exact-head GitHub Actions run #1378 (ID `49390330953`) completed **SUCCESS** on that exact commit; job `postgres-draft-tests` completed all 34/34 workflow steps with no failures.
- The review confirms the bounded synthetic five-family Progress SELECT isolation coverage and the associated narrow test-harness privilege assertions. It does not prove production identity authenticity, full read mediation, trusted actor provenance, ownership cutover serialization, or lifecycle command authorization.
- Open blockers remain: RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 production verifier are CRITICAL/OPEN/BLOCKING; RUNTIME-WRITE-01 and G17-H04 are HIGH/OPEN; G-16 remains DESIGN ONLY / NOT APPROVED; G-26 migration/upgrade/recovery evidence remains a mandatory Phase 3 entry gate; G17-M01 remains MEDIUM/OPEN.
- PR #15 remains Open/Draft/Unmerged, with base `supervisor/phase2-independent-review-2026-12-03`. No merge, retarget, rebase, force-push or `main` modification was performed. D-014 remains synthetic-only.
- **Gate:** Phase 2 **NOT READY**. Phase 3 **NOT AUTHORIZED**. The successful run verifies only the exact-head regression suite and does not approve production use or close the independent blockers.


## 2026-12-15 — RUNTIME-WRITE-01 PUBLIC ACL assertions: exact-head CI verified

- Added fail-closed catalog assertions to `docs/phase2/workspace/tests/workspace_role_privilege_tests.sql` rejecting PUBLIC table-level INSERT/UPDATE/DELETE/TRUNCATE grants on public tables and PUBLIC column-level INSERT/UPDATE grants on public table columns.
- The change is test-only. It does not modify any database grants, role memberships, schema, runtime behavior, or production authorization.
- Exact-head PostgreSQL 16 GitHub Actions run #1380 (ID `49394550821`) completed **SUCCESS** on commit `3b06a358f08b6f2b2201f4b1eba51874efe1ee42`; job `postgres-draft-tests` completed all 34/34 steps with no failures.
- The preceding Project State reconciliation commit `30974de7e84f1af24b9c752abf02a39182425735` passed exact-head Actions run #1379 (ID `49394473406`), 34/34 steps, no failures.
- Evidence boundary: these assertions close the PUBLIC table/column ACL check within the current disposable PostgreSQL test harness. They do not prove complete least privilege for every application identity, sequence/function ACL safety, trusted production principal authenticity, RF-01 ownership/read fencing, or lifecycle event authorization. RUNTIME-WRITE-01 remains HIGH/OPEN pending complete authority review and evidence.
- RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 production verifier remain CRITICAL/OPEN/BLOCKING; G17-H04 remains HIGH/OPEN; G-16 remains DESIGN ONLY / NOT APPROVED; G-26 migration/upgrade/recovery evidence remains a mandatory Phase 3 entry gate; G17-M01 remains MEDIUM/OPEN.
- PR #15 remains Open/Draft/Unmerged, based on `supervisor/phase2-independent-review-2026-12-03`. No merge, rebase, retarget, force-push or `main` modification was performed. D-014 remains synthetic-only.
- **Gate:** Phase 2 **NOT READY**. Phase 3 **NOT AUTHORIZED**. Green exact-head CI is regression evidence only, not production authorization or independent phase approval.

## Exact-head continuation — 2026-12-15 (RUNTIME-WRITE-01 / PUBLIC ACL)

The following branch commits and GitHub Actions runs were independently checked after the 2026-12-12 snapshot above:

- Commit `9fcd2da0a30869edc02046b9470701968374714d` records the prior PUBLIC table/column ACL regression evidence. Actions run **#1381** (ID `49398561363`) completed **SUCCESS**, 34/34 steps.
- Commit `1d352450c90ba4ec3129637014e1a5641423d6c3` adds a catalog assertion that PUBLIC has no `USAGE` or `UPDATE` privilege on any public sequence. Actions run **#1382** (ID `49398604614`) completed **SUCCESS**, 34/34 steps.
- Commit `b02a39bd80413b648c02e0c24300694a47df323a` adds `docs/phase2/RUNTIME_WRITE_01_EFFECTIVE_GRANT_REVIEW_2026-12-15.md`, recording the observed effective Runtime DML matrix from run #1380. Actions run **#1383** (ID `49398780137`) completed **SUCCESS** on this exact commit, 34/34 steps.

The measured matrix contains 18 table-level Runtime write surfaces and three column-level UPDATE fields across two synthetic Workspaces. It is an observed effective-grant inventory, not an approved authority allowlist. The separate `function_owner` write surface and its SECURITY DEFINER functions remain a distinct review boundary. No grant was revoked or expanded by this work.

**RUNTIME-WRITE-01 remains HIGH / OPEN.** Required follow-up remains: per-command mapping of every surviving Runtime write, object/tenant/actor authorization and audit/idempotency evidence, SECURITY DEFINER/EXECUTE review, and full sequence/function/schema/database/role-membership privilege inventory. PUBLIC table/column/sequence checks passing do not close these requirements.

**Gate unchanged:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. PR #15 remains Open/Draft/Unmerged and targets `supervisor/phase2-independent-review-2026-12-03`; no change to `main`, no merge, and no production enablement.

## Exact-head continuation — extended RUNTIME-WRITE-01 catalog evidence (2026-12-15)

- Commit `4a0da9e14cc8666405946eed4d90b0d5a069e6ae` records the #1381–#1383 evidence reconciliation; Actions run **#1384** (ID `49456782030`) completed **SUCCESS**, 34/34.
- Commit `40cb98f6b6638c152b4976b85ddae153cb6b69a2` expands the Function Owner effective DML and SECURITY DEFINER review in `docs/phase2/RUNTIME_WRITE_01_EFFECTIVE_GRANT_REVIEW_2026-12-15.md`; Actions run **#1385** (ID `49456955243`) completed **SUCCESS**, 34/34.
- Commit `88a935a2751c8ba532da859fee410f8dab8c5e77` adds read-only diagnostics for Workspace role attributes, role membership, schema/database privileges, effective public-sequence privileges, and effective EXECUTE on loaded public SECURITY DEFINER routines; Actions run **#1386** (ID `49457128300`) completed **SUCCESS**, 34/34.
- The #1386 job log was inspected. For both synthetic Workspaces it emitted the expected Runtime/Worker/Exporter login-to-group memberships without ADMIN OPTION; only Table Owner and Function Owner had CREATE on `public`; PUBLIC had no CREATE/CONNECT/CREATE/TEMPORARY in the test database; no public-sequence privileges were emitted for enumerated Workspace roles; and three loaded SECURITY DEFINER functions had PUBLIC EXECUTE=false with the observed exact effective Workspace grantees recorded in the RUNTIME-WRITE-01 review document.
- Commit `8301f0fa1e885b08f3858abf0ddb88753d2df607` reconciles the detailed #1386 job-log findings and coverage limits in that review document. Its exact-head CI is pending and must be checked before calling this documentation commit verified.

**Evidence boundary:** #1386 is a read-only synthetic catalog diagnostic limited to the enumerated Workspace-key roles, public-schema sequences, and public-schema SECURITY DEFINER routines loaded in this harness. It is not a recursive global role-membership audit, does not cover every NOLOGIN identity or non-public schema, does not inventory external credentials, and does not prove command-level API/service mediation. No grants were changed.

**RUNTIME-WRITE-01 remains HIGH / OPEN.** Per-command authorization mapping, complete privileged-identity review, and machine-enforced allowlist remain outstanding. RF-01, LIFECYCLE-ACTOR-01, and WS-ISO-01 production verifier remain CRITICAL / OPEN / BLOCKING. G17-H04 remains HIGH / OPEN; G-16 remains DESIGN ONLY / NOT APPROVED; G-26 migration/upgrade/recovery evidence remains a mandatory Phase 3 entry gate.

**Gate unchanged:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. PR #15 remains Open/Draft/Unmerged and targets `supervisor/phase2-independent-review-2026-12-03`; no change to `main`, no merge, and no production enablement.

## Runtime command-authority mapping — 2026-12-15

- Repository structure was inspected at the current implementation branch: `backend/`, `frontend/`, `tests/`, `scripts/`, and `deployment/` contain only `.gitkeep`. There is no executable API/service implementation to trace; `API.md` is documentation only.
- Added `docs/phase2/RUNTIME_WRITE_01_COMMAND_AUTHORITY_MAP_2026-12-15.md` in commit `c097248abbf623d9f9b74b6483c632791f52e218`. It maps all 18 observed table-level Runtime write surfaces and the three column-level UPDATE fields to candidate domain intent, explicitly marking each **UNMAPPED / NOT APPROVED** because command handlers, verified actor binding, object-level authorization, transaction paths and regression tests are absent.
- This is a conservative evidence map, not a decision to revoke or approve grants. No ACL, schema, runtime behavior, or production setting was changed. Do not remove existing grants solely from this inventory; equally, do not treat them as approved product authority.
- Exact-head CI for commit `c097248abbf623d9f9b74b6483c632791f52e218` is pending and must be checked before calling the new map verified.

**RUNTIME-WRITE-01 remains HIGH / OPEN.** Runtime command/API mediation is NOT IMPLEMENTED / NOT VERIFIED in this repository snapshot. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## SEC-10 fixture-scope reconciliation — 2026-12-15

- Review of the exact #1386 job log found that `workspace_privilege_hardening_tests.sql` runs in the isolated `receipt_test` database. That fixture loads base Workspace, activation/governance and receipt drafts, but not the counselor principal/RLS drafts. Its SEC-10 “no RLS” result is therefore an expected negative control for that receipt-specific fixture, not a claim that the separate counselor-isolation harness lacks RLS.
- The same #1386 job log separately shows the counselor-isolation harness passing ISO-RLS-03 and G17-RLS-A/B for the tested source families, as well as no-principal fail-closed cases. These are synthetic harness results only; they do not prove production verifier or API-level authorization.
- Updated `docs/phase2/workspace/tests/workspace_privilege_hardening_tests.sql` in commit `dd3c338b4bdc718cff76819e222881f7a713bb74` to state the fixture boundary explicitly and avoid misleading readers into treating SEC-10 as an end-state claim. Exact-head CI is pending.
- The receipt-specific fixture still does not run the counselor RLS drafts together with receipt consume functions. Combined-fixture integration remains a potential coverage improvement; do not infer it from the two separate passing harnesses.

**Gate unchanged:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## SECURITY DEFINER hardening and exact-head CI reconciliation — 2026-12-15

- The initial search_path hardening commits `c381c03`, `619d389`, `5fefb8e`, `a2df8da`, and `f218e0b` had exact-head CI failures #1393–#1397 in the Governance proof receipts step. Job logs identified the root cause as a malformed dollar-quote opener in `receipt_00_canonical_payload_draft.sql` (`AS $` instead of a matching delimiter). This was corrected with named delimiters `$canonical$` and `$digest$` in commit `bdcf1818e4f11bdefdbc29f4cb8713021502b814`; no test was weakened.
- Exact-head Actions run **#1398** (ID `49458459979`) on `bdcf1818e4f11bdefdbc29f4cb8713021502b814` completed **SUCCESS**, 34/34. Its job log explicitly records:
  - SEC-02c: no SECURITY DEFINER function carries `public` on `search_path`;
  - SEC-07b: receipt consume has exact NOLOGIN definer, adapter-only EXECUTE, no adapter table access, verifier INSERT-only;
  - receipt freshness RC-FRESH-01..04 passed.
- The receipt/governance definer functions and canonical helpers now pin `pg_catalog,pg_temp`; custom helper references are schema-qualified. SEC-02c is now a hard failure if a public SECURITY DEFINER function reintroduces `public` on its path.
- Commit `dd132fa9022bacb640fd4fd1634058a64c2cd856` reconciles the verified hardening in `docs/phase2/RUNTIME_WRITE_01_EFFECTIVE_GRANT_REVIEW_2026-12-15.md`. Its exact-head CI is pending.
- Commit `d9184ab159465ef421bb363f21a183f2e48c5e03` (SEC-02b commentary reconciliation) has Actions run **#1399** in progress; it is documentation-only. Its final status must be checked before declaring that commit verified.

**RUNTIME-WRITE-01 remains HIGH / OPEN.** The narrow SECURITY DEFINER search-path debt is closed in the synthetic tested routines, but the Runtime authority map remains unmapped/not approved; API/service command mediation is absent; the complete privileged identity inventory and production principal trust remain open.

**Gate unchanged:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. PR #15 remains Draft and unmerged; no change to `main`.

## Supervisor review addendum — exact-head reconciliation (2026-12-15)

- Added the independent `SUPERVISOR_REVIEW.md` addendum for RUNTIME-WRITE-01 and SECURITY DEFINER hardening in commit `d9edfed7573cfe193b2624306cfb0c6351828fa5`. It records the current 18 table-level Runtime write surfaces, three column-level UPDATE fields, no executable backend/frontend, the narrow #1398 hardening result, and all remaining blockers. Exact-head Actions run #1402 is in progress.
- Actions run #1399 (ID `49458541772`) on documentation commit `d9184ab159465ef421bb363f21a183f2e48c5e03` completed SUCCESS, 34/34.
- Actions run #1400 (ID `49458876175`) on `dd132fa9022bacb640fd4fd1634058a64c2cd856` and #1401 (ID `49458898810`) on `7c37bf3c9a7c9ed1ca005a580c341bf1eb3970e1` remain in progress at last observation; no failed step was reported.
- Actions run #1402 (ID `49459001555`) tests the Supervisor Review addendum commit `d9edfed7573cfe193b2624306cfb0c6351828fa5`; it is in progress at last observation with no failed step reported.

**Current review gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. PR #15 remains Open/Draft/Unmerged; no change to `main`.


## Exact-head CI reconciliation — RUNTIME-WRITE-01 / SECURITY DEFINER review (2026-12-15)

The four previously pending Actions runs were polled to completion and independently matched to their exact head commits:

- Actions run **#1400** (ID `49458876175`) on `dd132fa9022bacb640fd4fd1634058a64c2cd856`: **SUCCESS**, 34/34 workflow steps.
- Actions run **#1401** (ID `49458898810`) on `7c37bf3c9a7c9ed1ca005a580c341bf1eb3970e1`: **SUCCESS**, 34/34 workflow steps.
- Actions run **#1402** (ID `49459001555`) on `d9edfed7573cfe193b2624306cfb0c6351828fa5`: **SUCCESS**, 34/34 workflow steps.
- Actions run **#1403** (ID `49459104444`) on `c2c4b515322d7e56ec95dc60139fcbcb5db7fbd1`: **SUCCESS**, 34/34 workflow steps.

No failures were reported in these four runs. This verifies the exact tested workflow at each listed commit; it does not convert the RUNTIME-WRITE-01 command map into approved authority and does not close any Critical or High blocker.

**Current repository snapshot caveat:** the top-level summary of this file still contains an older 2026-12-12 snapshot and earlier pending-run wording. This appended reconciliation is the newer exact-head evidence. Future readers must use the dated addenda and actual GitHub refs rather than treating the opening snapshot as the latest state.

**Disposition unchanged:** RUNTIME-WRITE-01 HIGH/OPEN; RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 CRITICAL/OPEN/BLOCKING; G17-H04 HIGH/OPEN; G-16 DESIGN ONLY/NOT APPROVED; G-26 migration/upgrade/recovery gate outstanding. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. PR #15 remains Open/Draft/Unmerged on the implementation branch, based on the supervisor review branch; no merge, rebase, retarget, force-push or `main` modification.


## Exact-head continuation — privileged SECURITY DEFINER boundary hardening (2026-12-15)

### Findings discovered and disposition

- **HIGH — transfer-state oracle:** `assert_student_not_frozen(uuid)` was a SECURITY DEFINER helper with PUBLIC EXECUTE. An application DB role could pass an arbitrary student UUID and distinguish frozen state, transfer case ID, and source generation through the exception, outside counselor RLS. This was an object-level information disclosure, not a write bypass.
- **MEDIUM — retention/legal-hold oracle:** `assert_destructive_disposition_allowed(text,uuid,text)` was a SECURITY DEFINER policy gate with default PUBLIC EXECUTE. It could distinguish arbitrary entity existence, active legal hold, and retention-policy state. No destructive-disposition command is implemented or authorized in Phase 2, so no application caller needs this function.
- No table DML grants were expanded or revoked by this remediation. Only function execution boundaries and the transfer trigger's execution identity were changed.

### Remediation

- `student_write_barrier()` is now SECURITY DEFINER, owned by the dedicated NOLOGIN `freeze_owner`, with `search_path=pg_catalog,pg_temp`.
- `assert_student_not_frozen(uuid)` and `resolve_student_for_barrier(text,uuid)` have PUBLIC EXECUTE revoked. The assertion helper is executable by `freeze_owner`; the resolver is executable only by `freeze_owner` and `function_owner` (the latter is required by the SECURITY DEFINER RLS predicate `iso_principal_may_reach`).
- `freeze_owner` receives only the SELECT/EXECUTE needed to resolve direct and indirect student ownership and evaluate the freeze barrier. Runtime/Worker/Exporter and their login roles cannot execute or assume the freeze owner.
- `assert_destructive_disposition_allowed(text,uuid,text)` now has PUBLIC EXECUTE revoked and remains private to its NOLOGIN Function Owner. Application roles cannot execute or assume that owner.
- No application command or production authority was added. The existing trigger still blocks Runtime and SECURITY DEFINER command writes while a freeze is active.

### Exact-head GitHub Actions evidence

- Run **#1404** (ID `49621881311`) on `d3ced0df8afa215fdf991f3877cb8761afe3a183`: SUCCESS, 34/34.
- Run **#1405** (ID `49622090154`) on `c3ffeaa4451d91c1a7dfeda4b1c923408ade3b19`: SUCCESS, 34/34; non-public schema/sequence/function privilege inventory diagnostic added.
- Intermediate runs **#1406–#1409** failed in the Workspace Saga inbox step with `permission denied for function assert_student_not_frozen`. The exact #1406 log showed the trigger was still executing as the invoker after PUBLIC EXECUTE had been revoked. This was a real integration failure in the partial remediation, not a test issue; no assertion was weakened.
- Run **#1410** (ID `49622926960`) on `01d4eeff4a4827f6a1e56a94309e3337fb4192db`: SUCCESS, 34/34, after converting the trigger function to pinned SECURITY DEFINER execution.
- Run **#1411** (ID `49623050532`) on `038fd3318a6446c4a888823af06b20d72ad2fc9f`: SUCCESS, 34/34, after granting the private resolver to `function_owner` for the RLS predicate.
- Run **#1412** (ID `49623078529`) on `eca08204c912b6f2cf86d1201a4f8f3dc149bebb`: SUCCESS, 34/34; direct Runtime invocation of the barrier assertion and resolver is denied.
- Run **#1413** (ID `49623104240`) on `5d22176a24ce897a29a4a6ca3fd10bd2fbf5a7e5`: SUCCESS, 34/34.
- Run **#1414** (ID `49623328850`) on `d854cababcaceee989b7a3dfdf0f77864e2b06d8`: SUCCESS, 34/34, after the retention gate PUBLIC revoke.
- Run **#1415** (ID `49623364405`) on `6b2bd0dfb17ff98024943cf24a5c5fe63b787d20`: SUCCESS, 34/34.
- Run **#1416** (ID `49623944720`) on `c68d1e5e96a8c063573534ee1dc7c910eaccd018`: SUCCESS, 34/34. Its log explicitly reports PASS FRZ-ACL-01..03: the trigger is pinned under freeze_owner and helper functions are private from application roles.
- Run **#1417** (ID `49623957417`) on `14c778b062fd293f3f5f38034689e4f68831ae99`: SUCCESS, 34/34. Its log explicitly reports PASS OPS-65: the destructive-disposition gate is not publicly or application-executable.
- Run **#1418** (ID `49624038128`) on `8312f0a1079825c4c4de67861bf3dd53223e2d75`: SUCCESS, 34/34, including the additional negative check that application roles cannot indirectly assume Function Owner.

### Evidence boundary and remaining gate

These results close the two identified PUBLIC function-execution exposures within the tested synthetic SQL fixtures. They do not prove production identity authenticity, full API/service mediation, or all privileged-identity paths. The transfer trigger's SECURITY DEFINER owner is a deliberately narrow privileged identity and remains subject to Platform Security review.

RUNTIME-WRITE-01 remains HIGH/OPEN because the 18 table-level Runtime write surfaces and three column-level UPDATE fields remain unmapped to implemented, approved API/service commands. RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 production verifier remain CRITICAL/OPEN/BLOCKING; G17-H04 and G-26 remain open; G-16 remains DESIGN ONLY/NOT APPROVED.

**Gate unchanged:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. PR #15 remains Open/Draft/Unmerged; no merge, rebase, retarget, force-push or `main` modification.


## Product Owner decision — G-26 migration framework (2026-12-15)

The Product Owner approved **Alembic** as the database migration framework for the PostgreSQL/SQLAlchemy stack. The decision is recorded in `DECISION_LOG.md` and reconciled with `docs/phase2/MIGRATION_G26_ACCEPTANCE_CONTRACT.md`.

**Decision boundary:** framework selection is resolved; migration implementation is not. WS-MIG-01 remains a mandatory **first Phase 3 entry task**, not a Phase 2 exit deliverable. This approval does not authorize running migrations, changing schema/roles/grants, deployment, or real data.

G-26 must provide a pinned Alembic/SQLAlchemy compatibility matrix; immutable ordered revisions; clean-install and data-preserving existing-baseline upgrade; database-level serialization against concurrent runners; interruption, DDL-failure and recovery tests; post-migration catalog equivalence for constraints/indexes/triggers/RLS/grants/role membership/SECURITY DEFINER/tenant boundaries; representative lock/table-rewrite/WAL measurements; explicit per-revision downgrade or forward-fix policy; and strict separation from application identities. Exact-head PostgreSQL CI and independent Supervisor review are required. Operations and Platform Security approvals remain separate rollout gates.

At the decision baseline, PR #15 head `7e1d18297ff1f1d241db98bdea735e08aba5b714` had exact-head push Actions run **#1419** completed SUCCESS (34/34). This is pre-documentation-update evidence only; the commits recording this decision require their own exact-head CI. No implementation or production migration is claimed.


## 2026-12-15 — G17-H05 exact-head closure boundary

Actions run #1424 passed on exact PR #15 head `85f0197e49245f6d3a4a0a3c1dd132e864834d68` (PostgreSQL draft workflow, 34/34 steps). The current Workspace role bootstrap revokes ordinary application DML on `activities` and `assignments`; the role test checks table-level DML and per-column INSERT/UPDATE across Runtime/Worker/Exporter group and login identities plus Function Owner for the 11 protected tables. G17-H05 is therefore closed **only as synthetic draft database-role containment**. G17-H04's event ledger/authorized command path remains HIGH/OPEN; LIFECYCLE-ACTOR-01 and RF-01 remain CRITICAL/OPEN/BLOCKING; RUNTIME-WRITE-01 remains HIGH/OPEN (18 table-level Runtime write surfaces and three column UPDATE fields remain unmapped to approved commands). No production enablement or grants; D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


# CURRENT PROJECT STATE — PHASE 2 (Supervisor reconciliation 2026-12-15; exact-head Actions #1426)

## Verified GitHub delivery state
- PR #15 is Open / Draft / Unmerged. Head branch: `implementation/phase2-supervisor-remediation-2026-12-04`; base: `supervisor/phase2-independent-review-2026-12-03`. No merge, retarget, rebase, force-push or `main` update was performed.
- Latest reviewed head before this reconciliation: `f63e6d079e8c798512fa812ee5ebcc3c66aa6d02`.
- GitHub Actions run #1426 (ID `49628488404`) completed **SUCCESS** on that exact head; the PostgreSQL draft job and all returned workflow steps completed successfully. This verifies only the wired synthetic draft test suite, not production readiness or the open findings below.

## Current independent finding disposition
- **RF-01 — CRITICAL / OPEN / BLOCKING:** PO direction is online authoritative ownership validation for every protected read. Platform Security protocol approval, principal/proof binding, serialization and complete mediation across API, storage, signed URLs, exports, notifications, workers, caches and support paths remain unverified or unimplemented in this repository.
- **LIFECYCLE-ACTOR-01 — CRITICAL / OPEN / BLOCKING:** lifecycle actor identity is not yet bound to a verified principal with responsible-counselor/object scope, revocation-safe authorization and authorization-before-replay. Keep lifecycle execution NOLOGIN synthetic-only.
- **G17-H04 — HIGH / OPEN:** Assignment/Activity append-only event ledger and atomic verified-principal commands remain blueprint-only. Product transition policy is not an implemented event model.
- **RUNTIME-WRITE-01 — HIGH / OPEN:** the current catalog review records 18 Runtime table-level write surfaces and three column-level UPDATE fields needing per-command actor/object/tenant authorization mapping. Do not remove or expand grants without an evidence-backed command contract and regression coverage.
- **G17-M01 — MEDIUM / OPEN:** five-family Progress actor provenance is incomplete; unknown actors must remain NULL, not inferred.
- **G-16 — DESIGN ONLY / NOT APPROVED:** no G-16 schema/API/runtime implementation or executable G-16 acceptance suite; transfer security co-approval and trusted-principal/read-fence dependencies remain open.
- **WS-MIG-01:** Alembic is selected by PO and recorded in `DECISION_LOG.md`; migration implementation remains deferred and is a mandatory first Phase 3 entry gate, not a Phase 2 completion claim.

## Gate and restrictions
- **Phase 2: NOT READY. Phase 3: NOT AUTHORIZED. D-014: synthetic-only.**
- Keep PR #15 Open / Draft / Unmerged; do not merge or update `main`.
- No production grants, trusted production key/verifier, migration, deployment, lifecycle writes or real student/customer data are authorized.
- A green exact-head CI run is necessary evidence for the wired draft tests only; it does not close RF-01, LIFECYCLE-ACTOR-01, G17-H04, RUNTIME-WRITE-01, G17-M01 or G-16.


## 2026-12-17 — exact-head CI #1427 and G17-H04 PO decision brief

- Actions run #1427 (ID `49634035717`) completed **SUCCESS** on exact commit `f89b82cb2a56a743e067968bc6ac1bd01fbd4ce8`; the PostgreSQL draft job completed successfully.
- Added `docs/phase2/G17_H04_PRODUCT_OWNER_DECISION_BRIEF_2026-12-17.md` at commit `7d1b67ee05c43cb1f2865f4944b43c4e52e62883`. It isolates four unresolved Product Owner decisions: reason representation, correction authority, meaning of Assignment `reviewed`, and due-date change authority/history.
- The brief records recommendations as recommendations only; no Product Owner option has been selected. Existing approved G-17 actor/from/to policy is unchanged.
- The new brief commit is later than run #1427 and therefore has **no exact-head CI claim yet**; its own push-triggered run must complete before recording verification.
- G17-H04 remains HIGH/OPEN. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING. RUNTIME-WRITE-01 remains HIGH/OPEN. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-17 — G17-M01 per-family decision matrix

- Added `docs/phase2/G17_M01_FIVE_FAMILY_PRODUCT_OWNER_DECISION_MATRIX_2026-12-17.md` at commit `d9d1c10e7e59b089ab6d96224a4af61e03cfa768`.
- The matrix preserves already approved G17-PO-01 Option A (event-specific provenance roles) and G17-PO-04 safe baseline; it does not re-open those decisions.
- It separates unresolved actor semantics for StudySession, TestAttempt, ExamResult, Review and ClassSessionAttendance, and explicitly treats correction, transfer visibility, historical backfill and external/Worker-originated writes as separate decisions.
- Recommendations are non-binding. No source-family actor, correction policy, schema, API, grant or write path is selected or enabled. If undecided, source actor remains NULL and application DML remains denied.
- This commit is later than Actions #1429's tested head and requires its own exact-head CI before verification can be claimed.
- G17-M01 remains MEDIUM/OPEN; G17-H04 HIGH/OPEN; RF-01 and LIFECYCLE-ACTOR-01 CRITICAL/OPEN/BLOCKING; RUNTIME-WRITE-01 HIGH/OPEN. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-17 — CURRICULUM-OWNERSHIP-01 supervisor finding

- Added `docs/phase2/CURRICULUM_OWNERSHIP_RUNTIME_WRITE_FINDING_2026-12-17.md` at commit `241ea3f7bfb62d855b5a14bd6d9e2762cac8f656`.
- Independent source review found that `subjects` carries a source_kind discriminator, while `chapters` and `topics` have only parent FKs; Runtime receives broad INSERT/UPDATE grants on all three.
- The curriculum test file explicitly excludes platform-vs-Workspace ownership, licensing and cross-Workspace custom-curriculum isolation. The domain contract requires Platform reference immutability but remains DRAFT / NOT APPROVED; WS-DOM-05 is open.
- Classified CURRICULUM-OWNERSHIP-01 as HIGH / OPEN within RUNTIME-WRITE-01. No ACL/schema change was made. Supervisor recommendation is interim Runtime write denial on subjects/chapters/topics until ownership and command semantics are approved and enforced; this is not a PO decision.
- Latest exact-head CI is required for this documentation commit. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.


## 2026-12-17 — PROGRAM-PLAN-AUTHORITY-01 independent review

- Added `docs/phase2/PROGRAM_PLAN_AUTHORITY_FINDING_2026-12-17.md` at commit `778b6bbf98070f599c087de11e3f8bceab5fad79`.
- Reviewed the exact schema, Runtime role bootstrap, privilege tests and Workspace test-directory inventory. The ProgramTemplate/ProgramVersion/StudentPlan/StudentPlanVersion schema exists, but authority and test coverage are incomplete.
- Runtime retains broad table-level UPDATE on `program_templates` and `program_versions`; Runtime INSERT on `student_plan_versions` includes caller-supplied `created_by_membership_id` and `approved_by_membership_id` without a demonstrated verified-principal binding. The dedicated Workspace test directory has no program/template/student-plan-specific test file.
- The shared published-version trigger protects already-published rows from later mutation but does not implement actor authorization, publication command semantics, or a full audit/concurrency contract.
- Classified PROGRAM-PLAN-AUTHORITY-01 as HIGH/OPEN under RUNTIME-WRITE-01. No schema/ACL change was made; this is a design/evidence finding, not a production exploit claim.
- Actions run #1433 (ID `50007084840`) completed SUCCESS (34/34) on exact prior head `46e674a54067637e74f2bf6950cfbbd2b2dd072d`. It predates the finding document commit and does not test the new finding's missing assertions; exact-head CI is required for the new head.
- RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.


### Scope clarification — PROGRAM-PLAN-AUTHORITY-01 (2026-12-17)

D-012 / Q-013 already resolve MVP ProgramTemplate/ProgramVersion ownership as tenant/Workspace-only; Platform/shared templates are outside MVP. The finding does not reopen that PO decision. The remaining gap is enforcement and tests proving Workspace-local template/version isolation and authorized writes, plus StudentPlan responsible-counselor and verified creator/approver provenance. The finding document now clarifies this boundary. No schema/ACL changes.


## 2026-12-17 — CI #1442 documentation consistency failure and correction

- Actions run #1442 (ID `50008301464`) ran on exact head `dca15c9b14f028f7a801b512588cc6351f1bf58d` and completed FAILURE.
- All preceding PostgreSQL draft-test and security/role checks completed; the sole failed step was `Unresolved-item register consistency` (REG-02 and REG-08).
- Root cause: the new `PROGRAM-PLAN-AUTHORITY-01` item had an empty `options` array (the checker treats empty arrays as missing) and had not yet been added to the Markdown classification table.
- Corrected the machine register with a non-empty N/A entry (no new PO decision requested) and added the matching Markdown classification row. Corrections committed at `f0fda7a0b5092395574a2434217dbfcf7f139e34` and `8032c4844933e7d0d32822a0ee51831d430e3478`.
- This is a documentation consistency failure, not a PostgreSQL schema/privilege regression. A new exact-head Actions run is required; do not treat the corrected head as CI-verified until it completes successfully.
- D-014 synthetic-only; PR #15 remains Draft/unmerged. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-17 — PRIVATE-DATA-ACCESS-01

- Added `docs/phase2/PRIVATE_DATA_ACCESS_REVIEW_2026-12-17.md` at commit `89a6acfa1ce3c62047b157a668938b63b8ba39b1`.
- Reviewed private_file_objects schema/ACL/tests, student-scoped RLS, principal-assertion negative tests, notification recipient/immutability tests, Exporter denial, transfer freeze and retention/API contracts.
- Positive draft controls: private file metadata is student-scoped under test-key RLS; Runtime has SELECT but no file metadata DML; Worker/Exporter/Function Owner have no file metadata DML; Exporter has no base-table access; notifications have insert-time recipient validation and remain non-writable to application identities.
- Open access-path gap: no backend, object-storage adapter, ingestion/scanning pipeline, KMS integration, signed-URL issuer/download gateway, export service or notification delivery worker exists. Existing DB tests cannot prove authorization at byte download/export/delivery time or immediate invalidation of already-issued URLs after revocation/transfer.
- PRIVATE-DATA-ACCESS-01 classified HIGH/OPEN under RF-01. Recommendation: preserve deny-by-default grants; prefer a download gateway that revalidates verified principal and current Control Plane ownership generation on every request. Any pre-signed URL model requires an explicitly bounded and approved residual exposure window.
- OPS-NOTIF-DELIVERY remains OPEN. RF-01 remains CRITICAL/OPEN/BLOCKING. D-014 synthetic-only. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-17 — NOTIFICATION-RECIPIENT-READ-01

- Added `docs/phase2/NOTIFICATION_RECIPIENT_READ_FINDING_2026-12-17.md` at commit `9126cb97a13ad13dda2bb35420d622da08a72b4d`.
- Finding: generic counselor RLS scopes `in_app_notifications` by subject student, not by `recipient_platform_user_id`. A counselor may therefore read another recipient's notification about a student in their own caseload. Existing RLS tests only cover a notification about another counselor's student and miss same-student/different-recipient access.
- `notification_preferences` is not student-scoped, Runtime has SELECT, and no self-only RLS read policy is present in the reviewed draft.
- Classified NOTIFICATION-RECIPIENT-READ-01 as HIGH/OPEN under RF-01. Machine-readable and Markdown registers updated; exact-head CI required.
- No RLS/grant/schema change made. Keep notification reads/delivery fail-closed; D-014 synthetic-only; RF-01 CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


---

# CURRENT PROJECT STATE — PHASE 2 (verified 2026-12-17; exact-head Actions #1454)

## Superseding verification snapshot

This section supersedes earlier statements in this file that identify Actions #1358 as the latest exact-head CI evidence.

- PR #15 remains **OPEN / DRAFT / UNMERGED**.
- Head branch: `implementation/phase2-supervisor-remediation-2026-12-04`.
- Exact reviewed head: `cdc087946009ed98ce068f75ea43cb54950fd6a8`.
- Base branch: `supervisor/phase2-independent-review-2026-12-03`, base SHA `421b4f04e6a3478d735af094d13f21ba322384d1`; this is not `main`.
- Actions run #1454 (ID `50009957580`) completed **SUCCESS** on the exact head above. The `postgres-draft-tests` job completed successfully; all returned workflow/test and cleanup steps passed. This is draft PostgreSQL 16 regression evidence only.
- The CI workflow does not execute every proposed acceptance case and does not establish production authorization, application/API behavior, complete tenant authorization, or phase readiness.

## Findings confirmed open at this head

- **RF-01 — CRITICAL / OPEN / BLOCKING:** authoritative online ownership/read fencing, trusted principal binding, serialization and complete mediation of every protected read path remain unproven.
- **LIFECYCLE-ACTOR-01 — CRITICAL / OPEN / BLOCKING:** actor/principal binding, object-level lifecycle authority and authorization-before-replay remain unresolved; lifecycle execution stays NOLOGIN synthetic-only.
- **WS-ISO-01 / production principal trust — CRITICAL / OPEN / BLOCKING:** production verifier, key lifecycle and trusted deployment separation remain unapproved.
- **NOTIFICATION-RECIPIENT-READ-01 — HIGH / OPEN:** generic counselor RLS scopes notifications by subject student, not by recipient Platform User; same-student/different-recipient confidentiality is untested. Runtime SELECT on notification preferences exists without a self-only read policy. No schema/RLS/grant remediation is included in this finding commit.
- **PRIVATE-DATA-ACCESS-01 — HIGH / OPEN:** metadata controls do not establish safe byte-download, signed-URL, export or delivery-time authorization; the corresponding application services are absent.
- **RUNTIME-WRITE-01 — HIGH / OPEN:** remaining Runtime write grants require per-command actor/object/tenant authorization mapping and regression evidence.
- **G17-H04 — HIGH / OPEN:** append-only Assignment/Activity lifecycle event ledger and atomic verified-principal commands remain unimplemented.
- **G17-M01 — MEDIUM / OPEN:** five-family Progress actor provenance remains incomplete; unknown actor stays NULL.
- **G-16 — DESIGN ONLY / NOT APPROVED:** no schema/runtime implementation or executable G-16 acceptance suite.
- **WS-MIG-01 / Alembic:** selected by the Product Owner, deferred as a mandatory Phase 3 entry gate; no migration execution or deployment is authorized.

## Notification recipient read review

The independent finding is recorded in `docs/phase2/NOTIFICATION_RECIPIENT_READ_FINDING_2026-12-17.md` and the unresolved-item register. The current RLS generator applies the same student-reachability predicate to all student-scoped rows; it does not bind `in_app_notifications.recipient_platform_user_id` to the Platform User of the verified principal. `notification_preferences` is outside the student-scoped RLS generator and has no self-only read policy in the reviewed draft, while Runtime retains SELECT. Existing isolation tests cover a different counselor's student, not two recipients of the same student.

Required closure evidence: recipient-bound restrictive RLS (or Runtime SELECT revocation until safe binding exists), self-only preference reads (or SELECT revocation), same-student/different-recipient positive and negative tests, Workspace-level notification denial absent an explicit recipient rule, and exact-head CI plus independent review. Notification delivery must separately reauthorize current recipient authority and ownership generation at delivery time.

## Gate and restrictions

- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**.
- D-014 synthetic-only remains mandatory; no real student/customer data.
- Keep PR #15 Open / Draft / Unmerged. Do not merge, retarget, rebase, force-push or modify `main`.
- No production verifier/key material, grants, Runtime/Worker/Exporter write enablement, protected read enablement, migrations or deployment.
- A green run #1454 does not close any of the findings above.


## 2026-12-17 — Additional independent finding: AUDIT-ACTOR-ATTRIBUTION-01

The reviewed Workspace role bootstrap grants Runtime direct INSERT on `audit_events`. The table's `actor_membership_id` is nullable and caller-supplied; the append-only trigger prevents UPDATE/DELETE but does not bind INSERT attribution to the verified principal. The reviewed RLS generator does not include `audit_events` in the student-scoped policy catalog. No trusted audit command or INSERT-time principal-binding guard is demonstrated.

- **AUDIT-ACTOR-ATTRIBUTION-01 — HIGH / OPEN.**
- Required containment: revoke direct Runtime INSERT until a verified-principal audit command exists, or implement a narrowly scoped trusted command deriving actor identity internally, with target-scope validation and negative/atomicity/concurrency tests.
- No ACL/schema change made. This is a draft authorization/provenance gap; no production exposure is claimed.
- Finding document: `docs/phase2/AUDIT_ACTOR_ATTRIBUTION_FINDING_2026-12-17.md`; recorded in `docs/phase2/unresolved_items.json` and `docs/phase2/UNRESOLVED_ITEM_REGISTER.md`.
- Platform Security approval remains required for the trusted actor boundary. No new Product Owner choice is required.

## CI follow-up

Actions run #1455 (ID `50013753940`) was observed in progress on exact SHA `542be56271c4fe6c85e6016141edad17879e78f5`; it does not validate subsequent documentation commits. A new exact-head run is required for the current PR head after the audit finding/register/state documentation commits.


## 2026-12-17 — exact-head CI #1460 and unresolved-register reconciliation

- Corrected the human-readable classification table to include `AUDIT-ACTOR-ATTRIBUTION-01`, matching the machine-readable register. The introductory count was reconciled to **24 of 41** items for which code can resolve at least part of the work.
- Manual comparison of the 41 JSON items against the Markdown classification table found 41 rows, zero missing rows, zero extra rows, zero classification mismatches, and zero missing required JSON fields.
- GitHub Actions run #1460 (ID `50017407468`) completed **SUCCESS** on exact head `529ded6430f3fd754ef336ac1142f64fcdbcbb63`. All 34 workflow steps completed successfully, including the unresolved-register consistency check and secret-history scan. This remains synthetic PostgreSQL draft-test evidence only; it does not resolve any security finding or authorize production use.
- The correction was documentation-only. No SQL, schema, RLS, grants, application code, production verifier, key material, migration or deployment changed.
- PR #15 remains Open / Draft / Unmerged. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL / OPEN / BLOCKING; WS-ISO-01 production principal trust remains CRITICAL / OPEN / BLOCKING; AUDIT-ACTOR-ATTRIBUTION-01 and NOTIFICATION-RECIPIENT-READ-01 remain HIGH / OPEN. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-17 — exact-head CI #1461

- GitHub Actions run #1461 (ID `50017994976`) completed **SUCCESS** on exact PR head `acfbd74e3c730c73b1bd1463a3d17b9a09d22cff`; all 34 workflow steps completed successfully.
- The run validates the documentation-only PROJECT_STATE reconciliation commit after CI #1460. It is synthetic PostgreSQL draft-test evidence, not production implementation or security approval.
- PR #15 remains Open / Draft / Unmerged. No SQL, RLS, grants, application code, production verifier, key material, migration or deployment changed in this step.
- Independent read-scope review reconfirmed NOTIFICATION-RECIPIENT-READ-01: Runtime has SELECT on notifications and preferences; notifications are student-scoped but not recipient-scoped; preferences have no self-only row policy. The existing HIGH finding remains accurate and OPEN. Guardian links and permissions are included in student-scope enforcement; no separate omission finding is raised from this check.
- RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL / OPEN / BLOCKING; WS-ISO-01 production principal trust remains CRITICAL / OPEN / BLOCKING; AUDIT-ACTOR-ATTRIBUTION-01 and NOTIFICATION-RECIPIENT-READ-01 remain HIGH / OPEN. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-17 — exact-head CI #50039670062 and protected-access path follow-up

- PR #15 was re-read from GitHub: **Open / Draft / Unmerged**. Exact head: `78ab3dd04a02eed7cd923c691c582024d5193d41`. Base SHA: `421b4f04e6a3478d735af094d13f21ba322384d1`.
- GitHub Actions run **#50039670062** completed **SUCCESS** on that exact head (push event; job `postgres-draft-tests`; all 34 steps succeeded). This supersedes the earlier recorded #1461 result for the parent commit. It verifies only the wired synthetic PostgreSQL draft suites and repository checks; it does not close any unresolved finding or prove absent application services.
- Repository tree inspection confirms `backend/`, `frontend/`, `tests/` and `deployment/` contain only `.gitkeep` at this head. There is no executable API, storage adapter, ingestion/scanning service, signed-URL issuer, download gateway, export service, cache/search implementation or notification delivery worker in the reviewed tree.
- The role bootstrap continues to deny Exporter base-table access; Worker has only notification-table SELECT grants; Runtime file metadata writes and notification/preference writes remain revoked. These are appropriate draft containment measures, not proof of end-to-end authorization.
- **PRIVATE-DATA-ACCESS-01 — HIGH / OPEN** remains under RF-01: no byte-serving, export-artifact or delivery-time authorization path exists; previously issued bearer URLs/artifacts and queued payloads have no implemented immediate-revocation proof.
- **NOTIFICATION-RECIPIENT-READ-01 — HIGH / OPEN** remains: notification RLS is subject-student scoped but not recipient-user scoped; notification preferences lack self-only read enforcement while Runtime has SELECT.
- **AUDIT-ACTOR-ATTRIBUTION-01 — HIGH / OPEN** remains: Runtime direct INSERT into audit_events accepts caller-supplied nullable actor attribution without verified-principal binding.
- **PROGRAM-PLAN-AUTHORITY-01 — HIGH / OPEN** and **CURRICULUM-OWNERSHIP-01 — HIGH / OPEN** remain under RUNTIME-WRITE-01; broad Runtime write grants and caller-supplied creator/approver identities lack complete trusted command and regression evidence. Existing D-012/Q-013 tenant-only curriculum/template scope remains unchanged; no new PO decision is requested here.
- Critical blockers remain: RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 production principal trust. Phase 2 **NOT READY**; Phase 3 **NOT AUTHORIZED**; D-014 synthetic-only.
- No ACL, schema, RLS, application code, key material, migration, deployment, merge or main-branch change was made. This update is documentation-only.

## 2026-12-17 — G17-H04 Product Owner decisions supplement

The Product Owner confirmed four supplemental G17-H04 policy decisions, recorded in `docs/phase2/G17_H04_PRODUCT_OWNER_DECISIONS_SUPPLEMENT_2026-12-17.md` and `docs/phase2/unresolved_items.json`:

1. A controlled reason code is mandatory for applicable state changes; explanatory text is optional.
2. Student and currently responsible counselor are the permitted actor classes, subject to the existing exact per-transition actor matrix.
3. Corrections append a new event; the original event is never edited, deleted or overwritten. Correction authority remains unresolved.
4. A student's completion report is effective without prior counselor approval; the responsible counselor may review later.

These are policy decisions only. They do not authorize event SQL/schema, API/runtime writes, grants, production trust, migration, deployment or real data. The separate open questions in the original G17-H04 decision brief remain open, including correction authority, Assignment `reviewed` semantics and due-date edit authority/history. G17-H04 remains HIGH/OPEN; RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. PR #15 remains Open/Draft/Unmerged.


## 2026-12-17 — G17-H04 final Product Owner decision reconciliation

The Product Owner explicitly confirmed the consolidated G17-H04 decision set. The earlier four-item supplement remains valid and is extended by the following final decisions:

1. **Correction authority — B:** original event author or currently responsible counselor may append a corrective event. Mandatory controlled reason code and explicit reference to original event are required. Current verified identity and scope are rechecked at command time; original event is immutable.
2. **Assignment `reviewed` — B:** means the currently responsible counselor reviewed and confirmed actual performance of the reported activity; it does not certify quality, correctness, mastery or learning outcome.
3. **Due-date change — B:** student may request; only currently responsible counselor may approve and change the official due date. Request, rejection/approval and approved change history must preserve prior/new date, requester, decision-maker, timestamps and reason.
4. **Reason-code governance — A:** official controlled vocabulary is Platform-defined/managed; Workspace and counselor additions/edits are prohibited. Applicable code mandatory; explanatory text optional.

The original G17-H04 Product Owner policy questions are now DECIDED. This does not close G17-H04 implementation/security acceptance: trusted verified-principal command boundary, append-only event ledger, atomic projection update, due-date request/history implementation, code-catalogue specification, exhaustive PostgreSQL tests and independent review remain open. No schema/API/runtime write/grant/production trust/migration/deployment/real-data authorization. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; G17-H04 HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-17 — G17-M01 final Product Owner decision reconciliation

The Product Owner explicitly approved all nine G17-M01 policy decisions. Full record: `docs/phase2/G17_M01_PRODUCT_OWNER_DECISIONS_SUPPLEMENT_2026-12-17.md`.

- StudySession A3: student performer and authenticated recorder are separate roles.
- TestAttempt B1: student-only originator; counselor may view/analyze but cannot originate the attempt.
- ExamResult C4: no actor attribution or application writes in MVP.
- Review D3: student completion and counselor review are separate typed actions; existing Review status contract remains unchanged.
- ClassSessionAttendance E2: student self-check-in is a claim; separately authorized counselor/instructor verification is required for verified attendance.
- Corrections A: no correction path in MVP.
- Historical visibility A: preserve provenance in protected audited view; hide former counselor identity from destination counselor.
- Backfill A: never infer/backfill; unknown actor remains NULL.
- External/automated sources: prohibited in MVP. Later integrations only through separately approved authenticated APIs with distinct integration identity, narrow scope, source/evidence attribution and audit; direct database writes are prohibited.

Policy selection does not authorize schema/API/runtime DML, grants, production keys, migration, deployment, external integration enablement or real student/customer data. Per-family trusted command contracts, API authorization, protected reads, verifier-role implementation, abuse controls and tests remain open. RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 production principal trust remain open blockers. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. PR #15 remains Draft/unmerged.


## 2026-12-17 — LIFECYCLE-ACTOR-01 focused remediation contract

Added `docs/phase2/LIFECYCLE_ACTOR_BINDING_REMEDIATION_CONTRACT_2026-12-17.md` and reconciled `UNRESOLVED_ITEM_REGISTER.md` / `SUPERVISOR_REVIEW.md`. The current SQL draft's Archive command accepts caller-supplied actor membership and returns idempotency replay before Student-first locking/current authorization. Reactivation locks Student first but returns replay before current actor/target-counselor authorization. Both remain contained to NOLOGIN synthetic execution; the principal verifier remains synthetic-only. The new contract defines verified-principal actor derivation, current command/object authorization, Student-first serialization, authorization-before-replay, intent-bound idempotency, actor/executor separation and 26 proposed tests. Design-only; no SQL/API/schema/grant/migration/runtime change; proposed tests not run. LIFECYCLE-ACTOR-01 and RF-01 remain CRITICAL/OPEN/BLOCKING. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. Exact-head CI for the new documentation commits is NOT VERIFIED (no push run returned for supervisor review commit `5d6d64a8c752ef76fe80a1001dc5b71e2670f027`).


## 2026-12-17 — Existing lifecycle test coverage gap review

Added `docs/phase2/LIFECYCLE_ACTOR_BINDING_EXISTING_TEST_GAP_REVIEW_2026-12-17.md`. Static inspection confirms `workspace_lifecycle_containment_tests.sql` LCP-01..LCP-11 is an EXECUTE/role/SECURITY DEFINER containment suite: it proves ordinary app roles are denied and the NOLOGIN synthetic identity can enter command bodies, but it does not prove authenticated actor equality, student/object authorization, current authority, authorization-before-replay, transfer race safety or business-actor audit attribution. The inspected `workspace_operations_tests.sql` does not supply those missing Archive/Reactivation acceptance tests. Existing LCP suite remains valuable and must not be relabeled as actor-authorization coverage. LA-01..LA-26 remain proposed, not executable, not run, not passed. No SQL/API/schema/grant/migration/runtime change. LIFECYCLE-ACTOR-01 remains CRITICAL/OPEN/BLOCKING; RF-01 remains CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. Exact-head CI for current documentation commits remains pending/NOT VERIFIED.


## 2026-12-17 — RF-01 current-head independent Supervisor review

Added `docs/phase2/RF01_CURRENT_HEAD_SUPERVISOR_REVIEW_2026-12-17.md` after static inspection of the current Control Plane switch, outbox/inbox, Workspace read predicate/RLS, transfer freeze, Saga tests and recursive repository tree. Confirmed that the Control Plane ownership-generation switch and outbox event are atomic, and per-recipient Saga delivery has substantial test coverage; however, no authoritative online read fence or read/cutover serialization is implemented in the inspected source. Workspace counselor RLS still relies on local active accepted assignment/membership state; transfer freeze is write-only; delayed inbox remains an asynchronous projection. The repository tree has no executable backend/deployment, file-serving, signed-URL, export, cache/search or notification delivery implementation, so those paths cannot be verified from this Source of Truth (external repositories are not ruled out). Saga delivery tests are not RF-01 read-fence evidence. Product Owner Option A is recorded; Platform Security protocol/topology/serialization approval remains outstanding. This is documentation-only; no SQL/API/schema/grant/migration/runtime change. PR #15 head before this review was `0430737463280cd5d41809f5e50f6953e7702734`; push CI run #50108436797 was in progress and PR-event CI was not returned. New documentation commit: `eedfb15fc9f63b9dd262e0cab83ab2e95e3ede7b`; exact-head CI must be checked separately. RF-01 remains CRITICAL/OPEN/BLOCKING; LIFECYCLE-ACTOR-01 remains CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.



## 2026-12-17 — RF-01 Platform Security decision-response package

Added `docs/phase2/RF01_PLATFORM_SECURITY_RESPONSE_TEMPLATE_2026-12-17.md`. It converts RF01-D01..D12 into an accountable response register with required approval evidence, owner roles and explicit Product Owner escalation boundaries. Static comparison with the existing PO decision and Platform Security matrix confirms the Product Owner has selected Option A and the core no-stale-source-read invariant; no technical approval response for D01..D12 is evidenced in the inspected repository. All twelve remain OPEN. The exact serialization/read-release boundary is emphasized: a successful check at request start is insufficient if data can be released after cutover without a continuing serialization/fencing guarantee. No named Platform Security approver is recorded; no individual was inferred. Documentation-only; no SQL/API/schema/grant/migration/runtime change. PR #15 remains Draft/Open/Unmerged; exact-head CI for commits after `0430737...` remains NOT VERIFIED pending a run for the final head. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-18 — Exact-head CI and RF-01 register reconciliation

GitHub PR #15 was rechecked: Open / Draft / Unmerged; head `7487b436737442f1d0913f4535a9cc702f395f27`; base `supervisor/phase2-independent-review-2026-12-03`; mergeable=false. Actions run #1539 (ID `50126673030`) completed SUCCESS on this exact SHA via the `push` event; its sole PostgreSQL 16 job `postgres-draft-tests` completed 34 steps with zero failures. GitHub run metadata links this exact head/base to PR #15. No pull_request-triggered run was returned for the SHA. This documentation update is subsequent to the tested SHA and requires its own exact-head CI.

The RF-01 response template passed documentation QA: RF01-D01..D12 remain OPEN; Option A and strict read-release/cutover serialization remain the Product Owner invariant; no Platform Security technical approval or named individual approver is evidenced. The original RF-01 source inspection remains a historical snapshot at `0430737...`; later commits in this continuation are documentation-only and do not change the inspected SQL finding. RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 remain CRITICAL/OPEN/BLOCKING; RUNTIME-WRITE-01 remains HIGH/OPEN. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. No SQL/API/schema/grant/migration/runtime/key/deployment/data change.


## 2026-12-18 — Project State snapshot correction

Corrected the top-level snapshot to distinguish the latest CI-tested commit (`7487b436737442f1d0913f4535a9cc702f395f27`, run #1539) from later documentation-only reconciliation commits. The last observed PR head before this update was `5946600a1d33e7f1d0faa719a8a4f5a657e457b9`; this Project State edit itself advances the branch and therefore requires a fresh exact-head CI check. No code, SQL, schema, API, grants, migration, runtime, key, deployment or data-boundary change.


## 2026-12-27 — G15 transactional Outbox topology decision

The Product Owner approved Option A for the physical Outbox topology. The Outbox is logically shared and Platform-governed, but the transactional Outbox table resides in each Workspace database. Review Series mutation and local Outbox insertion must commit in one local database transaction. A centrally operated, least-privilege Relay/Worker forwards events asynchronously for central delivery processing with tenant/database binding, idempotency, and delivery-time authorization/responsibility/preference/content revalidation. No cross-database distributed transaction is required for the Series commit.

Documentation updated on PR #15 branch:
- docs/phase2/G15_NOTIFICATION_OUTBOX_DELIVERY_DECISIONS_2026-12-27.md §11.
- ARCHITECTURE.md G15 topology override.
- DECISION_LOG.md G15 physical topology clarification.

Current PR #15 is Open / Draft / Unmerged; base remains supervisor/phase2-independent-review-2026-12-03; branch remains implementation/phase2-supervisor-remediation-2026-12-04; current observed head is 684afea55d5e99c8f3325c3adc61d6b2ea52c7ce. The immediately preceding documentation head 59c598818364bc99282781a915c8252ea5742f35 has push workflow run #1567 in progress at last check. No workflow run was returned for the newest head at the time of this snapshot; exact-head CI must be checked again.

This is a documentation and Product Owner decision update only. No SQL, schema, API, runtime grants, migrations, production credentials, deployment, notification delivery activation or real student/customer data were changed or authorized. The relay protocol, tenant-specific credential model, durable acknowledgement/replay, and transfer-vs-delivery serialization remain design/Platform Security work. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; RUNTIME-WRITE-01 remains HIGH/OPEN. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


### G15 — Workspace-local Outbox Relay supervisor proposal (2026-12-27)

Added docs/phase2/G15_WORKSPACE_LOCAL_OUTBOX_RELAY_SUPERVISOR_PROPOSAL_2026-12-27.md. This is a technical proposal, not a Product Owner decision or Platform Security approval. It defines a local transactional Outbox per Workspace database, asynchronous tenant-scoped Relay, deduplicated central Inbox, separate Dispatcher, distinct relay-vs-delivery state machines, least-privilege tenant-scoped access, crash/replay recovery, transfer-time authorization requirements and minimum acceptance tests. It explicitly rejects a global cross-tenant database credential and does not claim exactly-once provider delivery.

No SQL/schema/API/runtime grants/migration/production delivery or real data were changed or authorized. The Relay principal/credential/network/grant design and RF-01 delivery-vs-transfer serialization remain Platform Security blockers. Exact-head CI for the latest documentation commit is pending. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-27 — G15 current-head independent review and register reconciliation

Reviewed PR #15 exact pre-review head `1979b838112146fa40522c606a1b6d5309879c1e`. GitHub Actions run #1571 (ID `52148925406`) completed SUCCESS on that exact SHA via push event, job `postgres-draft-tests`. The workflow covers existing PostgreSQL draft suites and the unresolved-register consistency check; it does not include dedicated G15 Template lifecycle, atomic Series+all-Reviews, notification Outbox/Relay/Inbox, Dispatcher, or delivery-vs-transfer race suites.

Added `docs/phase2/G15_CURRENT_HEAD_SUPERVISOR_REVIEW_2026-12-27.md` and reconciled `docs/phase2/UNRESOLVED_ITEM_REGISTER.md` with its machine-readable twin `docs/phase2/unresolved_items.json`.

Current G15 findings:
- **WS-REV-01 remains OPEN / BLOCKING:** the inspected `start_review_series` accepts caller-supplied cadence offsets and has no selected Published Template/version linkage; Series creation is separate from per-offset Review generation, so the approved all-or-nothing Series+all-Reviews transaction is absent; approved cancellation/replacement/completion commands, full-intent idempotency/current authorization-before-replay, date/time + IANA timezone + UTC/DST behavior, and Platform cadence bounds are not implemented in the inspected G15 SQL.
- **G15-OUTBOX-01 is OPEN / BLOCKING:** Workspace-local Outbox/Relay/central Inbox topology is documented, but no G15 Outbox schema, atomic enqueue, Relay claim/ack, central Inbox deduplication or dedicated tests were found. Notification writes/delivery remain disabled.
- G15 policy decisions are approved; this does not mean G15 implementation is accepted.

No SQL, schema, API, grants, migration, production credentials, deployment, notification delivery or real data were changed or authorized. RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 Production principal/verifier trust remain CRITICAL / OPEN / BLOCKING. RUNTIME-WRITE-01 and G17-H04 remain HIGH / OPEN. PR #15 remains Open/Draft/Unmerged; main untouched; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

Run #1571 applies to the pre-review SHA `1979b838...`, not the documentation commits that follow it. Exact-head CI is required for the final reconciled branch head.


### G15 Template and Series policy-document reconciliation — 2026-12-27

Appended a policy reconciliation addendum to `docs/phase2/G15_VERSIONED_REVIEW_TEMPLATE_DESIGN_2026-12-23.md`. It supersedes the earlier open-question wording for decisions the Product Owner has since approved: one active Draft, copied monotonic next versions, terminal discard, atomic validation and optimistic publish concurrency, archive/restore and ownership-loss behavior, minimal historical Series snapshot, cancellation/replacement/completion semantics, atomic Series+all-Reviews creation, full-intent idempotency/recovery, actor/Template revalidation, Platform cadence bounds, and local date/time + IANA timezone + offset/UTC/DST behavior.

The addendum explicitly labels these as policy decisions, not implementation or Platform Security approval. It also identifies the existing date-only SQL model as non-compliant with the later approved temporal contract. No SQL, schema, API, grant, migration, production runtime, deployment or data operation was changed.

The exact-head CI result #1571 remains evidence only for pre-review SHA `1979b838112146fa40522c606a1b6d5309879c1e`; it does not verify subsequent documentation commits. Latest branch head must receive its own exact-head workflow result.


### G15 Template/Series schema proposal — 2026-12-27

Added `docs/phase2/G15_TEMPLATE_SERIES_SCHEMA_SUPERVISOR_PROPOSAL_2026-12-27.md`. This is a normalized, Workspace-local schema proposal for Review Templates, immutable versions, append-only audit, Series linkage/snapshot, normalized schedule occurrences, replacement linkage and full-intent idempotency.

Key architecture recommendations:
- Template ownership is explicit: Workspace-shared (no counselor owner) or counselor-private (required owner membership); Workspace-local tenant key and composite child FKs are defense in depth.
- Do not use free-text role keys or caller-supplied membership IDs as proof of Organization Manager/human actor authorization.
- Enforce one active Draft per Template, monotonic never-reused version numbers, terminal discard, optimistic Publish concurrency, and immutable Published versions.
- Prefer normalized Review Series occurrence rows over parallel arrays so every Review date/time, IANA timezone, offset and UTC instant has referential integrity.
- Series creation must atomically insert the Series, all occurrences, all Reviews and permanent idempotency outcome; no partial generation.
- The proposal deliberately does not author an executable ALTER/migration because exact existing Review dependencies, actor binding, role vocabulary, lock ordering and the time-of-day source need reconciliation first.

This is a design artifact only. No SQL was applied, no schema/migration/grant/API/Runtime/Worker/notification delivery was changed, and no production authority was enabled. WS-REV-01 remains OPEN/BLOCKING; G15-OUTBOX-01 remains OPEN/BLOCKING; RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 remain CRITICAL/OPEN/BLOCKING. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.

### G15 local time-of-day source decision — 2026-12-28

The Product Owner selected **Option A**: local time-of-day is stored in each Published Review Template Version and is used by every Review generated from a Series using that exact version. A later Template Version may change the time only for future Series. The Series captures the authorized Workspace IANA timezone at creation; the Template supplies the local clock time and the Workspace supplies the timezone context.

The approved temporal contract requires immutable per-occurrence local date/time, IANA timezone, resolved UTC instant, UTC offset and DST-fold disambiguation evidence where applicable. DST gaps are rejected; DST folds require explicit intended offset/instant for the affected occurrence. The canonical idempotency intent includes these scheduling inputs. Existing UTC instants are never recalculated after timezone database changes.

Design record: docs/phase2/G15_VERSIONED_REVIEW_TEMPLATE_DESIGN_2026-12-23.md §§13–14. This is a Product Owner policy decision only. Current SQL remains date-only and therefore does not implement it. No schema, SQL, migration, API, grant, deployment or production operation was changed by this decision. G15 remains OPEN; RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
