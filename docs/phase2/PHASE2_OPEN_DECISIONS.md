# Phase 2 Open Decisions & Required Product Owner / Specialist Inputs

**Status:** Preparation register; no new Product Owner decision is made by this document.  
**Authority:** Product Owner makes product decisions; qualified specialists provide legal/security/operations evidence.  
**Gate:** Phase 2 NOT READY. D-014 synthetic-only restriction remains in force.

## 1. Decisions that cannot be safely inferred

| ID | Topic | What remains open | Supervisor recommendation | Required authority |
|---|---|---|---|---|
| Q-007 | Parent/guardian legal authority | Iran age bands, legal guardianship evidence, custody/dispute, student rights/objection, emergency exceptions | Keep per-child/per-scope model; block Parent APIs and guardian transfer approval until qualified Iran legal review and PO approval | Iran legal reviewer + PO |
| Q-020 / OQ-F2 | Retention periods | Numeric durations by R1–R9 category, backup expiry, audit retention, financial/tax periods, approvers and owners | Do not enter numbers until legal/tax/privacy review; unresolved duration must block destructive deletion | Legal/tax/privacy reviewer + PO |
| OQ-D | Control Plane HA | RPO/RTO, sync/async replication, acceptable lag, manual/automatic promotion, fencing/quorum | Prefer conservative single-writer with independently verified fencing; select mode only after workload and loss-tolerance analysis | PO + Security/Operations |
| OQ-E | Transfer freeze/drain | Maximum freeze duration, in-flight transaction drain timeout, abort policy, manual intervention thresholds | Define a hard bounded freeze with no snapshot until barrier/drain is proven; exact values require measured workload and service SLA | PO + Engineering/Operations |
| Public ranking/results conflict | Whether public individual rankings/results are permitted by default with parent opt-out, or only aggregate/anonymized statistics | `PRODUCT_REQUIREMENTS.md` and PO decision §33 currently say no public individual rankings; a prior PO direction in conversation context appears to permit configurable public ranking with parent no-publish request. Do not implement or publish individual results until canonical PO decision is reconciled | PO; update DECISION_LOG, PRODUCT_REQUIREMENTS and API/privacy contracts together |
| Approval conflict policy | Multiple approval roles | Whether one person may satisfy multiple approval kinds (e.g. owner is also destination counselor) | Default deny self-approval / incompatible role combinations unless explicitly approved and independently evidenced | PO |
| Contact recovery | Old mobile unavailable | Whether recovery can use guardian, manual support, documentary proof or alternate channel | Separate high-assurance recovery workflow; never bypass new-number proof or reuse ordinary contact-change flow | PO + Security + legal |
| Assessment semantics | Dynamic test delivery | Fixed question count vs per-attempt delivered set, custom error reasons, exam subject-level results, versioning | Store immutable assessment version and per-attempt delivered question set; reconcile all responses/counts/score at finalization | PO / Educational domain owner |
| Activity taxonomy | Activity types | Whether exam, quiz, flashcards, remediation, overdue work, routine test and class follow-up are kinds, linked entities or tags | Use typed specialized entities with referential integrity; keep shared Activity as scheduling/execution projection | PO / Educational domain owner |
| G-16 counter implementation details | DailyRoutine counters | PO semantics are approved in `PO_DECISION_G16_DAILY_ROUTINE_COUNTERS_2026-11-23.md`; implementation still must settle numeric precision/bounds, target mutation/versioning, event/delta taxonomy, correction/over-correction rules, idempotency scope/retention, unit lifecycle, Platform configuration version/effective-time behavior, clock-skew/future-time validation, and exact midnight/DST boundaries. Do not invent defaults or unapproved semantics. | Implement the approved contract; fail closed where required configuration is absent; bring any remaining product-semantic ambiguity back to PO | Developer + independent Supervisor; PO only for business semantics |
| Credit lifecycle | Purchases/refunds/cancellation | Purchase, grant, renewal, refund, cancel/reactivate and fee accounting semantics | Keep Student Credit ledger separate from fiat billing; define compensating entries and refund eligibility before implementing payment flow | PO / Finance |
| Capacity policy | Dimension ceilings | Counselor, branch, concurrent user, active student, cell capacity values and overage behavior | Model configurable dimensions; no numeric defaults except explicitly accepted provisional limits, which are not measured capacity | PO + Operations |
| Notification disclosure | Parent/student/counselor | Which events may disclose student details, and how revocation/transfer affects queued messages | Default minimum disclosure; re-check recipient permission and current ownership immediately before delivery | PO + Privacy |
| File storage | Provider and URL TTL | Provider, region, max signed URL lifetime, malware scanner and key custody | Provider-neutral private object model; no public buckets; authorize immediately before signing | PO + Security/Operations |

