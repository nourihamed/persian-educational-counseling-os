# G-16 — DailyRoutine Counters: Technical Design

**Status:** DESIGN ONLY — READY FOR ANOTHER INDEPENDENT SUPERVISOR REVIEW — **NOT APPROVED**
**Revision:** 4 — Supervisor-directed documentation remediation after the independent review of revision 3 (authorization-race family, lock-order defects LE-1..LE-3, privilege containment, gate policy P-D, Read Fencing, transfer lifecycle matrix); summary in §36. Revisions 2 and 3 are summarized in §25 and §27.
**Author role:** primary implementation agent (not a Supervisor review, not a Product Owner decision)
**Base (revision 1):** branch `design/g16-daily-routine-counters-2026-11-24` @ `49c5b48207c34d77ccd7d221eb270e7ccb6b997c`, whose parent is `64fc9b19d97dd460b9a10a7ef964c5568bc8a226` on Supervisor branch `supervisor/phase2-final-reconciliation-2026-11-22`
**Base (revision 4):** branch `design/g16-daily-routine-counters-2026-11-24` @ `909b76c209b007eadcefa82d221e426befefe265`, parent `fb192b339ff9b53a85bc7df2202d8c923882d6f4`
**Base (revision 3):** branch `design/g16-daily-routine-counters-2026-11-24` @ `fb192b339ff9b53a85bc7df2202d8c923882d6f4`
**Companions:** `G16_UNRESOLVED_DECISIONS.md`, `G16_ACCEPTANCE_TEST_PLAN.md`
**Gate context:** Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014: synthetic data only. PR #14 is a separate branch and is not merged or rebased with this work.

> Nothing in this document is implemented, migrated, granted or tested. No SQL draft was modified, no migration was created, no runtime write privilege was added, no production key was introduced.

---

## 0. How to read this document

Every normative statement carries one of three tags:

| Tag | Meaning |
|---|---|
| **[APPROVED]** | Product Owner semantics from `PO_DECISION_G16_DAILY_ROUTINE_COUNTERS_2026-11-23.md`. Not reinterpreted. Referenced as `A-xx` (§1 table rows) or `N-xx` (§2 invariants). |
| **[PROPOSED]** | Technical implementation detail proposed by this design. Subject to independent Supervisor review. Not a product decision. |
| **[OPEN: id]** | Depends on an unresolved decision in `G16_UNRESOLVED_DECISIONS.md` (`U-xx`, `X-xx`). The design states a fail-closed fallback and the schema shape that survives every option. |

If a proposal below appears to change an approved rule, the approved rule wins and the proposal is a defect.

### 0.1 Approved-rule index used throughout

| ID | Approved rule (PO §1) | ID | Approved rule (PO §1) |
|---|---|---|---|
| A-01 | Multiple named counters per DailyRoutine | A-11 | Archive, never delete; archived counter takes no new events; no reactivation |
| A-02 | Standardized extensible unit vocabulary; no free-text units | A-12 | Simultaneous valid events both retained; atomic concurrency control |
| A-03 | Only Platform adds/changes unit definitions | A-13 | Store user-asserted `occurred_at` and server `recorded_at` |
| A-04 | Student and responsible counselor may append progress events | A-14 | Backdating allowed within a Platform-configured maximum window |
| A-05 | Every event records the authenticated actor from the trusted boundary | A-15 | Late-entry reason only when delay exceeds Platform-configured threshold |
| A-06 | Correction by original author or responsible counselor | A-16 | No generic optional note field |
| A-07 | Correction requires reason and original-event reference; chain preserved | A-17 | Workspace timezone is the basis for local date and delay |
| A-08 | Append-only history; current value derived by aggregation | A-18 | Timezone change applies to future events only; history never recalculated |
| A-09 | Idempotency key per event command; same-key/different-payload rejected | A-19 | Max backdating window is Platform-configurable; no numeric value approved |
| A-10 | Negative values prohibited by default; Platform enables per counter | A-20 | Late-reason threshold is Platform-configurable; no numeric value approved |

PO §2 invariants are referenced as **N-01 … N-15** in the order they appear in the decision record.

---

## 1. Scope and non-goals

**In scope:** logical and relational model, lifecycles, ledger, authorization, idempotency, concurrency, time and timezone, Platform-controlled vocabulary and configuration, negative policy, archive, constraints and indexes, command contracts, security risks, additive changes required of existing objects.

**Out of scope / not claimed:** SQL, migrations, API or UI implementation, workers, completion percentage / mastery / risk derivation (**N-15**), Program-template counter provisioning (Phase 15), reports, notifications, any production verifier or key (PS-1..PS-8 remain open), any acceptance of G-16.

---

## 2. Architecture placement [PROPOSED]

### 2.1 Two data domains

The Workspace model is one PostgreSQL database per Workspace with no cross-database grants (G-04). G-16 therefore splits into:

| Domain | Authority | Lives in | Written by |
|---|---|---|---|
| **Student-scoped counter data** — definitions, versions, event ledger | Workspace | Workspace database | Trusted command boundary only (§8) |
| **Platform reference data** — unit vocabulary, backdating/late-reason configuration, per-counter negative-value policy | Platform | Authoritative in Platform/Control Plane; **read-only projection** in every Workspace database | A dedicated projector identity only (§12) |

**Why a projection:** a foreign key from a Workspace table to a Platform table cannot exist across databases. **A-03 / N-02** require that a counter's unit reference be to the centrally governed vocabulary; the projection is what makes that reference enforceable by an ordinary local foreign key.

**[OPEN: X-03]** The distribution channel (Control Plane → Workspace) is a Platform Security / architecture dependency analogous to OQ-SAGA-1. Until a verified channel exists the projection tables are empty and **every event command fails closed** (§12.4).

### 2.2 Reuse of existing mechanisms (no new trust model)

| Concern | Existing mechanism reused |
|---|---|
| Who is calling | `establish_principal()` → `current_principal_membership()` / `current_principal_student()` (WS-ISO-01; synthetic test mode only, production fail-closed) |
| Responsible counselor | `counselor_is_responsible_for(membership, student)` — **present**, defined in `workspace_principal_assertion_draft.sql`; exact body and omissions in §8.0 |
| Counselor boundary | `counselor_may_access_student()` + RLS ENABLE/FORCE + mandatory RESTRICTIVE principal fence |
| Privileged identity | F-05 identity-check pattern (session must BE the NOLOGIN writer identity) |
| Transfer fence | catalog-driven write barrier on every table with a `student_id` column |
| Append-only | row triggers + statement-level TRUNCATE guards (OPS-60..64 pattern) |
| Clock | `clock_timestamp()` read once after locks; CLK-01 catalog scan forbids transaction-start clocks |
| Retention | `retention_entity_types` registry, `legal_holds`, fail-closed disposition gate |
| Rules testable at boundaries | pure functions taking explicit timestamps (CRD-32..38 precedent) |

**Status of every mechanism in this table:** each exists only as draft SQL under `docs/phase2/workspace/`. None is a migration (no migration chain exists, G-26), and none was executed in preparing this revision. Revision 1 listed them as "existing mechanisms" without saying so; that wording is corrected here (§25).

---

## 3. Logical model [PROPOSED shape, A-01..A-20 semantics]

```text
DailyRoutine (existing)  1 ──< N  Counter                       (A-01)
Counter                  N ──> 1  Unit            [Platform]    (A-02, A-03)
Counter                  1 ──< N  CounterVersion                (name, order, target; append-only)  [OPEN: U-02, U-10]
Counter                  1 ──< N  CounterEvent                  (the ledger; A-08)
CounterEvent(correction) N ──> 1  CounterEvent(progress)        (A-07)
Counter                  1 ──< N  NegativePolicyVersion [Platform]  (A-10)
CounterEvent             N ──> 1  BackdatingConfigVersion [Platform] (A-14..A-20, when delay > 0)
CounterEvent             N ──> 1  WorkspaceTimezoneVersion      (A-17, A-18)
```

Derived (never stored as authority, **N-07**): bucket totals per `(counter, local date)`; see §15.

**[OPEN: X-01]** The ledger is **bucket-agnostic**: it records `bucket_local_date` on every event. Whether the product value is "per local day" (recommended reading of master §29, `Target=5, Completed=4`) or "cumulative" only changes read models and the scope of the non-negative floor — not the ledger shape.

---

## 4. Relational schema [PROPOSED]

The following is a column-level specification, **not an executable draft**. Names are proposals. Types marked `numeric*` depend on **[OPEN: U-01]**.

### 4.1 `routine_counters` (Workspace) — immutable core

| Column | Type | Constraint / note |
|---|---|---|
| `counter_id` | uuid | PK |
| `routine_id` | uuid | NOT NULL |
| `student_id` | uuid | NOT NULL |
| `counter_key` | text | NOT NULL; ASCII slug CHECK; immutable; length bound is a review parameter (T-02) |
| `unit_id` | uuid | NOT NULL → `platform_counter_units` (local projection); immutable (**N-02**) |
| `lifecycle_state` | text | CHECK IN (`active`,`archived`); default `active` |
| `created_at` | timestamptz | NOT NULL (trigger-set from `clock_timestamp()`) |
| `created_by_actor_kind` / `_membership_id` / `_student_id` | text/uuid/uuid | exactly-one actor CHECK; **[OPEN: U-10]** which kinds may create |
| `authn_event_ref` | text | NOT NULL; set from verified principal, never from caller |
| `archived_at` | timestamptz | `(lifecycle_state='archived') = (archived_at IS NOT NULL)` |
| `archived_by_*` | as above | actor of the archive |

Constraints: `FOREIGN KEY (routine_id, student_id) REFERENCES daily_routines(routine_id, student_id)` (requires an additive `UNIQUE(routine_id, student_id)` on `daily_routines`, §21); `UNIQUE (routine_id, counter_key)` (key never reused, including after archive — **[OPEN: U-10]**); `UNIQUE (counter_id, routine_id, student_id)` (composite FK target). **No `ON DELETE` action anywhere** (CUR-09 pattern). Trigger: identity columns immutable; `lifecycle_state` may only move `active → archived`; archived rows immutable (**A-11**).

### 4.2 `routine_counter_versions` (Workspace) — append-only definition history

`version_id` PK · `counter_id`,`routine_id`,`student_id` (composite FK to counters) · `version_no` (≥1, `UNIQUE(counter_id, version_no)`) · `display_name` (non-empty) · `display_order` (≥1) · `target_value numeric*` (**[OPEN: U-02]** mandatory vs optional; recommended mandatory) · `effective_from_local_date date` · actor columns · `authn_event_ref` · `recorded_at`. Row triggers refuse UPDATE/DELETE; TRUNCATE guarded. Lookup rule: the target for bucket date `d` is the row with the greatest `version_no` whose `effective_from_local_date ≤ d`. Retroactive effect is governed by **U-02**.

### 4.3 `routine_counter_events` (Workspace) — the ledger

| Column | Type | Constraint / note |
|---|---|---|
| `event_id` | uuid | PK; server-generated |
| `counter_id`,`routine_id`,`student_id` | uuid | composite FK → `routine_counters(counter_id, routine_id, student_id)` (N-01, N-05) |
| `event_seq` | bigint | ≥1; `UNIQUE(counter_id, event_seq)`; assigned `max+1` **under the counter lock**; gives a clock-independent total order |
| `event_kind` | text | CHECK IN (`progress`,`correction`) **[OPEN: U-03]** |
| `delta` | numeric* | `<> 0`; **explicit rejection of `NaN`, `Infinity`, `-Infinity`** (PostgreSQL `numeric` accepts them); never float |
| `bucket_local_date` | date | NOT NULL; server-derived; progress: = `occurred_local_date`; correction: = original's bucket (**[OPEN: X-01, U-04]**) |
| `occurred_at` | timestamptz | user-asserted for progress (**A-13**); for corrections = `recorded_at` (system-asserted) **[OPEN: U-04]** |
| `recorded_at` | timestamptz | NOT NULL; **BEFORE INSERT trigger overwrites with `clock_timestamp()` unconditionally** — a supplied value is ignored even for privileged writers (**N-11**) |
| `tz_version_id` | uuid | → `workspace_timezone_versions`; tz in force at `recorded_at` (**N-12**) |
| `tz_name` | text | denormalized copy; immutable evidence |
| `occurred_utc_offset_seconds`, `recorded_utc_offset_seconds` | integer | resolved offsets at write time; survive later tzdata changes **[OPEN: U-09]** |
| `occurred_local_date`, `recorded_local_date` | date | derived with an **explicit zone** (never the session `TimeZone`) |
| `late_reason` | text | NULL unless the delay exceeded the threshold (**A-15**); no other note column exists (**A-16**) |
| `backdating_config_version_id` | uuid NULL | → Platform config projection; required when the entry is classified backdated |
| `negative_policy_version_id` | uuid NULL | evidence of the policy applied; NULL = default (prohibited) |
| `corrects_event_id` | uuid NULL | required iff `event_kind='correction'` |
| `corrects_event_kind` | text | `GENERATED ALWAYS AS (CASE WHEN event_kind='correction' THEN 'progress' END) STORED` |
| `correction_reason` | text NULL | required (non-empty after trim) iff correction (**A-07**) |
| `actor_kind` | text | CHECK IN (`student`,`counselor`) |
| `actor_student_id` / `actor_membership_id` | uuid | exactly one set; FK to `students` / `workspace_memberships`; student actor must equal `student_id` |
| `actor_ref` | uuid | `GENERATED ALWAYS AS (COALESCE(actor_student_id, actor_membership_id)) STORED` |
| `authn_event_ref` | text | NOT NULL; copied from the verified principal context (**A-05**) |
| `idempotency_key` | text | NOT NULL; format **[OPEN: U-05]** |
| `request_fingerprint` | bytea | NOT NULL, 32 bytes; **computed by the database**, never accepted from the caller |
| `fingerprint_version` | smallint | NOT NULL; versions the canonicalization |

**Declarative integrity (no trigger needed):**

1. `UNIQUE (event_id, counter_id, event_kind, bucket_local_date)`.
2. `FOREIGN KEY (corrects_event_id, counter_id, corrects_event_kind, bucket_local_date) REFERENCES routine_counter_events(event_id, counter_id, event_kind, bucket_local_date)` → a correction can only reference a **progress** event of the **same counter** and **same bucket**; cross-counter, cross-routine, cross-student references are structurally impossible (**N-05**). This is the "cross-version substitution" technique already used for `test_responses`.
3. `CHECK (corrects_event_id IS DISTINCT FROM event_id)` (a self-reference would otherwise satisfy the FK).
4. `CHECK ((event_kind='correction') = (corrects_event_id IS NOT NULL AND correction_reason IS NOT NULL AND length(btrim(correction_reason))>0))`.
5. `CHECK (event_kind='progress' OR late_reason IS NULL)`.
6. `CHECK ((actor_kind='student') = (actor_student_id IS NOT NULL AND actor_membership_id IS NULL))` and its counselor mirror; `CHECK (actor_kind <> 'student' OR actor_student_id = student_id)`.
7. `UNIQUE (actor_kind, actor_ref, idempotency_key)` — the idempotency scope **[OPEN: U-05]**.
8. `CHECK (delta <> 0 AND delta NOT IN ('NaN','Infinity','-Infinity'))` (cast to numeric).
9. `CHECK (recorded_at >= occurred_at - …)` is **not** declared: the relationship depends on skew configuration **[OPEN: U-08]** and is enforced by the guard trigger.

**Guard trigger (BEFORE INSERT, §7):** refuses any insert made outside a command transaction (the transaction-scoped command marker, §10.7) and recomputes and validates everything that depends on state: verified principal equals actor, authority predicate re-asserted (the *locks* that make it race-free are taken only by the command, §8.3), counter active, unit status, scale and bounds, sign rule, time classification, configuration lookup, negative floor, correction bound.

**Indexes:** `(counter_id, event_seq)` unique (PK-like order scan); `(counter_id, bucket_local_date) INCLUDE (delta)` (bucket sums, floor check); `(corrects_event_id)` (correction bound); `(student_id, bucket_local_date)` (student/day listing); the idempotency unique index above; `(counter_id, recorded_at)` for audit scans. Every index has an owning query in §16.

### 4.4 Platform reference projections (Workspace, read-only to every application role)

**`platform_counter_units`** — `unit_id` PK · `unit_key` UNIQUE · `scale smallint` · `max_abs_event_delta numeric` · `max_abs_bucket_value numeric` · `status` (`active`,`deprecated`; `retired` only if **U-06** approves) · `catalog_epoch bigint` · `source_ref` · `projected_at`. Meaning columns (`unit_key`, `scale`, bounds) are immutable; only `status` moves forward. Labels live in `platform_counter_unit_labels(unit_id, locale, label, label_version)` — append-only, presentation only, never semantic (**N-02**).

**`platform_routine_config_versions`** — `config_version_id` PK · `version_no` UNIQUE · `max_backdate_seconds bigint` (>0) · `late_reason_threshold_seconds bigint` (≥0, ≤ window) · `max_future_skew_seconds bigint` (≥0) **[OPEN: U-08]** · `effective_from timestamptz` (≥ `projected_at`: never retroactive) · `source_ref` · `projected_at`. **No row is seeded and no default value exists** (**N-13**). Seconds are a *storage normalization*, not a statement about the operator-facing unit **[OPEN: U-07]**.

**`platform_counter_negative_policy_versions`** — `policy_version_id` PK · `counter_id` (→ `routine_counters`) · `version_no` · `allow_negative boolean` · `effective_from` (≥ `projected_at`) · `source_ref` · `projected_at`. Absence of a row **means prohibited** (**A-10** default). No Workspace role holds any privilege here.

**`workspace_timezone_versions`** (Workspace; **[OPEN: X-04]** authority) — `tz_version_id` PK · `version_no` · `tz_name` (validated against `pg_timezone_names` at insert) · `effective_from` (never retroactive) · actor columns · `recorded_at`. Append-only. No row ⇒ no events (§11.5).

**`platform_reference_gate`** — singleton row, the lock anchor for global Platform changes (§10).

**`platform_projection_config`** (singleton) — `mode IN ('disabled','synthetic_test')`, default `'disabled'`. Every projection table above refuses every write while `mode = 'disabled'`; see §12.6. **No production projector identity exists in this design.**

---

## 5. Lifecycles [PROPOSED unless tagged]

### 5.1 Counter

```text
(create) → active ──archive──▶ archived   (terminal; A-11; no reactivation path exists anywhere)
```

* `active`: accepts progress and correction events, revisions (U-10).
* `archived`: accepts **no** events and **no** revisions; all reads and audit remain available (**N-10**).
* There is no function, trigger branch, role grant or route that moves `archived → active`. A catalog test asserts the absence (DRC-ARC).
* A counter whose parent routine is deactivated: **[OPEN: X-04]**; fail-closed fallback — events refused while `daily_routines.active = false`.

