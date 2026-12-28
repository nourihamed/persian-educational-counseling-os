# G15 Template and Series Schema — Supervisor Architecture Proposal

Date: 2026-12-27  
Repository: `nourihamed/persian-educational-counseling-os`  
Target: PR #15 synthetic Phase 2 draft only  
Status: **DESIGN PROPOSAL; PARTIAL STRUCTURAL DRAFT IMPLEMENTED — NOT MIGRATED, NOT PRODUCTION-APPROVED**

## 1. Why this proposal exists

The inspected Workspace schema has `review_series` with caller-supplied `cadence_offsets`, `idempotency_key`, a 32-byte `payload_fingerprint`, and `created_by_db_role`. It has no Review Template or Review Template Version relation. The current G15 SQL creates a Series separately from per-offset Review generation. This does not satisfy the approved Product Owner policy.

This proposal defines the normalized Workspace-local target model. A first structural SQL increment now exists in `docs/phase2/workspace/workspace_review_templates_draft.sql` with synthetic tests in `docs/phase2/workspace/tests/workspace_review_templates_tests.sql`. That increment is intentionally fail-closed and does not implement command/API authorization, Series linkage, occurrence scheduling, or production access.

## 2. Data ownership and trust boundary

The Workspace database is the physical tenant boundary. Every Template and Version belongs to exactly one Workspace database and carries the local `workspace_id` as a defense-in-depth key tied to the singleton `workspace_profile`.

Two Template scopes are supported:

- `workspace_shared`: `owner_membership_id` is NULL; management is limited to the canonical Organization Manager identity for this same Workspace.
- `counselor_private`: `owner_membership_id` is required; only that owning counselor may manage/select it while their membership is active and ownership has been explicitly revalidated after rejoin.

Do not authorize by a caller-supplied membership UUID or free-text `membership_roles.role_key`. The current schema does not yet provide a canonical verified Organization Manager/actor binding. All command paths remain synthetic-only and fail-closed until LIFECYCLE-ACTOR-01 / WS-ISO-01 and command-specific authorization contracts are approved.

The Workspace database cannot prove Control Plane global ownership. `workspace_id` FKs prove local consistency only; they are not a substitute for RF-01.

## 3. Proposed normalized tables

### 3.1 `review_templates`

Suggested columns:

- `template_id uuid PRIMARY KEY`
- `workspace_id uuid NOT NULL`
- `scope_key text NOT NULL CHECK (scope_key IN ('workspace_shared','counselor_private'))`
- `owner_membership_id uuid NULL REFERENCES workspace_memberships(membership_id)`
- `display_name text NOT NULL`
- `lifecycle_state text NOT NULL CHECK (lifecycle_state IN ('active','archived','owner_locked','workspace_inactive'))`
- `created_by_membership_id uuid NOT NULL REFERENCES workspace_memberships(membership_id)`
- `created_at timestamptz NOT NULL DEFAULT clock_timestamp()`
- `archived_at timestamptz NULL`
- `ownership_revalidated_at timestamptz NULL`
- `ownership_revalidated_by_membership_id uuid NULL REFERENCES workspace_memberships(membership_id)`
- `row_revision bigint NOT NULL DEFAULT 1 CHECK (row_revision > 0)`

Required constraints:

- Composite FK `(workspace_id) REFERENCES workspace_profile(workspace_id)`.
- Composite unique key `(template_id, workspace_id)` for tenant-bound child FKs.
- Scope check: shared iff owner is NULL; private iff owner is NOT NULL.
- Private owner must be an active Workspace membership at each management/selection command; membership loss locks the Template through an audited command/event, not by granting access to another counselor.
- `workspace_shared` management requires the canonical Organization Manager command authorization, scoped to this Workspace.
- Archive/restore and workspace activation transitions are explicit commands and audited; no cascade delete.
- A locked owner Template is not visible/selectable to other counselors or Workspace managers.

### 3.2 `review_template_versions`

Suggested columns:

