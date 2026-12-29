# G-15 Versioned Review Template — Design Decision Record

Date: 2026-12-23
Status: SUPERVISOR DESIGN PROPOSAL — NOT IMPLEMENTED / NOT ACCEPTED AS SECURITY APPROVAL
Related: G-15 Product Owner approval (2026-12-12); current `start_review_series` implementation; RF-01; LIFECYCLE-ACTOR-01; D-014.

## 1. Product Owner decision recorded

The Product Owner selected **Option A — hybrid ownership**:

- Workspace-shared templates are managed by the Workspace manager.
- A counselor may create and manage counselor-private templates owned by that counselor.
- A counselor may select Workspace-shared templates and their own private templates.
- A counselor must not list, inspect, select, edit, or infer the existence/content of another counselor's private templates.
- Published template versions are immutable. Any change creates a new version.
- This decision defines product ownership and visibility only. It does not grant production write authority, approve a runtime principal, or authorize deployment/migration.

## 2. Current implementation gap

At reviewed PR head `11fd4d4697d00e9c591cd0f03c7f1862774429ed`, `start_review_series` accepts caller-supplied `p_cadence_offsets integer[]`. The current Review Series stores the offsets and timezone/local-date snapshot but has no selected template identity or template-version reference. No template/template-version tables were found in the inspected Workspace schema draft.

Consequently, a Series cannot prove which approved template version supplied its cadence. The current function remains synthetic-only and must not be treated as production-ready.

## 2.1 Existing authorization vocabulary — unresolved implementation mapping

Inspection of the current Workspace draft schema confirms that `membership_roles.role_key` is free text and has no CHECK constraint or in-schema canonical role catalog. The inspected role bootstrap grants SELECT to Runtime but does not define a concrete `workspace_manager` role key or a dedicated Template-management permission. Therefore:

- “Workspace manager” is the Product Owner-approved conceptual owner for shared templates, but its exact existing role/permission mapping is **not verified** in the inspected repository.
- Do not silently add a new role key, platform-admin role, or broad governance permission as part of this design.
- Before implementation, map Workspace-template management to the already approved role/permission vocabulary and verify it against the authorization contract and governance workflow. If no approved mapping exists, record a separate PO decision rather than inventing one.
- Counselor-private template visibility is a resource-level boundary and cannot rely only on the current student-scoped RLS generator. It needs an explicit private-template policy/command authorization path with tests for guessed IDs, joins, exports and direct object access.

## 3. Proposed logical model (design only)

### 3.1 ReviewTemplate

Candidate fields:

- `template_id` — immutable identity.
- `workspace_id` — tenant boundary; required for both scopes.
- `scope` — controlled value: `workspace` or `counselor`.
- `owner_counselor_membership_id` — NULL for Workspace scope; required for counselor scope.
- `created_at`, `created_by` — trusted audit attribution, not caller-asserted free-form IDs.
- `archived_at` — optional lifecycle marker; must not erase historical references.

Integrity rules:

- Workspace scope: owner is NULL; manager-only create/update/archive authority.
- Counselor scope: owner is non-NULL and belongs to the same Workspace; only that current owner may manage it, subject to current membership/role checks.
- Composite tenant keys/FKs must prevent cross-Workspace ownership.
- Scope/owner identity cannot be rewritten after creation. Transfer of counselor responsibility does not silently transfer template ownership.
- A counselor cannot access another counselor's private template through guessed IDs, joins, search, exports, or error differences.

### 3.2 ReviewTemplateVersion

Candidate fields:

- `template_version_id` — immutable version identity.
- `template_id`, `workspace_id` — composite FK to the owning template.
- `version_number` — unique and monotonically increasing within a template.
- `cadence_offsets` — non-empty, unique, positive calendar-day integers, stored in canonical sorted order.
- `scheduled_local_time` — required local time-of-day used by every Review occurrence generated from this exact Published Version; immutable after publication.
- `temporal_rules` — strictly versioned, canonical scheduling rules; no arbitrary executable expressions.
- `created_at`, `created_by` — trusted actor attribution.
- `published_at` — NULL until publication; publication is a one-way transition.
- Optional human-readable label/description may be versioned content, not mutable global metadata.

