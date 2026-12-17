# Phase 2 — authoritative gap matrix

**Reconciled:** 2026-11-22 by the independent Supervisor, against GitHub branch heads, SQL, tests, workflow and Actions logs.

**Baseline**

| Item | SHA |
|---|---|
| PR #12 head | `78155b62f8830fe84c631100ec37bb236e5332e5` |
| PR #14 / supervisor remediation head at review start | `7ea1918a3a42df1215ec4af77a0080915c3721e4` |
| `main` | `5bb8e4ed07a7c770ecba7c506a1d2c278e36b6d6` |
| PR #12 merge base | `ba5e9d8a9577e5b87e2fc27caaf0bfb07f929114` |

**Gate:** Phase 2 NOT READY. Phase 3 not authorized. D-014: synthetic data only.

**Evidence boundary:** PR #14 head at review start is `7ea1918a3a42df1215ec4af77a0080915c3721e4`. The H-01..H-04 SQL/test source tree is `cad2c0992bda3f1b37e274a14bc4e9c01d5d86cc`; Actions run 45030847506 passed on that exact source commit. Nine documentation-only commits followed that SQL/test tree, ending at the review-start head. No fresh Actions run was found for the exact PR #14 head; it remains required. This matrix is a review-start snapshot, not a claim that later commits were tested.

**How to read it**
- **Status:**
  - **DONE (schema)**: implemented in draft SQL and covered by executed tests.
  - **PARTIAL**
  - **OPEN**
  - **NOT IMPL.**
  - **DEFERRED**: by a recorded decision.
- **No status here is a gate decision.** Closure is the Supervisor's call.
- **"Evidence"** names test IDs and the GitHub workflow step (YAML step + 2).
- **Blocking** is the agent's recommendation.

## 1. Matrix