- `template_version_id uuid PRIMARY KEY`
- `template_id uuid NOT NULL`
- `workspace_id uuid NOT NULL`
- `version_number integer NOT NULL CHECK (version_number > 0)`
- `version_state text NOT NULL CHECK (version_state IN ('draft','published','discarded'))`
- `display_title text NOT NULL`
- `cadence_offsets integer[] NOT NULL`
- `scheduled_local_time time NOT NULL` — immutable local time-of-day supplied by this exact Template Version.
- `temporal_rules jsonb NOT NULL` (strictly versioned, canonical schema; no arbitrary executable expressions).
- The Workspace IANA timezone is deliberately **not** stored as Template-Version content: it is captured from the validated Workspace setting when a Series is created and is immutable for that Series.
- `revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0)`
- `created_by_membership_id uuid NOT NULL`
- `created_at timestamptz NOT NULL DEFAULT clock_timestamp()`
- `published_at timestamptz NULL`
- `discarded_at timestamptz NULL`
- `copied_from_version_id uuid NULL`

Required constraints:

- Composite FK `(template_id, workspace_id)` to `review_templates(template_id, workspace_id)`.
- Unique `(template_id, version_number)`; version numbers are monotonic and never reused, including discarded versions.
- Partial unique index allowing at most one active Draft per Template.
- Draft may transition to Published only through a validated atomic Publish command using the exact observed `revision`; stale revision returns conflict.
- Draft may transition to Discarded; Discarded is terminal. No reactivation or publish.
- Published content and scheduling fields are immutable. New work copies the latest Published version into the next Draft.
- The owner/manager and scope rules come from the parent Template and must be rechecked at transaction serialization point.

### 3.3 Append-only Template audit

Use a dedicated `review_template_events` table with:

- event ID, Template ID, Workspace ID, optional Version ID;
- typed event code (created, draft_created, draft_edited, published, discarded, archived, restored, owner_locked, ownership_revalidated, workspace_inactivated);
- verified actor reference and authentication event reference (opaque references are not themselves proof);
- prior/new revision and minimal reason/evidence references;
- `recorded_at`, `txid_current()`, policy/command version.

Append-only trigger and deferred constraint triggers must ensure each projection state transition has the matching event in the same transaction. Do not copy private notes or sensitive data into audit payloads.

## 4. Series relation and immutable snapshot

Add to `review_series`:

- `template_id uuid NOT NULL`
- `template_version_id uuid NOT NULL`
- `template_version_number integer NOT NULL`
- `snapshot_display_title text NOT NULL`
- `snapshot_cadence_offsets integer[] NOT NULL`
- `snapshot_local_start_date date NOT NULL`
- `snapshot_local_time time NOT NULL` — copied from the exact Published Template Version.
- `snapshot_timezone_name text NOT NULL` — captured from the validated Workspace timezone at Series creation.
- Prefer per-occurrence UTC/offset/DST evidence in the normalized child table below; avoid parallel arrays.
- `snapshot_temporal_rules jsonb NOT NULL`
- `status text NOT NULL CHECK (status IN ('scheduled','completed','cancelled'))`
- `cancel_reason_code text NULL`
- `replaces_series_id uuid NULL`
- `replacement_reason_code text NULL`
- `request_hash_version smallint NOT NULL`
- `canonical_request_hash bytea NOT NULL CHECK (octet_length(canonical_request_hash)=32)`

Implementation note: the arrays are a compact immutable snapshot option, but a normalized child schedule table (one row per Review occurrence) may be preferable for FK integrity and per-occurrence DST evidence. Before implementation, compare both. Do not use parallel arrays unless a deferred constraint guarantees equal cardinality and deterministic ordering.

Required constraints/indexes:

- Exact Template version FK, same Workspace.
- Series student/Workspace composite identity.
- One active Series per `(workspace_id, student_id)` where status = scheduled.
- Replacement FK within same Workspace and Student; unique successor index on `replaces_series_id` where non-NULL (linear chain, no branching).
- Prior Series must already be cancelled before replacement; enforce in a serialized command, not a CHECK constraint.
- `replaces_series_id` cannot point to itself; prevent cycles through command-level locking and recursive validation.
- No manual Review date/time update command in MVP.