## 2. Technical closure items that do not require new business decisions

1. Replace `transfer_approvals` with append-only approval/revocation/supersession event model; preserve historical evidence and serialize revocation against switch.
2. Add contact-change command/audit/idempotency schema and trusted verifier boundary; do not accept caller-provided proof flags.
3. Complete durable Saga command/event envelope, outbox publisher metadata, inbox payload-hash dedupe and source/destination projection state.
4. Resolve Workspace schema HIGH findings WS-DOM-01..03 and add the missing assessment/planning/curriculum/class structures.
5. Add archive/reactivation capacity transaction and final-slot concurrency regression.
6. Reconcile API contracts, root docs, and the PR #8–#11 historical branches against PR #12.
7. Run fresh PostgreSQL 16 CI on the exact final SHA; current Run #231 predates the new final-slot race workflow step.
8. Perform final independent review and obtain explicit PO gate decision.

## 3. Decision sequencing recommendation

1. First resolve structural data-model choices that affect schema shape: membership role authority, assessment version/count semantics, activity taxonomy, approval event history.
2. Then obtain legal/privacy decisions: Q-007 and Q-020.
3. Then set operational parameters from measured requirements: OQ-D, OQ-E, capacity, storage and notification policy.
4. Only after the contracts and tests are reconciled should implementation phases begin.

## 4. No silent defaults

- No legal age threshold, guardian document, retention duration, RPO/RTO, retry count, freeze timeout, URL TTL, capacity limit, fee amount or refund policy is selected here.
- Recommendations are not decisions.
- Existing high-level accepted decisions remain controlling (Workspace-centric tenancy, OQ-B Option K, OQ-D Option A direction, OQ-E Option B direction, OQ-F2 category-based retention, OQ-G per-child/per-permission parent access).
- This register does not authorize Phase 3, production deployment, merging, or real student data.

**Current status: NOT READY.**

## Product Owner decisions resolved/clarified on 2026-11-13

These are now approved at the product-policy level and must be reflected in the contracts/schema. They do not constitute implementation evidence.

| Topic | Approved direction | Still open / fail-closed boundary |
|---|---|---|
| Assessment semantics | Fixed immutable question set and order per published version for MVP; adaptive/per-attempt delivery disabled | Schema must persist version-question membership/order and enforce response FK consistency; adaptive mode needs a separate decision |
| Activity | Specialized Test/Exam/Class/Assignment/Review entities plus shared Activity scheduling/tracking layer | Exact taxonomy and detailed subtype links must be reconciled with MVP scope |
| Transfer approval conflict | Default incompatible approvals separated; only contemplated exception is source counselor = destination Workspace owner | Exception disabled until independent approver and exact authority are approved; no implied Platform Admin privilege |
| Student Credit archive/reactivation | Archive within 7 calendar days of original activation permits compensating credit return; free reactivation only within original entitlement period | Returned credit is reserved for same student and cannot be spent elsewhere; after original period, new debit required |
| OQ-D HA | Existing Option A preserved; manual promotion may be pilot runbook procedure | Replica, independent backup and restore drills remain; RPO/RTO, replication/lag, fencing and split-brain evidence remain open |
| MEDIUM scope | Supervisor's base-schema/security-contract allocation accepted | Deferred provider/operational implementations must not remove required base ownership, audit, authorization or idempotency contracts |