Integrity rules:

- Published version content is immutable; UPDATE/DELETE must be rejected at the database boundary.
- A new version is inserted for every content change. Version numbering must be concurrency-safe.
- A published version cannot be replaced by editing the same row.
- Selection must resolve to a published version only.
- No implicit default cadence is introduced.

### 3.3 ReviewSeries linkage and immutable snapshot

Add to Review Series:

- `template_id`
- `template_version_id`
- Keep `cadence_offsets` as a copied immutable snapshot, not as caller-authoritative input.
- Snapshot the validated Workspace IANA timezone and Workspace-local start date at Series creation. The exact Template Version supplies the local time-of-day; the timezone is not Template-Version content.
- Persist each occurrence's original local date/time, IANA timezone, concrete UTC offset and resolved UTC instant in an immutable normalized occurrence row. A Template or Workspace setting change never recalculates existing occurrences.

At Series creation, the database command must resolve the selected template/version, verify current tenant and actor authorization, verify that the version is published and visible to that actor, then copy its cadence offsets and persist both identifiers. The template-version FK and copied cadence must remain consistent. Later template edits/new versions must never change existing Series or generated Review dates.

## 4. Authorization matrix

| Operation | Workspace template | Counselor-private template |
|---|---|---|
| List/select | Current Workspace counselors | Owning counselor only |
| Create | Workspace manager | Current counselor for self |
| Publish new version | Workspace manager | Owning counselor |
| Read version/history | Current Workspace counselors | Owning counselor only |
| Archive template | Workspace manager | Owning counselor |
| Mutate published version | Prohibited | Prohibited |

All actions require current verified principal, active Workspace membership, object-level authorization and tenant scope. A DB role, supplied membership UUID, template UUID or caller-provided scope is not proof of identity or authority.

The exact Workspace-manager role name must reuse the approved role vocabulary; do not introduce a new platform-admin role.

## 5. Command/API boundary

The production command should accept a selected `template_version_id`, Series identity, original Activity, idempotency key and mandatory normalized start reason. It must not accept cadence offsets as authoritative input.

