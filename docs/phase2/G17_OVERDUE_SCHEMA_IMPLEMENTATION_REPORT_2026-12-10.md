# G-17 Derived-Overdue Schema Reconciliation — Implementation Report

**Date:** 2026-12-10  
**PR:** #15 (Draft, unmerged)  
**Branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Product Owner decision:** Option A selected — remove `overdue` from persisted Assignment/Activity lifecycle states; derive overdue only in read models.

## Scope implemented

1. `workspace_schema_draft.sql`
   - Activity persisted states: `planned`, `in_progress`, `completed`, `cancelled`.
   - Assignment persisted states: `assigned`, `in_progress`, `submitted`, `reviewed`, `cancelled`.
   - Activity due-date partial index now covers only `planned` and `in_progress`.
2. `workspace_schema_tests.sql`
   - `G17-OVERDUE-01`: Activity rejects persisted `overdue`.
   - `G17-OVERDUE-02`: Assignment rejects persisted `overdue`.
   - `G17-OVERDUE-03`: index predicate excludes `overdue` and includes both supported due-tracked states.
3. Reconciled the G-17 overdue options note, remaining execution plan, Markdown and JSON unresolved-item registers, and changelog.

## Historical-data treatment

The workflow creates a disposable synthetic Workspace database from the canonical schema. No retained legacy `overdue` row is mapped to a guessed prior state. If a non-disposable dataset is later identified, it must be quarantined with source identity and migration provenance before any migration.

## Verification

- Static repository checks: JSON unresolved register parsed successfully; canonical schema contains no persisted Assignment/Activity `overdue` state; all three regression test IDs are present.
- Exact-head GitHub Actions run: **#946**, run ID `48582915159`, on commit `57ae0f2cabb4db19b8dc094fe5caa2f022080f50` — **SUCCESS** (PostgreSQL 16, all 31 workflow steps successful, including schema regression step 17 and repository consistency checks 30–31).
- The previous CI run #929 tested the pre-change SHA and is not evidence for this change.
- Run #946 verifies the schema/test changes and the exact branch tree at the tested SHA. A documentation-only report reconciliation after that SHA requires a fresh exact-head run.

## Explicitly not implemented or decided

This change does not implement Assignment/Activity event ledgers, transition graphs, actor permissions, trusted Worker/member identity, or an overdue calculation/read model. Due-time comparison boundary, timezone/DST, eligible underlying states, changed/missing due dates, deferrals/pauses/cancellations, report `as_of` authority and API representation remain open. No Worker mutation or runtime write path is authorized.

**Gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. This report is implementation evidence, not independent Supervisor approval.
