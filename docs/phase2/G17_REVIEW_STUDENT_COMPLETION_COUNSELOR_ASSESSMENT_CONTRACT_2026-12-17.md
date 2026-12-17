# G17-M01 Review D3 — Student Completion and Counselor Review Contract

**Date:** 2026-12-17  
**Status:** Design/acceptance only; no implementation or migration approval.  
**Source reviewed:** PR #15 exact-head schema and Review/Progress SQL/tests; G-15 Review state contract; G17-M01 Product Owner decision supplement.

## 1. Binding Product Owner policy

Review D3 defines two separate actions:

1. **Student completion acknowledgement:** the authenticated student reports that they completed the scheduled review activity.
2. **Counselor review/assessment:** the currently responsible counselor records a separate educational review action after examining the student's report or work.

Neither action substitutes for the other. The student cannot impersonate counselor review; the counselor cannot create the student's completion acknowledgement. Review Series creation/generation and its database executor are scheduling provenance, not completion actors.

Only the student's own verified principal may acknowledge completion. Only the currently responsible counselor for the exact student may create the separate counselor-review action. Other Workspace counselors, parents/guardians, Workers, system actors and integrations are denied in MVP. No correction path is allowed for this G17-M01 source family; historical unknown actors remain NULL and are never backfilled.

## 2. Current schema and test evidence

`reviews` currently stores `student_id`, topic, scheduled date/time, cadence/Series metadata, `state` (`scheduled`, `completed`, `cancelled`), `completed_at`, method/result fields and `created_at`. It has no student completion actor, no counselor-review event, no separate counselor-review actor/time, and no trusted-principal binding. `review_series` and `review_generation_commands` record scheduling/generation data and `created_by_db_role`, which is a technical executor and must not be used as either human actor.

`workspace_review_progress_draft.sql` creates a read-only `review_effective_status` projection and a typed Progress projection. The generated-row guard protects generated Review history from mutation; legacy Review rows remain structurally representable. Runtime application DML on Review and Review Series is revoked. The current Progress branch projects a NULL actor.

Existing `workspace_review_progress_tests.sql` verifies Review Series idempotency, date/timezone snapshots, generated-history immutability, the persisted state vocabulary and derived `missed` status. It does not test positive student completion or separate counselor review. The schema alone cannot safely represent both D3 actions.

## 3. Explicit mapping to the existing G-15 Review state contract

To avoid silently redefining G-15, the proposed mapping is:

- `scheduled` remains the persisted state before student completion.
- A valid student completion acknowledgement is the only G17-M01 action that may drive the existing `scheduled` → `completed` transition and set `completed_at` from trusted server time.
- `cancelled` remains a separate G-15 terminal state; neither student acknowledgement nor counselor review may turn a cancelled Review into completed.
- The G-15 read-only `review_effective_status` may continue to derive `missed` from overdue `scheduled` records; `missed` is never persisted.
- Counselor review/assessment is a separate append-only event and does not change `reviews.state`, `completed_at`, or the student's completion actor.
- Any mastery/result semantics beyond the already approved nullable fields remain out of scope; do not infer mastery or update `student_topic_mastery` from a counselor review event.

This mapping is a design proposal requiring explicit G-15 compatibility review before implementation. If the approved G-15 contract already assigns a different meaning to `completed`, stop and resolve the conflict rather than silently changing it.

## 4. Recommended normalized event model (design proposal only)

Keep the Review schedule/state record separate from two typed action records:

### `review_completion_acknowledgements`
- immutable acknowledgement ID and exact `review_id` + `student_id` reference;
- actor derived from verified student principal, with the local student identity bound to the exact Review student;
- server-recorded completion timestamp and command/idempotency fingerprint;
- no caller-supplied actor or timestamp; one effective acknowledgement per Review unless a separate PO decision permits otherwise.

### `review_counselor_assessments`
- immutable assessment ID and exact Review/student reference;
- actor derived from verified principal and current responsible-counselor assignment at serialization time;
- server-recorded assessment time, controlled assessment outcome and bounded evidence/reference fields;
- mandatory link to the student completion acknowledgement being reviewed, so counselor review cannot precede or impersonate student completion;
- one assessment event in MVP unless a later explicit policy permits multiple assessment/reassessment events.