### 5.2 Event

An event has exactly one state: **committed**. There is no draft, pending, voided or deleted state. A mistaken event is never edited; it is compensated by a `correction` (**A-08, N-04**).

### 5.3 Correction chain [OPEN: U-04]

```text
progress E1 (+5)
   ├─ correction C1 (−2)  corrects E1, reason R1        ← flat, cumulative bound Σ|C| ≤ |E1|
   └─ correction C2 (−1)  corrects E1, reason R2
```

Recommended shape is a **flat** set of corrections under each original. "Preserve the full chain" (**A-07**) is satisfied by never overwriting and by the reference + reason on every correction. Correction-of-correction is **not** in the recommended design and needs explicit PO confirmation (U-04, interpretation I-3).

### 5.4 Unit

`active → deprecated` (no new counters may select it; existing counters continue). `retired` is **not designed**; it requires a PO decision (U-06). A unit's meaning is never edited; a changed meaning is a **new** `unit_id` (**N-02**).

### 5.5 Platform configuration

Append-only versions. An event is evaluated against the version **in force at its own `recorded_at`** **[OPEN: U-07]** and records that version's id. No recalculation of past events when a new version is published.

---

## 6. Counter and event lifecycle commands — summary table

| Command | Actor kinds (recommended) | Writes | Locks (§10.2, acquired in this order) |
|---|---|---|---|
| `CreateRoutineCounter` | responsible counselor, P-RC (§8.2) **[OPEN: U-10]** | counter + version 1 | K1, K2, K3, K4, K5, K7(S) |
| `ReviseRoutineCounter` | responsible counselor **[OPEN: U-10, U-02]** | new version row | K1, K2, K3, K4, K6 |
| `ArchiveRoutineCounter` | responsible counselor **[OPEN: U-10]** | counter state | K1, K2, K3, K4, K6 |
| `AppendProgressEvent` | student (own, P-STU) · responsible counselor (**A-04**, P-RC) | event | K0, K1 (+ K2–K4 for a counselor), K5, K6, K7(S) |
| `AppendCorrectionEvent` | original author · responsible counselor (**A-06**), both under live authority (§8.2) | event | same as `AppendProgressEvent` |

Assigned-but-not-responsible counselors, other counselors, parents/guardians, teachers and Platform Admin hold **no** write authority on any command above (§8.5).

Platform-side commands (`PublishCounterUnit`, `PublishRoutineConfigVersion`, `SetCounterNegativePolicy`) are **not Workspace commands** and are **not executable** in any production path (§12.6); see also **[OPEN: X-02, X-03]**.
---

## 7. Append-only ledger enforcement [APPROVED A-08, N-04; mechanism PROPOSED]

1. **No privilege:** no application role (runtime, worker, exporter, test writer) holds UPDATE, DELETE or TRUNCATE on `routine_counter_events` or `routine_counter_versions`. Verified by a catalog audit (DRC-PRV), not by a list of remembered names.
2. **Row triggers** `BEFORE UPDATE OR DELETE` refuse every change, for every writer.
3. **Statement-level TRUNCATE guard**, installed by the same catalog-driven mechanism as OPS-60..64 (the table is student-scoped, so the existing audit must find it covered with zero holes).
4. **Row locks on ledger rows do not mutate them** and are not used by this design (the counter row is the lock anchor, §10).
5. **Documented residual (as SEC-08):** a table owner or superuser can disable triggers. The design does not claim to bind the owner; containing that identity is the F-05 / operational control. A test asserts the limitation so it cannot silently become a claim.
6. **recorded_at / event_seq / actor / fingerprint / derived dates are overwritten or verified by the trigger**, so a privileged INSERT cannot forge them.

---

## 8. Actor authorization [APPROVED A-04, A-05, A-06, N-03; mechanism PROPOSED]

### 8.0 What exists in the repository (verified for revision 2)

Supervisor finding H-01 asked whether `counselor_is_responsible_for(membership, student)` actually exists. **It does — as draft SQL.** Everything in this table was read from the files at `49c5b48…` (parent `64fc9b1…`); nothing was executed.

| Object | Present | File | Exact behavior | Status |
|---|---|---|---|---|
| `counselor_is_responsible_for(p_membership uuid, p_student uuid)` | yes | `docs/phase2/workspace/workspace_principal_assertion_draft.sql` (last object) | `LANGUAGE sql STABLE`, SECURITY INVOKER. `counselor_may_access_student(p_membership, p_student)` **AND** an `EXISTS` over `counselor_assignments ca JOIN enrollments e` with `ca.counselor_membership_id = p_membership AND e.student_id = p_student AND ca.state = 'active' AND ca.accepted_at IS NOT NULL AND ca.is_responsible` | draft; not a migration |
| `counselor_may_access_student(p_membership uuid, p_student uuid)` | yes | `workspace_counselor_scope_draft.sql` §1 | `LANGUAGE sql STABLE`, SECURITY INVOKER. `EXISTS` over `counselor_assignments ⋈ enrollments ⋈ workspace_memberships ⋈ membership_roles(role_key='counselor')` with `ca.counselor_membership_id = p_membership AND e.student_id = p_student AND ca.state = 'active' AND ca.accepted_at IS NOT NULL AND m.status = 'active'`. **Does not test `is_responsible`.** | draft |
| `establish_principal`, `current_principal_membership()`, `current_principal_student()` | yes | `workspace_principal_assertion_draft.sql` | signed assertion verified in the database; the principal lives for one transaction, one backend, one session role; production verification is fail-closed (`mode = 'disabled'`) | draft; PS-1..PS-4 open |
| `one_responsible_counselor_per_enrollment` | yes | `workspace_schema_draft.sql` | partial unique index: at most one row with `state='active' AND is_responsible` per enrollment | draft |
| `one_active_local_enrollment_per_student` | yes | same | partial unique index: at most one enrollment in (`active`,`suspended`,`awaiting_consent`) per student | draft |

What the existing responsible-counselor predicate does **not** test: the enrollment's `state`; the student's `lifecycle_state`; `ownership_generation`; and it takes **no lock**. Whether a suspended or awaiting-consent enrollment narrows a counselor's access is recorded in the counselor-scope draft as **undecided** under WS-ISO-01. This document does not decide it (**[OPEN: X-05]**).

**Corrections to revision 1.**
(a) Revision 1 presented `counselor_is_responsible_for` as an existing mechanism without saying it is draft SQL, without stating what it omits, and with a one-lock protocol (a `FOR SHARE` on the assignment row only).
(b) Revision 1 said student principals "see own rows". The RLS draft denies a student principal every row (fail-closed, student read scope undecided). Corrected in §8.6 and §17.
(c) Revision 1 did not state that the **only consumer found in the drafts read for this revision** (§25.1), `guard_plan_item_status_event`, evaluates the predicate with **no row lock** (§10.5, OBS-2). G-16 does not inherit that behavior.

### 8.1 Trust boundary

* Command functions take **no** actor, role or responsibility parameter. A catalog test fails if any parameter name matches `actor*`, `role*`, `responsible*`, `membership*`, `student_principal*`.
* Identity is read only from `current_principal_membership()` / `current_principal_student()`. They return NULL outside the establishing transaction, backend and session role; NULL reaches nothing (fail-closed). `authn_event_ref` is copied from the verified principal by the database.
* `establish_principal` verifies *at establishment time*, without any row lock, that the membership is active and holds the counselor role (or that the student is active). **G-16 never relies on that check for the write decision**; the decision is taken under locks (§8.3 step 6). A revocation that commits after establishment is therefore still caught.
* Production verification is **disabled** (PS-1..PS-4 open). EXECUTE on the command functions goes only to a dedicated NOLOGIN synthetic writer identity checked with the F-05 identity pattern (`current_user` must BE the role; no members; no login). The existing registry `plan_privileged_identities` admits only two purposes by CHECK, so G-16 needs its own registry (§21). **No production role is granted EXECUTE and no runtime write path is added.**

### 8.2 Exact predicates [PROPOSED composition of canonical rules; the X-05 conjunct is provisional]

Notation: `m` = counselor membership id, `s` = the student of the counter's routine. All reads below happen **after** the locks of §8.3 are held.

**P-RC(m, s) — responsible counselor (canonical; identical to `counselor_is_responsible_for(m, s)`).** All of:

1. `workspace_memberships.status = 'active'` for `m`;
2. a `membership_roles` row `(m, 'counselor')` exists;
3. a `counselor_assignments` row `ca` exists with `ca.counselor_membership_id = m`, `ca.state = 'active'`, `ca.accepted_at IS NOT NULL`, `ca.is_responsible = true`, whose `enrollment_id` references an `enrollments` row `e` with `e.student_id = s`.

No other role key, permission, branch or manager status contributes. This matches the counselor-scope draft, which denies managers until a permission vocabulary is approved.

**P-OWN(s) — student / enrollment / Workspace ownership.**

* (a) *Workspace:* the principal was verified for **this** database (the assertion's Workspace equals `workspace_profile.workspace_id`, enforced by `establish_principal`), and the student row `s` exists locally. [canonical]
* (b) *Transfer fence:* `assert_student_not_frozen(s)` passes, i.e. there is no `frozen` or `fenced` row in `student_transfer_freezes`. [canonical; enforced again by the write barrier trigger at insert]. The full ownership invariant, and what this local proof cannot establish, is §26.
* (c) *Provisional fail-closed fallback — **[OPEN: X-05]**:* `students.lifecycle_state = 'active'` **and** the enrollment `e` of P-RC(3) has `e.state = 'active'`.

(c) is stricter than the canonical read predicate. It applies to **writes only**; reads keep the WS-ISO-01 predicate. It is a fallback pending X-05, not an approved rule, and it removes no authority that A-04 grants (A-04 does not mention enrollment state).

**P-STU(s) — student actor.** `current_principal_student() = s` and P-OWN(a, b, c).

| Command | Counselor actor | Student actor |
|---|---|---|
| Append progress | P-RC(m, s) ∧ P-OWN(s) | P-STU(s) |
| Append correction | P-RC(m, s) ∧ P-OWN(s) | P-STU(s) ∧ original event authored by this student (**I-1**) |
| Create / revise / archive counter **[OPEN: U-10]** | P-RC(m, s) ∧ P-OWN(s) | denied |

### 8.3 Concurrency-safe authorization protocol [PROPOSED]

**Principle: lock, then evaluate.** Every row that can change the outcome of P-RC or P-OWN is locked first; the predicate is evaluated in a **later statement** (a fresh READ COMMITTED snapshot), so it reads exactly what the locks froze. The mode is `FOR SHARE`: `FOR KEY SHARE` does **not** conflict with a non-key `UPDATE` (status, state, `is_responsible`), so it would not stop a revoker, and `FOR UPDATE` would needlessly serialize every concurrent append by one counselor on the shared membership row.

Steps for a counselor actor, in this order and no other:

0. Require a verified principal (`current_principal_membership()` not NULL) and `transaction_isolation = 'read committed'`; otherwise refuse (§8.7).
1. Resolve `s` **without a lock** from the counter's routine. `routine_counters.student_id` and `daily_routines.student_id` are immutable (counter identity trigger; the write barrier's forward-only ownership rule), so this read cannot race.
2. **K1** — lock the `students` row `s` `FOR SHARE`.
3. **K2** — lock every `counselor_assignments` row with `counselor_membership_id = m` whose enrollment belongs to `s`, in ascending `assignment_id`, `FOR SHARE OF ca`. History rows are included; the set is small, and the two partial unique indexes bound the active ones.
4. **K3** — lock the `workspace_memberships` row `m` `FOR SHARE`.
5. **K4** — lock the `membership_roles` row `(m, 'counselor')` `FOR SHARE`. Zero rows means the role is absent: deny.
6. In a **new statement**, evaluate `counselor_is_responsible_for(m, s)` together with the P-OWN(c) reads. False ⇒ uniform not-found; nothing further is read or locked.

Student actor: steps 0, 1, 2, then evaluate P-STU(s).

From step 6 until commit the authority outcome is **frozen**: any transaction that tries to change `m`'s status or role, the assignment, or the student's lifecycle (archive, transfer freeze or fence) waits for this transaction.

### 8.4 How each authority-removing change serializes with an append

| Change that removes authority | Existing implementation (read-only analysis) | Row operation | Our conflicting lock |
|---|---|---|---|
| Membership suspended | `append_workspace_governance_event`, `membership_suspended` | `workspace_memberships … FOR UPDATE`; `UPDATE status`; `DELETE` every `membership_roles` and `membership_permissions` row of the member | K3, K4 |
| Membership terminated | same, `membership_ended` | same, plus `ended_at` | K3, K4 |
| Counselor role revoked | same, `role_revoked` (aggregate `membership_role` also takes the membership row `FOR UPDATE`) | `DELETE` the role row | K3, K4 |
| Assignment ended | **no single-assignment command was found in the drafts read (§25.1)**; `archive_student_enrollment` ends **all** active assignments of the enrollment | `UPDATE counselor_assignments SET state='ended'` | K2 (and K1, because archive locks the student first) |
| Responsibility changed or transferred | **no command was found in the drafts read (§25.1)**; the partial unique index forces demote-or-end before promote | `UPDATE … is_responsible / state` | K2 |
| Student archived | `archive_student_enrollment` | `FOR UPDATE OF e, s`; `UPDATE` enrollment, assignments, student | K1 |
| Transfer freeze / fence | `freeze_student_for_transfer` | `students … FOR UPDATE`, enrollment rows `FOR UPDATE` | K1 |
| Enrollment activated / archived / reactivated | activation, archive, reactivation | each takes the `students` row exclusively | K1 |