**Important:** The current `review_series` table has no `status` column in the inspected excerpt. The exact existing definition and dependent functions must be reconciled before any ALTER script is authored. This proposal is not an executable migration.

## 5. Preferred schedule normalization

Prefer a child table such as `review_series_occurrences` over parallel arrays:

- `occurrence_id uuid PRIMARY KEY`
- `workspace_id uuid NOT NULL`
- `review_series_id uuid NOT NULL`
- `student_id uuid NOT NULL`
- `sequence_number integer NOT NULL CHECK (sequence_number > 0)`
- `cadence_offset_days integer NOT NULL CHECK (cadence_offset_days > 0)`
- `scheduled_local_date date NOT NULL`
- `scheduled_local_time time NOT NULL` — copied from the selected Published Template Version.
- `timezone_name text NOT NULL` — captured Workspace IANA timezone, identical to the Series snapshot.
- `utc_offset_seconds integer NOT NULL` — concrete offset actually used to resolve this occurrence.
- `scheduled_at timestamptz NOT NULL` — authoritative immutable UTC instant.
- `dst_disambiguation text NULL CHECK (dst_disambiguation IN ('earlier','later'))` — retain only when it maps to the validated concrete offset/instant; the flag alone is not authoritative.
- `created_at timestamptz NOT NULL DEFAULT clock_timestamp()`

Constraints: unique `(review_series_id, sequence_number)`, unique `(review_series_id, cadence_offset_days)`, and unique `(review_series_id, scheduled_local_date, scheduled_local_time)`. The command validates all dates and instants before inserts. DST gaps are rejected. DST folds are rejected unless explicit offset/instant evidence identifies the intended occurrence; a generic `earlier/later` flag alone is insufficient unless it resolves to a validated concrete offset. The stored UTC instant is authoritative for execution; original local/timezone context remains immutable.

Each Review should FK to its occurrence or carry a unique occurrence ID. A Series command inserts the Series, all occurrences, all Reviews, the permanent idempotency outcome, and any local Outbox event in one Workspace transaction where relevant. Any failure rolls back the entire set.

## 6. Idempotency and command boundary

Do not reuse the existing partial `(original_activity_id, idempotency_key)` contract as the production G15 command. The new command needs a canonical, versioned intent including:

- Workspace, Student, original Activity;
- exact Template and Published Version;
- start local date, local time copied from the exact Published Template Version, IANA timezone captured from Workspace, captured temporal/calendar rule version;
- all cadence/scheduling inputs;
- replacement linkage and reason;
- all fields affecting authorization/eligibility or resulting persisted schedule.

Exclude request IDs, receipt timestamps and irrelevant transport metadata. Persist a cryptographic hash, not the full request body. Same key/hash returns the same durable outcome; same key/different hash conflicts. Retain the key and terminal outcome permanently. Transient infrastructure uncertainty is reconciled from authoritative committed state; never expire or blindly replay.

Revalidate actor, current responsible-counselor assignment, Student eligibility, Template scope/owner membership, Template active state and exact Published version at the transaction serialization point before commit. Replay must not bypass current authorization.

## 7. Required synthetic acceptance tests before implementation can be accepted

### Template ownership/visibility
- Shared Template: only canonical Organization Manager in same Workspace can manage.
- Counselor can list/select shared plus own private only.
- Other counselors cannot list, inspect by guessed UUID, select, count, infer existence, or obtain version/audit details of another counselor's private Template.
- Workspace manager cannot inspect/manage counselor-private Template.
- Private owner loses membership: Template locks; no other actor inherits it.
- Rejoin alone does not unlock; explicit ownership revalidation is required.
- Workspace deactivate archives/inactivates all Templates; reactivation alone does not restore.
- Cross-Workspace guessed IDs and FK combinations fail.

### Version lifecycle
- At most one Draft under concurrent creation.
- Version number monotonic and never reused after discard.
- Discarded is terminal.
- Publish validates exact revision and is atomic.
- Concurrent edit vs Publish: stale Publish conflicts.
- Published content UPDATE/DELETE rejected even by ordinary owner/command role; test trigger/privilege bypass boundaries.
- Archive preserves active Draft exactly; restore does not mutate it.

