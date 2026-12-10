# G-17 Derived-Overdue Schema Reconciliation — Implementation Report

**Date:** 2026-12-10  
**PR:** #15 (Draft, unmerged)  
**Branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Decision:** Product Owner selected Option A.

## Decision applied

The Product Owner selected Option A: `overdue` is a derived read/report indication, not a persisted Assignment/Activity lifecycle state and not an independent event.

The canonical Workspace draft schema now:
- excludes `overdue` from `activities.state`;
- excludes `overdue` from `assignments.state`;
- limits `activities_student_due_idx` to persisted `planned` and `in_progress` rows.

The Activity source regression suite adds:
- **G17-OVERDUE-01:** Activity insert with stored `overdue` is rejected;
- **G17-OVERDUE-02:** Assignment insert with stored `overdue` is rejected;
- **G17-OVERDUE-03:** due-date partial-index predicate does not include `overdue`.

## Legacy synthetic data

The draft is intended to be rebuilt with synthetic fixtures. If a synthetic dataset must be retained, a legacy `overdue` value must be quarantined with source identity and migration provenance. No prior lifecycle state may be inferred or fabricated. No production migration is authorized by this change.

## Verification status

The schema and regression test edits are committed on PR #15. Exact-head PostgreSQL 16 CI for the resulting head is **PENDING**. Historical run #946 applies only to the earlier withdrawn experiment and is not evidence for this implementation.

## Explicitly not resolved

- Assignment/Activity append-only event tables and atomic commands;
- transition matrices, actor permissions, trusted worker/system authority and reason codes;
- due-time boundary, timezone/DST, eligible underlying states, missing/edited due dates, deferrals/pauses/cancellations;
- authoritative API/report `as_of` and exact derived read-model representation;
- historical source actor/time provenance.

No overdue event, worker, runtime write path, API write path, or production data migration was added. D-014 synthetic-only remains mandatory.

**Gate:** This closes only the stored-enum/index mismatch at draft-schema level after exact-head CI and independent review. G-17 remains OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## Run #1082 exact-head verification — 2026-12-11

GitHub Actions workflow run **#1082** (run ID `48629267389`) completed with **SUCCESS** on exact commit `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`. The `postgres-draft-tests` job completed successfully, including step 17, **Apply Workspace draft and run schema regression suite**. This verifies that the current Workspace draft schema and the wired schema regression suite execute successfully on PostgreSQL 16 at that exact commit. The run did not execute a separate G-17 Assignment/Activity event-ledger suite because no such event implementation exists. G17-OVERDUE-01..03 are part of the Activity source test suite wired by the schema/source test step; the workflow step passed.

**G17-H01:** schema-level reconciliation is now implemented and CI-verified on the exact commit; pending independent static review only. No production migration or retained legacy data conversion is covered.

**Gate:** H01 schema mismatch remediated and CI-verified. G-17 remains OPEN/BLOCKING due to policy, event ledger, provenance and read-model gaps.