| ID | Requirement | Current implementation | Evidence | Risk | Missing work | Owner | Blocking | Acceptance criteria | Regression tests |
|---|---|---|---|---|---|---|---|---|---|
| G-01 | Workspace, Organization, Branch, CounselorAssignment | Tables with composite keys; assignment accepted/active states | WS schema suite (step 17), ISO-01..09 (step 15) | low | Branch scoping of access not defined | Developer / PO | no | branch rules defined or deferred | schema suite |
| G-02 | Identity, membership, role, permission (WS-DOM-02) | Governance event ledger, projection, receipt boundary, grantability matrix (PO 2026-11-10) | step 18, steps 23–24 | HIGH while no trusted adapter | trusted adapter; enforcement of grantability; API tests | Developer + Platform Security (PS-1..8) | no (fail-closed) | authenticated governance command end-to-end | GOV, RC, VER suites |
| **G-03** | **Counselor-to-counselor isolation (WS-ISO-01)** | Test-only signed principal assertion; RLS ENABLE+FORCE; mandatory RESTRICTIVE principal fence; exact owner/test bypass allowlist; unknown roles fail closed | ISO-C1..54; ISO-P00..P30; ISO-RLS-01..09; ISO-RLS-C3..C16; ISO-P-RACE-01..03; Actions run 45030847506 step 15 | production verification and deployment separation remain fail-closed | PS-1..PS-5; M-01 deployment/test-mode boundary; student read scope; background-job identity; manager vocabulary | **Platform Security**, PO | **YES until remaining trust decisions** | exact allowlist; table/column/PUBLIC/indirect-grant audit; restrictive-policy negative control; built-in pg_read/write roles remain RLS-bound | ISO suite + ISO-RLS-C3..C16 |
| G-04 | Cross-Workspace isolation | Database per Workspace; per-key roles | WS-ROLE cross-database denial (step 22) | low | — | — | no | — | WS-ROLE |
| G-05 | Student–guardian relationship and permissions | Append-only link/permission events; effective view | GDN-01..18 | legal authority unencoded | Q-007 legal matrix | PO / Legal | no (fail-closed) | Q-007 decided and encoded | GDN |
| G-06 | Transfer Saga, outbox, inbox | Per-recipient delivery, leases, dead-letter, generation-fenced inbox; inbox fail-closed | SAGA, SAGA-R, INB (steps 9–10) | service behaviour untested | wire format and signing (OQ-SAGA-1); quarantine resolution (OQ-SAGA-2); workers | PS / PO / later phase | no | — | SAGA, INB |
| G-07 | Transfer freeze and write barrier | 32 tables; both sides of UPDATE; in-flight barrier | FRZ-01..43, race (steps 12–13) | none at database level | controller, timeouts (OQ-E) | later phase | no | — | FRZ, race both modes |
| G-08 | Approval evidence (three approvals, revocation) | Immutable approval and revocation events | APR-01..13, APR-RACE-01, SEP-01..29 (step 8) | conflict-of-interest exception disabled | TRANSFER-EXC-AUTH | PO / Platform Security | no | — | APR, SEP |
| G-09 | Credit ledger and entitlement | Non-negative balance, bound reversal, append-only, single guard | CRD-01..47, races (steps 19–21, 26–27) | — | OQ-CRD-2, OQ-CRD-3 (period source, fail-closed) | PO | no (fail-closed) | decisions recorded | CRD |
| G-10 | Capacity and Workspace lifecycle | Atomic counters, final-slot race, archive and reactivation | CAP race, ARC-01..17 (steps 21, 28) | suspension capacity rule open | suspension policy | PO | no | — | ARC, races |
| **G-11** | **Plan, PlanVersion, PlanItem, audit (WS-PLAN-01)** | Normalized items; A2/B1/C1/D1/E1 enforced; direct published INSERT rejected; publication/item lock protocol; exact 21-edge PO-approved transition catalog seeded and immutable to app/runtime identities | Actions run #912 step 16; PLN-H2-01..03; PLN-H4-01..05 and exhaustive 98-case matrix; WS-PLN-RACE-01..03; WS-AUTHZ-RACE assignment/role/membership revocation; F-05/PLN migration suites | Synthetic DB implementation, exhaustive tests and independent review PASS; production caller binding/privileged identity operations and student edit authority remain open; runtime status writes remain closed | Keep only PO-approved tuples; preserve exhaustive tests; Platform Security / Operations to approve production trust boundary; Product Owner to decide student edit authority | Developer + independent Supervisor + Platform Security / Operations + Product Owner | **YES** | exact catalog and exhaustive matrix pass exact-head CI; no unapproved edges; no production write authority | run #912 step 16 + WS-PLN-RACE + WS-AUTHZ-RACE |
| G-12 | Curriculum (Subject, Chapter, Topic, Subtopic) | Hierarchy; no deletes | CUR-01..10 (step 11) | — | Book/Edition (WS-DOM-05) | DEFERRED to Phase 7 (PO) | no | — | CUR |
| G-13 | Activity, class, participants, assignments | Typed FK sources; participants | ACT-01..26 | — | class recurrence rules | PO | no | — | ACT |
| G-14 | Exam, test, analysis, per-subject results | Versioned blueprints; per-subject results; analysis versions | AVQ, ASM, EXM-01..42 | — | custom error taxonomy (**NOT IMPL.**); OQ-ASM-1/2 | Developer (taxonomy); PO (OQ-ASM) | no | taxonomy table with tests | EXM, ASM |
| **G-15** | **Review records** (master §28: original activity, method, mastery before/after, result, **no duplicate generation**) | `reviews` table: topic, schedule, cadence, state only | inserted by the schema suite only | **duplicate reviews not prevented; required fields absent** | PO duplicate-generation choice; method/result vocabulary; mastery scale; cadence anchor | Developer + PO; see [G-15 proposal](REVIEW_DOMAIN_G15_PROPOSAL.md) | **recommend YES** (data integrity) | original-activity link and required fields present; approved uniqueness rule enforced transactionally; duplicate generation refused | new REV suite (not written) |
| **G-16** | **DailyRoutine numeric counters** (master §29: numeric target/completed) | `daily_routines.schedule_spec` JSONB only; no normalized counter/event facts | schema suite insert only; PO semantics recorded 2026-11-23 | Product semantics approved: multiple named counters, centrally governed units, authenticated student/responsible-counselor events, append-only corrections, idempotency, concurrency, per-counter negative policy, archive, timestamps, Platform backdating controls, Workspace timezone | normalized schema, trusted actor enforcement, immutable ledger, correction bounds, idempotency/concurrency, numeric precision/target semantics, Platform config/versioning, timezone/DST details, DRC tests | Developer + independent Supervisor; see [PO decision](PO_DECISION_G16_DAILY_ROUTINE_COUNTERS_2026-11-23.md) and [acceptance contract](DAILY_ROUTINE_G16_PROPOSAL.md) | **YES — implementation remains blocking** | implement approved semantics; close explicit open details; tenant/actor isolation; constraints; idempotency/race tests; exact-head CI; independent review | DRC suite (not written) |
| **G-17** | **Progress, mastery, risk records** | `progress_snapshots.metrics` JSONB; `risk_assessments` | schema suite insert only | opaque metrics; explainability/formula provenance not modeled | confirm Phase 2 base-fact minimum vs Phase 16 engine/formulas; downstream gate | PO + educational-domain owner; see [G-17 boundary proposal](PROGRESS_RISK_G17_BOUNDARY_PROPOSAL.md) | **YES for downstream gate; base facts still need schema review** | typed/auditable base facts or explicit deferral; versioned formulas and explainability before Phase 16 | progress/risk suite not written |
| G-18 | File metadata and access contract | Ownership bound, forward-only, immutable facts; in barrier | OPS-01..24 (step 14) | no scan service; no access API | scan, download authorization | later phase | no | — | OPS |
| G-19 | Notification records and recipient isolation | Recipient rule incl. counselor scope; payload hygiene | OPS, ISO-43, OPS-13c | delivery-time re-check absent | OPS-NOTIF-DELIVERY | later phase | no | — | OPS, ISO-43 |
| G-20 | Audit, retention, legal hold | Policy versions all `needs_decision`; disposition gate fail-closed | OPS-30..51 | — | Q-020, OPS-HOLD-AUTH, OPS-DISP-AUTH, OPS-RETENTION-SCOPE | PO / Legal / Operations | no (fail-closed) | — | OPS |
| G-21 | Governance proof receipts and verifier | Receipt consumption, freshness, test-double verifier; production fail-closed | RC, VER (steps 23–24) | — | PS-1..8 | Platform Security | no (fail-closed) | — | RC, VER, CLK |
| G-22 | Global identity and contact change | HMAC rotation, admission, contact change and races | CID, CC, CID-RACE (steps 5–7, 25) | — | PS-1..4 for production keys | Platform Security | no | — | CID, CC |
| G-23 | Privileged plan identities (F-05) | Identity check; bootstrap validation; transitive owner reach | F05-00..23, F05-BOOT-01..20 | superuser outside the database's control | production provisioning, superuser audit, DDL monitoring (`F05_PRODUCTION_HARDENING_REQUIREMENTS.md`) | Operations / Platform Security | no — **ACCEPTED (architecture review)** | — | F05 suites |
| G-24 | SECURITY DEFINER hygiene, grants, PUBLIC | Pinned search_path, NOLOGIN owners, no PUBLIC table privilege | SEC-01..10 | two functions keep `public` on path (SEC-02c) | remove `public` from path | Developer | no | SEC-02c becomes PASS | SEC |
| G-25 | Clock discipline | Post-lock `clock_timestamp()` | CLK-01..03 (step 29) | — | PS-5 skew | Platform Security | no | — | CLK |
| **G-26** | **Migration safety** | Draft SQL with a CI load order; one historical migration fixture (PLN-M) | PLN-M01..08 | **no complete migration chain, recovery/forward-fix policy, or lock-impact measurement** | versioned clean-install/upgrade chain, interruption recovery, role separation, expand-contract, backup/restore and volume/lock evidence | Developer + Operations; see [G-26 contract](MIGRATION_G26_ACCEPTANCE_CONTRACT.md) | **YES before Phase 3 / production** | exact migration chain reproducible; upgrade/recovery and privilege tests pass; measured rollout impact reviewed | migration suite (not written) |
| G-27 | API object authorization, IDOR, uniform 404 | Contract only | — | later-phase | API | later phase | no | — | — |
| G-28 | Background-job tenant and actor context | Worker role grants only | WS-ROLE | — | immutable job context (part of G-03 §4.8) | Platform Security / Developer | with G-03 | — | — |
| G-29 | No secret material | History-content scan | SEC-REPO (step 30) | fixtures in history | REPO-HIST-CONTACTS | PO | no | — | scan |
| G-30 | Register and documentation consistency | REG-01..09 | step 31 | root ARCHITECTURE/DATABASE/API/ROADMAP headers and PROJECT_STATE top snapshot reconciled on Supervisor branch; TEST_PLAN, Changelog, decision crosswalk, PR descriptions and Supervisor Review still need final reconciliation | complete exact-baseline reconciliation and rerun register checks on final head | Supervisor + Developer | no | every canonical doc points to the same PR/main/test SHAs and preserves historical notes as historical | REG |
| G-31 | M-05 duplicate JSON keys; M-06 shared canonicalization vectors | not implemented | — | MEDIUM | as defined by the Supervisor | Developer | no (technical debt) | Supervisor closure criteria | — |
| G-32 | PR integration | PR #8–#11 remain open; PR #12 head `78155b6`; PR #14 is stacked on PR #12; current `main` remains `5bb8e4e` | GitHub refs and PR metadata | no merge or rebase performed | PO disposition of PR #8–#11 and review/merge order for #12/#14 | PO | **YES** (register) | explicit disposition and approved merge order | — |
| G-33 | Approval-evidence status consistency | RESOLVED 2026-11-22: §2 now says PARTIAL; §3 says approval/revocation event schema DONE, while legal/authority binding and cutover revalidation remain open | `PHASE2_EXIT_CRITERIA.md` §2 and §3 | low | none for this wording; underlying Q-007/transfer authority remains open | Supervisor | no | consistent partial-vs-schema-complete wording | — |

