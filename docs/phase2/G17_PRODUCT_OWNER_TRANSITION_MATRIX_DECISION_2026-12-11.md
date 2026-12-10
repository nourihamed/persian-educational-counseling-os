# G-17 Product Owner Decision Brief — Assignment/Activity Transition Matrix

**Status:** PRODUCT OWNER APPROVED — POLICY ONLY; IMPLEMENTATION STILL BLOCKED  
**Date:** 2026-12-11  
**Branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Scope:** MVP transition edges and actor permissions only. No SQL, runtime authority, API write path, Worker, or production behaviour is authorized by this brief.

## 1. Decisions already made and not reopened

1. Every actual Assignment/Activity state change is a permanent append-only event; corrections/reversals append a new event and never mutate prior events.
2. `overdue` is derived, not a stored lifecycle state and not an event. Passing a due time does not mutate source state.
3. Product Owner Option A is implemented in the draft schema and G17-OVERDUE-01..03 passed exact-head PostgreSQL 16 run #1082.
4. D-014 synthetic-only remains mandatory.

## 2. Recommended MVP Assignment transition matrix

Persisted states: `assigned`, `in_progress`, `submitted`, `reviewed`, `cancelled`.

| From | To | Event meaning | Proposed actor | Required reason |
|---|---|---|---|---|
| assigned | in_progress | student_started | assigned student | No |
| in_progress | submitted | student_submitted | assigned student | No |
| submitted | reviewed | counselor_reviewed | responsible counselor | No; review outcome belongs in typed review fields |
| submitted | in_progress | counselor_returned | responsible counselor | Yes |
| assigned | cancelled | counselor_cancelled | responsible counselor | Yes |
| in_progress | cancelled | counselor_cancelled | responsible counselor | Yes |

No direct `assigned → submitted` edge. `reviewed` and `cancelled` are terminal for ordinary workflow in this MVP. Reopening a terminal Assignment is not allowed unless separately approved as a distinct event and edge. A correction does not rewrite an earlier event.

## 3. Recommended MVP Activity transition matrix

Persisted states: `planned`, `in_progress`, `completed`, `cancelled`.

| From | To | Event meaning | Proposed actor | Required reason |
|---|---|---|---|---|
| planned | in_progress | student_started | assigned student | No |
| in_progress | completed | student_completed | assigned student | No |
| planned | completed | student_completed_without_start | assigned student | No |
| planned | cancelled | counselor_cancelled | responsible counselor | Yes |
| in_progress | cancelled | counselor_cancelled | responsible counselor | Yes |

`completed` and `cancelled` are terminal for ordinary workflow. Reschedule, defer, carry-forward, pause, and correction should be separately typed events/commands with explicit policy; they must not be smuggled in as arbitrary state rewrites.

## 4. Recommended actor boundary

- **Assigned student:** may start and submit their own Assignment; may start and complete their own Activity.
- **Responsible counselor:** may create/assign/cancel; may review a submitted Assignment and return it with a reason.
- **Parent/guardian:** no state-changing authority in this MVP.
- **Worker/system:** no lifecycle state changes in this MVP. Overdue is read-only derived data; no scheduled Worker is needed to change state.
- **Platform/security executor:** technical execution identity is not a business actor. It must not impersonate a student or counselor. A trusted command boundary must be separately approved by Platform Security before any command implementation.

All actor IDs must come from the verified authenticated principal, never from a caller-supplied actor UUID. The counselor must be verified as responsible for the specific student/Assignment/Activity at command time. Student self-scope must be checked at command time. No production trust protocol is assumed by this proposal.

## 5. Append-only and concurrency requirements (already required by PO event-history decision)

- Source row and one event append in the same transaction.
- Lock source row; validate expected prior state before transition.
- Enforce source ID + student ID consistency with composite foreign keys.
- Event UPDATE/DELETE rejected for application roles.
- Same idempotency key + same canonical payload returns original result; same key + changed payload fails.
- Duplicate concurrent transitions result in one accepted event; stale transitions fail.
- Effective time and database recorded time remain distinct.
- Corrections/reversals append a new event; correction authority, reason vocabulary, and event representation still require explicit policy.

## 6. Items deliberately not decided here

This matrix does not decide:
- correction/reversal authority and correction event kinds;
- detailed review outcome vocabulary or grading;
- reschedule/defer/carry-forward/pause event semantics;
- overdue boundary, timezone/DST, eligible underlying states, due-date edits, missing due dates, or authoritative report `as_of`;
- trusted principal, command broker, Worker identity, signing, keys, or production grants;
- historical event backfill or unknown actor/time treatment.

## 7. Product Owner decision — Option A (2026-12-11)

The Product Owner explicitly approved the recommended MVP Assignment/Activity transition and actor matrix in §§2–4, with all unresolved items in §6 remaining deferred and fail-closed.

**Approved policy:**
- The exact transition edges and actor permissions in §§2–4 are the MVP policy; unlisted edges remain denied.
- Parent/guardian has no state-changing authority in MVP.
- Worker/system has no lifecycle state-changing authority in MVP.
- Actor identity must be derived from the verified authenticated principal; caller-supplied actor UUIDs are not trusted.
- Counselor responsibility and student self-scope must be checked at command time.
- The technical execution identity is not a business actor and must not impersonate a student or counselor.

**Approval limits:** This is a Product Owner policy decision only. It does not approve SQL/schema event implementation, API write paths, Worker writes, runtime grants, production trust keys, migrations, deployment, or real student data. Platform Security must separately approve the trusted command boundary before command implementation. Correction/reversal authority, detailed review outcomes, reschedule/defer/carry-forward/pause semantics, overdue calculation and as_of semantics, trusted principal/broker design, and historical backfill remain unresolved and fail-closed.

**Next gate:** G-17 remains OPEN/BLOCKING pending Platform Security approval, resolution of required remaining policies, implementation, executable PostgreSQL 16 acceptance tests, exact-head CI and independent Supervisor review. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
