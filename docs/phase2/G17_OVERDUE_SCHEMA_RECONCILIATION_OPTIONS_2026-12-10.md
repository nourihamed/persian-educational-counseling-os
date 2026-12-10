# G-17 — Overdue schema reconciliation options

**Status:** PRODUCT OWNER DECISION RECORDED — OPTION A SELECTED  
**Date:** 2026-12-10  
**Decision:** Product Owner explicitly selected Option A on 2026-12-10. This document records the selected schema reconciliation only; it does not decide the remaining overdue calculation semantics.

## 1. Verified current schema

The current Workspace draft schema contains:

- `activities.due_at timestamptz`
- `activities.state` values: `planned`, `in_progress`, `completed`, `overdue`, `cancelled`
- A partial index on `activities(student_id,due_at)` where state is `planned`, `in_progress`, or `overdue`
- `assignments.due_at timestamptz`
- `assignments.state` values: `assigned`, `in_progress`, `submitted`, `reviewed`, `overdue`, `cancelled`

There is no approved Assignment/Activity append-only transition ledger in the current draft. The Product Owner's 2026-12-10 decision says that merely passing a due time must not append an event or mutate source lifecycle state.

## 2. Conflict to resolve

The schema currently treats `overdue` as a persisted lifecycle state, while the Product Owner decision treats overdue as a derived read/report indication.

These cannot remain two independent sources of truth. A source row must not need a Worker to rewrite its lifecycle state merely because time passed.

## 3. Reconciliation options

### Option A — Remove overdue from persisted lifecycle states; derive it in the read model

- Remove `overdue` from the persisted `activities.state` and `assignments.state` vocabularies.
- Remove or revise partial indexes that include `state='overdue'`; index the actual non-terminal lifecycle states that support due-time lookup.
- Expose an overdue indication only as a derived read-model value, computed against an explicit `as_of` reference timestamp.
- Do not create an overdue event, update the source lifecycle state, or invent a Worker actor.
- Keep the derived computation disabled/unfinalized until the Product Owner resolves eligible underlying states, exact due-time boundary, timezone/DST, due-date edits/missing due dates, deferrals/pauses/cancellations, and API representation.
- For disposable synthetic databases, rebuild from the canonical schema and fixtures rather than infer a previous lifecycle state from an old `overdue` value.
- If any synthetic dataset must be retained, preserve the original legacy value as a quarantined migration fact with source identity and migration provenance. Do not silently map it to `assigned`, `planned`, `in_progress`, or another guessed state.

**Advantages:** one source of truth; time passing is not a write; aligns with the Product Owner decision; keeps event history for actual lifecycle changes only.

**Costs:** requires read-model changes and a deliberate handling plan for any existing rows that already contain `overdue`.

### Option B — Keep overdue only as a deprecated legacy value

- Retain `overdue` in the database enum solely to read historical rows.
- Prohibit new inserts or transitions to `overdue` with database guards.
- Add a separate derived overdue indication to the read model.
- Define an eventual retirement/migration process for all legacy overdue values.

**Advantages:** less immediate disruption if an existing synthetic dataset must be retained.

**Costs:** two meanings coexist in the same state column; consumers may mistake a legacy stored value for the current derived indication; cleanup is deferred and must be audited.

### Rejected approach — Infer the previous lifecycle state

Do not convert a legacy `overdue` row to `assigned`, `planned`, `in_progress`, `submitted`, or `reviewed` by guesswork. The previous state cannot be recovered from the current enum value alone. Do not fabricate an actor or historical event timestamp.

## 4. Supervisor recommendation

**Recommend Option A.** The Product Owner has already decided that overdue is derived and that passing the due time must not create an event or mutate lifecycle state. Removing `overdue` from the persisted lifecycle vocabulary is the cleanest way to prevent the database from implying the opposite.

The Product Owner has now selected Option A. The canonical Workspace draft schema and regression tests have been updated accordingly. This does not authorize a production migration or finalize the overdue read-model semantics.

## 5. Product Owner decision — Option A selected

**Selected:** Remove `overdue` from persisted Assignment/Activity lifecycle states and derive it only in read models against an explicit `as_of` timestamp.

**Legacy synthetic data handling:** disposable synthetic databases are rebuilt from the canonical schema and fixtures. If a synthetic dataset must be retained, any legacy `overdue` value is quarantined with source identity and migration provenance; no prior state is guessed. No production migration is authorized by this Phase 2 draft-schema change.

## 6. Decisions still required after schema reconciliation

This note does not settle:

1. Exact due-time comparison boundary (at the due instant versus strictly after).
2. Timezone and DST interpretation.
3. Which underlying lifecycle states are eligible to display as overdue.
4. Missing or edited due dates.
5. Deferral, pause, carry-forward, reschedule, and cancellation behavior.
6. Authoritative `as_of` time for API responses, reports, and reproducible analysis.
7. Exact read-model/API representation.
8. Trusted authenticated-member and Worker/system authority for actual lifecycle events.

## 7. Safety boundary

- No event SQL or runtime/API write path is authorized by this proposal.
- No Worker may mutate lifecycle state because a due time passed.
- Actual lifecycle changes remain append-only events after their transition graph and actor authority are approved.
- D-014 synthetic-only remains mandatory.
- G17 Assignment/Activity event implementation remains BLOCKED by transition and actor policy; overdue read-model calculation remains unfinalized pending the semantics in §6.
- D-014 synthetic-only remains mandatory; Phase 2 remains NOT READY; Phase 3 remains NOT AUTHORIZED.
