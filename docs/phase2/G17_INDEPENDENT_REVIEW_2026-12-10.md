# G-17 Assignment/Activity Independent Review — 2026-12-10

**Disposition:** DOMAIN DESIGN PARTIALLY ACCEPTABLE; IMPLEMENTATION BLOCKED; Phase 2 NOT READY.  
**Initial static-review branch head:** `eae4a884b0ea1c034dde1a0f2b5ea85071398192`; later projection test evidence is recorded in §8.  
**Scope:** Assignment/Activity lifecycle state, immutable source-event history, overdue semantics, typed Progress projection.  
**Data boundary:** D-014 synthetic-only.

## Scope reviewed

- `workspace_schema_draft.sql` Assignment and Activity definitions and due-date index.
- `G17_ASSIGNMENT_ACTIVITY_SOURCE_EVENT_DESIGN_BRIEF_2026-12-10.md`
- `G17_OVERDUE_SCHEMA_RECONCILIATION_OPTIONS_2026-12-10.md`
- `G17_OVERDUE_SCHEMA_IMPLEMENTATION_REPORT_2026-12-10.md` (withdrawn experiment record)
- `workspace_activity_source_tests.sql`, `workspace_review_progress_draft.sql`, and current Progress contracts.

## Summary

The design correctly separates source facts from derived metrics and recognizes that the current Assignment/Activity schema stores state but has no append-only transition ledger. The Product Owner has explicitly decided that every actual state change is a permanent append-only event and that corrections/reversals append a new event. The Product Owner has also decided that overdue is derived and that passing a due time must not mutate source state or create an event.

The existing schema still includes `overdue` in persisted Assignment/Activity state vocabularies and the Activity due-date partial index. Neither reconciliation option has been selected. No event SQL or runtime command is present or authorized. This is an honest and appropriate block, not a completed G-17 implementation.

## Passed

- Current gaps are accurately identified: no append-only Assignment/Activity state-event tables; Progress actor attribution is NULL for the existing source families.
- Design recommendation separates typed Assignment and Activity event sources, uses same-student composite integrity, immutable history, idempotency, effective/recorded timestamps and atomic projection updates.
- Historical actor/time are not to be fabricated from creator or current time.
- Progress is constrained to typed raw facts; no mastery formula, score aggregation or Risk Engine behavior is silently introduced.
- Overdue is correctly specified as a derived read indication, not a Worker-driven source mutation.
- The withdrawn schema experiment is explicitly identified as withdrawn; the current canonical schema is restored.

## Findings

### CRITICAL

None newly established by this static design review. No event write path is approved or enabled.

### HIGH

**G17-H01 — Persisted overdue conflicts with the approved derived-only domain rule.**  
The Assignment and Activity state checks still permit `overdue`; the Activity due index also includes it. This leaves two sources of truth and can mislead consumers into treating overdue as a persisted lifecycle state. Options A/B are documented, but neither is selected.  
**Required:** Product Owner selects a schema reconciliation option and specifies treatment of any retained synthetic legacy values. No SQL change before that decision.

**G17-H02 — Transition and actor authority are not specified.**  
The set of enum values is not an allowed transition graph. Exact from→to edges, actor types, responsible-counselor/manager scope, trusted worker/system authority, required reasons, and terminal-state rules remain unresolved.  
**Required:** approved Assignment and Activity transition matrices; trusted actor/worker authority; reason vocabulary. Do not infer edges from current enum values.

**G17-H03 — Effective-time semantics are unresolved.**  
Due instant, worker observation time, action effective time and database recorded time are distinct. No approved rule defines the due-time boundary, timezone/DST, due-date changes, missing due dates, deferral/pause/carry-forward, eligible underlying states or report `as_of` authority.  
**Required:** explicit domain policy before overdue read-model calculation or automatic system events.