## 2. Executed-test accounting (fresh disposable PostgreSQL 16.15 cluster, 2026-11-20, local)

A new cluster was created for this run, so no roles or databases carried over. **This is local evidence, not CI.**

| | Count |
|---|---|
| Implementation steps | 25, all exit 0 |
| PASS lines | 1067. A line is an assertion or a named group; for example "WS-ROLE-01..16,18,19" is one line |
| FAIL lines | 0 |
| OPEN lines (findings printed, not passed) | 3: ISO-GAP-01, 02, 03 |
| SKIP lines | 1: WS-ROLE-17 in the mirror run of step 22, which has no published test version. It executes and passes in the first run of the same step. |
| Python verifier tests | 15 + 6, OK |

**WS-ROLE-17 skip.** The group line used to say "PASS WS-ROLE-01..19" although WS-ROLE-17 was reported separately and
skipped in one of its two runs. The line is corrected to "01..16,18,19" and the skip says it is not counted.

**Negative controls.** Measured controls are listed per suite in TEST_PLAN.md: F-05 has 13 and the PlanItem F-01..F-04 work has 9. Controls for the earlier suites are recorded in their own TEST_PLAN sections and are not re-counted here.



### 2.1 Independent GitHub Actions verification — 2026-11-22

**Commit:** `cad2c0992bda3f1b37e274a14bc4e9c01d5d86cc`  
**Run:** [45030847506](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/45030847506)  
**Environment:** fresh disposable PostgreSQL 16.16 in GitHub Actions. **Conclusion: success.**

