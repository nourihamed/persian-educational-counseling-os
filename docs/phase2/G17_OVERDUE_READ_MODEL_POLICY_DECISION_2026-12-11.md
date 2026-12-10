# G-17 Overdue Read-Model — Product Owner Decision Brief

**Status:** RECOMMENDATION ONLY — NOT APPROVED
**Date:** 2026-12-11
**Scope:** Read-only derived overdue indicator for Assignment and Activity. No source-state mutation, event, Worker, API write path, or production behaviour is authorized.

## 1. Decisions already fixed

- `overdue` is not a persisted Assignment/Activity lifecycle state and is not an event.
- Passing a due time does not mutate source state.
- The canonical draft schema excludes `overdue`; G17-OVERDUE-01..03 passed PostgreSQL 16 run #1082.
- The Product Owner approved the exact Assignment/Activity transition and actor matrix in `G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`.
- Parent/guardian and Worker/system have no state-changing authority in MVP. D-014 synthetic-only remains mandatory.

## 2. Recommended deterministic read rule

For an explicit reference instant `as_of`:

`is_overdue = (due_at IS NOT NULL) AND (due_at < as_of) AND (source_state IN eligible_states)`

Use a strict `<` comparison: at the exact due instant the item is not yet overdue; it becomes overdue immediately after that instant. This avoids an inclusive-boundary ambiguity and makes the rule deterministic.

Recommended eligible states:
- Assignment: `assigned`, `in_progress`.
- Activity: `planned`, `in_progress`.

Exclude `submitted`, `reviewed`, `completed`, and `cancelled` (or any future terminal state). A null due date is never overdue.

## 3. Timezone and DST recommendation

- Treat `due_at` and `as_of` as absolute instants (`timestamptz`); compare instants, not formatted local clock strings.
- Workspace timezone is for display and for interpreting a future local date/time input before it is converted to a stored instant. It does not change an already stored instant.
- DST gaps/overlaps must be resolved when a local due time is entered. Do not silently normalize ambiguous/nonexistent local times; reject them or require an explicit offset/fold choice in the input contract.
- A date-only deadline without a defined local cutoff time is not sufficient to calculate overdue and must remain not-calculable, not guessed.

## 4. Due-date edits and report reproducibility

Recommended MVP boundary:
- The current overdue indicator uses the current authoritative `due_at` value.
- A report must persist or return the exact `as_of` instant and the `due_at` value used for each item (or an immutable report snapshot containing them), so the same report can be reproduced.
- Any later due-date edit must be an auditable domain change. Until due-date edit history and its actor/authority rules are approved, do not claim that a regenerated historical report reflects the due date that was known at the earlier time.

## 5. Deferral, pause, carry-forward and cancellation

- MVP does not infer a deferral/pause from a due-date edit, a note, or a status change.
- Cancelled items are excluded from overdue.
- Deferral, pause, carry-forward and reschedule semantics remain unsupported/fail-closed until separately modeled as explicit, auditable domain changes with actor authority and effective/recorded timestamps.

## 6. API/read-model contract recommendation

- Every overdue query/projection must have an explicit `as_of` value.
- For a live response, the server/database supplies one trusted reference instant for the entire query; clients cannot choose an arbitrary future `as_of` to alter operational status.
- For historical reports, the report stores its immutable `as_of` and due-date basis.
- Return `is_overdue` as a derived boolean plus `as_of`; do not expose it as a writable lifecycle state.
- If due-time inputs are missing/invalid or cannot be resolved to an instant, return a distinct not-calculable/unknown condition rather than false or a guessed date.

## 7. Product Owner decision required

**Option A — Approve the recommended deterministic rule in §§2–6.** This fixes the read-only overdue semantics for MVP. Due-date editing remains audit-required; deferral/pause/carry-forward/reschedule remain out of MVP until separately approved.

**Option B — Do not approve; specify revised comparison boundary, eligible states, timezone/DST and report `as_of` rules.**

This decision does not authorize event SQL, API writes, Worker writes, production grants, production keys, migrations, deployment or real student data. Platform Security must separately approve the trusted command boundary before Assignment/Activity command implementation.

**Gate:** G-17 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