### Series
- Series references exact Published version and immutable minimal snapshot.
- All occurrences and Reviews commit together or all roll back.
- One active Series per Workspace+Student.
- Cancel with completed/in-progress Reviews preserves those records and state.
- Replacement only after cancellation, same Workspace+Student, required reason, linear no-branch chain.
- Zero-Review Series cannot complete; must cancel with reason.
- Only completed/cancelled Reviews permit Series completion; missed blocks completion.
- Full-intent idempotency under same-key concurrency and crash uncertainty.
- Platform-configured maximum count and minimum interval; max and max+1 boundaries.
- Duplicate resolved local date/time rejection; no holiday shifts.
- DST gap/fold rejection/disambiguation; timezone-rule changes do not rewrite stored UTC instants.

### Tenant and actor security
- All reads and writes scoped by local Workspace and current object authorization.
- Caller-supplied membership UUID and DB role are not accepted as human actor proof.
- Current actor authorization is checked before replay and again at serialization point.
- No Production grants, real data or delivery in this synthetic increment.

## 8. Required design corrections before executable DDL

1. Confirm exact existing `reviews` columns, indexes, triggers, RLS policies and function dependencies.
2. Confirm whether each Review currently represents a single Series occurrence and how `review_id` is linked to `activities`.
3. Define canonical role/permission vocabulary and trusted Organization Manager identity without relying on free-text `role_key`.
4. **Resolved by Product Owner on 2026-12-28:** the exact Published Template Version supplies the immutable local time-of-day (Option A). The validated Workspace timezone is captured separately at Series creation; see `G15_TIME_OF_DAY_SOURCE_DECISION_2026-12-28.md`.
5. Define typed reason-code registry and Platform-configured cadence limits without inventing numeric values.
6. Define immutable schedule occurrence rows and their exact FK relationship to Review. The preferred model is one occurrence row per generated Review, with concrete UTC instant and offset evidence.
7. Define how owner-lock/archive/workspace-inactive events are triggered and serialized with membership/workspace lifecycle changes.
8. Define the command-level lock order consistent with Student-first lifecycle/transfer lock order; do not introduce a Template-first vs Student-first deadlock cycle.
9. Define how transaction-local verified principal context is bound without caller-controlled GUC spoofing.
10. Add a dedicated G15 PostgreSQL test harness and run it against the exact PR head.

## 9. Gate

This proposal remains a design specification and is only partially implemented. The separate structural SQL file implements Template/Version/Event tables and selected database invariants, but does not implement Template commands, verified actor authorization, visibility policies, Series linkage, normalized timed occurrences, atomic Series creation or the Outbox/Relay. It does not resolve WS-REV-01 or G15-OUTBOX-01, and does not authorize migration or runtime writes. G15 remains **NOT ACCEPTED**; Phase 2 remains **NOT READY**; Phase 3 remains **NOT AUTHORIZED**; D-014 remains synthetic-only. RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 remain separate critical gates.


## 10. Product Owner time-of-day source decision — 2026-12-28

The Product Owner selected Option A: the exact Published Review Template Version supplies the local time-of-day for every occurrence in a Series. The Workspace timezone is a separate creation-time snapshot, not mutable Template-Version content. Every occurrence preserves local date/time, IANA timezone, concrete UTC offset and UTC instant; DST gaps are rejected and DST folds require explicit evidence resolving to the intended offset/instant. Existing occurrences are never recalculated after Template publication, Workspace timezone changes or timezone-database updates. The complete decision is recorded in `G15_TIME_OF_DAY_SOURCE_DECISION_2026-12-28.md`.

This resolves the product-source question only. Schema, command, idempotency, tests and security acceptance remain OPEN. No migration or production authority is granted.


## 11. Structural implementation status — 2026-12-28

Implemented as a synthetic-only draft:

