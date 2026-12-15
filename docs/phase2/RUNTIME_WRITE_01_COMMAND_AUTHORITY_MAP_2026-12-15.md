# RUNTIME-WRITE-01 — Per-Command Authority Map (2026-12-15)

## Purpose and decision boundary

This is a supervisor working map for the 18 table-level Runtime write surfaces and the three observed column-level UPDATE fields recorded in `RUNTIME_WRITE_01_EFFECTIVE_GRANT_REVIEW_2026-12-15.md`.

It is **not** an approval of those grants, a product-owner decision, a production authorization contract, or permission to change ACLs. It distinguishes plausible domain intent from verified command authority.

## Repository evidence boundary

At branch head `88a935a2751c8ba532da859fee410f8dab8c5e77`, the repository has no backend or frontend implementation files: `backend/`, `frontend/`, `tests/`, `scripts/`, and `deployment/` contain only `.gitkeep`. `API.md` is documentation, not executable route/service code. Therefore no API handler, service call path, authenticated principal binding, object-level policy enforcement, or request-to-transaction path can currently be traced for these grants.

The SQL bootstrap is a draft and explicitly states that grants are not a substitute for API RBAC. Database privilege evidence is not evidence that a command is actually implemented or authorized.

## Effective Runtime write inventory and candidate command mapping

All entries below are observed effective privileges in the two synthetic Workspace CI fixtures. “Candidate intent” is a domain-level hypothesis from the table name/schema role only. Every row remains **UNMAPPED / NOT APPROVED** until a concrete command, actor, API/service path, authorization predicate, transaction boundary and tests exist.

| Table / column | Effective Runtime write | Candidate command intent (not approved) | Required authority and evidence still missing |
|---|---|---|---|
| `students` | INSERT; UPDATE `display_name` only | Create student; edit permitted display profile | Responsible counselor/organization scope; unique mobile/grade policy; guardian visibility; verified actor; field allowlist; audit and cross-tenant negatives |
| `enrollments` | INSERT | Activate student enrollment through an approved lifecycle command | Must reconcile with dedicated activation/credit SECURITY DEFINER path; no direct Runtime bypass of credit, capacity, idempotency, lifecycle locks or approval |
| `audit_events` | INSERT | Append application audit event | Trusted actor binding, event taxonomy, immutable append semantics, tenant binding, anti-forgery and transaction coupling |
| `program_templates` | INSERT, UPDATE | Create/edit reusable program templates | Template ownership and publication/version rules; editor roles; tenant or platform ownership; optimistic concurrency and audit |
| `program_versions` | INSERT, UPDATE | Create/edit template version records | Immutable published version contract, source linkage, transition guard, version sequencing and concurrency tests |
| `student_plans` | INSERT, UPDATE | Create/edit a student's current plan aggregate | Responsible counselor and student scope; plan lifecycle; version linkage; optimistic locking; immutable history; cross-tenant negatives |
| `student_plan_versions` | INSERT; UPDATE `status`, `published_at` only | Create plan version and perform guarded draft-to-published transition | Exact column ACL and trigger contract; author/approver separation; approved transition matrix; immutable content; concurrency and replay tests |
| `subjects` | INSERT, UPDATE | Manage subject catalogue entries | Determine whether platform-owned or Workspace-owned; who may create/change canonical curriculum; reference integrity and publication/version strategy |
| `chapters` | INSERT, UPDATE | Manage chapter hierarchy | Ownership of curriculum nodes; parent/child consistency; cycle prevention; stable identifiers; version/deletion policy |
| `topics` | INSERT, UPDATE | Manage topic hierarchy | Ownership and tenant scope; parent/child consistency; cycle prevention; stable identifiers; reference integrity |
| `test_definitions` | INSERT, UPDATE | Create/edit test definitions | Counselor ownership; source/version immutability; student exposure boundary; audit and concurrency |
| `test_definition_versions` | INSERT, UPDATE | Create test version and guarded publication | Draft-first lifecycle; published immutability; question-count/order integrity; version uniqueness; idempotency |
| `test_definition_version_questions` | INSERT, UPDATE | Populate/edit ordered question rows in a draft version | Parent-version draft-only guard; complete ordered question set; immutable after publish; no cross-tenant parent reference |
| `exams` | INSERT, UPDATE | Create/edit exam definitions or scheduled exams | Clarify definition vs scheduled exam semantics; counselor scope; immutable completed exam data; audit and concurrency |
| `classes` | INSERT, UPDATE | Create/edit class/course records | Clarify organization vs counselor ownership; student roster authority; archival semantics; no cross-counselor enrollment |
| `class_sessions` | INSERT, UPDATE | Schedule/edit class sessions | Class ownership; time-zone and schedule validation; cancellation/history rules; immutable completed session semantics |
| `class_participants` | INSERT, UPDATE | Add/update class participant membership | Student/counselor scope; roster authority; duplicate/overlap constraints; cross-tenant membership denial |
| `counselor_notes` | INSERT, UPDATE | Create/edit counselor notes | Responsible counselor and workspace scope; confidentiality and visibility policy; immutable edit history or append-only correction; audit/export restrictions |

## Mandatory command contract per row

Before any row can be approved, the implementation must identify and test all of the following:

1. **Command identity:** stable command name, API route, service handler, request/response schema, and owning domain.
2. **Actor:** authenticated human/service principal; immutable membership binding; no actor inference from caller-supplied IDs or request body.
3. **Object authorization:** exact student/object ownership and responsible-counselor checks, including object-level authorization on every read/write path.
4. **Tenant enforcement:** Workspace/counselor boundary in database queries and RLS; deny-by-default when context is missing or stale.
5. **Write contract:** exact table/column verbs; allowed state transitions; immutable fields; trigger/constraint dependencies; append-only correction where required.
6. **Transaction and concurrency:** atomic write set, lock order, idempotency key semantics, duplicate replay behavior, optimistic/pessimistic concurrency and rollback proof.
7. **Audit/provenance:** actor, membership, source, timestamp, reason/reference where required; audit record coupled to the domain transaction.
8. **Tests:** positive operation; wrong counselor; wrong Workspace; wrong student; stale/revoked membership; missing actor; direct SQL role misuse; concurrent duplicate; replay; rollback; field escalation.
9. **Grant allowlist:** exact table/column ACL per role, with CI assertions rejecting every unreviewed privilege expansion.

## Immediate disposition

- All 18 table surfaces and three column-level UPDATE fields remain **UNMAPPED / NOT APPROVED** as command authority.
- Do not revoke grants solely from this document: that could break draft workflows and does not replace implementation of a safe command boundary.
- Do not expand grants or treat the SQL bootstrap's broad initial grant as approved product authority.
- The current schema-level deny rules for Activity/Assignment/StudySession/Test/Review/DailyRoutine/Progress/Risk remain in force; this map does not reopen them.
- G-16/G-17 writes remain blocked where trusted-principal and event-ledger prerequisites are absent.
- The Function Owner and Governance Owner are separate privileged identities and are not included in this Runtime allowlist. Their own definer-command contracts remain separately blocked pending review.

## Status

- RUNTIME-WRITE-01: **HIGH / OPEN**.
- Command-level API/service mediation: **NOT IMPLEMENTED / NOT VERIFIED** in this repository snapshot.
- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**.
- D-014: synthetic-only. No real student/customer data or production enablement.