Required order (subject to the project's Student-first lock-order contract):

1. Bind verified principal to the current actor.
2. Resolve and authorize the actor, Workspace, student and original Activity.
3. Resolve template + version within the same Workspace and verify visibility/ownership and publication.
4. Bind the idempotency key to the complete immutable intent, including exact Template Version identity, its versioned local time-of-day, captured Workspace timezone and temporal-rule version.
5. Serialize concurrent creation and transfer/ownership changes under the approved lock protocol.
6. Persist Series with template/version references, copied offsets, Template-Version local-time snapshot, captured Workspace timezone and local-date snapshot.
7. Record business actor and technical executor separately in the approved audit model.

Replay must re-check current authorization before returning a prior result. A reused key with different intent must fail. The exact lock ordering and replay protocol must be aligned with LIFECYCLE-ACTOR-01 and RF-01 rather than independently invented here.

## 6. Security and tenant-isolation requirements

- RLS is defense in depth; command-level object authorization is also required.
- Every lookup, uniqueness constraint, FK and join must be tenant-scoped.
- Private-template IDs must not create IDOR, existence oracle, cross-tenant join, export or notification leakage.
- Workspace manager permissions do not imply access to another tenant.
- Counselor transfer must not expose the former counselor's private templates to the incoming counselor.
- A Review Series historical reference must remain valid after template archival; archival must not cascade-delete versions or Series.
- Fail closed on missing principal, inactive membership, ambiguous ownership, missing version, unpublished version or tenant mismatch.
- No stale local authorization cache may bypass current ownership/transfer rules.
- Audit must distinguish business actor, technical executor and template owner/creator where applicable.

## 7. Required test inventory (not yet implemented or run)

1. Workspace manager can create/manage Workspace template; ordinary counselor cannot.
2. Counselor A can create/list/select their own private template.
3. Counselor B cannot list/read/select/update/archive Counselor A's private template, including guessed UUIDs and direct SQL/API object paths.
4. Cross-Workspace template/version references fail at FK and command boundaries.
5. Counselor-private template owner must be an active counselor membership in the same Workspace.
6. Published version UPDATE/DELETE is rejected for all application roles and table-owner trigger path.
7. New version creation is monotonic and safe under concurrent requests.
8. Only published versions can be selected.
9. Series stores template ID, version ID and matching immutable cadence snapshot.
10. Creating a later version does not alter existing Series or generated Review rows.
11. Archiving a template does not invalidate historical Series/version references.
12. Idempotent replay with same template version returns original Series only after current authorization; different version with same key fails.
13. Workspace timezone changes after Series start do not alter its stored timezone/local-date snapshot.
14. Counselor transfer and concurrent template access cannot reveal old counselor-private templates to the new counselor.
15. Audit records verified business actor and technical executor separately.
16. Role/column privilege tests prove Runtime, Worker, Exporter and Function Owner cannot bypass the intended command boundary.

These are proposed acceptance cases, not executable tests and not passed evidence.

## 8. Required follow-up before implementation approval

- Reconcile exact Workspace/counselor role vocabulary with the existing role matrix.
- Specify whether template creation/publication is one-step or draft-then-publish; this proposal requires immutable published versions but does not silently decide the UI workflow.
- Specify whether archived templates remain selectable for new Series (recommended: no) while remaining readable for historical audit.
- Define concurrency-safe version-number allocation and idempotency uniqueness.
- Produce schema/constraint/RLS tests and command tests before any production authority is considered.
- Align template read paths with RF-01's authoritative ownership/read-revocation design.
- Keep all writes synthetic-only until the trusted principal and Platform Security gates are independently approved.

## 9. Gate

This document records the Product Owner's Option A decision and a supervisor design proposal. It is not implementation, migration, production authorization, or Phase 2 acceptance. G-15 remains incomplete. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 remains NOT READY; Phase 3 remains NOT AUTHORIZED; D-014 remains synthetic-only.


## 10. Product Owner role-mapping decision — 2026-12-23

The Product Owner selected **Option A** for Workspace-shared Template management: reuse the already-approved **Organization Manager** role, scoped strictly to that manager's own Workspace. This is a mapping of the conceptual “Workspace manager” label in this design to the existing approved role; it does not create a new role.

- Organization Manager may create, publish new versions of, and archive Workspace-shared Review Templates only within their own Workspace, through authenticated and audited commands.
- This capability does not grant general Workspace write access, unrestricted student-record access, or access to counselor-private Templates.
- Counselors may select Workspace-shared Templates and their own private Templates only. They cannot inspect, select, manage or infer another counselor's private Templates.
- Existing restrictions on Organization Manager appointment/delegation remain unchanged. The Platform Admin's narrow appointment approval is not Template-management authority.
- The existing schema's free-text role_key still requires implementation-time binding to the canonical Organization Manager identity and verified membership. Do not treat a caller-supplied role string or membership UUID as proof.
- This PO decision does not approve production DML, API activation, migration, deployment, merge, or real data. Synthetic-only/fail-closed restrictions remain.

The role/permission mapping decision is now **PO-DECIDED**. Schema, command, object-level authorization, private-template isolation and executable acceptance evidence remain OPEN.


## 11. Product Owner decision — Draft then Published lifecycle (2026-12-23)

The Product Owner selected **Option A — Draft then Published**:

- A Template version is first created in Draft state.
- The authorized owner/manager may edit the Draft before publication.
- Publication is a separate explicit action, not an implicit side effect of saving.
- Once Published, the version is immutable; any subsequent content change requires a new Draft version followed by a separate publication action.
- Only Published versions may be selected when creating a new Review Series.
- Draft versions are never selectable by counselors for Series creation.

This decision defines the product lifecycle. It does not grant any production write authority, approve a runtime principal, authorize migration/deployment/merge, or change D-014 synthetic-only restrictions. Database-level transition enforcement and executable tests remain required.


## 12. Product Owner decisions superseding the earlier open questions (2026-12-23 to 2026-12-27)

The questions listed in §8 are no longer open Product Owner questions where the decisions below apply. They remain implementation and independent-verification requirements. Do not read the earlier wording as permission for the implementation agent to choose a different policy.

### 12.1 Template lifecycle and concurrency

- At most one active Draft version per Template; enforce with a database partial unique constraint/index and concurrency test.
- After a Published version, create the next Draft by copying the latest Published content. Version numbers are monotonically increasing and never reused.
- Draft may be edited only by its authorized owner/manager. Publish is a separate explicit command.
- Publish validates the entire Draft atomically and returns precise validation errors without mutating an invalid Draft.
- Publish uses optimistic concurrency against the exact Draft revision observed by the caller. A stale revision must fail with conflict; never last-write-wins.
- A Draft may be discarded, but Discarded is terminal, audited, non-reusable and its version number remains consumed.
- Published content is immutable. A change requires a new Draft and a separate Publish.
- Archive prevents selection for new Series but preserves all versions, Draft state, audit and historical Series references. Restore is explicit, authorized and audited; it does not rewrite versions.
- Archiving with an active Draft preserves that Draft exactly. Restore does not publish, discard or edit it.

### 12.2 Ownership loss and Workspace lifecycle

- If a private Template owner loses active Workspace membership, the private Template becomes locked/inactive for management and selection by that former owner. No other counselor or Workspace manager gains access merely because the owner left.
- Rejoining does not automatically restore access. Active membership plus an explicit audited ownership revalidation command is required.
- Workspace deactivation archives/inactivates both shared and private Templates without physical deletion, transfer or cascade deletion. Workspace reactivation does not automatically restore Templates; each requires an explicit authorized/audited restore.
- Historical Series remain accessible only under current student-data authorization. The current responsible counselor may see the minimal immutable snapshot actually used by that Series, but not the full private Template, unrelated versions, private notes or former-owner identity.
- The snapshot contains only `template_version_id`, version number, display title, cadence offsets, timezone, local start date and temporal rules needed to interpret Review dates. Do not copy private notes, internal explanations or owner identity.

### 12.3 Review Series lifecycle and replacement

- In MVP, at most one active Series per `(workspace_id, student_id)`; only persisted `scheduled` is active. `completed` and `cancelled` are inactive. `missed` is a derived Review state and does not deactivate the Series.
- Cancellation requires a reason and an audited command by the currently authorized responsible counselor. Completed Reviews remain unchanged. An in-progress Review is not deleted, auto-completed or auto-cancelled by Series cancellation; it may later complete under ordinary Review rules, or be cancelled only through a separate authorized/audited Review command.
- A replacement Series must reference the cancelled prior Series through `replaces_series_id`, include a reason, and have the same Workspace and Student. A prior Series must already be cancelled. The chain is linear: one successor at most per prior Series; no branching.
- Cancellation without replacement is allowed. No automatic replacement is created.
- Series completion requires every Review to be `completed` or `cancelled`. A `missed` Review remains unresolved and blocks completion. A zero-Review Series must be explicitly cancelled with a reason; it must never be completed or padded with a synthetic Review.
- Manual Review date or time-of-day edits are prohibited in MVP. Schedule changes require cancellation with reason and a new replacement Series; history and completed work remain unchanged.

### 12.4 Atomic creation, idempotency and serialization

- Creating a Series and every Review generated from the exact selected Published Template version is one database transaction. Any validation or insert failure rolls back the entire operation; partial Series/Review creation is prohibited.
- Series creation requires an idempotency key retained permanently. Same key + same canonical intent returns the original outcome; same key + changed intent returns conflict. Terminal non-recoverable failures are retained; transient infrastructure failures are not converted to permanent failures.
- Canonical intent includes every field affecting the result or authorization, including Workspace, Student, exact Template version, start date/time, timezone and temporal rules, scheduling parameters, replacement linkage and reason. Transport-only request IDs/timestamps are excluded. Canonicalization and hash format must be versioned and deterministic.
- If processing outcome is uncertain after a crash, recover by checking the authoritative persisted transaction/result. Elapsed time alone must not mark the key failed or permit blind replay.
- Revalidate actor authorization, current responsible-counselor relationship, Student eligibility, Template activity/visibility and Published-version eligibility at the transaction serialization point before commit. Replay must not bypass current authorization.
- A newer Published Template version does not silently replace the exact selected version; the selected version may be used if it remains Published, active, eligible and authorized.
- Captured Workspace timezone/calendar rules must be revalidated at serialization. If no longer permitted, reject; do not silently substitute new settings.

### 12.5 Cadence and temporal semantics

- Platform controls a configurable maximum Review count per Series and a configurable minimum interval between Reviews. Values are intentionally unset here. Reject over-limit or too-close cadence before persistence; do not truncate, split or silently adjust.
- Duplicate resolved calendar dates are invalid and rejected. Holidays/non-working days do not shift cadence automatically.
- Preserve the original local date/time, IANA timezone, applicable offset and corresponding UTC instant. Viewer-timezone display conversion must not alter the stored schedule.
- Reject nonexistent DST local times. Reject ambiguous local times unless the request explicitly identifies the intended offset/instant; never choose or shift silently.
- Future official timezone-rule changes do not rewrite existing UTC instants or original local/timezone snapshots. If current local-clock display differs, show a clear warning; rescheduling requires the approved cancel-and-replace workflow.
- The existing date-only SQL model is not accepted as satisfying these later approved time-of-day/DST decisions. It must be reconciled before any production scheduling path is considered.

### 12.6 Authority and gate

These are Product Owner policy decisions, not implementation evidence or security approvals. The Organization Manager mapping remains scoped to its own Workspace and does not grant general Workspace/student access. Counselor-private Template access remains owner-only. All commands require a verified human principal and object/tenant authorization; a database role or caller-supplied membership UUID is not proof.

The implementation remains synthetic-only under D-014. RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 Production principal/verifier trust remain separate CRITICAL / OPEN / BLOCKING gates. No migration, deployment, production DML, Runtime/Worker grant or real data is authorized by this addendum.


## 13. Product Owner decision — versioned Review local time-of-day (2026-12-28)

**Decision: Option A — the Published Review Template Version is the authoritative source of local time-of-day.**

- Each Draft Template Version carries one required local_time_of_day value. It is editable only while Draft and becomes immutable on Publish.
- Every Review occurrence generated from a Series uses the local_time_of_day belonging to the exact selected Published Template Version. A later Template Version may use a different time, but must never rewrite an existing Series or occurrence.
- The currently authorized Workspace IANA timezone is captured and revalidated at Series creation; it is not caller- or viewer-controlled. The captured timezone is immutable for that Series.
- The Template Version owns the clock time; the Workspace scheduling context owns the IANA timezone. This prevents a Template copied between Workspaces from silently imposing a different tenant timezone.
- Each occurrence must persist original local date, local time, IANA timezone, resolved UTC instant, UTC offset and any explicit DST-fold disambiguation evidence. A normalized occurrence record is preferred over parallel arrays.
- A nonexistent local datetime (DST gap) is rejected and never shifted automatically. An ambiguous local datetime (DST fold) is rejected unless the Series request explicitly supplies the intended offset/instant for that affected local date. The system must not guess earlier/later.
- The per-date disambiguation map is part of the canonical idempotency intent. It is required only for ambiguous occurrences; unexpected or contradictory offsets are rejected. Resolve and validate all occurrences before any Series/Review/Outbox write.
- Store the resolved UTC instant as the authoritative execution instant. Future timezone database changes never recalculate it. Preserve original local/timezone/offset evidence; if current timezone rules render a different local display, warn without rewriting the stored schedule.
- If any generated occurrence is nonexistent, ambiguous without explicit disambiguation, duplicated by local date, or violates captured cadence rules, the entire Series creation fails atomically; no partial Series, Reviews or Outbox event may remain.

This is a Product Owner policy decision, not implementation or security approval. It does not authorize migrations, production DML, Runtime/Worker grants, deployment, merge or real student data. D-014 remains synthetic-only.

## 14. Implementation reconciliation required

The current draft schema is date-only for Series-generated Reviews: scheduled_at must be NULL while scheduled_local_date and timezone_name are populated. The current start command accepts caller-supplied cadence offsets and derives its local start date from current date/timezone. These structures cannot satisfy §13.

Before G-15 can be accepted, implementation must:

1. Add local_time_of_day to Draft/Published Template Version content and enforce Draft-only mutation / Published immutability.
2. Link each Series to the exact selected Template and Published Version; copy immutable title/cadence/time snapshots without copying private notes or owner identity.
3. Capture the authorized Workspace timezone and scheduling-policy version in the Series request/snapshot, and revalidate it at the transaction serialization point.
4. Resolve all cadence dates using the exact Template Version time + captured Workspace timezone; validate DST gap/fold for every generated occurrence.
5. Persist one normalized immutable schedule occurrence per generated Review, with local date/time, timezone, UTC instant, offset and disambiguation evidence; link it one-to-one to the generated Review.
6. Make the UTC instant non-NULL for every Series-generated scheduled Review. Preserve legacy absolute-time Reviews separately.
7. Include Template/version, local time, Workspace timezone/policy version, all occurrence dates and all required fold offsets in the versioned canonical idempotency hash.
8. Keep Series, all occurrence snapshots, all Reviews, permanent idempotency outcome and the Workspace-local Outbox event in one transaction. Any failure rolls back all rows.
9. Add tests for Template time immutability, later-version non-retroactivity, timezone capture, DST gap, DST fold with/without explicit offset, invalid offset, UTC preservation after tzdb change, duplicate dates, full-intent idempotency and concurrent retries.
10. Keep the command synthetic-only and fail-closed until verified actor binding, current responsible-counselor authorization, Platform Security gates and independent acceptance criteria are satisfied.

No executable SQL or migration was added by this decision record. G15 remains unaccepted until implementation and exact-head test evidence are independently reviewed.


---

## Supervisor implementation-status reconciliation — 2026-12-29

This section supersedes the earlier "Current implementation gap" description where it states that no Template/Template-Version tables exist. That description was accurate only at its explicitly named historical review head `11fd4d4697d00e9c591cd0f03c7f1862774429ed`.

At PR #15 head `b0bcae78ab9ce68c7c645d9a504d4ae79b1ec8eb`, the repository now contains a **structural SQL foundation** in:
- `docs/phase2/workspace/workspace_review_templates_draft.sql`
- `docs/phase2/workspace/tests/workspace_review_templates_tests.sql`
- `docs/phase2/workspace/workspace_review_series_occurrences_draft.sql`
- `docs/phase2/workspace/tests/workspace_review_series_occurrences_tests.sql`

The Template structure includes Workspace-shared/counselor-private scope, Template and Version identities, Draft/Published/Discarded states, one active Draft per Template, lifecycle/version guards, an append-only event table, and a statement-level TRUNCATE guard. The occurrence structure stores local date/time, IANA timezone, UTC offset/instant, DST fold choice and resolver metadata, with immutability and consistency checks.

GitHub Actions run #1627 succeeded on prior code head `480da57e5c38352e8f6924b7c3b1c6a62821cf03`; run #1628 (ID `52544367791`) succeeded on exact head `b0bcae78ab9ce68c7c645d9a504d4ae79b1ec8eb`. The latter completed all workflow steps, including the dedicated G15 Template and normalized Occurrence/DST structural tests.

**These are structural tests only.** No trusted Template management commands, verified actor/role binding, private-template object-level read/list policy, Template-backed atomic Series+all-Reviews command, full-intent idempotency, lifecycle commands, or G15 Outbox/Relay/Dispatcher have been implemented. Existing legacy Series/Review commands remain separate and must not be treated as satisfying the approved G15 flow. The database UTC/local consistency trigger does not replace a trusted versioned timezone resolver that validates DST ambiguity and evidence.

The design proposal remains **NOT IMPLEMENTED / NOT ACCEPTED AS SECURITY APPROVAL** for command/security/end-to-end purposes. Product Owner policies remain approved policy, not implementation acceptance. See `G15_CURRENT_HEAD_SUPERVISOR_REVIEW_2026-12-27.md` for current findings and required implementation order.

Gate remains: G15 NOT ACCEPTED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. No migration, deployment, production write enablement, notification delivery, merge or real student/customer data is authorized.
