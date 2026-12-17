# G17-M01 ExamResult C4 — MVP Fail-Closed Contract

**Date:** 2026-12-17  
**Status:** Product policy and fail-closed design only. No application write, schema, API, grant, migration or deployment approval.  
**Source reviewed:** PR #15 exact HEAD `832ba45dd61a6c3818fc376627cbdc3ad2c13832`; Workspace schema, assessment SQL, role bootstrap and Review/Progress + assessment PostgreSQL tests.

## 1. Binding Product Owner policy

ExamResult C4 explicitly prohibits application actor attribution and application writes in MVP. This is a deliberate fail-closed policy, not an incomplete command awaiting a default actor.

- No student, counselor, parent/guardian, instructor, Worker, system actor, integration or external import may create, update, correct or delete an ExamResult through an application path in MVP.
- No API endpoint, service command, background job, import, synchronization, admin UI or indirect stored procedure may originate or mutate an ExamResult.
- Do not infer or backfill an actor from `created_by`, `recorded_at`, DB role, `session_user`, technical executor, current counselor or any other metadata.
- Historical or synthetic ExamResult rows without trustworthy actor evidence retain unknown actor attribution (`NULL`); no inference.
- Existing read access remains subject to RF-01 and the approved object-level/tenant boundary. This contract does not authorize a new read surface.
- Database-owner/test-fixture writes used solely to construct synthetic schema-integrity tests are not product application writes and must remain isolated from application identities and production data.

## 2. Current schema and test evidence

`exam_results` currently stores aggregate correct/wrong/blank counts, score, scoring-policy snapshot and `recorded_at`, with a unique exam/student relationship and composite exam/student FK. It has no actor attribution field. The assessment draft adds shape and reconciliation constraints/triggers; it does not define a business actor command.

The role bootstrap revokes INSERT/UPDATE/DELETE on `exam_results` from the Workspace Runtime, Worker, Exporter and Function Owner identities. A separate NOLOGIN synthetic domain-writer identity receives SELECT on `exam_results`, not DML. Runtime SELECT remains granted subject to RLS; protected read correctness is still part of RF-01.

`workspace_review_progress_tests.sql` checks that Runtime has SELECT but no INSERT/UPDATE/DELETE, checks the Runtime login inherits no source-fact DML, and attempts Runtime INSERT and UPDATE expecting `42501`. Its privilege assertion includes DELETE, although a direct DELETE denial statement is not present in the inspected excerpt. The test suite also checks the five-family Progress actor projection remains NULL for ExamResult. Assessment tests insert synthetic rows to verify score/subject reconciliation; those fixtures are not evidence of an application write path.

## 3. Required MVP boundary

1. Keep all application-role DML on `exam_results` denied: Runtime, Worker, Exporter and Function Owner; no SECURITY DEFINER or SECURITY INVOKER wrapper may bypass this prohibition.
2. Keep any synthetic domain/test identity NOLOGIN and SELECT-only for ExamResult. It must not be used by a deployed application process.
3. Do not expose a route, command, UI action, worker task, import or integration that writes ExamResult.
4. Preserve database constraints/triggers that validate exam/student consistency and aggregate/per-subject reconciliation; they validate data shape, not actor authority.
5. Keep `source_actor_membership_id` NULL for this family in Progress and do not synthesize a user attribution.
6. Enforce RF-01 for every read path, including direct table reads, views, exports, reports, notifications and indirect projections. A SELECT grant alone is not proof of authorized student/counselor visibility.
7. If a future product requirement needs paper/in-person exam result entry, create a separate PO decision and a separately reviewed command/provenance model. C4 is not an implicit authorization for that future workflow.

## 4. Acceptance tests required

| ID | Scenario | Expected result |
|---|---|---|
| ER-C4-01 | Runtime attempts INSERT | Deny with privilege error; no row |
| ER-C4-02 | Runtime attempts UPDATE | Deny; no mutation |
| ER-C4-03 | Runtime attempts DELETE | Deny; row remains |
| ER-C4-04 | Runtime login inherits ExamResult DML through role membership | Deny; no inherited write privilege |
| ER-C4-05 | Worker attempts INSERT/UPDATE/DELETE | Deny |
| ER-C4-06 | Exporter attempts INSERT/UPDATE/DELETE | Deny |
| ER-C4-07 | Function Owner attempts INSERT/UPDATE/DELETE | Deny |
| ER-C4-08 | NOLOGIN synthetic domain writer attempts INSERT/UPDATE/DELETE | Deny; SELECT-only |
| ER-C4-09 | Any SECURITY DEFINER/INVOKER function or indirect command writes ExamResult | No such application path; static catalog/route/job audit finds none |
| ER-C4-10 | API, UI, worker, import or integration attempts ExamResult write | No route/job/handler exists; deny by absence and integration test |
| ER-C4-11 | Progress projects ExamResult actor attribution | NULL; no inferred actor |
| ER-C4-12 | Unrelated student/counselor attempts direct or indirect ExamResult read | Deny under RF-01; no existence leakage |
| ER-C4-13 | Authorized student/counselor reads an allowed ExamResult | Permit only if RF-01 object policy explicitly permits it; this contract grants no new read surface |
| ER-C4-14 | Synthetic schema tests create reconciliation fixtures | Allowed only under isolated test owner/fixture transaction; never through application identity or real data |

## 5. Disposition

**ExamResult C4 policy: DECIDED. Fail-closed schema/role evidence: PARTIALLY PRESENT. Exhaustive application-path and protected-read evidence: OPEN.** The current direct Runtime boundary is positive evidence, not proof of all indirect paths or every role's effective privileges.

**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**
