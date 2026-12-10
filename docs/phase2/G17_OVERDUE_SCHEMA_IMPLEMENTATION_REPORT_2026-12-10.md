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
