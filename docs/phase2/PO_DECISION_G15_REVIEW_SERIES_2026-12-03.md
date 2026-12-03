# Product Owner Decision — G-15 Review Series and Review Results

**Record date:** 2026-12-03  
**Decision authority:** Product Owner  
**Status:** The decisions below were explicitly confirmed in prior project conversations and are recorded here. This record date is not a claim that every decision was made on this date.

## 1. Approved decisions

### G15-D1 — Multiple Review Series per original activity
**Option B accepted.** One original activity may have multiple explicitly started Review Series. Each series has its own stable identity and independent cadence offsets. Starting a new series must never rewrite, replace or regenerate the history of an earlier series. Duplicate generation within the same series is idempotent.

### G15-D2 — Cadence anchor
**Option B accepted.** The cadence anchor is the explicit start of the Review Series, not the original activity's completion date.

### G15-D3 — Offset semantics
**Option A accepted.** Cadence offsets are calendar days measured from the Workspace-local start date of the Review Series, not elapsed-hour intervals and not offsets from the prior review's completion.

Example: if the series starts on local calendar date 1, offsets 1, 3 and 7 target local calendar dates 2, 4 and 8 respectively.

A timezone change must not rewrite previously generated Review records or recalculate their historical local-date basis. The exact local-midnight, DST and timezone-boundary contract remains open.

### G15-D4 — Execution status versus learning result
**Option B accepted.** Review execution status and learning result are separate dimensions. A review can be scheduled/executed/missed according to the eventual status vocabulary, while its learning result is recorded independently. The exact execution-status vocabulary and who may set each value remain open.

### G15-D5 — Learning-result vocabulary
**Option B accepted.** The result vocabulary is:
- mastered
- needs_review
- not_mastered

An unrecorded/missing result is distinct from not_mastered. The database must not coerce absence into a negative learning result.

### G15-D6 — Before/after mastery
**Option B accepted.** Store mastery_before and mastery_after separately. Either may be null when not assessed. Never infer mastery_before from mastery_after or overwrite one with the other. A review that was not executed does not need a learning result.

The mastery scale/vocabulary, valid range and any scale-versioning rule remain open.

## 2. Required Phase 2 domain-model consequences

The Phase 2 schema must represent:
1. A typed relationship from each Review Series to exactly one original Activity and student/Workspace ownership.
2. Multiple independently identified Review Series for the same original Activity.
3. Explicit series start time/date and the applicable Workspace timezone/local-date basis.
4. Per-series cadence offsets with calendar-day semantics.
5. Review records that retain separate execution status and learning result.
6. Separate mastery_before and mastery_after values, with nullability preserved.
7. A semantic uniqueness boundary within each series so one cadence point cannot be generated twice.
8. Idempotent generation/replay that returns the original record and never mutates prior series history.

The exact database key, timestamp precision and correction/event representation must be selected without changing the approved semantics above.

## 3. Still open — no inference permitted

- Who may start a new Review Series and whether a reason/evidence is mandatory.
- Exact execution-status vocabulary and actor authority for each transition.
- Which offset list is configured by default and how it is versioned/changed.
- Workspace-local midnight, DST and timezone-boundary behavior for generation.
- Correction, cancellation, rescheduling and result-history semantics.
- Mastery scale vocabulary, numeric range, scale versioning and validation.
- Whether a Review Series start can be edited after generation; historical rows must not be rewritten.

## 4. Scope and approval boundary

This decision authorizes implementation of the approved Review domain fields and duplicate-generation invariant in Phase 2. It does not approve the Review Engine, automated mastery/risk formulas, a default offset configuration, any unresolved actor-authority rule, Phase 3, production deployment or real student data.

D-014 synthetic-only remains in force. Phase 2 gate approval remains a separate Supervisor decision.
