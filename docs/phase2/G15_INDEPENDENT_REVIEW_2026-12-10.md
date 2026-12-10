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

The PR description and G-15 proposal report that the SQL suite passed on earlier exact-head run #851. The current exact-head Actions runs #985/#986 were still in progress at the time of this review; their final result has not been verified here.

## 2. Passed / supported by inspected artifacts

1. **Series identity and multiplicity:** `review_series` has a stable UUID identity and a composite FK to the original Activity/student. Multiple Series can reference one Activity; uniqueness is per Series cadence point, not globally per Activity.
2. **Calendar cadence:** offsets are positive, unique and sorted. The Series start is recorded with `clock_timestamp()`; local date and timezone are captured. Generated Review dates use `start_local_date + offset`, and no midnight/DST instant is fabricated.
3. **Idempotency structure:** Series start and per-offset generation commands persist fingerprints; generation takes a row lock on the Series; a unique (Series, offset) constraint prevents duplicate Review rows.
4. **Append-only boundary:** Series and generation-command mutation is rejected by triggers; generated Review rows cannot be updated/deleted while correction semantics remain open.
5. **Application containment:** runtime/worker/exporter DML and function execution are revoked; only a per-Workspace NOLOGIN synthetic domain writer receives the limited synthetic write path.
6. **Tenant RLS installation order:** the schema draft creates the Series and command tables before the RLS installation draft is applied. The generated `student_scoped_tables` inventory is based on actual public tables with student/enrollment keys, so these two new tables are included in the RLS loop when the documented load order is followed.
7. **No invented product defaults:** cadence offsets are supplied explicitly; no default 1-3-7 cadence, mastery scale, execution authority or correction policy is silently selected.

## 3. Findings

### MEDIUM — G15-M01: Series idempotency key is globally unique, not tenant/resource scoped

In `workspace_schema_draft.sql`, `review_series.idempotency_key` has a table-wide `UNIQUE (idempotency_key)` constraint. The Series-start function looks up an existing row by idempotency key alone. The table is shared across Workspaces and protected by RLS; therefore, two independent tenants (or two students in one Workspace) that legitimately submit the same key can collide at the unique constraint. Under RLS, the second caller may be unable to see the conflicting row and cannot replay it; it receives a uniqueness failure instead.

**Impact:** cross-tenant or cross-student idempotency collision can reject an otherwise valid command. This is not a demonstrated data disclosure, but it violates clean tenant-scoped command semantics and creates avoidable denial-of-service potential.

**Required correction:** Product/architecture owner must specify the idempotency namespace. Recommended minimum is a tenant/resource-scoped uniqueness boundary, such as `(student_id, idempotency_key)` or `(original_activity_id, idempotency_key)`, with the lookup and race-recovery query using the identical scope. If Workspace-level uniqueness is required, add an explicit immutable Workspace key to the row and constrain/look up by it. Do not silently choose between these scopes.

### MEDIUM — G15-M02: concurrent generation behavior is not directly tested

The generator takes a `FOR UPDATE` lock on the Series and the unique Series/offset constraint is a second line of defense. The inspected `workspace_review_progress_tests.sql` exercises sequential retries and alias idempotency, but does not itself run two concurrent sessions generating the same Series/offset with same and different idempotency keys.

**Required correction:** add a PostgreSQL two-session race test proving (a) same key/same payload returns one original Review ID to both callers, (b) different keys for the same cadence point return the same single Review, (c) same key/different offset is refused, and (d) exactly one Review and the expected command-ledger rows remain after commit/rollback races.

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

1. Decide and document the idempotency-key namespace; update the unique constraint, function lookup/replay path and tests consistently.
2. Add concurrent Series/offset generation race coverage to the PostgreSQL 16 workflow.
3. Reconcile this review and the G-15 unresolved decisions into `UNRESOLVED_ITEM_REGISTER.md`, `unresolved_items.json`, `PHASE2_GAP_MATRIX.md`, `PHASE2_EXIT_CRITERIA.md` and the final supervisor review.
4. Re-run the complete workflow on the exact final head SHA after all corrections.

## 6. Gate recommendation

The core G-15 synthetic schema slice is structurally sound enough to continue remediation, but it is not approved for production or phase exit. G15-M01 and G15-M02 must be resolved. Human actor authority and remaining policy choices must either be explicitly approved or remain documented as later-phase gates with application writes disabled.

**G-15 status: OPEN/BLOCKING.**  
**Phase 2: NOT READY. Phase 3: NOT AUTHORIZED.**