**G17-H04 — No authoritative event ledger or event-ledger acceptance suite.**  
The current schema has no Assignment/Activity source-event tables or command functions. Existing executable tests do cover the separate five-family, typed, read-only `progress_base_facts` projection and deny Runtime writes to legacy Progress/Risk records; they do not test Assignment/Activity event semantics because no such event tables or commands exist. Exact-head run #1061 logged G17-01a..05 as PASS. Progress actor attribution remains NULL for current source families because no verified actor is recorded on those source rows.  
**Required:** after policy/security approvals, implement typed append-only events and atomic projection commands; add PostgreSQL 16 tests for immutability, cross-student integrity, stale-state rejection, idempotency, actor binding, concurrency, RLS and exact one-row-per-event Progress projection.

### MEDIUM

**G17-M01 — Progress source coverage and provenance are incomplete.**  
The existing typed projection covers five source families; Assignment/Activity event facts are absent, and existing actor membership fields are NULL.  
**Required:** extend only after authoritative events exist; preserve unknown historical actor/time as NULL and keep raw facts separate from derived measures.

**G17-M02 — Read-model/API overdue contract is not yet reproducible.**  
A derived overdue indicator needs a caller-visible `as_of` reference and stable timezone semantics; otherwise historical reports may change depending on when they are regenerated.  
**Required:** approve a read-model representation that exposes its reference time and never writes back to source state.

## Required changes and ownership

1. Product Owner: choose overdue schema reconciliation A or B; explicitly decide any retained synthetic legacy-value handling.
2. Product Owner / educational domain owner: approve Assignment and Activity transition matrices, reason rules and actor permissions.
3. Platform Security / Operations: approve authenticated-member and trusted-worker execution identities, request binding, replay, revocation and audit behavior.
4. Product Owner / Operations: define overdue effective-time, timezone/DST, eligible states, due-date edit/deferral/pause rules and report `as_of`.
5. Only after the above: implement event tables/commands, immutable database boundary, typed Progress projection and full PostgreSQL 16/CI coverage.
6. Obtain independent review on the exact new head. Keep PR Draft and unmerged.

## Recommendation

Do not add G-17 event SQL or runtime writes yet. Preserve the current schema until the explicit schema choice is recorded; do not infer historical state or create synthetic overdue events. Keep Progress raw and read-only.

**Gate:** G-17 BLOCKED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 8. Exact-head re-verification of the existing Progress projection — 2026-12-10

PR #15 exact HEAD `cb87f22522167223df71fa047b9411114651b507` passed PostgreSQL 16 Actions run #1061 (`48623682156`). The run log explicitly records G17-01a (verified principal is the expected counselor), G17-01b (principal is assigned to source student), G17-01c (source-table RLS hides the unassigned student session), G17-01d (Progress view returns the assigned student's source fact only), and G17-02..05 (Runtime cannot create Review Series, write opaque Progress snapshots or Risk Assessments; typed view exposes structured fields rather than metrics JSON). This is positive evidence for the existing read-only five-family projection and its tested authorization boundary only. It does not create Assignment/Activity source events, populate historical actor provenance, approve formulas/mastery/Risk behavior, or close G17-H01..H04/M01..M02 as a whole. G-17 remains BLOCKED; D-014 synthetic-only.


## 9. Product Owner decision and schema implementation addendum — 2026-12-10

The Product Owner explicitly selected **Option A** for the separate overdue schema reconciliation. This selection is distinct from earlier unrelated Option A answers.

The canonical Workspace draft schema and `workspace_activity_source_tests.sql` now implement the schema-level consequence:
- `overdue` is excluded from the persisted Activity state CHECK;
- `overdue` is excluded from the persisted Assignment state CHECK;
- `activities_student_due_idx` indexes only `planned` and `in_progress` rows;
- G17-OVERDUE-01..03 assert both rejected stored values and the index predicate.

**G17-H01 disposition:** REMEDIATED AT DRAFT-SCHEMA LEVEL, pending exact-head PostgreSQL 16 CI and independent re-review. No production migration or legacy-state inference is authorized. Disposable synthetic fixtures must be rebuilt; any retained synthetic legacy value must be quarantined with provenance.

