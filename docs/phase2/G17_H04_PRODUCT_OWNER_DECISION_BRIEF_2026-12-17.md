# G17-H04 — Product Owner Decision Brief (2026-12-17)

**Purpose:** Resolve the remaining product semantics needed before Assignment/Activity lifecycle event-ledger implementation can be specified without inventing policy.

**Status:** Decision request only. No option below is selected. No schema, SQL, API, grant, migration, lifecycle write path or production behavior is authorized by this brief.

**Existing approved policy remains unchanged:** the Product Owner-approved actor/from/to transition matrix in `G17_ASSIGNMENT_ACTIVITY_EVENT_LEDGER_DESIGN_BLUEPRINT_2026-12-12.md`. This brief does not reopen that matrix.

## Decision 1 — Required reason representation

Applies to transitions for which the approved matrix requires a reason (Assignment submitted → in_progress; Assignment assigned/in_progress → cancelled; Activity planned/in_progress → cancelled).

- **A. Controlled reason code only.** Small enumerated vocabulary; no free-text note.
- **B. Controlled reason code plus optional explanatory note.** Code is mandatory; note is bounded and separately access-controlled.
- **C. Free-text reason only.** No controlled vocabulary.

**Supervisor recommendation:** B. A code supports reporting and deterministic validation; an optional note preserves context. The note must not become a generic unrestricted counselor-note channel.

**If undecided:** keep these reason-requiring transitions disabled in the executable command contract.

## Decision 2 — Correction of an erroneous lifecycle event

An append-only ledger must never edit or delete the original event. The unresolved question is who may append a compensating/correction event and under what conditions.

- **A. No corrections in MVP.** Incorrect events remain visible; operational support process is handled outside the lifecycle ledger.
- **B. Append-only correction by the original actor or currently responsible counselor, with mandatory reason and reference to the original event.** Authorization is rechecked at correction time.
- **C. Append-only correction by a separately authorized supervisor role, with mandatory reason and independent audit.**

**Supervisor recommendation:** A for the smallest MVP security surface, then revisit after trusted actor binding and audit controls are proven. If B or C is selected, define terminal-state and transfer behavior explicitly.

**If undecided:** no correction/reversal command; terminal states remain terminal.

## Decision 3 — Meaning of Assignment `reviewed`

- **A. Acknowledgement only.** The counselor confirms review; assessment outcome/feedback is stored separately.
- **B. Review completed.** The counselor must record an outcome/feedback in the same atomic command.
- **C. Split the concept.** Keep lifecycle state as submitted/reviewed and create a separately modeled review/feedback record with its own status and provenance.

**Supervisor recommendation:** C, because a single state value should not ambiguously represent both workflow acknowledgement and educational assessment. This may require a separate domain contract and must not be silently added to the current transition matrix.

**If undecided:** do not implement submitted → reviewed beyond the already approved transition policy's abstract edge; keep command acceptance blocked pending definition.

## Decision 4 — Due-date changes and history

The existing transition matrix does not authorize due-date editing. This decision covers who may change an Assignment/Activity due date and how the change is recorded.

- **A. Responsible counselor only.** Every change is append-only audited with old/new value and reason.
- **B. Student may request a change; responsible counselor approves.** Request and approval are separate auditable events.
- **C. Student and responsible counselor may directly edit.** Both changes are recorded and validated against policy.
- **D. No due-date editing in MVP.** Recreate/replace the object through a separately defined workflow.

**Supervisor recommendation:** A for MVP. It provides one accountable authority and avoids silently shifting student obligations. Require timezone-aware semantics and preserve the original due-date history.

**If undecided:** due dates are immutable after creation.

## Non-negotiable technical constraints (not PO choices)

Regardless of decisions:
1. Business actor is derived from the Platform Security-approved verified principal; never trusted from a request-body UUID.
2. Current object, student, Workspace and responsible-counselor scope are revalidated at the command serialization point.
3. Authorization precedes idempotency replay resolution; a revoked or unauthorized caller cannot retrieve a protected replay result.
4. Event append and current-state projection are atomic; event history is append-only.
5. Every unlisted transition, correction or actor category fails closed.
6. No Worker/system lifecycle writes in MVP; overdue remains derived/read-only.
7. RF-01 authoritative ownership/read fencing and LIFECYCLE-ACTOR-01 trusted actor binding remain blocking prerequisites.
8. Synthetic-only under D-014. No production grants, real data, deployment or migrations.

## Decision record

| Item | Product Owner selection | Status |
|---|---|---|
| D1 reason representation | NOT SELECTED | OPEN |
| D2 correction authority | NOT SELECTED | OPEN |
| D3 reviewed semantics | NOT SELECTED | OPEN |
| D4 due-date changes | NOT SELECTED | OPEN |

## Gate

G17-H04 remains HIGH / OPEN until these product semantics are settled, Platform Security approves the trusted command boundary, the event model and commands are implemented, and the complete acceptance matrix passes on exact-head PostgreSQL CI with independent Supervisor review.

Phase 2 remains NOT READY; Phase 3 remains NOT AUTHORIZED. PR #15 remains Open/Draft/Unmerged.

---

## 2026-12-17 — Final Product Owner decision record (supersedes the unselected status above)

The "Decision request only / No option selected" status and the four NOT SELECTED rows above are historical and are superseded by the Product Owner's explicit final approval on 2026-12-17, confirmed after review of the consolidated decision set.

| Item | Final Product Owner selection | Final policy |
|---|---|---|
| D1 reason representation and governance | **B + Platform-only governance A** | Mandatory Platform-controlled reason code; optional explanatory note; only Platform may define/modify official codes. |
| D2 correction authority | **B** | Original event author or currently responsible counselor may append a correction; mandatory reason code and original-event reference; reauthorize at correction time. |
| D3 Assignment `reviewed` semantics | **B (clarified by the Product Owner)** | Responsible counselor confirms actual performance of the reported activity; no certification of quality, correctness, mastery or learning outcome. This clarification supersedes the earlier option wording that implied mandatory outcome/feedback. |
| D4 due-date changes | **B** | Student may request; currently responsible counselor must approve before official due date changes; preserve request/decision/change history. |

The full consolidated policy, including the four earlier decisions about permitted actor classes, student completion reporting, append-only corrections and reason/note requirements, is recorded in `G17_H04_PRODUCT_OWNER_DECISIONS_SUPPLEMENT_2026-12-17.md`.

**Remaining implementation specification:** Platform-owned code catalogue (IDs, labels, versioning, command applicability), bounded note policy, due-date request state model and effective-time details. These are not new Product Owner decisions unless a material policy trade-off arises; Supervisor must review the proposed specification.

**Gate unchanged:** G17-H04 HIGH/OPEN pending Platform Security-approved trusted command boundary, append-only event implementation, atomic commands, due-date request/history implementation, executable acceptance tests and independent review. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING. No schema/API/runtime write/grant/production trust/migration/deployment/real-data authorization. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
