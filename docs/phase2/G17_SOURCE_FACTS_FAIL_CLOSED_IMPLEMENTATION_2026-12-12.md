# G-17 Source-Fact Fail-Closed Implementation — 2026-12-12

**Branch:** implementation/phase2-supervisor-remediation-2026-12-04  
**PR:** #15 (Open / Draft / Unmerged)  
**Product Owner policy:** G-17 recommended policy package approved 2026-12-12  
**Data boundary:** D-014 synthetic-only  
**Implementation evidence:** pending exact-head PostgreSQL 16 CI for the commit containing this document and code changes

## 1. Purpose

This change converts the approved G-17 fail-closed baseline into enforceable draft database privileges and regression tests without inventing source-family actor semantics. It does not create a new command API or authorize production writes.

## 2. Five Progress source families

| Family | Source table | Candidate actor distinctions to preserve (not yet approved per family) | Current Phase 2 disposition |
|---|---|---|---|
| Study Session | study_sessions | Performer and recorder are distinct where both are evidenced | Read-only to application identities; source actor remains NULL |
| Test Attempt | test_attempts / test_responses | Submitter is distinct from later analyzer/reviewer | Read-only to application identities; source actor remains NULL |
| Exam Result | exam_results | Recorder and verifier remain distinct where applicable | Read-only to application identities; source actor remains NULL |
| Review | reviews | Series initiator is distinct from execution/completion actor | Read-only to application identities; source actor remains NULL; missed is derived |
| Class Session Attendance | class_session_participants | Recorder and verifier/corrector remain distinct where applicable | Read-only to application identities; source actor remains NULL |

The examples in the table are candidate semantic distinctions only, not a final per-family assignment of performer/recorder/reviewer roles. The Product Owner approved event-specific provenance in principle, but the exact per-family originator roles, actor requirements, correction/reversal authority, retention/visibility after transfer and historical evidence requirements remain unresolved. The approval authorizes only the fail-closed baseline. No generic actor UUID, caller-supplied actor or backfill is introduced.

## 3. Enforced draft privilege boundary

The Workspace role bootstrap now revokes INSERT, UPDATE and DELETE from PUBLIC, Runtime, Worker, Exporter and Function Owner on:
- activities and assignments;
- study_sessions, test_attempts, test_responses, exam_results and class_session_participants;
- reviews, daily_routines, progress_snapshots and risk_assessments.

The G-15/G-17 domain draft repeats the relevant revocations for lifecycle/source-fact tables as defense in depth. Existing SELECT grants remain subject to the existing Workspace/student RLS and security-invoker view behavior.

Consequences:
- Activity/Assignment lifecycle changes cannot bypass the approved transition matrix through general Runtime DML. No due-date or other mutable-column exception is assumed.
- No Progress source family can be directly inserted/updated/deleted by Runtime until its authority matrix and verified-principal command path are approved.
- G-16 DailyRoutine remains design-only and receives no Runtime DML authority.
- Manual Risk Assessment and opaque Progress snapshot writes remain denied.

This is a draft database containment boundary, not evidence that an API/service path exists or is secured. The repository still lacks executable backend/deployment service source.

## 4. Review missed status

The persisted Review state vocabulary is now limited to scheduled, completed and cancelled. A new security-invoker read model, review_effective_status, derives missed without mutating the source row:
- Series-generated rows become missed only after their immutable scheduled_local_date has ended in that Series' captured IANA timezone.
- Legacy rows use their stored absolute scheduled_at instant.
- completed and cancelled remain terminal values in the read model.

This implements the approved minimal execution status without inventing a human-recorded missed event. Future time-of-day scheduling remains outside this contract.

## 5. Executable regression coverage added

The PostgreSQL 16 synthetic workflow now includes:
- effective privilege assertions for Runtime and its login role across the G-16/G-17 fail-closed table set;
- direct Runtime INSERT/UPDATE denial for Activity and Assignment;
- direct Runtime source-fact INSERT/UPDATE denial for StudySession, TestAttempt, TestResponse, ExamResult and ClassSessionAttendance;
- read access remains available where required for scoped projection;
- Review missed status is derived for expired legacy rows, future rows remain scheduled, and persisted missed state is rejected;
- Series-generated Review effective status remains scheduled for a future local date;
- DST date-only boundary checks for spring-forward, fall-back and calendar-day arithmetic.

