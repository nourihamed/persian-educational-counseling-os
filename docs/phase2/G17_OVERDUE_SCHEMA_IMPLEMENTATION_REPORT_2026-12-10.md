# G-17 Derived-Overdue Schema Reconciliation — Withdrawn Experiment Note

**Date:** 2026-12-10  
**PR:** #15 (Draft, unmerged)  
**Branch:** `implementation/phase2-supervisor-remediation-2026-12-04`

## Correction

The Product Owner's Option A confirmation in the 2026-12-10 conversation authorized continued execution of the remaining Phase 2 remediation. It did **not** select Option A in the separate G-17 overdue schema decision brief.

A temporary implementation experiment had removed `overdue` from persisted Assignment/Activity states, altered the Activity due-date partial index, and added three assertions. That experiment was reverted because the separate schema choice had not been explicitly authorized.

## Current repository state

- `workspace_schema_draft.sql` retains the prior Assignment and Activity state vocabularies, including `overdue`.
- `activities_student_due_idx` retains its prior predicate.
- The temporary G17-OVERDUE-01..03 assertions were removed.
- The schema reconciliation proposal remains **NOT APPROVED**; options A and B remain open for explicit Product Owner selection.
- The historical CI run #946 passed on the temporary experiment SHA, but it does not validate the current reverted schema. It must not be used as evidence for the current schema state.

## Safety boundary

No G-17 event ledger, overdue Worker, runtime write path, or overdue read-model calculation was added. Due-time comparison boundary, timezone/DST, eligible underlying states, changed/missing due dates, deferrals/pauses/cancellations, report `as_of` authority and API representation remain open.

**Current status:** this note documents a withdrawn experiment only. Phase 2 remains NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. This is not independent Supervisor approval.