The transfer exception authority remains a Product Owner/specialist decision item. Q-007 and Q-020 remain open. Production verifier/key policy remains deferred to Platform Security. Phase 2 remains NOT READY.

## 5. WS-PLAN-01 — exact PlanItem status transition graph (Product Owner APPROVED, 2026-11-22)

The Product Owner explicitly approved **Option A**: the Supervisor's proposed PlanItem transition graph is
approved exactly as listed in [WS_PLAN_01_TRANSITION_GRAPH_PROPOSAL.md](WS_PLAN_01_TRANSITION_GRAPH_PROPOSAL.md).
The approval covers only the 21 actor/from/to tuples in that matrix. Every tuple not listed remains denied.

The approved graph preserves the existing A2/B1/C1/D1/E1 constraints: student and responsible-counselor
actor restrictions, no status changes on draft/unpublished PlanVersions, no empty publication, terminal
`completed`/`skipped`/`cancelled` statuses, and legacy JSON read-only behavior. A `deferred` transition
requires a valid deferral reason. No transition to `planned`, same-status transition, actor-mismatched
transition, or unlisted edge is authorized.

**Implementation status remains OPEN/BLOCKING:** the policy decision is resolved, but schema/migration
population, runtime immutability, exhaustive positive/negative tests, concurrency/replay/rollback tests,
fresh exact-commit CI, and independent review remain required. This decision does not enable production
status writes, approve Phase 2 exit, authorize Phase 3, or relax D-014 synthetic-only restrictions.
## 6. WS-ISO-01 — production isolation of synthetic verifier mode (Platform Security OPEN)

The test-only HMAC key and `synthetic_test` mode exist only in the disposable test harness. The schema default
is `disabled`; application roles cannot read key material, change mode, or write the verified-principal row.
Production verification remains fail-closed pending PS-1..PS-5 and Platform Security approval.

A database cannot reliably attest its own deployment class against a superuser. Therefore an environment
separation guard must be supplied and evidenced by the trusted deployment/security boundary; a caller-set GUC,
database-name convention, or ordinary SQL flag is not accepted as an unforgeable production/test boundary.
This item remains open rather than being falsely marked fixed by a database-only check.



## G-15 — Review Series: approved semantics and remaining open items

The Product Owner decisions are recorded in [PO_DECISION_G15_REVIEW_SERIES_2026-12-03.md](PO_DECISION_G15_REVIEW_SERIES_2026-12-03.md). The accepted model permits multiple explicitly started Review Series per original Activity, anchors cadence to the series start, uses calendar-day offsets from the Workspace-local start date, separates execution status from learning result, and stores mastery_before/mastery_after independently.

**Still open:** series-start authority/reason, execution-status vocabulary/authority, default offset list and versioning, local midnight/DST/timezone-boundary behavior, corrections/rescheduling/history semantics, mastery scale/range/versioning. These are not inferred by the schema. G-15 remains a Phase 2 implementation blocker until approved fields, semantic uniqueness, idempotency and tests are independently reviewed.


## G-17 — Progress/Risk: Option A approved; implementation and policy details open

The Product Owner approved Option A on 2026-11-22; see [PO_DECISION_G17_PROGRESS_RISK_BOUNDARY_2026-12-03.md](PO_DECISION_G17_PROGRESS_RISK_BOUNDARY_2026-12-03.md). Phase 2 must persist structured, validatable, reportable and auditable Progress base facts. Phase 16 owns composite indicators, formulas, weighting, thresholds and the Risk Engine. Raw facts and computed results remain separate.

**Still open:** mastery scale/range/versioning; whether manual counselor Risk Assessments are permitted before Phase 16; the exact typed fact set must be traced to approved requirements/source domains. Until those decisions are made, do not introduce mastery interpretation or enable any Risk Assessment write path. The current opaque metrics JSONB is not sufficient closure evidence. G-17 remains a Phase 2 implementation blocker.