These tests do not close G17-M01: the five-family provenance semantics and trusted principal command boundary remain unimplemented. They also do not close G17-H04's missing immutable Assignment/Activity event ledger.

## 6. Test-only privilege exceptions

Two disposable test databases temporarily grant the minimum DML needed to exercise a different security layer:
- The transfer-freeze barrier race database grants Runtime INSERT on StudySession and INSERT/UPDATE on ClassSessionAttendance so the in-flight writer can prove the row-lock barrier independently of the normal Runtime ACL.
- The WS-ISO-01 isolation database grants Runtime INSERT/UPDATE on StudySession so cross-student RLS assertions reach the row policy instead of stopping at table privilege denial.

These grants exist only in the ephemeral test databases created by CI. They do not alter the Workspace role bootstrap or the effective-privilege assertions, which continue to require no Runtime DML on the protected tables.

## 7. Findings and remaining blockers

- **G17-H05:** direct Runtime lifecycle DML gap is targeted for closure by privilege revocation and direct-DML regression. Closure is conditional on exact-head CI and independent source review.
- **G17-H04:** HIGH / OPEN — immutable Assignment/Activity event ledger and atomic command path are not implemented.
- **G17-M01:** MEDIUM / OPEN — actor provenance remains NULL because source records lack verified event-specific actors.
- **LIFECYCLE-ACTOR-01:** CRITICAL / OPEN / BLOCKING — archive/reactivation caller actor binding and authorization/replay ordering remain unresolved.
- **RF-01:** CRITICAL / OPEN / BLOCKING — authoritative protected-read fence and service-path evidence remain unresolved.
- **RUNTIME-WRITE-01:** HIGH / OPEN — remaining broad Runtime grants outside the explicitly fail-closed tables still require a complete per-table/per-column authority matrix.
- **G-16:** DESIGN ONLY — no G-16 schema or executable G-16 acceptance suite; Platform Security approvals remain open.

## 8. Non-authorization

No production lifecycle/source-fact write path, trusted principal protocol, cryptographic key, migration, deployment, real student/customer data or Phase 3 is authorized. PR #15 must remain Open / Draft / Unmerged. Phase 2 remains NOT READY until all independent exit blockers pass review.
## 2026-12-12 — Exact-head verification update

GitHub Actions run #1271 passed on code commit `bf7bc128cad4f1a08ab66d898ecb72b1106fa658`. The PostgreSQL 16 workflow passed the G-15/G-17 draft schema regression, role privilege assertions, direct source-fact DML denial, WS-ISO-01 isolated RLS tests, transfer-freeze and both in-flight barrier race modes, plus the remaining wired Phase 2 suites.

The candidate per-family actor distinctions above are not an approved authority matrix. The approved policy baseline is enforced by denying application DML on the five source families; actor provenance remains NULL where source evidence is absent.

The only temporary DML grants used to exercise transfer-freeze and RLS in dedicated disposable test databases are described in Section 6. They do not alter the Workspace role bootstrap.



## 2026-12-12 — Exact-head verification reconciliation

The implementation and privilege-boundary sections above are verified on the later PR branch head `c0d76f9179b63850e01c71d5913f472a06509669`, not merely pending verification:

- GitHub Actions run #1280 completed SUCCESS on that exact commit; the PostgreSQL 16 job completed all 34 steps with no failed steps.
- The role privilege test now checks the 11 protected source/lifecycle tables against Runtime, Runtime login, Worker, Worker login, Exporter, Exporter login and Function Owner.
- The same test emits effective table-level and column-only write privilege diagnostics for all seven identities.
- This remains synthetic draft DB-boundary evidence only. It does not resolve event-specific source authority, trusted actor binding, RF-01 protected-read enforcement, the Event Ledger, or the 19 remaining Runtime grant targets.

**Current status:** G17-H05 narrow direct Runtime lifecycle DML gap CLOSED in the synthetic draft role boundary; G17-H04 HIGH/OPEN; G17-M01 MEDIUM/OPEN; LIFECYCLE-ACTOR-01 CRITICAL/OPEN/BLOCKING; RF-01 CRITICAL/OPEN/BLOCKING; RUNTIME-WRITE-01 HIGH/OPEN. G-16 remains design-only. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.
