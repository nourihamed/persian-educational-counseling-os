# G-15 Independent Review — 2026-12-10

**Review target:** `implementation/phase2-supervisor-remediation-2026-12-04` (PR #15)  
**Review type:** static SQL/schema/test review; no database was independently executed in this review.  
**Disposition:** PARTIAL PASS — NOT APPROVED; G-15 remains OPEN/BLOCKING for Phase 2 exit.  
**Data policy:** D-014 synthetic-only. No production Review writes or real student data.

## 1. Scope inspected

- `docs/phase2/REVIEW_DOMAIN_G15_PROPOSAL.md`
- `docs/phase2/workspace/workspace_schema_draft.sql`
- `docs/phase2/workspace/workspace_review_progress_draft.sql`
- `docs/phase2/workspace/workspace_counselor_rls_draft.sql`
- `docs/phase2/workspace/workspace_transfer_freeze.sql`
- `docs/phase2/workspace/workspace_roles_setup_draft.sql`
- `docs/phase2/workspace/tests/workspace_review_progress_tests.sql`

The G-15 SQL suite is loaded and executed by workflow step 255 (`workspace_review_progress_tests.sql`) on the reviewed implementation branch. The current PR #15 HEAD `574cf33e018f3f96de3617920b9ef9e71dbc27fb` passed GitHub Actions runs #1022 (`48605374533`) and #1023 (`48605386529`), both with conclusion `success`. This is exact-HEAD CI evidence for the existing sequential G-15 tests, not evidence for the missing two-session concurrency test in G15-M02.

## 2. Passed / supported by inspected artifacts

1. **Series identity and multiplicity:** `review_series` has a stable UUID identity and a composite FK to the original Activity/student. Multiple Series can reference one Activity; uniqueness is per Series cadence point, not globally per Activity.
2. **Calendar cadence:** offsets are positive, unique and sorted. The Series start is recorded with `clock_timestamp()`; local date and timezone are captured. Generated Review dates use `start_local_date + offset`, and no midnight/DST instant is fabricated.
3. **Idempotency structure:** Series start and per-offset generation commands persist fingerprints; generation takes a row lock on the Series; a unique (Series, offset) constraint prevents duplicate Review rows.
4. **Append-only boundary:** Series and generation-command mutation is rejected by triggers; generated Review rows cannot be updated/deleted while correction semantics remain open.
5. **Application containment:** runtime/worker/exporter DML and function execution are revoked; only a per-Workspace NOLOGIN synthetic domain writer receives the limited synthetic write path.
6. **Tenant RLS installation order:** the schema draft creates the Series and command tables before the RLS installation draft is applied. The generated `student_scoped_tables` inventory is based on actual public tables with student/enrollment keys, so these two new tables are included in the RLS loop when the documented load order is followed.
7. **No invented product defaults:** cadence offsets are supplied explicitly; no default 1-3-7 cadence, mastery scale, execution authority or correction policy is silently selected.

## 3. Findings

### CLOSED BY PRODUCT OWNER DECISION + IMPLEMENTATION — G15-M01: Activity-scoped Series idempotency

The Product Owner selected **Option A: `(original_activity_id, idempotency_key)`**. The uniqueness boundary, initial replay lookup and unique-violation race-recovery lookup now use this exact pair. The fingerprint still includes Activity and student identity plus timezone and normalized cadence offsets. Reuse on the same Activity with a changed payload remains rejected; reuse of the same opaque key on a different Activity is independent.

This is Workspace-local because each Workspace has its own database. It is not a cross-Workspace idempotency namespace. The sequential suite adds a second Activity for the same student and verifies same-key reuse across Activities. Exact-head PostgreSQL 16 CI is required before closure is considered verified.
### CLOSED BY EXACT-HEAD EVIDENCE — G15-M02: concurrent generation behavior

The generator takes a `FOR UPDATE` lock on the Series and the unique Series/offset constraint is a second line of defense. The inspected `workspace_review_progress_tests.sql` exercises sequential retries and alias idempotency, but does not run two concurrent sessions generating the same Series/offset with the same idempotency key. The current exact-HEAD CI success does not close this gap because no such race script is wired into the workflow.

**Closure evidence:** `workspace_review_generation_race.sh` now runs four isolated fresh-database scenarios: same-key/same-payload concurrent replay; different alias keys for the same cadence point; first transaction rollback with the waiting caller creating the durable Review; and a measured negative control with the Series `FOR UPDATE` removed. The driver observes the second session waiting on a PostgreSQL lock before releasing session A. Exact PR #15 HEAD `8843aa16953d4c7dda4fb98dea6b328c7b9f1db8` passed Actions run #1042 (`48610738567`); logs show G15-RACE-01, G15-RACE-02, G15-RACE-03 and G15-RACE-NC-01 all PASS. The sequential suite continues to cover same-key/different-offset rejection. This closes the identified concurrency-test gap for the reviewed scenarios.

### LOW — G15-L01: current tests do not establish full human actor policy

This is intentionally deferred rather than an implementation defect. The SQL writer is synthetic-only. The tests do not and must not imply that a counselor, student, manager or worker has production authority to start a Series or record execution/results.

## 4. Product decisions still open

The following must remain fail-closed until explicitly decided:
- who may start a Series and whether reason/evidence is required;
- execution-status vocabulary and transition authority;
- correction, cancellation, rescheduling and result-history semantics;
- cadence-offset policy/versioning;
- Workspace-local midnight, DST and timezone-boundary rules;
- mastery scale, range and versioning;
- whether a Series start may be edited after generation (generated history must remain immutable).

The approved result vocabulary and multiple-Series semantics remain as recorded in `REVIEW_DOMAIN_G15_PROPOSAL.md`.

## 5. Required changes

1. G15-M01 Option A is implemented: unique constraint, initial lookup, race recovery and sequential regression tests use `(original_activity_id, idempotency_key)` consistently.
2. G15-M02 concurrency coverage is implemented and passed on exact-head CI run #1042; retain these race tests as mandatory regression coverage.
3. Reconcile the remaining G15-M01 decision and evidence into the project status documents.
4. Re-run the complete workflow on the exact final head SHA after any subsequent correction.

## 6. Gate recommendation

The core G-15 synthetic schema slice is structurally sound enough to continue remediation, but it is not approved for production or phase exit. G15-M01 Option A is implemented pending exact-head CI verification. G15-M02 is closed by the exact-head concurrency and negative-control evidence recorded in §7. Human actor authority and remaining policy choices must either be explicitly approved or remain documented as later-phase gates with application writes disabled.

**G-15 status: OPEN/BLOCKING.**  
**Phase 2: NOT READY. Phase 3: NOT AUTHORIZED.**


## 7. Exact-head and scope correction — 2026-12-10

- Exact PR #15 HEAD `574cf33e018f3f96de3617920b9ef9e71dbc27fb` passed Actions runs #1022 and #1023. This confirms the currently wired PostgreSQL 16 workflow, including the sequential G-15 SQL tests, but does not prove a two-session Review generation race.
- Scope clarification: Workspace tenancy is one PostgreSQL database per Workspace. The global Series idempotency key cannot collide across Workspace databases; the defect is within one Workspace database across students/Activities.
- G15-M01: Product Owner selected Option A; implementation uses `(original_activity_id, idempotency_key)` for uniqueness, initial lookup and race recovery. Exact-head CI verification pending.
- G15-M02 remains open pending a deterministic two-session PostgreSQL race test with observed lock wait and outcome assertions.


## 8. G15-M02 closure — 2026-12-10

The new deterministic race harness covers same-key replay, alias-key generation, rollback recovery and a measured no-lock negative control. All four assertions passed in GitHub Actions run #1042 on exact HEAD `8843aa16953d4c7dda4fb98dea6b328c7b9f1db8`. G15-M02 is therefore **CLOSED** for the tested scenarios. G15-M01 Option A is implemented pending exact-head CI verification. G-15 remains OPEN/BLOCKING and no production Review write authority is approved.


## 9. Product Owner decision and implementation — 2026-12-10

The Product Owner selected G15-M01 Option A: `(original_activity_id, idempotency_key)`. The schema draft declares `UNIQUE (original_activity_id, idempotency_key)`. `start_review_series` scopes both its initial replay lookup and its unique-violation recovery lookup to the same Activity + key pair. The sequential suite adds a second Activity for the same student and verifies same-key reuse there, while same-Activity changed-payload reuse remains rejected. This is implementation evidence only until the exact resulting branch HEAD passes the PostgreSQL 16 workflow. G-15 remains synthetic-only and not approved for production.