Each action must preserve business actor separately from technical executor. Use same-student/Workspace composite integrity and protected read projection. Do not overload `reviews.created_at`, `completed_at`, `review_series.created_by_db_role`, or a generic `actor_membership_id` to represent both actions.

## 5. Command contracts

### `acknowledge_own_review_completion`
- Resolve verified student principal and map to the exact local student record.
- Require the Review belongs to that student and remains in `scheduled` state.
- Atomically create the immutable completion acknowledgement and perform the approved G-15 `scheduled` → `completed` state transition with trusted server time.
- Recheck authorization before idempotency replay disclosure. Same key/same payload returns the original acknowledgement; changed payload conflicts.

### `record_responsible_counselor_review`
- Resolve verified counselor principal.
- Serialize using the approved Student-first ownership lock order and recheck current responsible-counselor assignment.
- Require the exact Review belongs to the student, the student completion acknowledgement exists, and the counselor is currently responsible at command serialization time.
- Create the separate immutable counselor-assessment event; do not rewrite the student acknowledgement or G-15 state.
- Same-Workspace membership alone is insufficient; previous counselor after transfer is denied, including replay disclosure.

Neither command is enabled for application roles until Platform Security approves verified-principal command execution and RF-01/LIFECYCLE-ACTOR-01 close.

## 6. Acceptance tests to add (not yet implemented)

| ID | Scenario | Expected result |
|---|---|---|
| RV-D3-P01 | Verified student acknowledges own scheduled Review | Accept; student actor recorded; Review becomes completed per G-15 mapping |
| RV-D3-P02 | Current responsible counselor reviews an existing student acknowledgement | Accept separate counselor event; Review state unchanged |
| RV-D3-N01 | Student attempts counselor assessment | Deny |
| RV-D3-N02 | Counselor attempts student completion acknowledgement | Deny |
| RV-D3-N03 | Counselor assessment before student acknowledgement | Deny |
| RV-D3-N04 | Student A acknowledges Student B's Review | Deny |
| RV-D3-N05 | Non-responsible or former counselor records assessment | Deny |
| RV-D3-N06 | Caller supplies forged actor membership or event time | Reject; derive actor/time from trusted sources |
| RV-D3-N07 | Parent, Worker, system or integration attempts either action | Deny in MVP |
| RV-D3-N08 | Cancelled or already completed Review receives conflicting completion command | Deterministic conflict; no state rewrite |
| RV-D3-I01 | Duplicate completion/assessment same key and payload | One event; replay after fresh authorization |
| RV-D3-I02 | Same key with changed payload | Conflict |
| RV-D3-R01 | Counselor transfer races with counselor assessment | Student-first serialization enforces current responsibility |
| RV-D3-R02 | Former counselor retries assessment after transfer | Deny before replay disclosure |
| RV-D3-R03 | Event references another Review/student/Workspace | Composite FK/command rejects |
| RV-D3-H01 | Historical Review has no trustworthy actor | Actor remains NULL; no inference from Series executor/creator |
| RV-D3-H02 | Attempt to correct/delete either action event | Deny; no MVP correction path |
| RV-D3-Q01 | Direct Runtime/Worker/Exporter DML | Deny |
| RV-D3-Q02 | Unrelated counselor/student reads Review or actor event through direct/Progress/export path | Deny under RF-01 |

## 7. Open dependencies

- Explicitly reconcile this mapping with the approved G-15 Review lifecycle contract before any schema change.
- Platform Security approval is required for verified student/counselor identity, current responsibility freshness, serialization and technical-executor attribution.
- The exact student principal-to-local-student mapping remains to be demonstrated.
- Assessment outcome vocabulary and whether a second counselor assessment/reassessment is allowed must not be invented; keep the event minimal until separately decided.
- RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING.

## 8. Disposition

**Review D3 policy: DECIDED. Design contract: PREPARED, subject to G-15 mapping validation. Implementation/acceptance: OPEN.** No SQL/schema/API/DML/grants/migration/production trust/deployment/real-data use is authorized.

**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**