- Workspace-local `review_templates`, `review_template_versions` and `review_template_events` tables.
- Workspace FK and scope/owner consistency; active creator and private owner checks at insertion.
- Immutable Template identity/scope/owner, explicit lifecycle transitions, no physical DELETE, archive timestamp control and explicit owner revalidation evidence for private-template restore.
- One active Draft per Template; unique version numbers; Draft-only creation/editing with exact revision increments; Published immutability; Discarded terminality; canonical sorted positive cadence offsets; versioned local time-of-day.
- Append-only Template event table.
- FORCE RLS with no policies and no application grants, intentionally denying all non-superuser access until reviewed command/RLS policies exist.
- Dedicated CI step and synthetic tests for structural constraints and application-role privilege denial.

Not implemented by this increment:

- Trusted actor binding, Organization Manager identity resolution, manager/counselor command authorization, Template list/select/read policies, or event emission atomically coupled to every state transition.
- Automatic owner-loss and Workspace-deactivation integration.
- Trusted command-level validation that the selected Template is active and the exact Version is Published; actor/owner authorization and atomic event emission.
- A command that creates a Template-versioned Series and all normalized occurrences/Reviews atomically; full-intent idempotency; cancellation/replacement/completion; local Outbox/Relay.

The first CI run that included the new structural suite completed SUCCESS on its then-current head `8cca5a86c618338e3b86dcbab1defcd2f8944565`. Subsequent hardening refinements and the current branch head require their own exact-head CI evidence. Passing this structural suite is not G15 acceptance or security approval.


## 12. Normalized Review occurrence structural increment — 2026-12-28

A second Workspace-local SQL draft now exists:

- \`docs/phase2/workspace/workspace_review_series_occurrences_draft.sql\`
- \`docs/phase2/workspace/tests/workspace_review_series_occurrences_tests.sql\`

The structural increment:

1. Adds an explicit Series scheduling model. Existing rows default to \`legacy_date_only\`; new Template-based scheduling is represented separately as \`template_versioned\`. Existing date-only data is not silently reinterpreted.
2. Adds nullable, composite-FK-bound Template and Template-Version identity plus immutable scheduled local time and temporal-rule snapshot fields to \`review_series\`. The current legacy Series command is unchanged and does not create Template-versioned Series.
3. Adds one normalized \`review_series_occurrences\` row per planned Review occurrence, including sequence, cadence offset, local date/time, IANA timezone, concrete UTC offset, authoritative UTC instant, DST-fold choice/evidence, resolver version and tzdb release.
4. Adds \`reviews.occurrence_id\` and a composite FK binding the Review to an occurrence belonging to the same Series and Student. A trigger requires occurrence linkage for Template-versioned Reviews while retaining legacy Review behavior.
5. Rejects occurrence UPDATE, DELETE and TRUNCATE. It validates that the UTC instant maps back to the stored local date/time and that the stored offset is mathematically consistent. A nonexistent spring-forward wall time therefore cannot be persisted. Both concrete instants for a repeated fall-back wall time can be represented distinctly when accompanied by explicit resolver evidence.
6. Uses FORCE RLS with no policies and no application grants. No new Runtime/Worker write path is enabled.

### Evidence and limits

A dedicated GitHub Actions step was added to load the structural schema and run synthetic occurrence tests for legacy isolation, spring-forward gap rejection, both fall-back fold instants, immutability and RLS posture. At the time this note was authored, the current exact-head workflow was queued; no result is claimed.

The database can validate the persisted local/UTC/offset relationship, but it cannot independently prove that a supplied DST-fold resolver evidence reference is truthful or that the local time was in fact ambiguous. A future trusted scheduling command must use a versioned timezone resolver, verify ambiguity and selected offset/instant, capture the tzdb release, and persist the evidence. It must also revalidate current actor authorization, Student eligibility, Template lifecycle and exact Published Version at the serialization point.

Still not implemented: command-level Template authorization and Published-version validation; a command that creates the Template-versioned Series plus every occurrence and Review in one transaction; complete permanent canonical-intent idempotency; cancellation/replacement/completion; atomic Workspace-local Outbox insertion and Relay; notification delivery-time revalidation.

The legacy \`start_review_series\` and \`generate_review_for_offset\` functions remain the only current G15 creation path and are not upgraded by this structural increment. No production migration, runtime grant, deployment, notification delivery or real data is authorized. This is not G15 acceptance or Phase 2 approval.