**Append-first** (our locks are acquired before the revoker's). The revoker blocks at its first conflicting lock until we commit or roll back. On commit the event is retained and attributed to an actor who held authority at this serialization point. On rollback there is no event and the revoker proceeds.

**Revoker-first.** If the revoker has committed, our locking reads return the latest committed row versions (an updated row is re-qualified, a deleted row is not returned), the predicate is false, and the command is denied with a uniform not-found. It writes **no event row, consumes no `event_seq`, and stores no idempotency key**. If the revoker holds uncommitted locks we wait; its commit means denial, its rollback means we proceed.

**Grants cannot cause a false allow.** A new assignment, a role grant or a reactivation is an insert. A concurrent insert that has not committed is invisible to us, so the command is denied, which is a valid serialization (before the grant).

### 8.5 Assigned-but-not-responsible counselors [APPROVED A-04, A-06]

Such a counselor satisfies `counselor_may_access_student` (so may **read**, under WS-ISO-01) but fails P-RC(3) because `is_responsible = false`. They **cannot** append progress events, **cannot** append corrections, and cannot create, revise or archive counters. The predicate for a correction is evaluated independently of who authored the original event, so a counselor who *was* responsible when they authored an event and was later demoted also cannot correct it (**I-1**).

### 8.6 Student actors and student read scope [fail-closed until WS-ISO-01 closes it]

* The RLS draft applies a restrictive principal fence to every student-scoped table. For an application role a row is visible only when the verified principal is a counselor for whom `counselor_may_access_student` holds; **a student principal reads no row** because what a student may read directly is undecided.
* G-16 therefore adds **no student SELECT policy** and decides nothing about student reads. The three G-16 tables inherit the catalog-driven fence automatically (they all carry `student_id`).
* A student **may append** (A-04) because the command is a reviewed definer function owned by a registered bypass role. Until WS-ISO-01 closes student read scope, a student principal receives from any command **only** `outcome` and the `event_id` of the event that command just created or replayed. No counter state, totals, other events or definitions are returned, and `GetCounterState` / `ListCounterEvents` / `ListRoutineCounters` return the uniform not-found to a student principal.
* **Consequence, not a decision:** a student can correct only an event whose `event_id` the client retained from the original response. Listing one's own events requires the student read scope to close first.

### 8.7 Preconditions the protocol depends on, and its limits

* **READ COMMITTED is required.** Each command refuses to run when `current_setting('transaction_isolation')` is not `read committed`. The "fresh snapshot after the lock" property is what makes step 6 sound.
* The locks bind ordinary writers. They do not bind a superuser or a table owner who disables triggers (SEC-08, unchanged); containing those identities is an operational control.
* Shared row locks are not fair: sustained overlapping shared lockers can delay an exclusive waiter such as a governance revoker. This is a liveness property, not a correctness one. Every G-16 command runs under a bounded `lock_timeout` so that a blocked command fails with a retryable error and leaves no row, sequence number or key. The value is a review parameter (**T-09**), not chosen here.
* Production principal verification does not exist (PS-1..PS-4). This protocol is only exercisable in the synthetic harness.

### 8.8 Error visibility

Object-level denial (the counter is not visible or the actor cannot reach it) returns the **same** result as a missing counter (uniform not-found, G-27). An actor who may read the counter but lacks write or correction authority receives `forbidden`. Raw constraint-violation text (PostgreSQL FK `DETAIL` echoes key values) is never returned (R-07).
---

## 9. Idempotency [APPROVED A-09, N-06; details OPEN: U-05]

### 9.1 Scope and storage [PROPOSED]

`UNIQUE (actor_kind, actor_ref, idempotency_key)` on the ledger: one key namespace per authenticated actor, shared by `progress` and `correction`. Keys therefore cannot collide across actors, commands or (by database boundary) Workspaces. The key lives on the event row, so its retention equals the ledger's; **no TTL exists**. Rejected commands store nothing (their outcome is a deterministic function of state), so a rejected request can be retried with the same key after the cause is fixed.

### 9.2 Fingerprint [PROPOSED]

Computed **inside the database** from typed parameters (the existing `submit_test_attempt` accepts a caller-supplied hash; this design does not). Format, no JSON (M-05/M-06 avoided):

```text
drc1;<command_kind>;<counter_id>;<delta normalized to unit scale, ASCII, no exponent>;
<occurred_at as integer µs since epoch UTC | "-" for correction>;<late_reason normalized | "-">;
<corrects_event_id | "-">;<correction_reason normalized | "-">
```

`SHA-256` over the UTF-8 bytes, stored with `fingerprint_version`. Normalization: NFC, trim, fixed delta text (`5` and `5.00` collapse at scale 0; the API rejects a more precise value than the unit's scale rather than rounding).

### 9.3 Algorithm (within the command, §10)

1. Take the idempotency advisory lock (K0) — makes same-key requests deterministic.
2. Acquire K1–K4 and run the authority protocol (§8.3), then K5, K6 and K7(S) in the order of §10.2. A replay is re-authorized under these same locks.
3. Look up `(actor_kind, actor_ref, key)`.
4. Found + equal fingerprint → **replay**: return the original event (no new row) only if the actor still holds authority (§8.3 step 6). Found + different fingerprint → `idempotency_key_reuse` rejection.
5. Not found → validate, insert with `ON CONFLICT DO NOTHING`; if 0 rows inserted (lost a race on a different counter with the same key), re-read and apply step 4.

### 9.4 Replay authorization [OPEN: U-05, interpretation I-2]

Recommended: a replay requires the actor to **still** hold read authority on the counter; otherwise the answer is the uniform not-found. This avoids leaking event data to a revoked actor but is a reading of "returns the original outcome" that the PO should confirm. A replay after the counter was archived still returns the original event (it creates nothing).

**Revision 3.** A replay is also a **read of source-held data**, so it additionally requires the ownership conditions of §26.2 (OG-A): under a live `frozen` or `fenced` student it is **refused**, because the Workspace cannot prove it still owns the data it would return (GAP-OG-3). This extends interpretation **I-2**.

---

## 10. Concurrency and transaction boundaries [APPROVED A-12, N-08; mechanism PROPOSED]

### 10.1 Isolation

`READ COMMITTED` with explicit row locks; each command refuses to run under any other level (§8.7). Each statement after a lock sees all committed data, so validation after lock acquisition is current. `SERIALIZABLE` was rejected: serialization failures would reject valid concurrent events unless a retry layer exists, which conflicts with **A-12** ("do not reject a valid second event merely because it is concurrent"). Waiting is permitted; rejecting is not.

### 10.2 Global lock-acquisition order [PROPOSED]

Every G-16 command acquires locks in ascending K-number and never requests a lower number than one it already holds. Rows within one table are locked in ascending primary-key order.

| Order | Lock | Mode | Taken by | Serializes against |
|---|---|---|---|---|
| **K0** | advisory xact lock on `hashtextextended('drc1:'‖actor_kind‖':'‖actor_ref‖':'‖key, 0)` | exclusive | event commands | same-key requests (a hash collision only adds waiting, never wrongly merges) |
| **K1** | `students` row `s` | `FOR SHARE` | every G-16 command | student archive, reactivation, transfer freeze/fence, and — through the anchor rule R-ORD-1a — enrollment lifecycle changes |
| **K2** | `counselor_assignments` rows of `(m, s)` | `FOR SHARE` | counselor-actor commands | assignment end, responsibility change |
| **K3** | `workspace_memberships` row `m` | `FOR SHARE` | counselor-actor commands | membership suspension, termination |
| **K4** | `membership_roles` row `(m,'counselor')` | `FOR SHARE` | counselor-actor commands | counselor role revocation |
| **K5** | `daily_routines` row | `FOR SHARE` | commands that create counters or events | routine deactivation **[OPEN: X-04]** |
| **K6** | `routine_counters` row | `FOR UPDATE` | every command on that counter; the (test-only) per-counter negative-policy projector | events, corrections, archive, revisions, policy changes — **per counter** |
| **K7** | `platform_reference_gate` | `FOR SHARE` (events, counter creation) / `FOR UPDATE` (global config and unit projector, test-only) | | global Platform reference changes |

Rules: a student-actor command skips K2–K4; counter creation has no K6 (no row yet) and instead inserts under K1–K5, K7; a per-counter policy projector takes K6 then K7 and never K1–K5; a global projector takes K7 only. The write barrier's `FOR SHARE` on the student row at insert re-enters K1, which the transaction already holds, so it waits for nothing.

Because every command on a counter takes the same exclusive K6, **both concurrent valid events are retained** (the second waits, then validates against the first's committed result) and **no increment or correction is lost**. Contention is bounded to one counter of one student.

### 10.3 Observed lock sequences of the existing commands (read at `fb192b3`; read-only analysis)

Locks are listed in acquisition order. A "join statement" is one SQL statement locking several tables with `FOR UPDATE OF …`.

| Command (file) | Observed sequence | Student before enrollment? |
|---|---|---|
| `freeze_student_for_transfer` (`workspace_transfer_freeze.sql`) | `students … FOR UPDATE` → `enrollments WHERE student_id … FOR UPDATE` (every enrollment row of the student; **no `ORDER BY`**) → `student_transfer_freezes WHERE freeze_token … FOR UPDATE` → insert freeze row, audit row | **Yes — two separate statements** |
| write barrier (`student_write_barrier` → `assert_student_not_frozen`) | `students … FOR SHARE` at each guarded row write | n/a (student only) |
| `apply_inbox_event_synthetic` (`workspace_inbox_projection.sql`; the production entry `apply_inbox_event` raises before reaching it) | `workspace_inbox_events WHERE event_id … FOR UPDATE` (only if the event exists) → `students WHERE platform_student_id … FOR UPDATE` → `enrollments WHERE student_id … ORDER BY created_at DESC LIMIT 1 … FOR UPDATE` (the latest enrollment only) → bypass-row insert; `UPDATE` enrollment; `UPDATE` assignments; `UPDATE` freeze | **Yes — separate statements** |
| `reactivate_student_enrollment` (`workspace_archive_transactions.sql`) | `students … FOR UPDATE` → `reactivation_command_log … FOR UPDATE` (if the key exists) → membership and role reads **without locks** → `student_entitlements … FOR UPDATE` → `INSERT` new enrollment and assignment → capacity → `UPDATE` enrollment, student, entitlement | **Yes** — the student is locked first; it locks no existing enrollment row |
| `archive_student_enrollment` (same file) | `archive_command_log … FOR UPDATE` (if the key exists) → **one join statement** `enrollments e JOIN students s … FOR UPDATE OF e, s` → `student_entitlements … FOR UPDATE` → ledger insert (wallet row lock) → capacity → `UPDATE` enrollment → `UPDATE counselor_assignments` (ends all active) → `UPDATE` student | **Not demonstrated** — the order inside the join statement is not specified by SQL and was not measured |
| `activate_student_enrollment_synthetic` (`workspace_activation_transactions.sql`; granted only to the synthetic executor) | `INSERT` activation log `ON CONFLICT DO NOTHING` (on conflict: log row `FOR UPDATE`) → **one join statement** `enrollments e JOIN students s … FOR UPDATE OF e, s` → assignments read **without a lock** → ledger insert, entitlement insert, capacity, `UPDATE` enrollment | **Not demonstrated** — same join statement |
| `activate_student_enrollment` (production-intended wrapper, same file) | `enrollments WHERE enrollment_id … FOR UPDATE` **alone** → `clock_timestamp()` → `resolve_student_entitlement_period()`, which **always raises** `feature_not_supported` today (OQ-CRD-3); were it ever to return, the inner function above would run and take its join statement | **No — enrollment before student.** Dormant today: the resolver raises before any student lock is requested |
| `append_workspace_governance_event` (`workspace_governance_events_draft.sql`) | advisory lock on `aggregate_type:aggregate_id` → idempotency read → actor membership read **without a lock** → target `workspace_memberships … FOR UPDATE` → ledger insert → `UPDATE`/`DELETE` of membership, role and permission rows | n/a — never touches `students`, `enrollments` or `counselor_assignments` |
| plan-item guards (`workspace_plan_items_draft.sql`) | item guard: plan-version row `FOR SHARE`, then the authority read **without locks**; status-event guard: no version lock, authority read **without locks**; then the barrier's `students FOR SHARE` (its trigger name sorts last) | n/a — OBS-2, registered separately as `WS-AUTHZ-RACE-01` |

**What SQL does and does not guarantee.** `SELECT … FROM a JOIN b … FOR UPDATE OF a, b` is **one statement**. Neither the language nor PostgreSQL's documentation specifies the order in which the two rows are locked, and an implementation may lock in `FROM`-clause order, which would put the enrollment **before** the student, the opposite of the freeze. This revision **does not assume** either order, did **not measure** it, and does **not** treat a combined statement as satisfying R-ORD-1b.

#### 10.3.1 Why G-16 adds no wait-for edge to the student/enrollment ordering question

A deadlock needs a cycle of waits. A G-16 transaction `T` holding `K0…Kj` waits only for `K(j+1)`. G-16 requests **no enrollment row lock**, so it cannot take part in a cycle formed by student/enrollment orderings among other commands (OBS-1). Its own edges run K1 → K2 → K3 → K4 → K5 → K6 → K7:

* an existing command `U` can hold a K2–K7 resource only after holding K1 exclusively (archive, reactivation and the inbox reach assignment rows only after the student; freeze and activation never request assignment rows), so no `U` holds K2 while waiting for K1 — this relies on **R-ORD-1a** and **R-ORD-2**;
* governance holds K3/K4 but never waits for K1, K2 or K5–K7 — this relies on **R-ORD-3**;
* the test-only projectors never request K1–K5 (**R-ORD-4**);
* other G-16 commands obey the same order by construction.

Hence no cycle can include a G-16 transaction **provided R-ORD-1a, R-ORD-2, R-ORD-3 and R-ORD-4 hold**. The argument does **not** depend on R-ORD-1b (student before enrollment): G-16 never takes an enrollment lock, and R-ORD-1b protects *other* commands from each other (OBS-1).

### 10.4 Requirements, conformance and lock-order defects

#### 10.4.1 Normative requirements — new and future commands, and any command a G-16 guarantee relies on

* **R-ORD-1a (anchor).** Any command that changes `students.lifecycle_state` or `enrollments.state` must take the `students` row `FOR UPDATE` before it changes either. This is what lets G-16 read `enrollments.state` (P-OWN(c)) under a `students … FOR SHARE` anchor without locking enrollment rows.
* **R-ORD-1b (order).** Such a command must take the `students` row **before** any enrollment row, **in its own statement**. A single `FOR UPDATE OF e, s` statement does not satisfy this. A student's enrollment rows must be locked in ascending `enrollment_id`.
* **R-ORD-2.** A command that ends an assignment, changes or transfers responsibility, or accepts an assignment must take K1 first, then its assignment rows in primary-key order, update them in place, and demote or end before promoting (the partial unique index already forces this).
* **R-ORD-3.** No command may request K1 or K2 while holding K3 or K4. A G-16 command acquires K5–K7 after K3/K4 by design (the order is simply ascending); a non-G-16 command that holds K3 or K4 (governance today) must not request K1, K2 or K5–K7.
* **R-ORD-4.** No command may request K1–K5 while holding K6 or K7.

These bind **new and future** commands. They are **not** a statement that existing commands satisfy them.

#### 10.4.2 Conformance of the existing commands (as read at `fb192b3`)

| Command | R-ORD-1a (anchor) | R-ORD-1b (order) | Classification |
|---|---|---|---|
| `freeze_student_for_transfer` | takes `students` exclusively (it changes no state) | **demonstrated** (two statements) | conforming on order; **NOTE-1:** the freeze locks all of a student's enrollment rows with no `ORDER BY` |
| `apply_inbox_event_synthetic` | takes `students` exclusively before changing the enrollment | **demonstrated** (separate statements; latest enrollment only) | conforming |
| `reactivate_student_enrollment` | takes `students` exclusively first | **demonstrated**; locks no existing enrollment row | conforming |
| `archive_student_enrollment` | takes `students` exclusively, inside the join statement | **not demonstrated** | **LE-1** lock-order defect — remediation required |
| `activate_student_enrollment_synthetic` | takes `students` exclusively, inside the join statement | **not demonstrated** | **LE-2** lock-order defect — remediation required |
| `activate_student_enrollment` (wrapper) | takes `students` only in the inner function, **after** an enrollment-only lock | **violates** (enrollment before student); dormant while the resolver raises | **LE-3** lock-order defect — the only violation; correct before the resolver can return |

The anchor property (R-ORD-1a) holds for every command read, so G-16's read of `enrollments.state` under `students FOR SHARE` is serialized against all of them. The order property (R-ORD-1b) is demonstrated for three of the six and **not established for the other three**. **It is not claimed that all existing commands satisfy R-ORD-1.**

#### 10.4.3 Lock-order defects LE-1..LE-3 — remediation is **required** (Supervisor decision, revision 4)

The Supervisor reviewed revision 3 and decided that **LE-1 and LE-2 are not accepted as permanent legacy exceptions** and must be remediated, and that **LE-3 must be corrected before `resolve_student_entitlement_period()` can return successfully**. This document records that decision; it does not make it and does not perform the remediation. The full analysis and the required corrections are §30.

| ID | Command | Defect | Status |
|---|---|---|---|
| LE-1 | `archive_student_enrollment` | one `FOR UPDATE OF e, s` statement; acquisition order unspecified by SQL and unmeasured | remediation **required**; no acceptance path (§30.1) |
| LE-2 | `activate_student_enrollment_synthetic` | the same statement shape | remediation **required**; no acceptance path (§30.2) |
| LE-3 | `activate_student_enrollment` (wrapper) | locks the enrollment row alone, before any student lock and before any authority check | **must be corrected before the resolver can return** (§30.3); **callable by the `runtime` role** today (§31) |

If the implementation agent later believes that a legacy exception is unavoidable, it must submit the **measured evidence and residual risk** as a separate Supervisor decision request. It may not accept an exception itself.

#### 10.4.4 Containment of the activation wrapper — superseded

Revision 3 said containment rested on whether any role was granted EXECUTE on the wrapper, which had not been analysed. **That is now verified, and the answer changes the picture:** the roles bootstrap draft grants EXECUTE on `activate_student_enrollment` to the `runtime` role, and `WS-ROLE-11` *requires* the grant. The wrapper is therefore **reachable by the application runtime role at the database-privilege level**; it is held fail-closed only by the resolver that always raises. See §30.3 and §31. The statement in revision 3 that the wrapper is "dormant" is correct for **deadlock** (it requests no further lock before raising) and **incorrect as a statement about reachability**.

#### 10.4.5 Conditions before any G-16 runtime implementation

1. **Ownership currency (P-D, §32):** an independently approved **and implemented** P-A or P-B mechanism exists. P-C is **not** accepted for production.
2. Production principal verification is approved and verified (PS-1..PS-4).
3. **LE-3 is corrected** (§30.3) before the resolver can return.
4. **LE-1 and LE-2 are remediated** (§30.1, §30.2) and the concurrency measurements of §30.5 are reported. They are not accepted as exceptions.
5. R-ORD-1a is verified for **every** command that changes enrollment or student lifecycle state, including any in files not read for this revision (§36.2).
6. The authorization-race family is remediated (§29) and verified by the tests DRC-AZR.
7. **Privilege containment is independently verified** (§31): actual grants, inherited privileges and negative privilege tests support the containment; the three runtime-granted commands are either removed from the application role's reach or independently accepted by the Supervisor with their authorization contract.
8. **Read Fencing** (§33) has an approved contract and an implementation; until then production reads stay fail-closed.
9. X-05 is decided or its fail-closed fallback is accepted; the blocked tests are resolved against decisions.
10. Student read scope (WS-ISO-01) is closed, or stays fail-closed (§8.6).
11. G-16 stays **synthetic-harness-only** with **no production write path**.

### 10.5 Observations (reported; **not** changed; **not** measured)

* **OBS-1.** The student/enrollment lock order is not uniform (§10.4.2 to §10.4.4). If those orders can interleave for one student, PostgreSQL's deadlock detector aborts one transaction (SQLSTATE `40P01`); there is no silent corruption, but retry behavior is undefined. G-16 takes no enrollment lock and does not join the ordering.
* **OBS-2.** Unlocked authority evaluation in existing consumers. **Registered as a separate security finding** in the existing unresolved-item register as `WS-AUTHZ-RACE-01` (`docs/phase2/UNRESOLVED_ITEM_REGISTER.md` and `unresolved_items.json`), with a bounded remediation proposal and regression-test requirements. It is **not** a G-16 defect, G-16 does **not** fix it, and G-16 documentation must not be presented as fixing it. **Revision 4:** by Supervisor decision the finding now covers **six** paths (§29).
* **OBS-3.** No authority-lock precedent existed; that is why §8.3 defines one.
* **OBS-4 (NOTE-1).** `freeze_student_for_transfer` locks all of a student's enrollment rows with no `ORDER BY`. It matters only if two transactions lock several enrollment rows of one student in different orders.
* **OBS-5.** `reactivate_student_enrollment` reads the actor's and the proposed counselor's membership status and counselor role without locks; archive and activation read the actor's membership status without a lock. This is the same class as OBS-2 and is listed in the register item as a sibling occurrence; the Supervisor decides whether it joins that remediation.

### 10.6 Transaction boundary

One database transaction per command: `establish_principal` → command → commit. A failure at any step rolls back the event, `event_seq` and the idempotency key atomically (**N-09**); no partial correction exists. The pure-rule functions (§11.4) are `IMMUTABLE`/`STABLE` and lock nothing.

### 10.7 Defense in depth: the command marker

Revision 1 proposed that the ledger's guard trigger re-take the counter lock so that a bypassing writer is still serialized. Revision 2 replaces that: a trigger that took K6 and then K1–K4 would invert the order of §10.2. Instead each command inserts a **transaction-scoped command marker row** (same technique as `student_write_barrier_bypass`: a `(txid, command)` row only the command's owner can write) **after** acquiring its locks, and the ledger and definition guard triggers refuse any insert that lacks the marker for the current transaction. A writer outside the command therefore cannot write at all, and no trigger ever takes a lock out of order. Archive-versus-insert, policy-change-versus-insert and configuration-change-versus-insert resolve deterministically in both orders, with commit and rollback variants (DRC-RACE, DRC-RAUTH).
---

## 11. Time, timezone and backdating [APPROVED A-13..A-20, N-11..N-14]

### 11.1 Two timestamps

`occurred_at` is user-asserted, `recorded_at` is server-authoritative and overwritten by the trigger. Both are stored and neither is ever recomputed.

### 11.2 Timezone basis [APPROVED A-17, A-18]

The timezone is the **Workspace** timezone in force at `recorded_at`, from `workspace_timezone_versions`. The event persists `tz_name`, `tz_version_id`, both resolved UTC offsets and both local dates. A later timezone change appends a version and affects only later events; stored columns are never recalculated. **Derivation always uses an explicit zone** (`timestamptz AT TIME ZONE <name>`); a cast to `date` that depends on the session `TimeZone` setting is forbidden and tested with varied session settings.

> Existing `daily_routines.timezone_name` is **not** the basis (the PO approved the *Workspace* timezone). The column is left untouched; its fate is **[OPEN: X-04]**.

### 11.3 Classification [PROPOSED; values OPEN: U-07, U-08]

```text
delay        = recorded_at − occurred_at            (elapsed seconds, not calendar days)
future       = occurred_at > recorded_at + max_future_skew        → reject
backdated    = delay > 0 beyond skew
backdated and delay > max_backdate_seconds           → reject  (outside window)
backdated and delay > late_reason_threshold_seconds  → late_reason REQUIRED (strictly greater)
delay ≤ threshold                                    → late_reason must be NULL  (no note channel, A-16; interpretation I-7)
```

Equality at the window and at the threshold is a defined boundary: equal to the window → accepted; equal to the threshold → no reason required.

### 11.4 Pure rule functions (test seam) [PROPOSED]

`drc_classify_delay(occurred, recorded, window_s, threshold_s, skew_s)` and `drc_local_date(instant, tz_name)` take explicit arguments and read no clock. The command and trigger **call them** (a catalog test asserts no second copy of the rule exists, mirroring CRD-38). This is how exact-equality boundaries are tested without faking `clock_timestamp()`.

### 11.5 Fail-closed behavior [APPROVED N-13; behavior OPEN: U-07]

* No valid configuration version in force → **event commands refuse** (recommended fallback: the feature is disabled until configuration exists; no numeric default is invented).
* No Workspace timezone version → refuse.
* No unit row for the counter's unit → refuse.
* Projection tables are **not writable at all in production** (§12.6); in the synthetic harness invalid rows (non-positive window, threshold > window, `effective_from < projected_at`) are refused at insert, so an invalid configuration cannot exist.

### 11.6 Input form [OPEN: U-09]

Recommended: the API accepts `occurred_at` only as an **absolute instant** (RFC 3339 with explicit offset or `Z`, ≤ 6 fractional digits; more digits are rejected, not rounded). Wall-clock entry is converted by the client, which removes DST gap/overlap ambiguity from the server contract. Day boundaries are half-open `[00:00:00, next 00:00:00)` in the Workspace zone. Windows and thresholds are elapsed seconds, so 23- or 25-hour days do not change them.

---

## 12. Platform-controlled vocabulary and configuration [APPROVED A-02, A-03, N-02]

### 12.1 Unit identity

Immutable rows; a change of meaning is a **new** `unit_id`. Label/localization changes are separate append-only rows. Counters reference `unit_id`; the counter's `unit_id` is immutable (**N-02**). Recommended lifecycle `active → deprecated` only (**[OPEN: U-06]**).

### 12.2 No Workspace mutation path

A catalog audit asserts that no role other than the (test-only) projector identity has INSERT/UPDATE/DELETE/TRUNCATE on any `platform_*` projection, and that the runtime/worker/exporter/synthetic-writer have SELECT only. In a production bootstrap **no projector identity exists at all** (§12.6). A Workspace role cannot create a local unit, change a unit, or flip a negative policy (**A-03, A-10**).

### 12.3 Per-counter negative-value policy

See §13. The policy lives in a Platform projection, not on the counter row, so no Workspace-writable column can carry it.

### 12.4 Staleness and distribution [OPEN: X-03]

Projection rows carry `catalog_epoch`/`source_ref`/`projected_at`. Events record the config and policy version they were evaluated against. Maximum tolerated staleness is a Platform Security parameter not chosen here; with no verified channel, projections are empty and commands fail closed.

### 12.5 Governance workflow [OPEN: X-02]

Who may publish a unit, a configuration version, or a per-counter negative policy, with what approval and audit, is unresolved (PO §3, last bullet). The design requires only that every change is an append-only, attributable Platform record.

### 12.6 Projection writes are disabled until X-03 is approved and verified

The Platform projections (`platform_counter_units`, `platform_counter_unit_labels`, `platform_routine_config_versions`, `platform_counter_negative_policy_versions`) are **unusable for writes** in this design:

1. `platform_projection_config.mode` defaults to `'disabled'`. A guard trigger on every projection table refuses INSERT, UPDATE, DELETE and TRUNCATE for **every** role, including the table owner's functions, while the mode is `'disabled'`.
2. `'synthetic_test'` can be set only by a superuser test harness, and then only a NOLOGIN test-only projector identity (F-05 identity check) may write, and only rows whose `source_ref` matches `^synthetic-test-`. A `CHECK` on `source_ref` makes a non-test row **impossible to store** (the technique used for `principal_assertion_keys`), so the flag is not the only barrier.
3. A production bootstrap creates **no** projector role and grants **no** DML on any projection.
4. Enabling any non-synthetic distribution requires a **reviewed schema change** after the X-03 channel is approved and verified. It is not a configuration flip.
5. With empty projections every event command fails closed (`config_unavailable`, `unit_unavailable`).

This is a design statement only: no table, trigger, role or grant is created by this document.
---

## 13. Negative-value policy [APPROVED A-10, N-09]

| Aspect | Design |
|---|---|
| Default | Prohibited. No policy row ⇒ prohibited. |
| Enable | Only via a Platform policy version for that **counter**. |
| Evaluated on | The guard trigger, under the counter lock, using the policy version in force at `recorded_at`; the version id is stored on the event. |
| Scope of "negative" | **[OPEN: U-03]** recommended: the policy governs both the **sign of a progress delta** (positive-only when prohibited) and the **bucket total floor** (≥ 0 when prohibited). |
| Failure | Atomic: the whole command rolls back (no event, no `event_seq` consumed, no idempotency key stored). |
| Tightening while a bucket is already negative | **[OPEN: X-02]** recommended: forbid publishing a prohibiting policy while any bucket of that counter is negative, checked under K6, so "prohibited ⇒ no negative bucket" stays a universal invariant. |

---

## 14. Archive behavior [APPROVED A-11, N-10]

`ArchiveRoutineCounter` takes K1–K4 (authority, §8.3) and then K6 (§10.2), sets `lifecycle_state='archived'`, `archived_at`, `archived_by_*`. The guard trigger on the ledger reads the counter state under the same lock, so an in-flight event and an archive serialize in both orders (event first → committed and retained, archive waits; archive first → event refused). Archived counters, their versions, events and totals remain readable. No reactivation exists. Re-issuing archive on an archived counter is a no-op returning the existing state (natural idempotency; no key required). A replacement measurement uses a **new** counter with a new key (**U-10**).

---

## 15. Derived values [APPROVED A-08, N-07, N-15; caching OPEN: U-11]

* `routine_counter_bucket_totals_v`: `(counter_id, bucket_local_date, total = sum(delta), event_count, last_event_seq)`.
* `routine_counter_state_v`: totals joined with the target in force for that bucket date.
* Both views are created `WITH (security_invoker = true)` so row-level security applies to the **caller**, not the view owner (a default definer-style view would bypass RLS — R-15).
* The views expose raw values only. **No completion percentage, ratio, "target met" flag, mastery, risk or recommendation** exists anywhere (**N-15**); a catalog scan for such columns/functions is part of the regression suite.
* **Recommended v1: no stored aggregate.** Authoritative checks (floor, correction bound) read the ledger under K6. A transactionally maintained totals table is pre-designed as a rebuildable evolution (needs a verify/rebuild function and reconciliation tests) and requires no PO decision; any eventually consistent read exposed as authoritative does.

---

## 16. Index, key and constraint catalog

| Object | Kind | Purpose | Backs |
|---|---|---|---|
| `routine_counters` PK(`counter_id`) | PK | identity | A-01 |
| `routine_counters` UNIQUE(`routine_id`,`counter_key`) | UNIQUE | stable key per routine | A-01, U-10 |
| `routine_counters` UNIQUE(`counter_id`,`routine_id`,`student_id`) | UNIQUE | composite FK target | N-01, N-05 |
| `routine_counters` FK(`routine_id`,`student_id`) → `daily_routines` | FK | same routine and student | N-01 |
| `routine_counters` FK(`unit_id`) → `platform_counter_units` | FK | controlled vocabulary | A-02, N-02 |
| `routine_counter_versions` UNIQUE(`counter_id`,`version_no`) | UNIQUE | history order | U-02 |
| events PK(`event_id`) | PK | identity | A-08 |
| events FK(`counter_id`,`routine_id`,`student_id`) | FK | ownership | N-01 |
| events UNIQUE(`counter_id`,`event_seq`) | UNIQUE | total order, gaplessness | N-08 |
| events UNIQUE(`actor_kind`,`actor_ref`,`idempotency_key`) | UNIQUE | idempotency | A-09, N-06 |
| events UNIQUE(`event_id`,`counter_id`,`event_kind`,`bucket_local_date`) + self FK | UNIQUE/FK | correction link integrity | A-07, N-05 |
| events FK(`actor_student_id`) / FK(`actor_membership_id`) | FK | actor existence | A-05 |
| events FK(`tz_version_id`), FK(`backdating_config_version_id`), FK(`negative_policy_version_id`) | FK | provenance | A-13..A-20, N-12 |
| events INDEX(`counter_id`,`bucket_local_date`) INCLUDE(`delta`) | INDEX | bucket sums, floor | N-09, §15 |
| events INDEX(`corrects_event_id`) | INDEX | correction bound | U-04 |
| events INDEX(`student_id`,`bucket_local_date`) | INDEX | student/day reads | §15 |
| All tables | rule | **no `ON DELETE`/`ON UPDATE` actions**; every table has a PK | CUR-09, SEC-05 |

---

## 17. Privileges, RLS and integration with existing guards [PROPOSED]

1. **New NOLOGIN owner roles** per Workspace (`…_counter_cmd_owner`, and a test-only `…_platform_projector`) following the F-05 identity pattern, with transitive-reach checks from every application role (F05-17..23 extension). The bootstrap must **register** them as reviewed NOLOGIN owners in `iso_rls_bypass_roles`; otherwise ISO-RLS-C3 fails by name, which is the intended fail-closed behavior. G-16 needs its own privileged-identity registry because `plan_privileged_identities.purpose` admits only two purposes by CHECK.
2. **Lock-only grants:** a command owner needs `UPDATE` to take `FOR UPDATE`/`FOR SHARE`; use column-level lock-only grants on a non-meaningful column (activation-owner precedent), plus guard triggers that refuse any real change. The owner needs lock grants on `students`, `counselor_assignments`, `workspace_memberships`, `membership_roles` and `daily_routines`; these are **lock-only** and add no write capability.
3. **RLS and student read scope (fail-closed).** The catalog-driven generator enables and forces RLS with the mandatory RESTRICTIVE principal fence on the three student-scoped tables automatically. Under that fence an application role reads a row only when the verified principal is a counselor for whom `counselor_may_access_student` holds; a student principal reads **nothing**. G-16 adds **no student SELECT policy** and does not decide what a student may read (**R-21**; WS-ISO-01 student read scope stays open). Reads therefore reach any actively assigned, accepted counselor; **writes** reach only the responsible counselor (§8.2). Unknown roles fail closed.
4. **Projection tables** carry no student data, are readable by application roles, and are **not writable by anyone in production** (§12.6).
5. **Transfer freeze:** all three student-scoped tables carry `student_id`, so the catalog-driven write barrier must pick them up; FRZ-01/01b must list them with no hole. Counter creation, revision and archive are also refused for a frozen student.
6. **Clock discipline:** no `now()`/`CURRENT_TIMESTAMP` in any new function or view (CLK-01 will fail by name otherwise).
7. **SECURITY DEFINER hygiene:** pinned `search_path = pg_catalog, pg_temp`, NOLOGIN non-superuser owner, EXECUTE revoked from PUBLIC (SEC-01..10).
8. **Retention:** register the three tables in `retention_entity_types` (uuid keys); legal holds apply; the disposition gate stays fail-closed (Q-020). Immutability and any future erasure obligation are in tension (R-14).
9. **Free text** (`late_reason`, `correction_reason`): bounded length (T-03), no plaintext contact data (reuse the OPS-17 payload pattern — evaluation recommended), never logged.
---

## 18. API command contracts (logical; transport-agnostic) [PROPOSED]

Decimals travel as **strings** (ASCII digits, optional single `.`; no exponent, sign only `-`, no Persian/Arabic-Indic digits — the UI converts). Timestamps are RFC 3339 with offset. Identity is never a field. Error codes are logical names; HTTP mapping is a later-phase (G-27) concern.

### 18.0 Responses to student principals (until WS-ISO-01 closes student read scope)

A student principal receives only `{ outcome, event_id }` from an append command, and the uniform not-found from every read in §18.4 (§8.6). Counselor principals receive the full event record for counters they may read.

### 18.1 `AppendProgressEvent`

| Field | In/derived | Rule |
|---|---|---|
| `counter_id` | in | must be visible and writable by the principal |
| `delta` | in (string) | scale ≤ unit scale; bounds; sign per policy; ≠ 0 |
| `occurred_at` | in | absolute instant; §11 |
| `late_reason` | in, conditional | required iff delay > threshold; otherwise must be absent |
| `idempotency_key` | in | §9; required |
| actor, `authn_event_ref`, `recorded_at`, `event_seq`, tz, offsets, local dates, `bucket_local_date`, versions, fingerprint | **derived** | caller cannot supply |

Success: `{ outcome: "created" | "replayed", event }`. Errors: `unauthenticated`, `not_found` (uniform), `forbidden`, `counter_archived`, `routine_inactive` (X-04), `config_unavailable`, `timezone_unavailable`, `unit_unavailable`, `invalid_delta`, `negative_value_prohibited`, `future_occurred_at`, `backdating_window_exceeded`, `late_reason_required`, `late_reason_not_allowed`, `idempotency_key_reuse`, `frozen_student`.

### 18.2 `AppendCorrectionEvent`

Input: `counter_id`, `corrects_event_id`, `delta` (compensating, sign and bound per U-04), `correction_reason`, `idempotency_key`. Derived as above plus `bucket_local_date` inherited from the original and `occurred_at = recorded_at`. Extra errors: `correction_not_authorized`, `correction_target_invalid`, `correction_bound_exceeded`, `correction_reason_required`.

### 18.3 `CreateRoutineCounter` / `ReviseRoutineCounter` / `ArchiveRoutineCounter` **[OPEN: U-10]**

Definition commands use **natural idempotency**, not keys: create is keyed by `(routine_id, counter_key)` and compares parameters; revise carries `expected_version_no` (stale ⇒ `version_conflict`); archive is state-idempotent. Fields: `routine_id`, `counter_key`, `unit_id` (must be an `active` projected unit), `display_name`, `target_value`, `effective_from_local_date`.

### 18.4 Reads

`GetCounterState(counter_id, bucket_local_date?)`, `ListCounterEvents(counter_id, after_event_seq?, limit)` (ordered by `event_seq`, includes correction links), `ListRoutineCounters(routine_id)`. All through the security-invoker views/RLS; uniform not-found. For a **student principal** every read returns the uniform not-found until WS-ISO-01 closes student read scope (§8.6).

### 18.5 Platform commands (not exposed to Workspace API) [OPEN: X-02, X-03]

`PublishCounterUnit`, `DeprecateCounterUnit`, `PublishRoutineConfigVersion`, `SetCounterNegativePolicy`. Their RBAC, maker-checker and signing are unresolved; the design needs only that each produces an append-only attributable record delivered through the verified projector.

---

## 19. Error model and information hygiene [PROPOSED]

* Never return raw SQLSTATE detail, constraint names with key values, or stack traces.
* Uniform not-found for missing, foreign or unreadable objects; no timing difference is promised, but no branch touches ledger rows before authorization.
* Rejections are not stored; there is no "failed attempt" table in v1 (reduces both PII and state-growth risk). Security-relevant denials go to the existing audit path with ids only — never reasons, never payload text.

---

## 20. Security risks

| ID | Risk | Mitigation in this design | Residual / owner |
|---|---|---|---|
| R-01 | Forged or lifted actor identity | no actor parameters; verified principal only; trigger re-checks | PS-1..PS-8 production verifier open — Platform Security |
| R-02 | Forged Platform projection (poisoned unit/config/policy) | projector-only writes; immutable meaning; insert-time validation; version stored on every event | channel signing (X-03) — Platform Security |
| R-03 | Lost update / double correction | exclusive per-counter lock; cumulative bound in trigger | lock-order review vs existing commands |
| R-04 | Archive/policy/config racing with insert; deadlock | single total lock order K0–K7 (§10.2); command marker instead of an out-of-order trigger lock (§10.7) | Supervisor to verify against existing commands (OBS-1) |
| R-05 | Idempotency abuse (cross-actor oracle, payload swap) | actor-scoped key; DB-computed fingerprint; advisory lock | — |
| R-06 | Replay leaks data to a revoked actor | replay re-authorizes (I-2) | PO clarification |
| R-07 | Existence oracle via errors / FK detail | uniform not-found; no raw DB text | API-phase tests |
| R-08 | Ledger tampering by owner/superuser | no privilege to apps; triggers; TRUNCATE guards | owner/superuser residual (SEC-08, F05) — Operations |
| R-09 | Client-asserted time abuse; clock regression | window + skew bounds; `recorded_at` forced; per-counter `event_seq` independent of clock | skew values (U-08) |
| R-10 | Timezone pitfalls (session `TimeZone`, tzdata drift) | explicit zone; stored offsets and dates | — |
| R-11 | Numeric abuse (NaN, Infinity, scale, overflow, float) | explicit CHECKs; per-unit bounds; strings on the wire | bounds values (U-01) |
| R-12 | Free-text reasons: PII, log leakage, length DoS | length bound; contact-pattern refusal evaluation; never logged | T-03 value |
| R-13 | Unbounded growth (counters per routine, events) and lock contention | per-counter (not global) locking; counts bounded by review parameters | T-05, T-06 |
| R-14 | Immutable ledger vs erasure/retention | retention registry, legal hold, fail-closed disposition gate | Q-020 — PO/Legal |
| R-15 | RLS bypass through views; cross-reference FKs missing | `security_invoker` views; composite FKs; catalog audits | — |
| R-16 | Stale authority via "author" clause | author clause requires live authority (I-1) | PO clarification |
| R-17 | Freeze coverage gap | catalog-driven barrier; FRZ-01b audit | — |
| R-18 | Aggregate drift if a cache is added | none in v1; rebuild + reconcile if added | U-11 |
| R-19 | Misconfiguration (e.g. enormous window) | threshold ≤ window; positive values; maker-checker | X-02 — PO |
| R-20 | SECURITY DEFINER hygiene | pinned path, NOLOGIN owner, REVOKE PUBLIC | — |
| R-21 | Student read scope not yet defined in WS-ISO-01 | fail-closed: student principals read nothing; no student policy added; student responses minimized (§8.6) | WS-ISO-01 closure |
| R-22 | Authority revoked between the check and the commit (H-01) | lock-then-evaluate under K1–K4 (§8.3); predicate re-evaluated after locks, never trusting establishment time | liveness only: bounded `lock_timeout` (T-09); READ COMMITTED required |
| R-23 | Existing consumers evaluate authority without locks (OBS-2, OBS-5) | G-16 does not inherit it; registered as `WS-AUTHZ-RACE-01` | Supervisor — outside G-16 |
| R-24 | Possible student/enrollment lock-order inversion among existing commands (OBS-1); legacy exceptions LE-1..LE-3 | G-16 takes no enrollment locks and obeys R-ORD-1a, R-ORD-2..4; its cycle argument does not depend on R-ORD-1b (§10.3.1) | Supervisor — remediate or accept LE-1..LE-3 (§10.4.3); not measured |
| R-25 | A Workspace cannot prove current ownership generation (GAP-OG-1..7) | OG-A local proof set; refuse on any ambiguity; the freeze-before-switch premise is stated, not claimed as proven (§26) | X-06 / X-07 — Platform Security, Supervisor, Product Owner |
| R-26 | The runtime role holds EXECUTE on definer commands (archive, reactivation, activation wrapper) that trust a caller-supplied actor; the synthetic-only containment is not supported for them (PRIV-F1, PRIV-F2) | recorded; no privilege changed; matrix and negative tests specified (§31, DRC-PVL) | Supervisor decision request `WS-PRIV-CONTAIN-01` |
| R-27 | No read path is fenced by ownership generation (RF-01..RF-16, §33) | production reads stay fail-closed until a contract is approved; RLS is stated not to suffice | X-08 / `WS-READ-FENCE-01` — Platform Security, Product Owner |
| R-28 | Authority changes between check and commit in six write paths (§29), and a naive actor-then-target lock in governance would deadlock (AZ-6) | lock-then-evaluate per path; ascending membership-id ordering; no single order assumed (§29.4) | `WS-AUTHZ-RACE-01` — Supervisor; mandatory before any production plan-item write path |

---

## 21. Required additive changes to existing objects — **NOT performed**

1. `daily_routines`: add `UNIQUE (routine_id, student_id)` (composite FK target). Existing rows unaffected.
2. New Workspace tables: `routine_counters`, `routine_counter_versions`, `routine_counter_events`, `platform_counter_units`, `platform_counter_unit_labels`, `platform_routine_config_versions`, `platform_counter_negative_policy_versions`, `workspace_timezone_versions`, `platform_reference_gate`.
3. New roles and grants per §17; no application EXECUTE or DML grant.
4. Extend: restrictive RLS fence, write barrier, TRUNCATE guards, retention registry, CLK-01 and SEC catalog scans (they are catalog-driven and will cover the new objects automatically — that is the point).
5. Decide the fate of `daily_routines.timezone_name` (X-04).
6. Update `UNRESOLVED_ITEM_REGISTER` / `unresolved_items.json` with U-xx / X-xx (Supervisor reconciliation; not done here).
7. G-26: a clean-install and upgrade migration fixture for all of the above (no migration chain exists yet).
8. A G-16 privileged-identity registry (the existing `plan_privileged_identities.purpose` CHECK admits only two purposes).
9. Registration of the new NOLOGIN owner roles in `iso_rls_bypass_roles` (ISO-RLS-C3 classification).
10. `drc_command_context` — the transaction-scoped command marker table of §10.7 (owner-only).
11. `platform_projection_config` and the projection write guards of §12.6.
12. Lock-only grants to the command owner on `students`, `counselor_assignments`, `workspace_memberships`, `membership_roles`, `daily_routines` (§17.2).
13. **Required future implementation (Supervisor decisions, revision 4) — documented, not performed:** remediate LE-1, LE-2 and LE-3 (§30); add lock-then-evaluate to the six-path authorization-race family (§29); no SQL is changed by this document.

---

## 22. Dependencies and blockers

| Blocker | Effect on G-16 |
|---|---|
| PS-1..PS-8 (production verifier, keys, channel) | event commands runnable only in synthetic harness |
| WS-ISO-01 student read scope, background-job identity | student reads stay **fail-closed**; any worker use unresolved |
| X-05 enrollment-state narrowing of write authority | P-OWN(c) is a provisional fail-closed fallback (§8.2) |
| LE-1..LE-3 (`WS-LOCK-ORDER-01`) | remediation **required**; no acceptance path; LE-3 before the resolver can return (§30); G-16's cycle argument (§10.3.1) holds only if R-ORD-1a, R-ORD-2, R-ORD-3 and R-ORD-4 hold |
| X-06 ownership-generation currency proof | G-16 runtime is blocked until a proof is approved or freeze-only discipline is accepted (§10.4.5, §26) |
| X-07 transfer-manifest eligibility of G-16 data; cross-Workspace key and actor mapping | GAP-OG-6, GAP-OG-7 |
| `WS-AUTHZ-RACE-01` six-path family | mandatory before any production plan-item write path (§29) |
| `WS-PRIV-CONTAIN-01` runtime EXECUTE on definer commands | independent verification of privilege containment before any write path is enabled (§31) |
| X-08 / `WS-READ-FENCE-01` Read Fencing | production reads stay fail-closed until a contract is approved and implemented (§33) |
| X-06 / `WS-OWN-CURRENCY-01` | gate policy P-D adopted; runtime needs an approved and implemented P-A or P-B (§32) |
| X-03 reference-data distribution | projections empty ⇒ all event commands fail closed |
| X-01 aggregation bucket | read models and floor scope |
| U-01..U-11, X-02, X-04 | see `G16_UNRESOLVED_DECISIONS.md` |
| G-26 migration framework | no migration chain to add tables to |
| Exact-head CI | none exists for any G-16 object |

---

## 23. Traceability: approved rules → design → tests

| Rule | Design § | Test group (`G16_ACCEPTANCE_TEST_PLAN.md`) |
|---|---|---|
| A-01 | 4.1, 16 | DRC-SCH |
| A-02, A-03, N-02 | 4.4, 12 | DRC-UNT, DRC-PLT |
| A-04, A-05, N-03 | 8 | DRC-AUT, DRC-PRD, DRC-RAUTH |
| A-06, A-07, N-04, N-05 | 4.3, 5.3, 8.2–8.5 | DRC-COR, DRC-LED, DRC-SCH, DRC-PRD |
| A-08, N-07 | 7, 15 | DRC-LED, DRC-AGG |
| A-09, N-06 | 9 | DRC-IDM |
| A-10, N-09 | 13 | DRC-NEG |
| A-11, N-10 | 14 | DRC-ARC |
| A-12, N-08 | 10 | DRC-RACE, DRC-RAUTH, DRC-LCK |
| A-13, A-14, A-15, A-16, A-19, A-20, N-11, N-13, N-14 | 11 | DRC-TIM, DRC-CFG |
| A-17, A-18, N-12 | 11.2 | DRC-TZ |
| N-01 | 4.1, 4.3, 16 | DRC-SCH, DRC-ISO |
| N-15 | 15 | DRC-REG |
| Saga contract invariants 3, 5, 9, 10 (not PO rules) | 26 | DRC-OWN |
| R-ORD-1a/1b, LE-1..LE-3 | 10.3–10.4 | DRC-LCK |
| Supervisor decisions, revision 4 (six-path family, LE-1..3, privileges, Read Fencing, lifecycle) | 29–35 | DRC-AZR, DRC-LEK, DRC-PVL, DRC-RDF, DRC-TLM, DRC-OWN-27..32 |

---

## 24. Document control

* This document does **not** assert that any schema, function, role, test or CI run exists for G-16.
* It does not decide any item in `G16_UNRESOLVED_DECISIONS.md`; recommendations are not decisions. Revision 2 adds one open item, **X-05**; revision 3 adds two more, **X-06** and **X-07**. None is decided here.
* It does not modify `SUPERVISOR_REVIEW.md`, any SQL draft, `main`, PR #12 or PR #14, and it was not merged, rebased or force-pushed.
* Revision 3 is documentation only: no SQL, migration, runtime code, API, UI, privilege or key was added or changed.
* Revision 4 is documentation only: no SQL, migration, runtime code, API, UI, database role, privilege, key or workflow was changed; no Product Owner or Platform Security decision was made; `WS-AUTHZ-RACE-01` is not closed.
* Final status: **READY FOR ANOTHER INDEPENDENT SUPERVISOR REVIEW — NOT APPROVED.** Neither G-16 nor Phase 2 is approved.

---

## 25. Revision 2 — change summary (Supervisor finding H-01)

| # | Supervisor request | Where addressed | Result |
|---|---|---|---|
| 1 | Verify `counselor_is_responsible_for` exists; do not call it existing unless implemented | §8.0, §2.2 | **Exists** in `workspace_principal_assertion_draft.sql`, as draft SQL only; exact body and omissions stated; revision 1's wording corrected |
| 2 | Define the exact responsible-counselor predicate (membership, role, assignment, `is_responsible`, student/enrollment/Workspace ownership) | §8.2 | P-RC (canonical, three clauses), P-OWN (Workspace, transfer fence, provisional X-05 conjunct), P-STU |
| 3 | Concurrency-safe protocol vs assignment end / responsibility change / suspension / termination / role revocation | §8.3, §8.4 | lock-then-evaluate under K1–K4 `FOR SHARE`; both commit orders specified; grants cannot cause a false allow |
| 4 | Row locks, global acquisition order, reconciliation with freeze, governance, archive; no cycle | §10.2–§10.5 | order K0–K7; per-command reconciliation table; cycle argument with obligations R-ORD-1..4; pre-existing observations OBS-1..3 reported, not changed |
| 5 | Planned regression cases for membership suspension/revocation racing with append, both commit orders | `G16_ACCEPTANCE_TEST_PLAN.md` DRC-RAUTH, DRC-LCK | 14 + 6 new IDs |
| 6 | Assigned-but-not-responsible counselors cannot append progress or corrections | §8.5 | explicit; DRC-PRD-07, AUT-25, AUT-26 |
| 7 | Student read scope stays fail-closed until WS-ISO-01 closes it | §8.6, §17.3, §18.0 | student principals read nothing; no student policy; minimal responses; revision 1 error corrected |
| 8 | Platform projections unusable for writes until X-03 is approved and verified | §4.4, §12.6 | `disabled` by default, test-only synthetic rows, no production projector, reviewed schema change to enable |
| 9 | Preserve unresolved PO decisions | `G16_UNRESOLVED_DECISIONS.md` | U-03, U-04, U-07, U-08, U-09, U-10, X-01, X-02, X-04 untouched; X-05 added as **open** |
| 10 | Recommendations are not decisions | §0, §24 | unchanged |
| 11 | Do not change the meaning of approved rules | §0.1, §23 | A-xx / N-xx untouched; the X-05 conjunct is a labelled fallback that removes no approved authority |
| 12 | No SQL, migrations, runtime privileges, API/UI, production keys, real data, executable write paths | whole document | none added |
| 13 | Do not modify `SUPERVISOR_REVIEW.md`, `main`, PR #12, PR #14 | §24 | none modified |
| 14 | No merge, rebase or force-push | §24 | none performed |

### 25.1 What was read for revision 2, and what was not

**Read in full from `49c5b48…`:** `workspace_principal_assertion_draft.sql`, `workspace_counselor_scope_draft.sql`, `workspace_counselor_rls_draft.sql`, `workspace_schema_draft.sql`, `workspace_transfer_freeze.sql`, `workspace_archive_transactions.sql`, `workspace_activation_transactions.sql`, `workspace_governance_events_draft.sql`, `workspace_plan_items_draft.sql`.

**Not read:** `workspace_operations_draft.sql`, `workspace_roles_setup_draft.sql`, `workspace_inbox_projection.sql`, `workspace_assessment_exam_draft.sql`, the `*_CONTRACT.md` documents, and everything under `docs/phase2/workspace/tests/`. Statements such as "the only consumer found", "no command was found" and the per-command lock sequences in §10.3 are therefore **limited to the files above**. The operations draft is known to call `counselor_may_access_student` (its notification recipient rule), and the roles-setup draft fills `iso_principal_required_roles` and grants EXECUTE on the principal functions; neither was analysed for lock behavior. The Supervisor should treat §10.3 as complete only for the nine files listed.

Code search through the available GitHub connector returned no results and flagged itself incomplete, so no repository-wide search was relied on.

---

## 26. Ownership generation and transfer fencing (revision 3)

**Status:** a specification of what G-16 requires and of what the existing drafts can and cannot prove. **No mechanism is invented here.** Where the drafts provide no proof, the gap is stated.

### 26.1 What the contracts and drafts say

* The Control Plane is the sole authority for owner and ownership generation; a Workspace holds a projection (`CROSS_WORKSPACE_TRANSFER_SAGA_CONTRACT.md` §1–§2; `TRANSFER_SAGA_OUTBOX_INBOX_RECOVERY_CONTRACT.md` §1).
* Saga invariants that matter here: every command is scoped to an immutable case, student, Workspace pair **and expected generation** (inv. 5); no user-supplied tenant, generation or routing hint is trusted (inv. 6); every handler rejects stale or impossible generations (inv. 9); unavailable or ambiguous ownership means deny (inv. 10); after the switch the source's generation N is permanently stale and every source mutation and access path fails closed (inv. 3).
* The Workspace database stores the generation only as `enrollments.ownership_generation`, plus a freeze record in `student_transfer_freezes` (`frozen`, `unfrozen`, `fenced`).
* The write barrier (`assert_student_not_frozen`) consults **only** `student_transfer_freezes`. It does not read `ownership_generation`.
* The generation comparisons that exist: the freeze compares a **caller-supplied** `p_source_generation` with `max(ownership_generation)` over all of the student's enrollments; the inbox compares the event's generation with that of the **latest-created** enrollment (accepts exactly N+1, ignores `≤` local as stale, quarantines `> local + 1`); archive and activation compare a caller-supplied `p_expected_generation` with the enrollment's.
* The inbox's production entry point `apply_inbox_event` always raises (OQ-SAGA-1; PS-1..PS-4, PS-6). The working projection exists only as `apply_inbox_event_synthetic`.
* The contracts require a Workspace to "verify current CP owner and generation from a trusted CP decision (or bounded-freshness proof; fail closed when stale)" (recovery §3.1; saga §5.4). **No draft implements that.**

### 26.2 The invariant G-16 requires

**OG-A — local proof set.** A G-16 command may write, and a replay may return stored data, only if — with `students … FOR SHARE` held (K1) — **all** of the following hold. Any element that is false, missing or ambiguous means **refuse**.

1. *Workspace identity.* The verified principal's Workspace equals `workspace_profile.workspace_id` (`establish_principal`).
2. *Student identity.* The counter's student exists as exactly one local `students` row.
3. *Current local enrollment.* The student has **exactly one** enrollment in a non-terminal state (the partial unique index allows at most one), whose `ownership_generation` is non-NULL and ≥ 1 and which, under the provisional X-05 fallback, is `active`. Zero non-terminal enrollments, or only terminal ones such as `ended` or `archived`, means refuse.
4. *No freeze or fence.* `student_transfer_freezes` has no row for the student in state `frozen` or `fenced`.
5. *(future)* a currency proof **P** (OG-D), when one exists.

**OG-B — what OG-A establishes, and what it does not.** OG-A establishes that **this Workspace has not been told that it lost the student and has not frozen the student**. It does **not** establish that the Control Plane still names this Workspace as owner at the locally projected generation. The two diverge when the Control Plane has switched to N+1 while this Workspace has recorded neither a freeze nor a fence: through delivery delay or partition, or, in the production-intended configuration, indefinitely, because the inbox refuses to apply events.

**OG-C — how the contracts close that window.** By ordering, not by a command-level check: the contracts require a durable source freeze **before** the switch, and revalidation of the freeze receipt at cutover (saga §8; recovery §5). With the freeze present, OG-A.4 refuses every G-16 write whether or not any inbox event was delivered, and `frozen` and `fenced` refuse identically. This premise is enforced on the **Control Plane** side and is **not provable from a Workspace database**.

**OG-D — currency proof (gap).** No draft lets a command prove that the generation it relies on is current. G-16 commands carry **no** generation, tenant or owner input (saga inv. 6), and this design does **not** add a caller-supplied generation: such a value, compared with the local projection, would prove only that the caller knows the projection. Whether a proof **P** is a synchronous Control Plane consult or a cryptographically verifiable bounded-freshness assertion — the two forms the contracts name — is **undecided** (**X-06**).

**OG-E — refusal.** Whenever OG-A cannot be established, the command returns the uniform not-found (internal reason `ownership_unavailable`) and writes nothing: no event row, no `event_seq`, no idempotency key. A replay under a live freeze or fence is refused too, because it would return source-held data the Workspace cannot prove it still owns.

**OG-F — scope.** No generation column is added to the G-16 ledger in this revision. Whether the ledger should record the **locally projected** generation as evidence (not proof) is recorded under X-06.

### 26.3 Gaps — stated; none is closed by G-16

| ID | Gap |
|---|---|
| GAP-OG-1 | No command-level currency proof exists in any draft: writes carry no generation, and the barrier is keyed on freeze state only. |
| GAP-OG-2 | The contracts' requirement to verify owner and generation against the Control Plane or a bounded-freshness assertion is not implemented in the Workspace drafts. The inbox compares only with the local projection; the freeze compares a caller-supplied value. |
| GAP-OG-3 | In the production-intended configuration the Workspace cannot observe the switch, so a freeze stays `frozen` rather than becoming `fenced`. Writes are still refused. But (a) `unfreeze_student_after_abort` checks only the fence flag and applied inbox events, neither of which can occur, so protection after the switch rests on the controller never issuing it; the contract's "only after the Control Plane confirms pre-switch" is not implemented in the Workspace draft; and (b) read fencing after the switch (saga §8) is not implemented: row-level security does not consult freeze or fence state. |
| GAP-OG-4 | "Current local enrollment" has no single definition: the freeze uses `max(ownership_generation)` over all enrollments, the inbox uses the latest-created enrollment, and the unique index covers only non-terminal states. |
| GAP-OG-5 | Nothing marks a destination enrollment as staged and not yet authoritative: lifecycle `state` is not an ownership state, and destination staging isolation is recorded as not implemented. A destination write before activation is blocked by no ownership mechanism; under the X-05 fallback it is blocked only incidentally, because the enrollment is not `active`. |
| GAP-OG-6 | Cross-Workspace continuity of idempotency keys and actor identity is undefined; G-16 claims no replay detection across Workspaces. |
| GAP-OG-7 | G-16 data is not part of any transfer manifest (allowlist-based, recovery §4); whether counters and events transfer is undecided (**X-07**). |

### 26.4 Fail-closed expectations for the five required scenarios

| Scenario | Expected (fail-closed) | Mechanism today | Tests |
|---|---|---|---|
| **S1** a stale source generation writes after the freeze | refuse; no event, `event_seq` or key | OG-A.4 (the barrier), whether the freeze is `frozen` or `fenced` | DRC-OWN-01..05 |
| **S2** a delayed source command arrives after cutover | refuse | judged by the state **at execution**, not at creation: OG-A.3 and OG-A.4. If the source was **never frozen** and has not observed the switch, the Workspace **cannot** refuse (GAP-OG-1/2): the expected result is refuse, the test is **blocked** on X-06, and no pass is claimed | DRC-OWN-06, -07 |
| **S3** a destination command before ownership activation | refuse | no local student, or an enrollment that is not `active` (X-05 fallback — **incidental**, not an ownership proof, GAP-OG-5) | DRC-OWN-08..13 |
| **S4** a command races the transfer freeze | exactly one of: committed before the barrier (retained, `recorded_at ≤ barrier_completed_at`) or refused after it; nothing after the watermark | K1 `FOR SHARE` against the freeze's `FOR UPDATE`; both FK and non-FK modes | DRC-OWN-14..18 |
| **S5** a replay from an earlier ownership generation | refuse; return nothing | frozen/fenced refusal (a replay is a protected read); consumed nonce; wrong-Workspace assertion; stale inbox event ignored. A cross-Workspace key replay is **not claimed** (GAP-OG-6) | DRC-OWN-19..26 |

### 26.5 Not decided here

Who may supply **P** and how (X-06); whether G-16 data is in the transfer manifest and how keys and actors map across Workspaces (X-07); and the X-05 enrollment-state question. Nothing in this section chooses an algorithm, key, channel or threshold. **Revision 4:** the Supervisor adopted gate policy P-D (§32); X-06 stays open.
---

## 27. Revision 3 — change summary (remaining Supervisor findings)

| # | Finding | Where addressed | Result |
|---|---|---|---|
| 1 | R-ORD-1 must be reconciled with existing command behavior | §10.2 (K1 note), §10.3 to §10.5, §20 (R-24), §21.13, §22 | R-ORD-1 is split into **1a (anchor)** and **1b (order)**. The exact lock sequences of the four named commands, and of governance, the inbox and the plan guards, were read at `fb192b3`. A conformance matrix, legacy exceptions **LE-1..LE-3**, a precise remediation and containment for the activation wrapper (§10.4.4) and conditions before G-16 runtime implementation (§10.4.5) are recorded. It is **not** claimed that all existing commands satisfy R-ORD-1, and a combined `FOR UPDATE OF e, s` statement is **not** assumed to fix the order. |
| 2 | Ownership-generation and transfer-fencing guarantees must be explicit and testable | §26, §9.4, §8.2, `G16_UNRESOLVED_DECISIONS.md` (X-06, X-07), test plan DRC-OWN | invariant OG-A..OG-F; gaps GAP-OG-1..7 stated; five scenarios with fail-closed expectations; planned IDs DRC-OWN-01..26 and DRC-OWN-GAP-01..03; no mechanism invented |
| 3 | OBS-2 must be registered as a separate security finding with a remediation path | §10.5; `docs/phase2/UNRESOLVED_ITEM_REGISTER.md` and `docs/phase2/unresolved_items.json`, item `WS-AUTHZ-RACE-01` | registered in the **existing** register (no new register); a bounded remediation proposal and regression-test requirements are recorded there; G-16 scope is unchanged |

### 27.1 Scope statement

Documentation only. No SQL, migration, runtime code, API, UI, privilege or key was added or changed. No Product Owner decision was made; X-06 and X-07 are **open**.

### 27.2 What was read for revision 3

In addition to the files in §25.1, read in full at `fb192b3`: `workspace_inbox_projection.sql`, `workspace_transfer_freeze.sql` (again), `workspace_activation_transactions.sql`, `workspace_archive_transactions.sql`, `workspace_plan_items_draft.sql`, `CROSS_WORKSPACE_TRANSFER_SAGA_CONTRACT.md`, `TRANSFER_SAGA_OUTBOX_INBOX_RECOVERY_CONTRACT.md`, `UNRESOLVED_ITEM_REGISTER.md`, `unresolved_items.json`, `check_unresolved_register.py` and `.github/workflows/phase2-schema-tests.yml`.

**Still not read:** `workspace_operations_draft.sql`, `workspace_roles_setup_draft.sql`, `workspace_assessment_exam_draft.sql`, `TRANSFER_WORKFLOW_CONTRACT.md`, the Control Plane drafts and `docs/phase2/tests/check_no_secret_material.py`. Every statement of the form "all commands read" is limited to the files listed here and in §25.1.
---

## 28. Revision 4 — preflight, evidence classes and scope

**Preflight (verified through the repository connector on 2026-12-02).** Repository `nourihamed/persian-educational-counseling-os`; branch `design/g16-daily-routine-counters-2026-11-24`; HEAD `909b76c209b007eadcefa82d221e426befefe265`, whose parent is `fb192b339ff9b53a85bc7df2202d8c923882d6f4`. The task's required base commit equals HEAD; work proceeded.

**Evidence classes.** Every statement in §29 to §34 carries one of these tags. A tag never upgrades a statement beyond what was done.

| Tag | Meaning |
|---|---|
| **[DRAFT-SQL]** | read in a draft SQL file at `909b76c`; nothing was executed by the author of this revision |
| **[DRAFT-TESTED]** | a named test file in the repository asserts it, and the CI workflow lists the step that loads it; **the author did not execute it and did not see a run** |
| **[PROPOSED]** | proposed design of this document; nothing exists |
| **[UNVERIFIED]** | an assumption or deployment fact that the repository cannot show |
| **[MISSING]** | behavior that no draft provides |

No lock order, privilege boundary or test result in this revision is claimed as **proven**. "Documented" is not "proven".

**Scope.** Documentation only. The Supervisor decisions below are recorded as decisions of the Supervisor. Product Owner and Platform Security decisions remain open.
---

## 29. Authorization-race family — `WS-AUTHZ-RACE-01` (revision 4)

### 29.1 Supervisor decision (recorded, not made, by the implementation agent)

* Gate impact stays `NON_BLOCKING_FAIL_CLOSED` **only while the affected write paths remain inaccessible to application identities**.
* Remediation is **mandatory before any production plan-item write path is enabled**.
* **All six** occurrences below join **one remediation family**.
* The preferred remediation for the two plan-item guards is a **shared, reviewed authority-lock helper**, provided its lock order is compatible with plan publication and the other commands. It is **not implemented** here.
* All application write paths stay **fail-closed** until the remediation and privilege containment are independently verified.

**Verification finding that bears on the first decision (§31).** The condition "inaccessible to application identities" is **not shown** for `archive_student_enrollment`, `reactivate_student_enrollment` and the `activate_student_enrollment` wrapper: the roles bootstrap grants EXECUTE on all three to `runtime`. That is raised as a Supervisor decision request, registered as `WS-PRIV-CONTAIN-01`. It is not resolved here, and the gate impact of `WS-AUTHZ-RACE-01` is not changed by this document.

### 29.2 The six paths at a glance

| # | Path | Authorization predicate as evaluated | Authority rows read **without** a lock | Rows locked today | Reachable by (§31) |
|---|---|---|---|---|---|
| AZ-1 | `guard_plan_item_status_event` | membership actor: `counselor_is_responsible_for(actor, student)`; student actor: principal = `NEW.student_id` only | `workspace_memberships`, `membership_roles`, `counselor_assignments`, `enrollments` (join) | none of these; the barrier's `students FOR SHARE` comes later | `synth_plan_writer` only |
| AZ-2 | `guard_plan_item` | `counselor_may_access_student(created_by, student)` (read predicate) after principal binding | same rows | plan-version row `FOR SHARE` | `synth_plan_writer` only |
| AZ-3 | `reactivate_student_enrollment` | actor membership `active`; proposed counselor membership `active` **and** holds the `counselor` role | `workspace_memberships` (two rows), `membership_roles` | `students` X, log row, `student_entitlements` X | **`runtime`** |
| AZ-4 | `archive_student_enrollment` | actor membership `active` only | `workspace_memberships` | log row, `enrollments` and `students` (one join statement), entitlement, wallet, capacity | **`runtime`** |
| AZ-5 | `activate_student_enrollment` (wrapper) and `…_synthetic` | synthetic: actor membership `active`; exactly one active, accepted, responsible assignment; generation and state | `workspace_memberships`, `counselor_assignments` | log row, `enrollments` and `students` (one join statement), wallet, capacity | wrapper: **`runtime`** (always raises); synthetic: `synth_exec` only |
| AZ-6 | `append_workspace_governance_event` | actor membership `active` if supplied (the target row is locked); `authn_event_ref` and `authority_ref` are non-empty strings | `workspace_memberships` (the **actor** row) | advisory lock on the aggregate; target `workspace_memberships … FOR UPDATE` | `governance_owner` only |

All six [DRAFT-SQL]. None takes a lock on the actor's or counselor's membership, role or assignment rows before evaluating it, with the single exception that AZ-6 locks the **target** membership.

### 29.3 Per-path analysis

Each subsection states: the exact predicate and dependent rows; what is locked and what is not; the concurrent changes that can interleave; the transaction boundary; the required lock-then-evaluate behavior; the lock order and interactions; the failure behavior; and the tests. **Required behavior is [PROPOSED]; nothing is implemented.**

#### AZ-1 `guard_plan_item_status_event`

* **Predicate and rows [DRAFT-SQL].** After the writer-identity check and principal binding (the actor must equal the verified principal), the published-version check, the sequence and vocabulary checks: for a **membership actor**, `counselor_is_responsible_for(NEW.actor_membership_id, NEW.student_id)` — member `active`, `counselor` role, an `active`, accepted, `is_responsible` assignment of the student's enrollment. For a **student actor** only `current_principal_student() = NEW.student_id`; neither the student's lifecycle nor any enrollment state is checked. Dependent rows: `workspace_memberships`, `membership_roles`, `counselor_assignments`, `enrollments` (join), and `students`.
* **Locked / not locked.** None of those rows is locked by the guard. The transfer barrier's `students … FOR SHARE` is taken by a trigger whose name sorts **after** the guard, so it is taken after the predicate was read. The transition-rules table is empty, so every edge is refused today (fail-closed) — this limits current exposure but does not change the code path.
* **Concurrent changes.** Membership suspension or termination (which also deletes the member's roles), counselor-role revocation, assignment end, responsibility change, student archive. A transfer freeze is **not** an exposure here: the barrier lock, held to commit, makes the freeze wait.
* **Transaction boundary.** A `BEFORE INSERT` row trigger inside the caller's transaction. The predicate read and the commit are separated by the rest of the statement and by **whatever the caller does before `COMMIT`**, which is unbounded.
* **Required behavior.** Lock-then-evaluate: lock `students` (K1) `FOR SHARE`, the counselor's assignment rows for the student (K2) `FOR SHARE` in primary-key order, the membership row (K3) `FOR SHARE`, the counselor-role row (K4) `FOR SHARE`; then evaluate in a **later statement**. Student actor: K1, then re-read the lifecycle **after** the lock; whether enrollment state also matters is X-05 and is not decided here.
* **Lock order / interactions.** K1 → K2 → K3 → K4, then the barrier re-enters K1 (no new wait). No plan-version lock is taken by this guard, so there is no interaction with publication. Compatible with governance (holds K3 exclusively, never requests K1/K2), freeze (holds K1 exclusively, waits for us), archive and reactivation (hold K1 exclusively; they wait for us).
* **Failure behavior.** Refuse with the guard's existing exception convention; the statement fails and nothing is written. A refused authority is **not** a stored outcome.
* **Tests.** DRC-AZR-01..04.

#### AZ-2 `guard_plan_item`

* **Predicate and rows [DRAFT-SQL].** After the writer-identity check, the plan-version row locked `FOR SHARE`, the model and status checks and the principal binding (author = verified principal): `counselor_may_access_student(NEW.created_by_membership_id, NEW.student_id)` — the **read** predicate (any active, accepted assignment; `is_responsible` is not required). Rows as AZ-1.
* **Locked / not locked.** Only the plan-version row (`P`). The authority rows are read unlocked.
* **Concurrent changes.** As AZ-1, plus a publication of the same version (which takes `FOR NO KEY UPDATE` on `P`).
* **Transaction boundary.** As AZ-1; the `P` lock is held to commit.
* **Required behavior.** After the existing `P` lock, take K1 → K2 → K3 → K4 and evaluate in a later statement. Order `P < K1 < K2 < K3 < K4`.
* **Lock order / interactions.** Publication takes `P` and then, through its barrier trigger, K1, so the order `P → K1` is **the same direction** as publication's. The status-event guard (AZ-1) does not take `P`. This is the compatibility condition the Supervisor attached to the shared helper (§29.5).
* **Failure behavior.** As AZ-1.
* **Tests.** DRC-AZR-05..08, 25.

#### AZ-3 `reactivate_student_enrollment`

* **Predicate and rows [DRAFT-SQL].** `p_actor_membership_id` and `p_counselor_membership_id` are **caller-supplied**. Checks, in this order: the student's lifecycle is `archived`; the actor membership is `active`; the counselor membership is `active`; the counselor holds the `counselor` role (`membership_roles`). It does **not** check an assignment (it creates one). No principal binding. Dependent rows: `workspace_memberships` (two rows), `membership_roles`, `students`.
* **Locked / not locked.** Locked: `students` exclusively and first (own statement), the log row if it exists, the reserved `student_entitlements` row. **Not** locked: both membership rows and the role row. It locks no existing enrollment row.
* **Concurrent changes.** Suspension, termination or role revocation of the actor or of the proposed counselor after the check. The effect is **persistent**: a responsible assignment is created for a counselor who no longer holds the role. The window includes the wait for the entitlement lock, because the checks precede it.
* **Transaction boundary.** One function body; checks, then entitlement lock and inserts in the same transaction.
* **Required behavior.** After K1 (already first): lock the actor and counselor membership rows `FOR SHARE` in **ascending `membership_id`** (one row if they are equal), then the counselor role row `FOR SHARE`, then evaluate; only then take the entitlement lock and write. The *content* of the authority predicate (for example whether the actor must be a manager or an authorized counselor) is not decided here; the lock requirement applies to whatever predicate is approved.
* **Lock order / interactions.** K1 (X) → memberships (S, ascending id) → role (S) → entitlement → capacity. Governance holds a membership row exclusively and never requests K1, so it only makes this command wait. Two reactivations of different students share no membership lock mode conflict (both shared). Archive and freeze serialize with it at K1.
* **Failure behavior.** The existing exception (`insufficient_privilege`, "not an active Workspace member") and rollback; no log row, so the same key may be retried.
* **Tests.** DRC-AZR-09..12.

#### AZ-4 `archive_student_enrollment`

* **Predicate and rows [DRAFT-SQL].** `p_actor_membership_id` is caller-supplied; the only authority check is that the membership exists with `status = 'active'`. There is **no** role or assignment check and no principal binding. Dependent row: `workspace_memberships` (the actor). Other checks (generation, enrollment state) read rows that **are** locked.
* **Locked / not locked.** Locked: the log row if it exists; `enrollments` and `students` in one join statement (LE-1); the consumed entitlement; the wallet (through the ledger guard); the capacity counter. **Not** locked: the actor's membership row.
* **Concurrent changes.** Suspension or termination of the actor after the check: the archive proceeds and is audited under a member who is no longer active.
* **Transaction boundary.** One function body. The authority check precedes the entitlement, wallet and capacity lock waits, so the window can include those waits.
* **Required behavior.** After the corrected student-then-enrollment acquisition (§30.1), lock the actor membership `FOR SHARE`, then evaluate it, **before** the entitlement lock. Whether the actor must hold a role is **not** decided here; the policy is part of `WS-PRIV-CONTAIN-01`.
* **Lock order / interactions.** K1 (X) → enrollment (X) → actor membership (S) → entitlement → wallet → capacity → updates. Governance never requests K1/enrollment, so there is no cycle with it. G-16 commands hold K1 shared and never request enrollment, so they only make archive wait.
* **Failure behavior.** Existing exception and rollback; no log row; retry with the same key is safe. **Concurrent same-key requests:** today the replay check precedes the `e/s` lock, so a second identical request that waited sees a non-`active` enrollment and raises instead of returning the replay. The remediation must re-check the log row **after** the locks (§30.1).
* **Tests.** DRC-AZR-13..16.

#### AZ-5 `activate_student_enrollment` (wrapper) and `activate_student_enrollment_synthetic`

* **Predicate and rows [DRAFT-SQL].** The wrapper makes **no** authorization decision: it locks the enrollment row, then calls the resolver, which always raises. The synthetic function checks: the supplied generation equals the local one; the enrollment is `requested` or `awaiting_consent`; the student is `active`; the actor membership is `active` (caller-supplied, unlocked, **no role check**); the enrollment has exactly one `active`, accepted, responsible assignment (**counted without a lock**). Dependent rows: `workspace_memberships`, `counselor_assignments`.
* **Locked / not locked.** The synthetic function inserts its log row first, then locks `enrollments` and `students` in one join statement (LE-2); the wallet through the ledger guard; capacity. The membership and assignment rows are **not** locked.
* **Concurrent changes.** The actor suspended, or the responsible assignment ended, after the check. The effect is **persistent**: credit is consumed and the enrollment is activated for a student with no responsible counselor.
* **Transaction boundary.** One function body (wrapper and inner share a transaction); the checks precede the credit and capacity writes.
* **Required behavior.** After the corrected acquisition (§30.2, §30.3): lock the enrollment's assignment rows `FOR SHARE` in primary-key order, then the actor membership `FOR SHARE`, then evaluate. The wrapper takes no authority lock and must take no lock before the inner function does (§30.3).
* **Lock order / interactions.** K1 (X) → enrollment (X) → assignments (S, ascending id) → actor membership (S) → wallet → entitlement → capacity. Archive ends assignments by `UPDATE` only after holding K1 and the enrollment, so activation and archive of the same enrollment serialize first. G-16's K2 locks assignment rows of `(m, s)` in the same ascending order.
* **Failure behavior.** Existing exceptions and rollback; the log insert is rolled back with the transaction.
* **Tests.** DRC-AZR-17..20, DRC-LEK-13..17.

#### AZ-6 `append_workspace_governance_event`

* **Predicate and rows [DRAFT-SQL].** The caller must be a trusted service; the function checks only that, **if** `p_actor_membership_id` is supplied, the actor membership exists with `status = 'active'` (read **without a lock**), and that `authn_event_ref` and `authority_ref` are non-empty strings (references, not proof). No role or permission check of the actor. The **target** membership row is locked `FOR UPDATE` for the membership, role and permission aggregates.
* **Locked / not locked.** Locked: an advisory lock on the aggregate; the **target** membership exclusively. **Not** locked: the **actor** membership.
* **Concurrent changes.** Another governance event suspending or ending the actor commits between the check and the commit: the event is recorded under an actor who is no longer active. This is a race **between two governance events**.
* **Transaction boundary.** One function body.
* **Required behavior and a hazard.** The actor row must be locked `FOR SHARE` and the target row `FOR UPDATE`. **Doing so naively deadlocks:** event A (actor X, target Y) holds X shared and waits for Y exclusive; event B (actor Y, target X) holds Y shared and waits for X exclusive. The membership rows must therefore be locked in **ascending `membership_id`** regardless of role (one exclusive lock when actor = target), after the existing advisory lock. Lock mode is chosen per row: exclusive for the target, shared for the actor.
* **Lock order / interactions.** advisory(aggregate) → membership rows ascending id → role/permission rows (`DELETE`/`INSERT` under the target's lock). It never requests K1, K2 or K5–K7, so R-ORD-3 still holds; every other command takes membership rows **shared**, so only another governance event can conflict with this one in exclusive mode.
* **Failure behavior.** Existing exceptions; no event; the idempotency key allows a safe retry.
* **Tests.** DRC-AZR-21..24.

### 29.4 Why one identical lock order cannot be assumed

The six paths differ in **which rows they need** (a membership and role set; an assignment set; a plan-version row; two membership rows; one membership row exclusively), in **mode** (student exclusive for lifecycle commands, shared for guards), and in **where their own rows come first** (idempotency log rows, entitlement and wallet chains, plan-version row). One literal sequence for all six would either take locks a path does not need or force an order that a path cannot satisfy (for example, AZ-6 has no student).

**Proposed common partial order [PROPOSED; not proven deadlock-free]:**

`advisory < plan-version (P) < students (S) < enrollments (E) < counselor_assignments (A) < workspace_memberships (M, ascending id) < membership_roles (R) < command-specific tails`

with the tails being the credit chain for the lifecycle commands (entitlement → wallet → capacity) and `D < C < G` for G-16 (§10.2). Every path above uses a **subsequence** of this order: AZ-1 `S,A,M,R`; AZ-2 `P,S,A,M,R`; AZ-3 `S,M,R,tail`; AZ-4 `S,E,M,tail`; AZ-5 `S,E,A,M,tail`; AZ-6 `adv,M`; G-16 `adv,S,A,M,R,D,C,G`. Rows within one table are always locked in ascending primary key.

**What this does not establish.** That every path fits the partial order is a property of the documented sequences, **not** a measured fact. Credit-chain interactions (entitlement, wallet, capacity) between archive, activation and reactivation have their own race tests in the CI workflow, which were **not** read for this revision and are not re-analysed. Deadlock freedom is **not claimed**; it is the target of DRC-AZR-04/08/12/16/20/24 and DRC-LEK, with a sensitivity control (§30.5).

### 29.5 The shared helper for the two plan-item guards

The Supervisor's preferred remediation for AZ-1 and AZ-2 is one shared, reviewed helper. **[PROPOSED requirements; not implemented]**

1. It acquires K1, K2, K3, K4 in the order above and returns; the caller evaluates the predicate in a **later statement**.
2. It takes no actor, role or responsibility parameter beyond the identifiers already bound by the verified principal.
3. It must be callable from a trigger body and from a command function, and must hold no lock the caller has not asked for.
4. **Compatibility conditions:** `P < K1` (publication takes `P`, then K1 through its barrier — the same direction); the status-event guard takes no `P`; no path takes K3 or K4 and then K1 or K2.
5. It serves AZ-1, AZ-2 and the G-16 commands. It does **not** serve AZ-3 to AZ-6, which need path-specific sequences from the same partial order.
6. It is reviewed once and tested once for lock order (DRC-AZR-25); changing it requires re-running DRC-LCK-06.

### 29.6 Common failure behavior

Every path refuses on an authority it cannot establish under its locks; refusal writes nothing and consumes nothing; a command that fails after taking locks releases them with the transaction. No new exception type is required by this document. **No write path is enabled by this remediation**: all application write paths stay fail-closed until the remediation and the privilege containment of §31 are independently verified.
---

## 30. Lock-order remediation: LE-1, LE-2 and LE-3 (revision 4)

### 30.1 LE-1 — `archive_student_enrollment`

* **Current statement [DRAFT-SQL].** After the log-row `FOR UPDATE`, one statement of the form `SELECT … INTO … FROM enrollments e JOIN students s ON s.student_id = e.student_id WHERE e.enrollment_id = p_enrollment_id FOR UPDATE OF e, s` (select list elided).
* **Why this does not guarantee the order.** `FOR UPDATE OF e, s` names the tables whose rows are to be locked. SQL and PostgreSQL's documentation say nothing about the **order** in which the two rows are locked: rows are locked as the executor returns them, and the order between the relations of one output row is an implementation detail that may follow the `FROM` clause (enrollment first) or the plan. Under `READ COMMITTED` a concurrent update additionally triggers re-evaluation of the row. This revision therefore treats the order as **unspecified and unmeasured** and does not rely on it.
* **Required correction [PROPOSED].** Two statements: (1) read `student_id` of the enrollment **without a lock** (immutable: the write barrier refuses to re-point a guarded ownership key); (2) `SELECT … FROM students WHERE student_id = v_student FOR UPDATE`; (3) `SELECT … FROM enrollments WHERE enrollment_id = p_enrollment_id FOR UPDATE`, then verify `student_id` still equals `v_student`. If more than one enrollment row of a student is ever locked, lock them with `ORDER BY enrollment_id`.
* **Replay and idempotency.** The replay lookup must be repeated **after** the locks, so a request that waited behind an identical committed request returns the original result instead of raising "only active". Exactly-once effects are guaranteed by the log row, the ledger and the capacity counter, not by lock timing.
* **Competing commands that can form a cycle with it.** `freeze_student_for_transfer` (student then every enrollment row), `apply_inbox_event_synthetic` (student then the latest enrollment), the activation wrapper (enrollment alone, today), `activate_student_enrollment_synthetic` (same statement shape), reactivation (student only), G-16 commands (student shared), the plan-item guards (student shared at the barrier), and the credit chain shared with activation and reactivation.

### 30.2 LE-2 — `activate_student_enrollment_synthetic`

* **Current statement [DRAFT-SQL].** After `INSERT INTO activation_command_log … ON CONFLICT DO NOTHING` (an uncommitted unique entry **before** any row lock), one statement `… FROM enrollments e JOIN students s ON s.student_id = e.student_id WHERE e.enrollment_id = p_enrollment_id FOR UPDATE OF e, s`.
* **Why, required correction, replay and competitors.** As LE-1: two statements, student first, enrollment second, replay re-checked after the locks. The log insert before the locks means a same-key request waits on the uncommitted entry; the correction must keep that behavior defined (the second request waits, then replays).
* **Additional scope.** The function reads the actor membership and counts assignments **unlocked** (AZ-5); the correction must be designed together with AZ-5's locks.

### 30.3 LE-3 — the activation wrapper

* **Current pre-lock [DRAFT-SQL].** `activate_student_enrollment` begins with `SELECT student_id INTO v_student_id FROM enrollments WHERE enrollment_id = p_enrollment_id FOR UPDATE;` — an exclusive row lock on **any enrollment id the caller supplies**, **before any actor or authority check**, solely to read `student_id` for the resolver. It then raises at `resolve_student_entitlement_period()` (OQ-CRD-3). Its own comment says the locks the activation needs are taken by the inner function.
* **Why enrollment-first violates the intended order.** The intended order is student before enrollment (R-ORD-1b). If the resolver ever returned, the wrapper would hold the enrollment and then request the student row (inside the inner join statement) while the freeze holds the student and requests the enrollment: a cycle.
* **Safe alternatives [PROPOSED].** **A.** Read `student_id` with an **unlocked** read and let the inner function take every lock in the canonical order; `enrollments.student_id` is immutable (barrier forward-only rule), so the unlocked read cannot race, and the inner function re-validates the enrollment state under its locks. **B.** If a lock must precede the resolver, take `students … FOR UPDATE` first in its own statement and the enrollment second. **Recommended: A** — it removes the pre-authorization lock entirely.
* **Transaction and race implications.** With A, the wrapper holds no lock before the inner function; a caller can no longer lock arbitrary enrollment rows through it. With B it still can, now student-first. Either way the correction must precede the resolver returning, and the wrapper's eventual call to the synthetic function needs a defined privilege path (below).
* **Privilege facts verified for this revision (§31).** The wrapper **is** granted EXECUTE to `runtime` (and, through inheritance, to `runtime_login`); `WS-ROLE-11` requires that grant. The bootstrap also **revokes EXECUTE on the synthetic function from `function_owner`**, the role the wrapper runs as; read literally, the wrapper's call to the synthetic function would be refused for lack of privilege once the resolver returned **[UNVERIFIED — derived by reading, not executed]**. A future implementation must reconcile the bootstrap grants; this document changes none.
* **Containment today.** The wrapper is reachable by the application role, fails closed at the resolver, requests no further lock after the enrollment lock, and writes nothing. That is **containment by an unconditional exception**, not by a privilege boundary.
* **Tests.** DRC-LEK-13..17.

### 30.4 Deadlock handling (`40P01`), bounded retry, idempotency and restart

These are **required behaviors [PROPOSED]** for the corrected commands and their callers. They are not a claim that deadlocks cannot occur.

1. **Atomicity.** Each command is one transaction; on SQLSTATE `40P01` (and on `55P03` if a lock timeout is configured) the database rolls back everything: ledger, entitlement, capacity, log and audit rows leave no trace (DRC-LEK-09).
2. **Restart.** The caller restarts the **whole transaction**, never a statement, re-establishing the principal and re-calling the command with the **same idempotency key**.
3. **Bounded retry.** The number of attempts and the back-off are parameters **not chosen here** (T-10, T-11). After the cap the caller surfaces a retryable error; it never reports success.
4. **Idempotency.** A retried key either completes exactly once or replays the committed result; the log row, the ledger idempotency and the capacity counter are the guard, not the lock order (DRC-LEK-11).
5. **Same-key concurrency.** The second of two concurrent identical requests returns the first's result (DRC-LEK-12).
6. **Authority is re-evaluated** on every attempt; a retry never reuses a stale authority outcome.

### 30.5 Concurrency tests and measurable acceptance criteria

* **Competing sequences.** Pairs: freeze × archive; freeze × synthetic activation; archive × G-16 append; archive × plan-item write; wrapper × freeze; reactivation × archive (not simultaneously valid for one student — recorded as not applicable). Each pair in both start orders (DRC-LEK-03..08).
* **Measurable criteria.** For each pair involving a remediated command: **zero** `deadlock_detected` in the declared number of runs, with the run count, seed, PostgreSQL version and the lock-acquisition trace recorded. The run count is parameter **T-12** and is **not chosen here**. A zero result is evidence of absence **in those runs only**; it is never described as proof or as "deadlock-free".
* **Sensitivity control (mandatory).** With the pre-remediation statement shape restored, the paired test must **demonstrate the inversion** (a deadlock, or a lock trace showing enrollment before student) at least once; if it cannot, the harness is not sensitive and the zero result of the remediated version is void.
* **Order evidence.** For each remediated command, the recorded lock trace shows `students` acquired before `enrollments` in every run (DRC-LEK-07, -08).
* **Remaining exception.** If a legacy exception is believed unavoidable, the measured evidence and residual risk go to the Supervisor as a **separate decision request**; the implementation agent does not accept it.
---

## 31. Privilege containment — verified, not assumed (revision 4)

**Method.** Read at `909b76c`: `workspace_roles_setup_draft.sql` (the grants), the function definitions in the activation, archive, governance, inbox, freeze and plan-item drafts, and the test files `workspace_role_privilege_tests.sql`, `workspace_privilege_hardening_tests.sql` and `workspace_archive_tests.sql`. **Nothing was executed, and no CI run was seen.** The roles bootstrap makes some grants conditionally (the archive and reactivation grants are made only if those functions exist when it runs), so the grants below are the effective ones **if the command drafts are loaded before it**; the CI load order was **not** re-verified for this revision **[UNVERIFIED]**.

### 31.1 Roles and what they can do

| Role | LOGIN | INHERIT | Members created by the bootstrap | Notes |
|---|---|---|---|---|
| `…_table_owner`, `…_function_owner`, `…_governance_owner` | no | no | none | `function_owner` owns every definer function except the ones re-owned below, and holds the column-level and lock-only grants the commands need |
| `…_runtime`, `…_worker`, `…_exporter` | no | no | the matching `…_login` role | `exporter` has no base-table access |
| `…_runtime_login`, `…_worker_login`, `…_exporter_login` | **yes** | **yes** | — | created `PASSWORD NULL`; they **inherit** the privileges of the role they belong to |
| `…_synth_exec`, `…_transfer_ctl`, `…_freeze_owner`, `…_inbox_owner`, `…_synth_inbox`, `…_synth_plan_writer`, `…_plan_migrator` | no | no | **none** | reachable only by a session that can become the role (a superuser, or a role granted membership later) |
| `PUBLIC` | — | — | — | EXECUTE revoked on the commands below; default privileges revoke it for new functions |

[DRAFT-SQL] for every row. Whether any `*_login` role can actually authenticate depends on `pg_hba.conf` and credentials provisioned outside the repository — **[UNVERIFIED]**.

### 31.2 Privilege matrix for the affected functions and paths

| Function / path | Owner | EXECUTE roles | Effective write capability | Production reachable? | Evidence |
|---|---|---|---|---|---|
| `activate_student_enrollment` (wrapper) | `function_owner` (definer) | **`runtime`** → inherited by `runtime_login`; revoked from PUBLIC, `worker`, `exporter`, `function_owner` | an exclusive row lock on any enrollment id supplied, then it raises; **no persistent write today** | **Yes at the privilege level**, fails closed at the resolver; login reachability **[UNVERIFIED]** | [DRAFT-SQL] roles grant ("H-02"); [DRAFT-TESTED] WS-ROLE-11 **requires** `runtime` to hold it |
| `activate_student_enrollment_synthetic` | `function_owner` | **`synth_exec` only** (no members); revoked from PUBLIC, `runtime`, `worker`, `exporter`, `function_owner` | credit and capacity writes, entitlement insert, enrollment `UPDATE`, audit | **No** for application roles | [DRAFT-TESTED] WS-ROLE-18/19 |
| `resolve_student_entitlement_period` | `function_owner` | none of the application roles | none (raises) | No | [DRAFT-TESTED] WS-ROLE-18 |
| `archive_student_enrollment` | `function_owner` | **`runtime`** → `runtime_login`; revoked from PUBLIC, `worker`, `exporter`, `function_owner` | `UPDATE` enrollment and assignments (end), student lifecycle, entitlement, ledger insert, capacity, archive log, audit | **Yes at the privilege level** (intended: the archive tests call it **as `runtime`**); login reachability **[UNVERIFIED]** | [DRAFT-SQL] roles grant; [DRAFT-TESTED] ARC-03 (a suspended actor is refused), ARC-16 (`worker` is refused). **No test** asserts that the actor must hold any role |
| `reactivate_student_enrollment` | `function_owner` | **`runtime`** → `runtime_login`; revoked from PUBLIC, `worker`, `exporter`, `function_owner` | inserts an enrollment and a responsible assignment; `UPDATE` student, enrollment, entitlement; capacity; log; audit | **Yes at the privilege level**; login reachability **[UNVERIFIED]** | [DRAFT-SQL] roles grant. **Not confirmed** that a test runs it as `runtime`: the reactivation tests were not read |
| `append_workspace_governance_event` | `governance_owner` | **`governance_owner` only**; revoked from PUBLIC, `runtime`, `worker`, `exporter`, `function_owner` | `INSERT`/`DELETE` on `membership_roles`, `membership_permissions`, `UPDATE` of membership status | **No** for application roles | [DRAFT-TESTED] WS-ROLE-09 |
| `freeze_student_for_transfer`, `unfreeze_student_after_abort` | `freeze_owner` | **`transfer_ctl` only** (no members) | freeze records | No | [DRAFT-SQL] roles grant; the freeze tests were **not read** |
| `apply_inbox_event` (production entry) | `inbox_owner` | **`worker`** → `worker_login` | none: it always raises (OQ-SAGA-1) | Callable, fails closed | [DRAFT-SQL] roles grant; the inbox tests were not read |
| `apply_inbox_event_synthetic` | `inbox_owner` | **`synth_inbox` only** | projection `UPDATE`s | No | [DRAFT-SQL] roles grant |
| `guard_plan_item`, `guard_plan_item_status_event` (trigger functions, `SECURITY INVOKER`) | n/a | not directly callable as commands | `INSERT` into `plan_items` / `plan_item_status_events` | `INSERT` privilege only for **`synth_plan_writer`** (no members); `runtime` has `SELECT` only | [DRAFT-SQL] roles grant; the plan identity-membership tests exist by CI step name and were **not read** |
| `establish_principal` | — | `runtime` and `synth_plan_writer` | creates the one-transaction principal context | Yes, by design | [DRAFT-SQL] roles grant |
| G-16 commands (proposed) | proposed NOLOGIN owner | proposed: the synthetic writer identity only | — | **No** — not created | [PROPOSED] §8.1 |

### 31.3 Findings

* **PRIV-F1 — the synthetic-only containment is not supported for three commands.** `archive_student_enrollment`, `reactivate_student_enrollment` and the activation wrapper are **granted to the application `runtime` role**, deliberately, and one of the three grants is pinned by a test. The Supervisor's condition ("synthetic-only containment may be treated as valid only if actual grants and negative privilege tests support it") is therefore **not met** for them. It **is** supported by grants, and for the first three rows by named tests, for the synthetic activation, the resolver, the governance function and the plan-writer path (the last by CI step name only).
* **PRIV-F2 — authorization is caller-supplied.** Archive, reactivation and synthetic activation take the actor as a **parameter** and accept any `active` membership; none binds the actor to the verified principal. The header of the activation draft says that the caller must first validate the current Control Plane owner and generation and the actor's permission. **No such caller exists in the repository.** Containment today is therefore "no application layer exists and the login roles have no password", which is a deployment fact, not a database boundary.
* **PRIV-F3 — missing negative tests.** No test asserts, for or against, the runtime's EXECUTE on archive or reactivation, nor that an `active` non-counselor member is refused. `DRC-PVL` pins the matrix so that a grant change is a deliberate, test-visible act.
* **PRIV-F4 — the wrapper's call path.** The bootstrap revokes EXECUTE on the synthetic function from `function_owner`, the role the wrapper runs as (§30.3). **[UNVERIFIED]**
* **PRIV-F5 — owner breadth.** `function_owner` owns **all** definer functions that are not re-owned, with column-level grants on `students`, `enrollments`, `counselor_assignments`, wallets and capacity; a defect in any of them has that reach. This is stated, not assessed.

### 31.4 What this revision does **not** do

It changes **no** privilege, enables **no** path and recommends none; it records a decision request (`WS-PRIV-CONTAIN-01`) for the Supervisor. The effective-privilege check that would settle the matrix — `aclexplode` over the loaded database, `pg_has_role` closure and `has_function_privilege` for each login role — is specified as DRC-PVL-01..06, **not run**.
---

## 32. Ownership generation — gate policy P-D (revision 4)

* **Supervisor decision.** **P-D** is adopted as the gate policy. G-16 remains **synthetic-harness-only**; there is **no production write path**; runtime enablement requires an **independently approved and implemented P-A or P-B** ownership-currency mechanism; **P-C is not accepted for production**.
* **X-06 stays open** until Platform Security and the Supervisor approve the mechanism. This document **does not select P-A or P-B**.
* **Local projection is not authoritative proof.** The Workspace holds only `enrollments.ownership_generation` and a freeze record. They are projections; the Control Plane is the sole authority (saga contract §1–§2). A command that passes OG-A (§26.2) has shown only that its Workspace has not been told it lost the student and has not frozen it (§26.2 OG-B).
* **Additional observation (GAP-OG-8) [DRAFT-SQL].** `reactivate_student_enrollment` inserts a new enrollment whose `ownership_generation` is the **caller-supplied** `p_expected_generation`, without comparing it to any existing enrollment's generation in that function. Whether a trigger elsewhere constrains it was not analysed. It is a second place where the Workspace writes a generation from caller input. It is recorded; it is not remediated here (DRC-OWN-30 characterizes it).
* **Consequence for tests.** Tests that need P (DRC-OWN-07, -27, -28, -29, -32) stay **BLOCKED on X-06**; none carries an invented pass criterion.
---

## 33. Read Fencing — an independent security requirement (revision 4)

### 33.1 Definition and status

**Read Fencing** is the requirement that a read of student-scoped data is served **only** by the Workspace that is the current authoritative owner at the current generation, in a transfer state that permits the read, and fails closed otherwise. The Saga contract requires it after the switch ("reads requiring current ownership", saga §8), the recovery contract requires every "file access, export and notification action" to be fenced (recovery §5), and both catalogs list read-side acceptance tests.

**Status [MISSING].** No draft implements it: row-level security consults the verified principal and `counselor_may_access_student`, never `student_transfer_freezes` or an ownership generation (DRC-OWN-GAP-02). **RLS alone cannot solve it:** it cannot call the Control Plane; it does not bind definer functions, caches, materialized projections, exports, files, signed URLs, background jobs or notifications; and a fence that is only a database row cannot prove current ownership (§26, GAP-OG-1..3).

**Production reads stay fail-closed** until the required contract is approved and implemented. In this repository no production read path exists; the database privileges that would serve one (`runtime` `SELECT` under RLS) are intended for an application that does not exist.

### 33.2 Requirements common to every surface [PROPOSED; none approved]

1. **Authoritative ownership source:** the Control Plane owner and generation, obtained through the mechanism P-A or P-B (**X-06**), never inferred from a Workspace-local row.
2. **Validation:** the read presents its identifiers and the proof; a missing, stale (beyond a bounded freshness that is **not chosen here**, T-13), conflicting or unavailable proof means **deny**. No fallback to a local projection or to the source Workspace.
3. **Transfer-state behavior:** per §34. Where the contracts are silent for a surface the entry says **[OPEN: X-08]** and gives the interim fail-closed default.
4. **Audit:** every protected read, allowed or denied, records an audit entry containing identifiers, the decision and the proof reference, and **no payload data**.
5. **Already-issued artifacts:** nothing already handed out is assumed revocable (§33.4).

### 33.3 Read surfaces

**Table A — what exists and how ownership is validated.**

| ID | Surface | Exists in the drafts? | (1) Authoritative ownership source | (2) Generation / fence validation required |
|---|---|---|---|---|
| RF-01 | direct student and enrollment reads | yes: `runtime` `SELECT` under RLS [DRAFT-SQL] | Control Plane | **none today** (RLS ignores freeze/fence); required: a proof gate in the read path, in addition to RLS |
| RF-02 | plans and DailyRoutine history (plan items, G-16 counters, events, versions) | yes (plan tables; G-16 proposed) | Control Plane | as RF-01; the G-16 views are `security_invoker` and inherit RLS only |
| RF-03 | dashboards and reports | **no** (derived views/analytics not in the drafts) | Control Plane | the report generator must obtain the proof once per student per run and re-check at publication |
| RF-04 | search and filtering | **no** | Control Plane | counts, facets and existence must not reveal fenced or non-owned students |
| RF-05 | exports | **no**: `exporter` has no base-table access [DRAFT-SQL] | Control Plane | proof at request **and** at generation of the file |
| RF-06 | private files (metadata and object access) | metadata yes (`private_file_objects`); object access **no** | Control Plane | metadata reads as RF-01; object access gated by proof |
| RF-07 | signed URLs | **no**: no object-store client or signing code | Control Plane | minted only after proof (saga §10 / workflow §5) |
| RF-08 | caches | **no** | Control Plane | a cache entry is served only with a bounded-freshness proof (workflow §5) |
| RF-09 | materialized projections and stored totals (for example the G-16 totals table of U-11 option B) | **no** | Control Plane | refresh and read both gated; a snapshot taken before the switch is not served after it |
| RF-10 | background jobs | **no** job runner [DRAFT-SQL operations] | Control Plane | the job carries immutable identifiers and re-checks at **each** read or mutation batch |
| RF-11 | notification delivery | queue rows yes (`in_app_notifications`); delivery **no** | Control Plane | **re-check at delivery** (PS-8 / OPS-NOTIF-DELIVERY); insert-time recipient checks are not enough |
| RF-12 | inbox and replay responses | inbox yes (identifiers only); G-16 replay proposed | Control Plane | a replay or an event response carries no student data and is refused under freeze or fence (§9.4) |
| RF-13 | historical and archived records | yes (archived students, enrollments, counters) | Control Plane | the same proof; **who may read history after a transfer is a Product Owner question** (**X-08**) |
| RF-14 | source Workspace reads after cutover | yes (the source database remains) | Control Plane | the source is at a **stale** generation: deny every protected read, even if the destination projection is delayed (saga §8) |
| RF-15 | destination reads before activation | staging **not implemented** | Control Plane | staging is inaccessible to application users, counselors, parents, exports and notifications; the live projection accepts only N+1 |
| RF-16 | Control Plane unavailable, inconsistent, or a stale or delayed projection | — | Control Plane | **deny**; never fall back to the source or to a cached local row |

**Table B — behavior, freshness, issued artifacts, audit and tests.**

| ID | (3) Transfer-state behavior | (4) Fail-closed behavior | (5) Cache / freshness | (6) Signed URL and already-issued | (7) Audit | (8) Tests |
|---|---|---|---|---|---|---|
| RF-01 | pre-switch: allowed unless a rule says otherwise **[OPEN: X-08]**; after the switch, source: **deny**; destination before activation: **deny** | no proof → deny | none stored | n/a | decision + proof ref | RDF-01, -02 |
| RF-02 | as RF-01 | as RF-01 | totals tables as RF-09 | n/a | as RF-01 | RDF-03 |
| RF-03 | as RF-01; a report generated before the switch is **not** re-served from the source after it | deny | generated artifacts carry the generation they were built at | a report file is an issued artifact (RF-07) | generation + student set | RDF-04 |
| RF-04 | as RF-01 | deny; no partial counts | indexes must not outlive the fence | n/a | query class, not text | RDF-05 |
| RF-05 | during freeze: **[OPEN: X-08]** (interim default: deny new exports); after switch at the source: **deny** | deny | the file is built from a read with proof | the export file is an issued artifact | request + proof ref | RDF-06 |
| RF-06 | metadata as RF-01; object access after the switch at the source: **deny** | deny | none | see RF-07 | access + proof ref | RDF-07 |
| RF-07 | minted only after proof; none minted at a stale source | deny minting | short TTL (**value not chosen**, T-14) | **a URL already issued is assumed to remain valid until its TTL**: the contract says no pre-signed URL survives a transfer *beyond its TTL*, and the provider semantics are **[UNVERIFIED]** (no client in the repository); revocation is **not** assumed possible | mint event with TTL and proof ref | RDF-08 |
| RF-08 | no entry served for a fenced or non-owned student | deny | bounded-freshness proof (**T-13**); invalidate on freeze, on fence, on switch | n/a | hit/miss + proof ref | RDF-09 |
| RF-09 | a snapshot older than the freeze is not served after the switch | deny | refresh requires proof; stale-after-switch is discarded | n/a | refresh + generation | RDF-10 |
| RF-10 | a job for a frozen or fenced student does not start; an in-flight job stops at its next batch | deny | no state carried across batches | a file a job already produced is an issued artifact | start/stop + proof | RDF-11 |
| RF-11 | a notification queued before freeze or switch is not delivered after it | deny at delivery | none | the delivered content is out of reach once sent | delivery decision | RDF-12 |
| RF-12 | refused under frozen/fenced; responses carry identifiers only | refuse | none | n/a | replay refused | RDF-13 |
| RF-13 | **[OPEN: X-08]** (a Product Owner decision) | deny until decided | none | as RF-07 | access + reason | RDF-14 |
| RF-14 | deny, even with the destination projection delayed; never fall back | deny | none | as RF-07 | denied attempts, alert-worthy | RDF-15 |
| RF-15 | deny; staging invisible to everyone but the importer | deny | none | n/a | staging access attempts | RDF-16 |
| RF-16 | deny | deny | bound **T-13** | n/a | outage-induced denials | RDF-17, -18 |

### 33.4 Signed URLs and issued artifacts

The contracts state that no pre-signed URL survives a transfer **beyond its TTL**. That is a statement that **issued URLs are not revocable**. This document does **not** assume that revoking one is possible; the repository contains no object-store client, so the provider's revocation semantics are **[UNVERIFIED]**. The controls therefore sit **before** issuance: a URL is minted only after the ownership proof, the membership and the object authorization; its TTL is short (the value is not chosen here); and a file or report produced from fenced data is treated as an issued artifact with the same limits.

### 33.5 Not decided

The mechanism (X-06), the reads each transfer state permits and who may read history after a transfer (**X-08**, Product Owner and Platform Security), the freshness bound (T-13) and the signed-URL TTL (T-14). Nothing here selects them.
---

## 34. Transfer lifecycle matrix (revision 4)

**Source.** `TRANSFER_WORKFLOW_CONTRACT.md`, `CROSS_WORKSPACE_TRANSFER_SAGA_CONTRACT.md` and `TRANSFER_SAGA_OUTBOX_INBOX_RECOVERY_CONTRACT.md`, all drafts and **not approved**, plus the freeze and inbox drafts. **No business rule is changed and no Saga protocol is invented**; where the contracts are silent or inconsistent the entry says so. X-07 stays open: **G-16 transfer behavior is fail-closed and unimplemented.**

**Contract ambiguity CA-1.** The protocol order freezes the source (step 5) **before** the snapshot and the import to staging (steps 6–7); the state machine lists `staging` and `staged_verified` **before** `cutover_frozen`. The contract does not reconcile them. This document does not.

| State | Authoritative owner | Source read / write | Destination read / write | Retry and idempotency | Failure behavior | Recovery authority | Proof required before unfreeze |
|---|---|---|---|---|---|---|---|
| requested; approvals pending; approved; preflight ok | source at generation N | normal | none (no staging yet) | commands idempotent by case and approval identifiers | deny or cancel | Control Plane (approval authorities are in a contract not read) | n/a — no freeze exists |
| source frozen (`cutover_frozen`; position **CA-1**) | source at N | **writes denied** by the database barrier (every write surface incl. jobs, files, imports, derived data); reads: **[OPEN: X-08]** | none, or isolated staging only | freeze is idempotent for the same case and token; a different token is rejected; the controller queries by stable command id and never issues a different token | if the barrier cannot drain, the source stays authoritative; complete the barrier or unfreeze safely | the freeze controller (`transfer_ctl`) with the Control Plane | an authenticated abort/recovery command for the **same case and token** **and** the Control Plane's confirmation that the case is still pre-switch. **The Workspace draft checks the token, the case and the absence of a fence or an applied higher-generation event; it does not obtain the Control Plane confirmation (GAP-OG-3a, OWN-GAP-01)** |
| destination accepted / staged (`staging`, `staged_verified`) | source at N | writes denied; reads as above | **staging only, isolated**: inaccessible to application users, counselors, parents, exports and notifications **(not implemented)** | the importer is idempotent by case, manifest hash and item key | quarantine; a failed validation never triggers the switch | importer and Control Plane | as above, plus the staged data quarantined or deleted per retention (Q-020) |
| Control Plane ownership switch (`ownership_switched`) | **destination at N+1**, even if projections are delayed | **every write, job, file access, export, notification and protected read is rejected**; unfreeze, cancellation and owner rollback are **forbidden** | projection pending: access **denied** until the N+1 projection is active; never a fallback to the source | the switch is one Control Plane transaction (compare-and-set, generation +1 exactly once); an ambiguous result is resolved by querying the Control Plane by case and idempotency key, never by repeating blindly | atomic; unknown delivery state means deny | Control Plane only | **unfreeze is prohibited** after the switch |
| destination activation (`projections_finalizing`) | destination at N+1 | source fenced / read-only / revoked | read and write only at N+1 after the projection is active | inbox deduplicates by event id and generation; stale events are ignored; an impossible future generation is quarantined and alerted | destination unavailable: **deny**, forward retry, no source fallback | Control Plane; forward-only recovery | prohibited |
| source cleanup / completed | destination at N+1 | fenced; cleanup under retention and legal hold; the destructive disposition gate refuses today (Q-020) | normal | completion requires the predicate of recovery §8 (owner, fence, projection, promotion, acknowledgements, reconciliation) | otherwise stays `projections_finalizing` or `manual_intervention` | Control Plane and operations | prohibited |
| aborted (`cancelled`, `failed_recoverable`) | **source at N** — pre-switch only | unfreeze only after the proofs in the freeze row; staged data quarantined | none | resume from a verified checkpoint, or unfreeze after confirming no switch occurred | cancellation is forbidden after the switch | Control Plane with an authenticated abort command | as in the `source frozen` row |
| retry / replay | as the current state | G-16 replay under freeze or fence is **refused** (§9.4); a stale event is `ignored_stale`; a replayed principal nonce is refused | the inbox accepts only N+1 | event id plus generation deduplication; `payload_hash` is transport integrity, not authenticity | never repeat a switch blindly | Control Plane | n/a |
| partial failure and `manual_intervention` | pre-switch: source; post-switch: destination | as the state it interrupts | as the state it interrupts | thresholds, back-offs and SLAs are **not chosen** in the contracts | the crash matrix of the workflow contract | operations with the Control Plane | pre-switch only, with the same proofs |
| stale or unavailable projection | the Control Plane, whatever the projection says | **deny** protected access | **deny** | bounded-freshness proof required; the bound is **not chosen** | deny; never infer ownership from a Workspace row | Control Plane | n/a |

**What the Workspace drafts implement today [DRAFT-SQL]:** the freeze and its barrier; the unfreeze with token, case and fence checks; the inbox projection accepting exactly N+1 (synthetic only). **[MISSING]:** the Control Plane confirmation before unfreeze, the ownership proof, destination staging isolation, read fencing, the dispatcher and the reconciliation.
---

## 35. CI and secret-scan evidence (revision 4)

**Workflow triggers [DRAFT]** (`.github/workflows/phase2-schema-tests.yml`, blob `d0697c8d…`, read at `909b76c`): `push` on the branches `docs/product-owner-decisions-consolidation-2026-11-07` and `supervisor/phase2-h01-h04-remediation-2026-11-22` only; `pull_request` into `main` for `docs/phase2/**` and the workflow file; `workflow_dispatch`. **A push to `design/g16-daily-routine-counters-2026-11-24` matches no trigger.** No pull request has this branch as its head or base: the connector returned thirteen pull requests (#1 to #6, #8 to #12 and #14) and none involves it.

| Check | Command (exact, from the workflow) | Status for the final commit |
|---|---|---|
| Full Phase 2 workflow | triggered by a pull request into `main` or `workflow_dispatch` | **NOT RUN** — no trigger matches; **no run ID exists**; the connector in use cannot read Actions runs, so this is also **UNVERIFIED** from this side |
| Repository secret scan | `python3 -I docs/phase2/tests/check_no_secret_material.py` (the workflow checks out full history, `fetch-depth: 0`, because the scan reads every historical blob and fails closed on a shallow clone) | **UNVERIFIED** until the repository owner runs it on the exact final commit and supplies the **complete** output; an earlier commit's result is not used |
| Unresolved-item register check | `python3 -I docs/phase2/tests/check_unresolved_register.py` | **UNVERIFIED** until the owner supplies the output for the final commit |

Both checks are **repository checks, not implementation evidence**: the secret scan proves the absence of secret *shapes* only. The workflow configuration is **not** modified to make this branch appear green.
---

## 36. Revision 4 — change summary and files read

### 36.1 Mapping to the Supervisor's instructions

| § | Supervisor instruction | Where addressed |
|---|---|---|
| 1 | expand `WS-AUTHZ-RACE-01` to six paths | §29 |
| 2 | LE-1 and LE-2 remediation required | §10.4.3, §30.1, §30.2, §30.4, §30.5 |
| 3 | LE-3 before the resolver can return; verify who can execute the wrapper | §30.3, §31 |
| 4 | privilege matrix, verified not assumed | §31 |
| 5 | preserve P-D; X-06 open | §32 |
| 6 | Read Fencing section and unresolved item | §33; `G16_UNRESOLVED_DECISIONS.md` X-08; register `WS-READ-FENCE-01` |
| 7 | transfer lifecycle matrix; X-07 open | §34 |
| 8 | register and documentation consistency | `UNRESOLVED_ITEM_REGISTER.md`, `unresolved_items.json` |
| 9 | acceptance tests | `G16_ACCEPTANCE_TEST_PLAN.md` §3.26–§3.31 |
| 10 | CI and secret-scan evidence | §35 |

### 36.2 What was read for revision 4

At `909b76c`, read in full: `workspace_roles_setup_draft.sql`, `workspace_operations_draft.sql`, `workspace_activation_transactions.sql`, `workspace_archive_transactions.sql`, `workspace_governance_events_draft.sql`, `workspace_plan_items_draft.sql`, `TRANSFER_WORKFLOW_CONTRACT.md`, the Saga contract, the recovery contract, `UNRESOLVED_ITEM_REGISTER.md`, `unresolved_items.json`, the workflow, and the test files `workspace_role_privilege_tests.sql`, `workspace_privilege_hardening_tests.sql` and `workspace_archive_tests.sql`. Earlier revisions read the freeze, inbox, schema, principal-assertion, counselor-scope and RLS drafts (§25.1, §27.2).

**Still not read:** the freeze, inbox, reactivation, plan-identity and other test files (`tests/`), the receipts directory, the Control Plane drafts, `TRANSFER_APPROVAL_IDENTITY_AUTHORITY_CONTRACT.md`, `workspace_assessment_exam_draft.sql`, and `check_no_secret_material.py`. **Statements of the form "no test asserts" and "no command was found" are limited to the files read.** The credit-chain race tests were not re-analysed.

### 36.3 Scope statement

Documentation only. No SQL, migration, runtime code, API, UI, database role or privilege, key or workflow was changed. No Product Owner or Platform Security decision was made; X-05, X-06, X-07 and X-08 are **open**. `WS-AUTHZ-RACE-01` is **not** closed.