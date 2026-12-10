# G-15 / G-16 Exact-Head QA Follow-up — 2026-12-10

**Reviewed PR:** #15  
**Branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Exact HEAD reviewed:** `574cf33e018f3f96de3617920b9ef9e71dbc27fb`  
**PR state:** Open / Draft / unmerged  
**Data policy:** D-014 synthetic-only  
**Disposition:** CI PASS ON THIS SHA; G15-M02 CLOSED; G15-M01 OPEN; G-16 DESIGN ONLY; Phase 2 NOT READY.

## 1. Exact-head CI

GitHub Actions runs #1022 (`48605374533`) and #1023 (`48605386529`) both completed with conclusion `success` on exact HEAD `574cf33e018f3f96de3617920b9ef9e71dbc27fb`.

The workflow executes `workspace_review_progress_tests.sql` at step 255 after loading `workspace_review_progress_draft.sql`. This includes G15-01..15 sequential tests and G17-01..05 typed Progress/containment checks. This is useful exact-head PostgreSQL 16 evidence, but it is not proof of untested concurrency properties or production authorization.

## 2. G-15 independent test review

### Confirmed implementation and sequential coverage

- Review Series has a stable UUID, composite FK to original Activity/student, per-series offsets and unique Review cadence point.
- `start_review_series` validates nonempty positive unique offsets, sorts them, fingerprints original Activity/student/timezone/offsets and persists a command idempotency key.
- `generate_review_for_offset` takes `FOR UPDATE` on the Series row, checks configured offset, replays a same-key/same-payload command and returns the same Review for an alias key on the same cadence point.
- The sequential suite contains G15-01..15, including Series replay, changed-payload rejection, multiple independent Series on one Activity, timezone retention, calendar-day anchoring, duplicate generation and append-only checks.
- The existing SQL tests do not use two sessions for Review generation. The workflow has no G-15 race shell script.

### Open G-15 findings

**G15-M01 — Series-start idempotency scope is globally unique within a Workspace database.**  
Schema: `UNIQUE(idempotency_key)`; function lookup and race recovery filter only by `idempotency_key`. The repository tenancy design is one PostgreSQL database per Workspace, so this is not a cross-Workspace collision. It can still collide across two students or two Activities inside the same Workspace. A caller hidden by RLS may not see the conflicting row and cannot replay it.

**Decision required:** choose a namespace:
- A) `(original_activity_id, idempotency_key)` — same key can be reused on another Activity, but not for a second start command on the same Activity.
- B) `(student_id, idempotency_key)` — same key cannot be reused for another Activity belonging to that student.
- C) retain Workspace-global uniqueness and document/enforce globally unique client-generated keys.

**Recommendation:** A, because Series start is an Activity-scoped command and multiple Series per Activity remain allowed with distinct idempotency keys. This is a Product Owner/architecture decision; no SQL has been changed.

**G15-M02 — Missing deterministic two-session generation race test.**  
The per-Series `FOR UPDATE` is directionally correct, but sequential tests do not establish its concurrent behavior. Add a fresh-database shell race test: session A generates then holds the transaction; session B calls the same Series/offset and same idempotency key; the driver must observe B blocked on a lock before releasing A; after commit both calls must return the same Review UUID, with one Review and one command row. Add a separate alias-key concurrent case if the first test is stable. A measured negative control must disable/remove the lock in an isolated disposable setup and prove the test detects the defect.

**G15-L01 — Human actor policy remains intentionally deferred.**  
Do not grant Runtime/Worker authority or claim counselor/student execution rights until PO and Platform Security decisions are recorded.

## 3. G-16 implementation/test inventory

The current branch contains:
- `G16_TECHNICAL_DESIGN.md`
- `G16_UNRESOLVED_DECISIONS.md`
- `G16_ACCEPTANCE_TEST_PLAN.md`
- PO decision record
- independent Supervisor review

The current branch does **not** contain G-16 SQL schema, functions, roles/grants, API, migrations, or executable G-16 tests. The G-16 acceptance plan enumerates 299 planned Phase 2 acceptance IDs across 24 groups; it explicitly labels itself PLAN ONLY and says no tests have been written/run. The 299 planned IDs must not be reported as executed coverage.

### G-16 gates remain

- G16-H01: verified ownership-generation proof and post-switch read fencing; X-06/X-07 unresolved.
- G16-H02: production principal verification and signed/versioned Platform-to-Workspace projection channel; X-03 and PS-1..PS-8 unresolved.
- G16-H03: no implementation or executable test evidence.
- G16-M01: PO decisions U-01..U-10, X-01..X-05 remain open where applicable.
- G16-M02: LE-1/LE-2 lock-order proof and LE-3 remediation/acceptance remain open.
- No production key, projector, Runtime grant, or real-student data path is authorized.

## 4. Required work and owners

1. **Product Owner:** decide G15-M01 idempotency scope A/B/C. No SQL change until selected.
2. **Implementation:** G15-M02 deterministic two-session tests and measured negative control are implemented and passed in exact-head run #1042.
3. **Platform Security/Supervisor:** resolve G16 ownership/read-fencing and production trust dependencies before G-16 implementation.
4. **Product Owner:** resolve G-16 open semantics/configuration decisions before schema implementation.
5. Keep PR #15 Draft/unmerged and D-014 synthetic-only.

## 5. Gate

- G-15: OPEN/BLOCKING because M01 idempotency namespace is undecided; M02 is closed by run #1042.
- G-16: DESIGN ONLY / NOT APPROVED.
- Phase 2: NOT READY.
- Phase 3: NOT AUTHORIZED.


## 6. G15-M02 closure evidence — 2026-12-10

- Exact HEAD: `8843aa16953d4c7dda4fb98dea6b328c7b9f1db8`.
- GitHub Actions run #1042 / `48610738567`: **completed / success**.
- Log assertions: `G15-RACE-01`, `G15-RACE-02`, `G15-RACE-03`, `G15-RACE-NC-01` all PASS.
- The full workflow also passed secret-material and unresolved-register consistency checks (REG-01..09).
- G15-M02 is closed for these tested scenarios. G15-M01 remains open; G-15 and Phase 2 remain blocking.