| Step | Result | Verified scope |
|---|---|---|
| 15 | PASS | WS-ISO-01 principal assertions and RLS; ISO-RLS-C3..C16; unknown, indirect, column, PUBLIC, built-in broad-data roles and restrictive-policy controls |
| 16 | PASS | WS-PLAN-01; direct published INSERT controls; exact transition-edge refusal; F-05; historical migration; status race; four PlanItem/publication lock and rollback cases |
| 17 | PASS | Workspace schema regression |
| 30 | PASS | Repository secret/key-shape scan, including tracked files and history |
| 31 | PASS (historical run #702) | Unresolved-item register consistency on PR #14 head (34 items at that run; 24 mandatory). The Supervisor branch now has 36 items and requires a fresh exact-head check. |

The publication race suite reported all four concurrency/rollback cases PASS:
- item-first commit → publisher waits, sees item and publishes;
- publisher-first commit → late item waits then refuses;
- item-first rollback → publisher waits then rejects empty publication;
- publisher-first rollback → item waits then succeeds on restored draft.

This is evidence for the synthetic draft schema and tests only. It is **not** production-key, deployment, API, runtime-write or Phase 2 approval evidence.

## 3. Security checklist

| Check | State |
|---|---|
| IDOR | database row function answers a foreign id like a missing id (ISO-C1); **API not present** |
| Privilege escalation through role membership | closed for plan identities and owner roles by F-05; application RLS grants audited including indirect membership |
| SQL injection | database functions use `format('%I/%L')` or parameters; no API exists |
| Insecure SECURITY DEFINER | SEC-01..03, SEC-07 |
| Unsafe search_path | SEC-02; two functions with `public` on the path, measured not exploitable (SEC-02b) |
| Excessive grants / PUBLIC | no PUBLIC table/column privileges on student-scoped tables (ISO-RLS-C16); `pg_read_all_data` / `pg_write_all_data` remain RLS-bound; runtime write path still closed |
| RLS bypass | restrictive principal fence on every student-scoped table; unknown roles fail closed; exact bypass identities only; ISO-RLS-C3..C16 and step 15 passed |
| Logs leaking data | no plaintext contact columns (CID-01..03); no application logs exist |
| File references | ownership bound, forward-only (OPS) |
| Export authorization | no export path exists |
| Replay / idempotency | receipts, Saga, activation, credit (RC, SAGA, CRD) |
| Cross-tenant background jobs | no jobs exist; context design in the WS-ISO-01 brief |

## 4. What blocks Phase 2 (agent's view)

1. **G-03 WS-ISO-01**: schema-level principal/RLS fence independently verified by Actions run 45030847506. Still blocking on PS-1..PS-5, M-01 trusted deployment/test-mode separation, student read scope, background-job identity and manager permission vocabulary. Production verification remains disabled.
2. **G-11 WS-PLAN-01**: The exact 21-edge catalog, exhaustive 98-combination matrix (21 accepted / 77 refused), PlanItem status race and assignment/role/membership revocation races pass PostgreSQL 16 run #912 on exact SHA `377656fdc949fce20834a49aa9450da1048af4bf`; independent Supervisor review passed for the synthetic DB guard. Production caller binding/privileged-identity operations and student edit authority remain OPEN/BLOCKING; production status execution is not authorized.
3. **G-15 Review records**: required fields and duplicate-generation invariant remain missing; implement from master §28 before gate.
4. **G-16/G-17**: daily routine counters and normalized progress/risk explainability remain incomplete; reconcile against master requirements and approved MVP.
5. **G-32 PR integration**: PR #8–#11 disposition and stacked PR #12/#14 sequence remain Product Owner-controlled; no merge performed.
6. **G-30**: root ARCHITECTURE/DATABASE/API/ROADMAP reconciliation remains open. **G-33** approval-evidence wording is reconciled; underlying legal/authority binding remains open under Q-007.
7. **G-26 migration framework**: DDL remains a draft, not a production migration; migration strategy and rollback/forward-compatibility evidence remain required before implementation deployment.


## 5. Supervisor reconciliation — 2026-12-03

- Register now contains 37 items (24 mandatory items in the repository consistency check). Machine-readable and Markdown register revisions are aligned in the Supervisor review branch; exact-head CI still needs to re-run.
- **CRITICAL / BLOCKING — WS-LIFECYCLE-ACTOR-01:** runtime is granted EXECUTE on SECURITY DEFINER archive/reactivation functions that accept caller-supplied actor membership IDs without verified-principal equality or responsible-counselor scope. Immediate runtime containment and full remediation are required.
- **HIGH / BLOCKING — WS-REV-01:** Supervisor classified the approved G-15 Review Series/Review data model and duplicate-generation invariant as Phase 2 domain-model requirements. The Review Engine remains later work; open G-15 semantics remain undecided.
- **WS-MIG-01:** Supervisor classified Alembic as the mandatory first Phase 3 entry task, not a Phase 2 exit deliverable. No runtime schema deployment is allowed before clean migration/catalog/rollback evidence.
- **WS-AUTHZ-RACE-01:** containment only while PlanItem/status-event writes remain NOLOGIN synthetic-only; lock-then-evaluate remediation is mandatory before production plan writes.
- **G-16:** Revision 3 remains NOT APPROVED. Ownership-generation proof, independent Read Fencing, LE-1/LE-2/LE-3 lock-order remediation, X-05/X-06/X-07 and other open design details remain.
- **CI:** PR #14 head bcb2019383f662ef871ccf124584d37f6946cdc4 passed Actions run 45033036753 (#702). The six reviewed SQL file blobs match the G-16 branch. The run did not test the new actor-impersonation cases. G-16 head 909b76c209b007eadcefa82d221e426befefe265 has no run/status.
- **Gate remains NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.**


### Lifecycle authorization containment update (2026-12-03)

The immediate containment patch is present on supervisor/phase2-independent-review-2026-12-03: archive/reactivation EXECUTE is NOLOGIN-synthetic-only; runtime/worker/exporter/PUBLIC access is revoked; runtime-denial and role-catalog tests were added. Actions #709 failed at INB-16 before the remaining Inbox/transfer-freeze test callers were moved to the synthetic identity. Those test callers are now corrected, but no exact-head CI run has been observed. Keep WS-LIFECYCLE-ACTOR-01 OPEN/CRITICAL/BLOCKING until exact-head CI is green and full principal/object authorization is implemented.


### G-17 Progress/Risk update (2026-12-03)

Product Owner Option A was explicitly approved: Phase 2 persists structured, validatable, reportable and auditable Progress base facts; Phase 16 owns composite indicators, formulas, weighting, thresholds and the Risk Engine. Raw and computed values must remain separate. The approval is recorded in PO_DECISION_G17_PROGRESS_RISK_BOUNDARY_2026-12-03.md.

The current progress_snapshots.metrics opaque JSONB remains a gap against the approved boundary. Mastery scales/ranges/versioning and manual counselor Risk Assessment permission remain open. No Risk Assessment write path is allowed until the Product Owner decides. G-17 remains OPEN/BLOCKING.


### 2026-12-04 — Phase 2 implementation follow-up

- G-15: synthetic-only Review Series, immutable generated Review history and idempotent calendar-day generation.
- G-17: typed read-only Progress projection; legacy Progress and Risk writes fail closed.
- WS-AUTHZ-RACE-01: K1-K4 shared-lock helper and concurrency regression tests.
- LE-1/LE-2/LE-3: student-first archive/activation locks and wrapper pre-lock removal.
- Exact-head CI run #788 passed the G-15/G-17, PlanItem authorization race and lifecycle lock-order steps at the latest observation; full workflow still in progress.
- No production write path, real student data, Phase 2 approval or Phase 3 authorization.

## Final CI reconciliation — 2026-12-04

Full PostgreSQL 16 workflow run **#797** succeeded on implementation commit `787ce67f40154b6a0637705118dab94c57bcce93`. It covered the Control Plane and transfer suites, Workspace RLS/tenant isolation, write-barrier races, WS-PLAN-01, G-15/G-17 domain tests, PlanItem authorization revocation races, LE-1/LE-2/LE-3 lifecycle lock ordering, Student Credit entitlement lifecycle and the credit lock-boundary race.

The only change after that tested commit is test-script cleanup (removing an unused role variable and clarifying that the credit lock probe must use the NOLOGIN synthetic executor). Exact-current-head run **#798** is pending; do not label the current head green until it completes.

**Gate remains Phase 2 NOT READY / Phase 3 NOT AUTHORIZED.** CI success verifies the synthetic test suite, not production readiness.

### Implementation evidence
G-15 synthetic Review Series, G-17 read-only typed Progress projection, PlanItem K1-K4 authorization locking, LE-1/LE-2/LE-3 student-first lifecycle locking, archive/re-activation synthetic-only execution and the credit lock-boundary race all passed the full PostgreSQL 16 workflow run #797. Exact-current-head run #798 is pending. Production authority remains disabled.

---

## 2026-12-10 implementation-branch reconciliation (superseding stale status rows above where they conflict)

**Evidence target:** PR #15 implementation branch `implementation/phase2-supervisor-remediation-2026-12-04`; implementation SHA `adf788457d8bb0350dc1d1ba696647a8acead53f`; PostgreSQL 16 Actions run #851 succeeded on that exact SHA. This is synthetic SQL/test evidence only. Subsequent commits in this branch update documentation and must be checked for their own exact-head workflow result.

| Area | Verified implementation slice | Still open / gate impact |
|---|---|---|
| G-15 Review Series | `review_series`, idempotent generation command ledger, per-series cadence identity, local-calendar date/timezone retention, separate result/method/mastery fields, immutable generated history; `workspace_review_progress_tests.sql` passed in run #851. | Starter authority; execution-status vocabulary and actor authority; correction/reschedule/result-history; offset configuration; local midnight/DST; mastery scale. **OPEN/BLOCKING**. Runtime remains disabled. |
| G-11 WS-PLAN-01 | Exact 21 PO-approved tuples seeded; PLN-H4-05 catalog equality passes; exhaustive 98-case matrix passes (21 accepted, 77 refused; 84 setup transitions); WS-PLN-RACE-01..03 and WS-AUTHZ-RACE assignment/role/membership revocation races pass exact PostgreSQL 16 CI run #912 on `377656fdc949fce20834a49aa9450da1048af4bf`. Independent Supervisor review passed for the synthetic DB guard. | Production caller binding / privileged NOLOGIN identity provisioning and control (Platform Security / Operations), plus student edit authority (Product Owner), remain **OPEN/BLOCKING**. Runtime remains NOLOGIN synthetic-only; no production write path. |
| G-16 DailyRoutine counters | No normalized counter/event schema or runtime implementation is claimed by this PR. | Ownership-generation proof, Read Fencing, and detailed G-16 implementation semantics remain open. **BLOCKING**. |
| G-17 Progress | Typed read-only `progress_base_facts` projection currently covers Study Sessions, Test Attempts, Exam Results, completed Reviews and Class Session Attendance. Legacy opaque Progress writes and Risk Assessment writes fail closed. G17-01a..05 passed exact-head PostgreSQL 16 run #1061 on `cb87f22522167223df71fa047b9411114651b507`. | Assignment/Activity event facts absent; immutable append-only history approved but transition graph, actor permissions, trusted member/worker authority, overdue comparison/timezone/eligible-state/reference-time and existing `overdue` enum reconciliation remain open. Mastery scale and manual Risk policy also open. **BLOCKING**. |
| WS-AUTHZ-RACE-01 | K1 Student → K2 Assignment → K3 Membership → K4 MembershipRole lock protocol and revocation/append-first races passed run #851. | Keep NOLOGIN synthetic writer only; independent review of all mutation paths and no production write authority. **NON_BLOCKING_FAIL_CLOSED**. |
| WS-LIFECYCLE-ACTOR-01 | Lifecycle EXECUTE containment and LE-1/LE-2/LE-3 lock-order suites passed run #851 under synthetic identities. | Verified-principal equality, responsible-counselor object scope, approved reactivation authority and trusted command execution boundary remain absent. **CRITICAL/BLOCKING for runtime use**. |

**Current gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 remains Draft/unmerged; D-014 synthetic-only. A green run does not close any unresolved policy, Platform Security or production-authority requirement.

## G-17 derived-overdue schema reconciliation — 2026-12-10

Product Owner selected Option A. The canonical Workspace draft schema no longer permits `overdue` as a persisted Assignment/Activity lifecycle state, and the Activity due-date partial index excludes it. Regression assertions G17-OVERDUE-01..03 were added. Exact-head PostgreSQL 16 verification is tracked in `G17_OVERDUE_SCHEMA_IMPLEMENTATION_REPORT_2026-12-10.md`; run #946 (run ID 48582915159) passed on exact SHA 57ae0f2cabb4db19b8dc094fe5caa2f022080f50, including the Workspace schema regression step. A later documentation-only reconciliation requires a fresh exact-head run. Assignment/Activity event history, transition graphs, actor/system authority, and overdue read-model semantics remain open.


## G-17 overdue schema reconciliation — Product Owner Option A selected

The Product Owner explicitly selected Option A for the separate overdue schema decision on 2026-12-10. The canonical Workspace draft schema now excludes `overdue` from persisted Activity and Assignment states, and the Activity due-date partial index excludes it. G17-OVERDUE-01..03 regression assertions were added to `workspace_activity_source_tests.sql`. Exact-head PostgreSQL 16 CI is pending for this implementation; historical run #946 belongs to the withdrawn experiment and is not evidence for the current branch. G17-H01 is remediated at draft-schema level pending CI and independent review. Transition graphs, actor/system authority, overdue calculation semantics and event-ledger implementation remain open.

## 2026-12-10 — G-15 independent review update

The G-15 synthetic implementation is present, but the two MEDIUM findings from `G15_INDEPENDENT_REVIEW_2026-12-10.md` are now closed for tested scenarios: M01 Activity-scoped idempotency is implemented and passed exact-head run #1061; M02 two-session concurrency/rollback/negative-control assertions passed run #1042 and reran in #1061. See `G15_INDEPENDENT_REVIEW_2026-12-10.md`. G-15 remains OPEN/BLOCKING; keep Review writes disabled. The previous historical matrix rows above are not current implementation claims where they conflict with the 2026-12-10 addenda.

## 2026-12-10 — G-26 phase boundary clarification

G-26 remains **LATER_PHASE**. The migration acceptance contract is design-only; no migration framework/version is approved as an implementation fact, and Alembic remains a preference pending explicit confirmation. Phase 2 must not be extended to implement migrations. Phase 3 must begin with framework/version confirmation and the full G-26 clean-install, supported-baseline upgrade, replay/concurrency, interruption/recovery, role-separation, RLS/grants and lock/volume evidence. Production DDL remains prohibited until the required gates pass.

## 2026-12-10 — G-16 independent review update

Independent review: `G16_INDEPENDENT_REVIEW_2026-12-10.md`. G-16 revision 3 is design-only; no G-16 schema, functions, roles/grants, API, migration or executable acceptance tests exist. The 299 planned IDs have not been executed. HIGH findings: X-06 ownership-generation currency proof and post-switch Read Fencing absent; X-03 / PS-1..PS-8 production principal and Platform projection trust channel absent; no implementation/test evidence. MEDIUM findings: PO semantics X-01/U-01..U-10/X-02/X-04/X-05 remain open; LE-1/LE-2 lock-order exceptions remain unaccepted/unmeasured and LE-3 must be remediated before resolver activation. Keep G-16 DESIGN ONLY / NOT APPROVED; no production reads/writes; D-014 synthetic-only. Phase 2 NOT READY.


## 2026-12-10 — G-17 and Lifecycle independent review

- **G-17:** `G17_INDEPENDENT_REVIEW_2026-12-10.md`. HIGH: persisted `overdue` conflicts with the PO-approved derived-only rule; transition/actor/worker authority is undefined; effective-time/timezone/DST/report `as_of` semantics are unresolved; no append-only Assignment/Activity event ledger or executable acceptance suite exists. MEDIUM: Progress source coverage and provenance are incomplete. Keep G-17 blocked; do not alter schema until the PO chooses overdue reconciliation A/B; no event SQL or runtime writes.
- **Lifecycle:** `LIFECYCLE_AUTHORIZATION_INDEPENDENT_REVIEW_2026-12-10.md`. HIGH: actor UUID is caller-supplied and not bound to verified principal; Archive does not check responsible-counselor/approved-manager scope; Reactivation actor authority is unresolved; no true authenticated command-path test exists. Preserve current NOLOGIN synthetic-only EXECUTE containment. No Runtime grant.


## 2026-12-10 — G-15/G-16 exact-head QA

- Exact PR #15 HEAD `574cf33e018f3f96de3617920b9ef9e71dbc27fb` passed Actions runs #1022/#1023. This covers wired sequential G15-01..15 tests, not concurrent generation.
- G15-M01: CLOSED — PO-selected Option A `(original_activity_id, idempotency_key)` is implemented and cross-Activity reuse/change-payload tests passed exact-head run #1061.
- G15-M02: CLOSED for tested scenarios — deterministic two-session lock-observation, alias-key, rollback recovery and measured negative-control assertions passed run #1042 and reran in #1061.
- G-16: design only, 299 planned acceptance IDs, zero executable tests and no schema/functions/roles/API/migration implementation. X-03/X-06/X-07, PO semantics and lock findings remain open.


## 2026-12-10 — G15-M02 concurrency closure

PR #15 exact HEAD `8843aa16953d4c7dda4fb98dea6b328c7b9f1db8` passed GitHub Actions run #1042 (`48610738567`). Four new G-15 two-session assertions passed: same-key replay, alias-key generation, rollback recovery, and a measured no-lock negative control. G15-M02 is closed for the tested scenarios. G15-M01 remains open pending PO decision on the Series-start idempotency namespace. G-16 remains design-only with 299 planned acceptance IDs and zero executable G-16 tests. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.




## Run #1082 exact-head verification — 2026-12-11

GitHub Actions workflow run **#1082** (run ID `48629267389`) completed with **SUCCESS** on exact commit `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`. The `postgres-draft-tests` job completed successfully, including step 17, **Apply Workspace draft and run schema regression suite**. This verifies that the current Workspace draft schema and the wired schema regression suite execute successfully on PostgreSQL 16 at that exact commit. The run did not execute a separate G-17 Assignment/Activity event-ledger suite because no such event implementation exists. G17-OVERDUE-01..03 are part of the Activity source test suite wired by the schema/source test step; the workflow step passed.

**G17-H01:** schema-level reconciliation is now implemented and CI-verified on the exact commit; pending independent static review only. No production migration or retained legacy data conversion is covered.

The earlier note stating that the PO overdue decision was pending is superseded by the explicit Option A selection and this exact-head CI evidence. The decision closes only the schema-level stored-state mismatch, not the remaining G-17 blockers.

## 2026-12-11 — G17-H01 independent closure (draft-schema only)

The earlier G-17 entry describing overdue schema reconciliation as pending is superseded. Product Owner Option A is implemented and independently re-reviewed: persisted Assignment/Activity CHECK constraints exclude `overdue`; Activity due index excludes it; G17-OVERDUE-01..03 passed in exact-head PostgreSQL 16 run #1082 (`48629267389`) on `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`. G17-H01 is CLOSED for draft-schema/synthetic regression scope only.

G-17 remains OPEN/BLOCKING for transition and actor policy, trusted Worker/system authority, overdue calculation and `as_of` semantics, append-only Assignment/Activity event implementation, actor provenance and final read-model/API contract. No production migration or runtime write path is authorized.

## 2026-12-11 — G-17 transition matrix approval update

The Product Owner approved Option A in `G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`. The approved Assignment/Activity MVP transition edges and actor permissions are now policy; all unlisted edges remain denied. Parent/guardian and Worker/system have no state-changing authority; actor identity must be derived from a verified principal and scope checked at command time. This supersedes older matrix cells/text that list the transition graph as awaiting Product Owner approval.

This does not close G-17. Trusted command execution remains a separate Platform Security blocker; overdue read-model/time semantics remain open; immutable Assignment/Activity event tables and atomic commands remain unimplemented; Progress actor provenance and source coverage remain incomplete. No event SQL/API writes/Worker writes/grants/production keys/migrations or real data are authorized. G-17 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-11 — G-17 overdue policy decision

Product Owner Option A is approved and recorded in `G17_OVERDUE_READ_MODEL_POLICY_DECISION_2026-12-11.md`. The overdue calculation/timezone/report reproducibility policy is CLOSED at decision level only. Implementation and acceptance evidence remain absent. G-17 remains OPEN/BLOCKING for Platform Security trusted command boundary, append-only Assignment/Activity event schema and commands, PostgreSQL 16 acceptance tests, actor provenance and typed Progress completeness. No production writes, keys, grants, migrations, deployment or real data. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


---

## 2026-12-11 — Consolidated G-17 policy status and current blockers

This addendum supersedes conflicting older G-17 policy-status text in the historical matrix above.

- **G17-H01:** CLOSED for canonical draft schema and synthetic PostgreSQL regression scope only. The persisted Assignment/Activity state checks exclude `overdue`; the Activity due index excludes it; G17-OVERDUE-01..03 passed run #1082 on exact SHA `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`. No production migration or historical-data conversion was reviewed.
- **G17-H02:** Product Owner Option A transition/actor matrix approved in `G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`. This is policy closure only. Trusted command execution, verified principal binding, responsible-counselor/student-scope enforcement, event commands and tests remain open.
- **G17-H03:** Product Owner Option A overdue read-model policy approved in `G17_OVERDUE_READ_MODEL_POLICY_DECISION_2026-12-11.md`. Policy closure only; read-model/API implementation and tests remain open.
- **G17-H04:** OPEN/HIGH — no append-only Assignment/Activity event ledger, authorized atomic commands or dedicated event acceptance suite.
- **G17-M01:** OPEN — typed Progress source coverage and actor provenance incomplete; unknown historical actor/time must remain unknown.
- **G17-M02:** Policy closed; read-model/API implementation and reproducibility tests open.

Other blocking items are unchanged: G-16 ownership-generation proof and post-switch Read Fencing; PS-1..PS-8 production principal/projection trust channel; Lifecycle trusted command boundary and actor/object authorization; WS-ISO-01 production verifier/key and role scope; G-15 remaining human actor/time/correction semantics; retention/legal authority; G-26 migration evidence and PR integration.

**Gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. Policy approvals do not authorize SQL, API/Worker writes, grants, production keys, migrations, deployment or real data.


---

## 2026-12-11 — G-16 lifecycle lock-order evidence correction

This addendum supersedes older rows that describe LE-1/LE-2 as unresolved and LE-3 as unremediated for the current PR #15 source.

Current source and exact-head evidence are documented in `G16_LOCK_ORDER_REVIEW_FOLLOWUP_2026-12-11.md`:
- LE-1 archive: Student `FOR UPDATE` then Enrollment `FOR UPDATE` in separate statements.
- LE-2 synthetic activation: Student `FOR UPDATE` then Enrollment `FOR UPDATE` in separate statements.
- LE-3 wrapper: unlocked enrollment identity read; no Enrollment pre-lock; entitlement resolver remains fail-closed.
- Actions run #1126 (run ID `48729867486`) on exact SHA `67db835b7f3279196264bbb317bcc5c6e300de5b` passed the dedicated lock-order step and logged PASS for WS-ACT-RACE-01 and LE-1/LE-2/LE-3.

**Disposition:** LE-1..LE-3 and G16-M02 are CLOSED for the named draft SQL and synthetic regression scope only. This does not certify all R-ORD-1..4 obligations or authorize production execution.

G-16 remains OPEN/BLOCKING because X-06 ownership currency and post-switch Read Fencing, X-03/PS-1..PS-8 production principal/projection trust, X-07 transfer policy, unresolved detailed counter semantics, and the 299 planned/zero executable G-16 acceptance tests remain open. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-11 — G-16 transfer Read Fencing and X-07 decision brief

Independent source review identified **RF-01 — CRITICAL / OPEN / BLOCKING**: the source transfer freeze is a write barrier, not a read fence. FRZ-21 explicitly permits reads while frozen; counselor RLS does not check the current Control Plane owner/generation; the local source fence is applied only after the ownership-switch inbox event is processed. A delayed inbox therefore leaves a post-cutover stale-source read window, contrary to the transfer contract.

Evidence and bounded remediation are recorded in `G16_TRANSFER_READ_FENCING_INDEPENDENT_FOLLOWUP_2026-12-11.md`. The G-16 acceptance plan now includes proposed RF-READ-01..10 requirements; these are not executable tests and are not part of the original 299 planned IDs. X-06 is CRITICAL/BLOCKING for source-side reads until Platform Security approves and the implementation proves online ownership checks or a signed bounded-freshness read lease, with a deny-all fallback.

X-07 is separately documented in `G16_TRANSFER_DATA_PRODUCT_OWNER_DECISION_2026-12-11.md`. No transfer option is selected. Current G-16 exclusion from manifests is temporary fail-closed behavior, not a permanent Product Owner decision. OWN-24 remains blocked.

**Gate:** G-16 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. No production trust, keys, grants, transfer import, migrations or real data.


---

## 2026-12-17 — G17-H04 Product Owner policy inputs resolved; implementation gap retained

The Product Owner's final G17-H04 policy decisions are now complete:
- correction authority B (original author or currently responsible counselor; mandatory controlled reason and original-event reference);
- Assignment `reviewed` B (confirmation of actual performance only, not quality/mastery);
- due-date change B (student request, responsible counselor approval before official change, auditable request/decision/change history);
- reason-code governance A (Platform-only official vocabulary).

Earlier four supplemental G17-H04 decisions remain in force: mandatory controlled reason code with optional explanatory note; student/current responsible counselor actor classes only within the approved transition matrix; corrections append rather than rewrite; student completion report is effective without prior counselor approval.

**Status distinction:** Product Owner policy inputs are DECIDED. G17-H04 remains HIGH/OPEN because the append-only event ledger, trusted verified-principal commands, atomic state projection, due-date request/history implementation, reason-code catalogue specification, exhaustive tests and independent review are not complete. No production authorization is implied. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