**Remaining G-17 blockers unchanged:** G17-H02 transition/actor/worker authority; G17-H03 due-time/timezone/eligible-state/as_of semantics; G17-H04 append-only Assignment/Activity event ledger and executable acceptance suite; G17-M01 provenance/source coverage; G17-M02 finalized read-model/API contract. The five-family read-only Progress projection evidence remains limited to run #1061 and does not prove Assignment/Activity events.

**Gate unchanged:** G-17 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## Run #1082 exact-head verification — 2026-12-11

GitHub Actions workflow run **#1082** (run ID `48629267389`) completed with **SUCCESS** on exact commit `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`. The `postgres-draft-tests` job completed successfully, including step 17, **Apply Workspace draft and run schema regression suite**. This verifies that the current Workspace draft schema and the wired schema regression suite execute successfully on PostgreSQL 16 at that exact commit. The run did not execute a separate G-17 Assignment/Activity event-ledger suite because no such event implementation exists. G17-OVERDUE-01..03 are part of the Activity source test suite wired by the schema/source test step; the workflow step passed.

**G17-H01:** schema-level reconciliation is now implemented and CI-verified on the exact commit; pending independent static review only. No production migration or retained legacy data conversion is covered.

This is CI evidence, not independent review approval. G17-H02/H03/H04 and G17-M01/M02 remain open. G-17 remains OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## G17-H01 independent schema re-review — closed for draft-schema scope (2026-12-11)

I independently re-inspected the exact changed schema and test artifacts after CI:

- `activities.state` CHECK excludes `overdue`; the remaining values are `planned`, `in_progress`, `completed`, `cancelled`.
- `assignments.state` CHECK excludes `overdue`; the remaining values are `assigned`, `in_progress`, `submitted`, `reviewed`, `cancelled`.
- `activities_student_due_idx` predicate is limited to `planned` and `in_progress`.
- The source test uses the existing `av_err` helper to verify SQLSTATE 23514 for both attempted stored-overdue inserts, and checks the actual catalog predicate with `pg_get_expr`.
- GitHub Actions run #1082, run ID `48629267389`, checked out exact commit `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`. The job log explicitly records PASS for G17-OVERDUE-01, G17-OVERDUE-02 and G17-OVERDUE-03, followed by `ACTIVITY SOURCE INTEGRITY TESTS PASSED (ACT-01..ACT-26 + G17-OVERDUE-01..03)`. The job and full workflow completed successfully.

**Disposition:** G17-H01 is **CLOSED for the canonical draft-schema and synthetic PostgreSQL regression scope**. This is not a production migration review, does not migrate retained historical data, and does not approve the overdue read-model calculation.

**Residual G-17 blockers:** transition graph and actor/system authority; due-time boundary, timezone/DST, eligible states, missing/edited due dates, deferral/pause/cancellation and report `as_of`; Assignment/Activity append-only event tables and atomic commands; verified actor provenance; finalized read-model/API contract.

The earlier statements in this file and the design brief that the schema choice or exact-head CI was pending are superseded by the Product Owner Option A decision, the implementation report and this addendum. G-17 remains OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## 2026-12-11 — Addendum: Product Owner transition-matrix approval and current finding status

The Product Owner approved Option A in `G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`. The exact MVP Assignment/Activity transitions and actor permissions in §§2–4 are now approved; unlisted edges are denied. Parent/guardian and Worker/system have no state-changing authority. Actor identity must be derived from the verified authenticated principal, with student self-scope and responsible-counselor checks at command time.

This supersedes the earlier H02 description that the transition matrix itself is unapproved. It does not resolve or approve the Platform Security command boundary, production principal/broker design, or production grants. The approved matrix remains policy-only until that trust boundary is separately approved and tested.

