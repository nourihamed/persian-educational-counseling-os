# G-15 Status Reconciliation — G15-M03 Timezone-Stable Idempotency

**Date:** 2026-12-12  
**Review head:** 4482a2e74e93595042c72fca02f5ee91a520c2b9  
**Exact PostgreSQL evidence:** Actions run #1187, ID 48981395920, tested commit b0453dda7a891642b1cd494fbb3f534dbf7629e5, SUCCESS.  
**Data boundary:** D-014 synthetic-only.

## 1. Stale-document discrepancy

G15_TIMEZONE_IDEMPOTENCY_INDEPENDENT_FOLLOWUP_2026-12-12.md records G15-M03 as MEDIUM/OPEN and describes the pre-fix behavior. That status is stale relative to the later source/test revision already present in the current branch. Preserve the earlier report as historical evidence, but do not use its open status as the current disposition.

## 2. Current source verification

At current review head 4482a2e:
- workspace_review_progress_draft.sql blob SHA: 7bdbaf178d462f8e29a0b120a965664e0ec7cfec.
- workspace_review_progress_tests.sql blob SHA: 3a59fadddba710b3b8815db8e143c8892a010c58.
- Both blobs are byte-identical to the files at exact tested commit b0453dda for Actions run #1187.

The current start_review_series resolves an existing (original_activity_id, idempotency_key) before reading the current Workspace timezone. It compares stable student and normalized cadence-offset inputs, returns the original Series on a matching retry, and captures the current timezone only for a new Series.

The current sequential test includes:
- G15-17: same-key retry after Workspace timezone change returns the original identity and preserves the original timezone snapshot.
- G15-18: changed offsets under the same Activity/key remain rejected after the timezone change.

## 3. Exact CI evidence

Actions run #1187 (ID 48981395920) completed SUCCESS on b0453dda. The job log explicitly records PASS for G15-17 and G15-18, as well as G15-01..16. The exact tested SQL and test file blobs are unchanged at the current review head. This is valid evidence for those source/test scenarios at current head; it does not prove unrelated files or the full G-15 policy gate.

## 4. Disposition

- G15-M01: CLOSED for approved Activity-scoped idempotency behavior and tested scenarios.
- G15-M02: CLOSED for previously tested deterministic generation race scenarios (separate exact-head evidence recorded in the existing G15 review).
- G15-M03: **CLOSED — current source + G15-17/G15-18 + exact tested blobs and CI #1187.**
- G-15 overall: **OPEN / BLOCKING** for remaining human/product authority and policy semantics, including authority to start a Review, execution policy/status authority, correction/cancellation policy, DST/local-time policy, and mastery scale. Closure of M03 does not authorize Runtime or production Review writes.

## 5. Required state hygiene

The older G15-M03 OPEN text is superseded by this reconciliation. Do not delete historical evidence; reference this addendum whenever the older status is encountered. No PO decision is inferred. No SQL, schema, API, grant, migration, deployment or real-data change is made.