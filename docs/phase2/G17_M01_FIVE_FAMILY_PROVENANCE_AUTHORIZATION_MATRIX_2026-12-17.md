# G17-M01 — Five-Family Provenance and Authorization Matrix

**Date:** 2026-12-17  
**Status:** Consolidated design/QA index; all proposed tests are NOT YET IMPLEMENTED.  
**Product Owner policy decisions:** confirmed 2026-12-17.  
**Evidence baseline:** PR #15 HEAD `832ba45dd61a6c3818fc376627cbdc3ad2c13832` before this documentation commit.

## 1. Cross-family policy matrix

| Family | PO policy | Business actor / action | MVP write disposition | Correction / history | Design contract |
|---|---|---|---|---|---|
| StudySession | A3 | Student performer; verified student or current responsible counselor recorder | Student-self and responsible-counselor-on-behalf commands only after trust-boundary approval | Immutable; no correction; unknown historical recorder NULL | `G17_STUDYSESSION_PERFORMER_RECORDER_CONTRACT_2026-12-17.md` |
| TestAttempt | B1 | Verified student alone starts/submits own attempt | Student-originated only after trust-boundary approval; counselor cannot originate | Immutable source attempt; no correction; unknown historical actor NULL | `G17_TESTATTEMPT_STUDENT_ORIGIN_CONTRACT_2026-12-17.md` |
| ExamResult | C4 | No MVP actor attribution | No application writes of any kind | No correction/import/backfill; actor NULL | `G17_EXAMRESULT_C4_MVP_FAIL_CLOSED_CONTRACT_2026-12-17.md` |
| Review | D3 | Student completion acknowledgement; separate current responsible counselor assessment | Two distinct commands after trust-boundary and G-15 mapping approval | Immutable action events; no correction; unknown historical actor NULL | `G17_REVIEW_STUDENT_COMPLETION_COUNSELOR_ASSESSMENT_CONTRACT_2026-12-17.md` |
| ClassSessionAttendance | E2 + follow-up A | Student self-check-in claim; only current responsible counselor verifies | Separate claim and verification commands after trust-boundary approval | Immutable claim/verification; no correction; unknown historical actor NULL | `G17_ATTENDANCE_CLAIM_VERIFICATION_CONTRACT_2026-12-17.md` |

## 2. Invariants common to all five families

- Business actor is derived only from a Platform Security-approved verified principal; caller-supplied actor or membership IDs are not identity evidence.
- Business actor and technical executor are distinct and never substituted for one another.
- Student, Workspace, source object, command and current authority are bound together. Same-Workspace membership alone never grants counselor write authority.
- Current responsible-counselor authority is rechecked at command serialization; transfer/freeze races follow the approved Student-first barrier.
- Authorization precedes idempotency replay disclosure; same key/different canonical payload conflicts.
- Unknown historical actor remains NULL. No inference from timestamps, creator labels, database roles, executor, current counselor or external records.
- MVP correction rules are family-specific: G17-M01 source families have no correction path. Do not confuse this with the separately approved G17-H04 append-only correction events for Assignment/Activity lifecycle.
- Runtime, Worker, Exporter and other application identities receive no direct DML on the five source families. No unreviewed function or indirect path may bypass this.
- All reads, including views, Progress, exports, reports and notifications, remain subject to RF-01 protected-read and tenant/object authorization.
- External/automated/integration originating writes are prohibited in MVP; future API integrations require separate PO and Platform Security approval.

## 3. Family-specific distinctions that must not be collapsed

1. StudySession performer is the student who studied; recorder is the verified human who entered the fact.
2. TestAttempt creator/submitter is the student. Counselor analysis is a separate authority and does not change attempt provenance.
3. ExamResult has no application write actor at all in MVP. Synthetic test-fixture writes are not product commands.
4. Review student completion and counselor assessment are distinct events. The proposed scheduled→completed mapping must first be reconciled with G-15.
5. Attendance claim is not verified attendance. Only current responsible counselor verification creates the confirmed fact; instructor display text is not authority.

## 4. Proposed acceptance test inventory

| Family | Proposed IDs | Count | Status |
|---|---|---:|---|
| StudySession A3 | SS-A3-* | 19 | Design only; not executed |
| TestAttempt B1 | TA-B1-* | 18 | Design only; not executed |
| ExamResult C4 | ER-C4-* | 14 | Design only; existing partial privilege tests only |
| Review D3 | RV-D3-* | 19 | Design only; not executed |
| Attendance E2 | ATT-* | 23 | Design only; not executed |
| **Total** | | **93** | **Not an executable test count** |

Existing SQL suites provide partial fail-closed and structural-integrity evidence. They do not execute the 93 proposed family-specific acceptance cases. CI success does not change this status.

## 5. Remaining dependencies / gate blockers

- RF-01 protected reads and complete mediation: CRITICAL / OPEN / BLOCKING.
- LIFECYCLE-ACTOR-01 verified-principal and object-level command authorization: CRITICAL / OPEN / BLOCKING.
- WS-ISO-01 production principal trust: not approved; test-only key/verifier evidence must not be promoted.
- Student account → local student identity mapping: unresolved Platform Security dependency.
- Current responsible-counselor authority freshness and transfer serialization: requires approved trusted command boundary.
- Review D3 scheduled→completed mapping: requires explicit G-15 compatibility validation.
- Attendance anti-abuse window/rate-limit values: must be set by policy; no guessed numeric thresholds.
- Exact-head CI passing validates only the existing executable suite; the new 93 acceptance cases remain unimplemented.

## 6. Disposition

All five G17-M01 policy families are decided. Design contracts are now available for all five. Implementation, executable acceptance evidence and protected-read acceptance remain open. No schema/API/DML/grants/migration/production trust/deployment/real-data authorization is created by this matrix.

**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**

 
## Review D3 status-authority clarification — 2026-12-17

The D3 contract preserves the existing G-15 status vocabulary and read model. Student completion acknowledgement and counselor assessment are separate immutable events; neither automatically changes `reviews.state` or `completed_at`. G-15 exact actor authority for setting `completed` remains OPEN. This status-transition question is distinct from the already-decided D3 dual-action policy.