**Updated disposition:**
- G17-H01: CLOSED for canonical draft-schema and synthetic PostgreSQL regression scope only (run #1082, exact SHA `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`). No production migration or retained historical data conversion reviewed.
- G17-H02: PARTIALLY RESOLVED — Product Owner transition/actor policy approved; trusted command boundary, implementation and executable tests remain BLOCKED.
- G17-H03: OPEN/HIGH — overdue calculation, timezone/DST, eligible states, due-date edits/missing dates, deferral/pause/cancellation and report `as_of` remain unresolved.
- G17-H04: OPEN/HIGH — no append-only Assignment/Activity event ledger or command implementation/acceptance suite exists.
- G17-M01/M02: OPEN — Progress provenance/source coverage and finalized read-model/API contract remain incomplete.

No G-17 event SQL, API write path, Worker write, Runtime grant, production key, migration or real student data is authorized. G-17 remains OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## Product Owner decision addendum — 2026-12-11

The Product Owner approved Option A in `G17_OVERDUE_READ_MODEL_POLICY_DECISION_2026-12-11.md`. The overdue read-model policy finding is therefore **CLOSED AT POLICY LEVEL**: strict `due_at < as_of`; eligible Assignment states `assigned/in_progress`; eligible Activity states `planned/in_progress`; null due dates and terminal/submitted/cancelled states excluded; instant-based comparison; explicit timezone/DST input handling; auditable due-date edits; immutable historical report `as_of` and due-date basis; no inferred deferral/pause/carry-forward/reschedule; live `as_of` supplied by server/database.

This does not constitute implementation or test acceptance. No overdue read-model SQL/API, Assignment/Activity event ledger, command path, Worker write, production grant/key, migration, deployment, or real-data use is authorized by the decision. G-17 remains OPEN/BLOCKING until the trusted command boundary is approved, append-only event schema/commands and PostgreSQL 16 acceptance tests are implemented, actor provenance and typed Progress source coverage are complete, and independent review passes. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## 2026-12-11 — Consolidated G-17 finding disposition after Product Owner approvals

This addendum supersedes conflicting earlier open-policy wording in this review. It does not change the overall phase gate.

| Finding | Current disposition | Remaining evidence / gate |
|---|---|---|
| G17-H01 — persisted overdue conflicts with derived-only policy | **CLOSED — canonical draft schema only** | Exact-head PostgreSQL 16 run #1082 passed G17-OVERDUE-01..03. No production migration or retained historical-data conversion reviewed. |
| G17-H02 — transition/actor policy incomplete | **PARTIALLY RESOLVED — policy only** | PO-approved matrix recorded in `G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`. Trusted command boundary, implementation, verified principal binding, responsible-counselor/student-scope checks and executable tests remain open. |
| G17-H03 — overdue semantics incomplete | **CLOSED — policy only** | PO Option A recorded in `G17_OVERDUE_READ_MODEL_POLICY_DECISION_2026-12-11.md`. No read-model/API implementation or test acceptance exists. |
| G17-H04 — no append-only event ledger | **OPEN / HIGH** | No Assignment/Activity event tables or authorized commands, no event acceptance suite. |
| G17-M01 — Progress source/provenance incomplete | **OPEN** | Five-family read-only projection is tested, but Assignment/Activity events are absent and historical actor provenance is not to be fabricated. |
| G17-M02 — read-model reproducibility | **POLICY CLOSED; IMPLEMENTATION OPEN** | Policy requires trusted live `as_of` and immutable historical `as_of`/due-date basis. API/read-model contract and tests remain absent. |

### Implementation boundary
The approved MVP transition matrix gives no state-changing authority to Worker/system or parent/guardian. Do not implement a Worker-generated overdue event. Overdue is read-only and derived. The event design must preserve effective and recorded timestamps separately, but effective-time command semantics, reason-code vocabulary, due-date edit authority/history, and any generic correction/reversal authority remain unresolved and must not be invented.

**Required next order:** (1) Platform Security approves trusted authenticated command boundary and request binding; (2) resolve remaining reason/correction policy with the Product Owner where necessary; (3) implement typed append-only event tables and atomic commands under least privilege; (4) wire full PostgreSQL 16 negative/positive/concurrency/RLS/provenance tests; (5) independent exact-head review.

No event SQL, API/Worker write, Runtime grant, production key, migration, deployment or real student data is authorized. G-17 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
