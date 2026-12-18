# Phase 2 Independent QA — CI, G17 Provenance and Lifecycle Actor Review

**Review date:** 2026-12-18  
**Repository:** `nourihamed/persian-educational-counseling-os`  
**PR:** #15 — Open / Draft / Unmerged  
**Branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Reviewed HEAD:** `74eba53d1d33ed4084298c8e3f4c1de1ad52aed1`  
**CI evidence:** GitHub Actions run [#1545](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/50241397654), exact HEAD, `postgres-draft-tests`, completed SUCCESS (34/34 steps).  
**Data boundary:** D-014 synthetic-only.

## 1. Executive finding

The PostgreSQL draft workflow completed successfully on the exact reviewed HEAD. This is valid regression evidence for the SQL and checks executed by that workflow. It is not evidence that production identity trust, complete protected-read mediation, or all Product Owner-approved G17 actor workflows are implemented.

**Gate remains: Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.** PR #15 remains Draft and unmerged. No production trust, deployment, real-data use, broad grants, or migration execution is approved by this review.

## 2. CI result — verified

Run #1545:
- SHA: `74eba53d1d33ed4084298c8e3f4c1de1ad52aed1`
- Event: `push`
- Job: `postgres-draft-tests`
- Result: `completed / success`
- All 34 steps completed successfully.

Important scope limitations visible in the workflow:
- Principal/verifier boundary tests use test doubles; production verifier remains fail-closed.
- Control Plane command tests use synthetic execution identities.
- Secret/key scan and unresolved-register consistency are repository checks, explicitly not implementation evidence.
- The successful run does not exercise production service/API read mediation or real production key custody.

## 3. G17-M01 — policy decisions versus executable acceptance

The Product Owner's five-family policy is recorded, but the inspected implementation contract still states that positive authenticated-principal workflows are not implemented/proven.

The current `workspace_activity_source_tests.sql` exercises ACT-01..ACT-26 and G17 overdue constraints. These are typed source integrity, immutability, and scheduling/domain-link checks; they do not prove the five-family business-actor provenance policies.

The inspected Workflow runs `workspace_review_progress_tests.sql` and `workspace_activity_source_tests.sql`, but no dedicated positive actor acceptance suite for all five families was found in the reviewed workflow.

### Required follow-up

1. StudySession A3: prove performer/student and recorder/verified principal are distinct, with counselor-on-behalf authorization bound to current responsibility.
2. TestAttempt B1: prove only the authenticated student bound to the exact attempt can originate/submit; counselor-originated submission must fail.
3. ExamResult C4: preserve no-application-write/no-attribution in MVP, including indirect paths.
4. Review D3: model student acknowledgement and counselor assessment as separate immutable events. Do not mutate `reviews.state` or `completed_at` until the G-15 transition authority is separately resolved.
5. Attendance E2: separate student claim from current-responsible-counselor verification; enforce exact claim/session/student binding and approved anti-abuse policy. Do not infer instructor authority from `instructor_label`.

The proposed test inventories remain design inventories until executable tests are added and run. Test-only principal fixtures can prove application logic under a controlled harness, not production identity trust.

## 4. LIFECYCLE-ACTOR-01 — critical blocker remains

The reviewed `workspace_archive_transactions.sql` still accepts caller-supplied `p_actor_membership_id` for archive and reactivation. The value is subsequently used for membership checks, command log identity, capacity events, and audit attribution; it is not itself proof of the authenticated business actor.

The reviewed functions also perform idempotency lookup/replay before current actor authorization. Archive additionally performs that lookup before the Student-first serialization locks. This creates an authorization-before-replay and lock-order defect: a caller may receive a prior result without proving current authority for that command/object.

### Required remediation evidence

- Bind business actor from a trusted verified principal; never trust a caller-supplied membership UUID.
- Keep business actor, target/assignee, and technical executor distinct.
- Acquire Student-first serialization locks and re-check current command/object/tenant authority.
- Re-authorize before returning any idempotent replay result.
- Bind idempotency key to canonical command intent and reject key reuse with altered intent.
- Add executable positive and negative tests for revoked membership, wrong tenant/student, former counselor, replay after transfer, and concurrent transfer/archive/reactivation.
- Keep application execution disabled until Platform Security approves the production trust boundary.

## 5. RF-01 — critical blocker remains

The local Workspace ownership projection and inbox are not an authoritative read fence. The transfer freeze is a write barrier, not proof that protected reads are revoked at cutover. The reviewed repository still lacks executable service/API mediation for all protected read paths.

The Product Owner's Option A requires online authoritative ownership validation for every protected student-data read. The technical design must additionally serialize read release against ownership cutover so a buffered/streamed response, file, export, notification, cache, worker, search result, or replica cannot disclose stale-source data after cutover commit.

All RF01-D01..D12 remain pending Platform Security decision/approval and evidence. No local cache, TTL lease, caller-supplied generation, stale replica, or inbox fallback may substitute for authoritative proof.

## 6. Other gate implications

- WS-ISO-01 production principal trust remains unresolved; test-only signing keys do not establish production key custody or verifier trust.
- RUNTIME-WRITE-01 remains open: table/column grants must be mapped to command-specific actor, object, tenant, and lifecycle authorization. No broad grant expansion.
- G17-H04 Assignment/Activity append-only correction policy is distinct from G17-M01's no-correction rule for the five Progress source families.
- Alembic remains the selected migration tool only. WS-MIG-01 is deferred and is a mandatory first Phase 3 entry gate; this does not authorize migrations now.

## 7. Required next actions

1. Record CI #1545 as successful on the exact HEAD; do not generalize it to production security.
2. Keep RF-01, LIFECYCLE-ACTOR-01, and WS-ISO-01 open and blocking.
3. Convert G17-M01 acceptance inventory into executable synthetic tests only after the normalized provenance/event design is reviewed; preserve all currently disabled application write paths.
4. Obtain versioned Platform Security responses with named accountable approvers and evidence for RF01-D01..D12 and the production principal/verifier boundary.
5. Re-run the full workflow on every subsequent code/documentation HEAD; only exact-SHA evidence counts.

## 8. Supervisor decision

**No phase gate advancement.**

- Phase 2: **NOT READY**
- Phase 3: **NOT AUTHORIZED**
- PR #15: **OPEN / DRAFT / UNMERGED**
- D-014: **SYNTHETIC-ONLY**
- RF-01: **CRITICAL / OPEN / BLOCKING**
- LIFECYCLE-ACTOR-01: **CRITICAL / OPEN / BLOCKING**
- G17-M01 implementation/acceptance: **OPEN**

This is an independent QA/documentation artifact. It authorizes no schema or API changes, runtime DML, grants, production keys/verifier, migration, deployment, integration activation, or real student/customer data.
