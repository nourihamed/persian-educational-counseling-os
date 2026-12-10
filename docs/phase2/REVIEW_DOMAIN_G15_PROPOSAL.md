# G-15 — Review domain completeness and duplicate-generation policy

**Status:** Product Owner decisions recorded; partial synthetic-only implementation present; exact-head CI and independent review pending. Phase 2 remains BLOCKING.  
**Last reconciled:** 2026-12-03  
**Authority:** The approved semantics are recorded in [PO_DECISION_G15_REVIEW_SERIES_2026-12-03.md](PO_DECISION_G15_REVIEW_SERIES_2026-12-03.md). This document is the domain/implementation contract, not gate approval.

## 1. Verified requirement and current gap

Master requirement §28 requires each Review record to retain:
- the original activity being reviewed;
- review method;
- mastery before and after;
- review result; and
- prevention of duplicate review generation.

The schema now includes Review Series identity, original-Activity/student ownership, cadence-offset snapshots, Workspace-local start date/timezone, Review method, separate mastery_before/mastery_after and result fields. A per-Series generation-command ledger and idempotent start/generate functions are present. Generated Review and Series history is append-only.

The new functions are executable only by the dedicated NOLOGIN synthetic domain-writer identity. Runtime/worker/exporter identities have no Review write path. Existing legacy Review rows without a Series remain legacy records and are not rewritten.

The implementation does not invent a default 1-3-7 list: each explicitly started Series must provide its offsets. New generated rows use scheduled_local_date as the authoritative calendar-day target; scheduled_at remains NULL because a time-of-day/DST policy is not approved. The schema/test implementation remains synthetic-only and is not production-ready.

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

## 5. Implemented synthetic-only slice (2026-12-04)

- `review_series` stores immutable series identity, original Activity/student, Workspace-local start date/timezone, explicit sorted offsets, idempotency key and payload fingerprint.
- `reviews` stores series identity, cadence offset, local scheduled date, timezone, execution state, separate learning result, method and nullable mastery_before/mastery_after.
- `review_generation_commands` records idempotency key, series, offset and original Review result. Replaying a key returns the original; changed payload/offset is rejected. A second key for the same cadence point returns the same Review.
- A per-Series row lock serializes generation. A unique series/offset constraint prevents duplicate cadence points.
- Series and generated Review history is immutable. Corrections/rescheduling/result-history remain disabled pending the open policy decision.
- Runtime DML is revoked. Only the NOLOGIN synthetic domain writer can start/generate in test fixtures; this is not a production actor-authority design.
- Regression tests G15-01..15 cover multiple series, replay/alias idempotency, changed-payload rejection, offset validation, calendar-day anchoring, timezone retention, uniqueness and append-only triggers.

## 6. Supervisor scope and gate

The approved Review Series/Review data model and duplicate-generation invariant are Phase 2 requirements. The implementation is a synthetic-only slice, not a production Review workflow. Review starter authority, execution-status vocabulary/authority, correction semantics, offset policy, and midnight/DST details remain open. No default cadence list or human actor authority is inferred.

CI run #767 verified G15-01..15 on an earlier implementation head as part of a run that later failed at the LE-1 lock-order probe. The latest exact-head CI run #771 is pending. G-15 therefore remains **OPEN/BLOCKING** until the latest CI is green and the implementation is independently reviewed. This record does not approve Phase 2 exit, Phase 3, production deployment or real student data. D-014 synthetic-only remains mandatory.

## 7. Exact-head CI reconciliation — 2026-12-10

The exact PR #15 implementation SHA `adf788457d8bb0350dc1d1ba696647a8acead53f` passed GitHub Actions run #851 (PostgreSQL 16). Workflow step 17 loaded `workspace_review_progress_draft.sql` and executed `workspace_review_progress_tests.sql`; the step succeeded.

This supersedes the older run #767/#771 status above for the current implementation slice. It verifies the synthetic Review/Progress SQL suite only. It does not resolve the open G-15 authority and semantics listed in §4, and does not authorize runtime Review writes or production use. Independent Supervisor review remains required. G-15 remains OPEN/BLOCKING for Phase 2 exit.
