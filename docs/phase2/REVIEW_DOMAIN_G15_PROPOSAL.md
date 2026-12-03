# G-15 — Review domain completeness and duplicate-generation policy

**Status:** Product Owner decisions recorded; implementation OPEN and Phase 2 BLOCKING.  
**Last reconciled:** 2026-12-03  
**Authority:** The approved semantics are recorded in [PO_DECISION_G15_REVIEW_SERIES_2026-12-03.md](PO_DECISION_G15_REVIEW_SERIES_2026-12-03.md). This document is the domain/implementation contract, not gate approval.

## 1. Verified requirement and current gap

Master requirement §28 requires each Review record to retain:
- the original activity being reviewed;
- review method;
- mastery before and after;
- review result; and
- prevention of duplicate review generation.

The current reviews table in workspace_schema_draft.sql contains only review_id, student_id, optional topic_id, scheduled_at, optional cadence_days, state and completed_at. It has no original-activity link, Review Series identity, method, mastery-before/after, result or semantic duplicate-generation constraint.

The product requirements identify spaced repetition as 1-3-7 and configurable. The Product Owner has approved the Review Series and result semantics below. The default offset configuration and remaining lifecycle details are still open.

## 2. Approved Product Owner semantics

### 2.1 Multiple Review Series
Option B is accepted. One original Activity may have multiple explicitly started Review Series. Each series has a stable, independent identity and its own cadence offsets. A new series never rewrites or replaces the history of a previous series.

### 2.2 Cadence anchor and offsets
The anchor is the explicit start of the Review Series. Offsets are calendar days from the Workspace-local start date, not elapsed hours and not offsets from the previous review completion.

Example: series start on local date 1; offsets 1, 3 and 7 target local dates 2, 4 and 8.

Timezone changes must not rewrite prior Review records or recalculate their historical local-date basis. Exact midnight, DST and timezone-boundary rules remain open.

### 2.3 Execution status and learning result
Execution status and learning result are separate dimensions. The exact execution-status vocabulary and the actor allowed to set each value remain open.

The approved result vocabulary is:
- mastered
- needs_review
- not_mastered

Missing/unrecorded result is distinct from not_mastered. Absence must never be coerced into a negative learning result.

### 2.4 Mastery before and after
Store mastery_before and mastery_after separately. Either may be null when not assessed. Never infer mastery_before from mastery_after. A review that was not executed does not need a learning result. The mastery scale, valid range and scale-versioning remain open.

## 3. Required Phase 2 domain-model invariants

1. A Review Series belongs to exactly one original Activity, one student and one Workspace.
2. Multiple Review Series may reference the same original Activity, but each has a distinct stable identity and explicit start.
3. Each Review belongs to exactly one Review Series and retains the original Activity relationship through that series.
4. A cadence point may be generated at most once within one series. The semantic uniqueness boundary must include series identity and the cadence point/offset; uniqueness across all series for the same Activity would incorrectly prohibit an approved new series.
5. Generation is idempotent: retry/replay returns the original Review record and does not create duplicates or mutate prior history.
6. Execution status and learning result remain separate fields/dimensions.
7. mastery_before and mastery_after remain separate and independently nullable.
8. Result absence is distinct from not_mastered.
9. Historical series/review records are auditable; timezone changes do not rewrite previously generated local-date history.
10. No mastery, completion, risk or prioritization formula may be introduced without a separate Product Owner decision.

## 4. Still open — fail closed and do not invent

1. Who may start a new Review Series and whether a reason/evidence is mandatory.
2. Exact execution-status vocabulary and actor authority for each transition.
3. Default cadence-offset list and how future changes are versioned.
4. Workspace-local midnight, DST and timezone-boundary behavior.
5. Correction, cancellation, rescheduling and result-history semantics.
6. Mastery scale vocabulary, numeric range, scale versioning and validation.
7. Whether a series start can be edited after generation; generated history must not be rewritten.

## 5. Supervisor scope and gate

The approved Review Series/Review data model and duplicate-generation invariant are Phase 2 domain-model requirements. The Review Engine and automated scheduling behavior remain outside this schema-closure decision. The schema must not expose writable Review records until the approved fields, uniqueness constraints, idempotency behavior and tests exist.

G-15 remains **OPEN/BLOCKING** until the schema and tests are independently reviewed. This record does not approve Phase 2 exit, Phase 3, production deployment or real student data. D-014 synthetic-only remains mandatory.
