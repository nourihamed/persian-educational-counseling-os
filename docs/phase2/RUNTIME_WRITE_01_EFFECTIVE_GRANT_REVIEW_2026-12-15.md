# RUNTIME-WRITE-01 — Effective Grant Review (2026-12-15)

## Purpose and evidence

This review records the effective table/column DML emitted by the disposable PostgreSQL 16 role-privilege CI harness. Evidence source: GitHub Actions run #1380 (run ID `49394550821`), job `postgres-draft-tests`, executed against commit `3b06a358f08b6f2b2201f4b1eba51874efe1ee42`. The job completed successfully (34/34 steps).

The harness instantiated two synthetic Workspace keys. The effective grant matrix was identical for both. The following inventory is the observed effective privilege surface, not an approved authority allowlist and not a production deployment assessment.

## Runtime effective DML

The `runtime_group` and inherited `runtime_login` identities each reported the following table-level grants in both synthetic Workspaces:

| Table | INSERT | UPDATE | DELETE | TRUNCATE |
|---|---:|---:|---:|---:|
| `audit_events` | yes | no | no | no |
| `chapters` | yes | yes | no | no |
| `class_participants` | yes | yes | no | no |
| `class_sessions` | yes | yes | no | no |
| `classes` | yes | yes | no | no |
| `counselor_notes` | yes | yes | no | no |
| `enrollments` | yes | no | no | no |
| `exams` | yes | yes | no | no |
| `program_templates` | yes | yes | no | no |
| `program_versions` | yes | yes | no | no |
| `student_plan_versions` | yes | no | no | no |
| `student_plans` | yes | yes | no | no |
| `students` | yes | no | no | no |
| `subjects` | yes | yes | no | no |
| `test_definition_version_questions` | yes | yes | no | no |
| `test_definition_versions` | yes | yes | no | no |
| `test_definitions` | yes | yes | no | no |
| `topics` | yes | yes | no | no |

The diagnostic also reported these column-level UPDATE grants (which remain relevant even when table-level UPDATE is absent):

- `student_plan_versions.status`
- `student_plan_versions.published_at`
- `students.display_name`

The column-level matrix also reports INSERT on those columns because the corresponding table-level INSERT privilege is present. This does not imply separate column INSERT grants.

The Runtime group and its LOGIN member had matching effective grants, as expected from the role membership bootstrap. The Worker and Exporter group/login identities emitted no effective table/column DML rows in this run. Their no-write state is limited to the public-table catalog scope and identities actually enumerated by this diagnostic.

## Function-owner boundary

The separate NOLOGIN `function_owner` identity emitted the following effective DML in the #1380 catalog diagnostic:

**Table-level INSERT (no table-level UPDATE/DELETE/TRUNCATE):**
- `activation_command_log`
- `audit_events`
- `capacity_events`
- `credit_transactions`
- `student_entitlements`

**Column-level UPDATE:**
- `activation_command_log.idempotency_key`
- `credit_transactions.transaction_id`
- `credit_wallets.wallet_id`
- `enrollments.state`, `enrollments.started_at`
- `student_entitlements.state`, `reversal_transaction_id`, `reserved_at`, `reconsumed_at`
- `students.student_id`
- `workspace_capacity_counters.current_value`, `updated_at`

Column-level INSERT is also reported on the four `student_entitlements` columns and the `activation_command_log.idempotency_key` / `credit_transactions.transaction_id` columns because their tables have INSERT; it is not an independent column grant. The remaining UPDATE columns are narrow lock/transition fields and must be assessed against their immutable triggers and the exact command body. These are not Runtime grants.

**SECURITY DEFINER evidence:** SEC-01/02/03 passed (no superuser or LOGIN owner; every definer pins search_path); SEC-02b passed (PUBLIC and application roles cannot CREATE in `public`); SEC-07 passed (no unexpected non-trigger SECURITY DEFINER function is executable by PUBLIC). The initial SEC-02c notice identified `append_workspace_governance_event` and `consume_governance_receipt_and_apply` as search-path hardening debt. That debt was corrected and is now enforced as a failure condition: both functions use `pg_catalog, pg_temp`, and custom helper calls are schema-qualified. Exact-head Actions run #1398 on commit `bdcf1818e4f11bdefdbc29f4cb8713021502b814` passed SEC-02c and SEC-07b (34/34).

The Function Owner surface must still be reviewed together with each owned SECURITY DEFINER function, exact EXECUTE grantees, fixed search_path, role-membership graph, and caller/tenant/actor validation. The diagnostic is visibility evidence, not proof that the definer boundary is safe.

## Review findings

### HIGH — authority allowlist not yet established

The bootstrap intentionally grants Runtime a broad set of INSERT/UPDATE rights, then revokes selected protected domains and narrows a few columns. The successful test proves the resulting effective catalog grants for the enumerated roles; it does not prove that every remaining write is required by an approved command contract, nor that each write is mediated by object-level authorization, tenant scope, verified actor binding, audit provenance, and transaction rules.

Before closing RUNTIME-WRITE-01, each remaining Runtime write surface must map to:
1. an approved domain command and responsible actor;
2. object-level and tenant-level authorization enforcement;
3. immutable/auditable provenance where required;
4. atomicity/idempotency and concurrency behavior;
5. a positive test for the intended operation and negative tests for unauthorized actor/tenant/object cases;
6. an explicit table/column grant allowlist with a regression assertion that fails on any unreviewed privilege expansion.

Do not remove current grants solely from this inventory: some may support existing approved flows, and their removal could break integrity paths. Do not expand grants while the authority map is incomplete.

### MEDIUM — diagnostic coverage boundaries

- The observed Runtime matrix covers table-level INSERT/UPDATE/DELETE/TRUNCATE/REFERENCES/TRIGGER and column-level INSERT/UPDATE for public tables; it is not a full inventory of schema privileges, sequence privileges, function EXECUTE, role attributes, role membership graph, database privileges, temporary objects, or external service credentials.
- Test-only PUBLIC ACL assertions cover public table/column writes (exact-head run #1380) and PUBLIC sequence `USAGE`/`UPDATE` (exact-head run #1382 on commit `1d352450c90ba4ec3129637014e1a5641423d6c3`, SUCCESS 34/34). These assertions do not inventory or approve sequence privileges held by each Workspace service/definer identity.
- The diagnostic includes `function_owner` for visibility but does not enumerate every NOLOGIN owner, transfer, migration, synthetic writer, or control-plane identity. Privileged identities must be reviewed under their own narrowly scoped contracts, not folded into the Runtime allowlist.

## Required follow-up

1. Build the per-command Runtime authority map for all 18 observed tables and three column-level UPDATE fields.
2. Trace each grant to API/service call paths and the relevant RLS, triggers, constraints, and audit events.
3. Review all SECURITY DEFINER functions and effective EXECUTE privileges for `function_owner`; verify no untrusted caller can use it as a confused deputy.
4. Extend the effective privilege inventory to sequence, function, schema, database, role membership, and all Workspace-scoped identities.
5. Add a machine-enforced allowlist only after the authority mapping is reviewed; unexpected grant changes must fail CI.
6. Keep Runtime writes to G-16/G-17 blocked wherever verified-principal/event-ledger prerequisites are absent.

## Status

- RUNTIME-WRITE-01: **HIGH / OPEN**.
- This document is a test-evidence inventory and review artifact only. It changes no grants, schema, runtime behavior, or production access.
- RF-01, LIFECYCLE-ACTOR-01, and WS-ISO-01 production verifier remain CRITICAL / OPEN / BLOCKING.
- G17-H04 remains HIGH / OPEN. G-16 remains DESIGN ONLY / NOT APPROVED. G-26 migration/upgrade/recovery evidence remains a mandatory Phase 3 entry gate.
- D-014 synthetic-only. PR #15 remains Draft and unmerged. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.

## Extended catalog diagnostic — exact-head run #1386

Commit `88a935a2751c8ba532da859fee410f8dab8c5e77` added a read-only diagnostic to `workspace_role_privilege_tests.sql`. GitHub Actions run #1386 (ID `49457128300`) completed SUCCESS, 34/34. Its job log was inspected, not merely its green status.

Observed for each of the two synthetic Workspaces:

- PUBLIC: no CREATE on schema `public`; no CONNECT, CREATE, or TEMPORARY on the test database.
- Workspace role attributes: the enumerated Runtime, Worker, Exporter, Function Owner, Governance Owner, Table Owner, and synthetic-executor roles were not superuser, CREATEDB, CREATEROLE, REPLICATION, or BYPASSRLS. Only the expected LOGIN members had LOGIN and CONNECT; group roles and privileged NOLOGIN owners had no LOGIN/CONNECT.
- Schema CREATE: only the expected Table Owner and Function Owner had CREATE on `public`; other enumerated application/privileged roles did not.
- Membership graph: only the expected Runtime Login → Runtime, Worker Login → Worker, and Exporter Login → Exporter memberships were emitted; no ADMIN OPTION was present.
- Public sequences: no sequence privilege rows were emitted for the enumerated Workspace roles. This means no effective USAGE/SELECT/UPDATE was observed for those roles in this harness; it is not a universal proof for unenumerated identities or other schemas.
- SECURITY DEFINER: the harness emitted two activation functions owned by the NOLOGIN Function Owner and executable only by the synthetic executor, plus `append_workspace_governance_event` owned/executable by the NOLOGIN Governance Owner. PUBLIC EXECUTE was false for all three. Their pinned paths were respectively `pg_catalog, pg_temp` and `pg_catalog, public`.

The same run's SEC-01, SEC-02b, SEC-02c and SEC-07 assertions passed. SEC-02c explicitly retained the hardening notice for `append_workspace_governance_event` and `consume_governance_receipt_and_apply`; the latter is not among the three functions loaded into this particular role-privilege harness, so this diagnostic does not establish its exact effective EXECUTE grantees. SEC-02b confirms PUBLIC and application roles cannot CREATE in `public`, which is why the current notice is not classified as an exploitable shadowing path. The search_path hardening debt remains open.

**Coverage boundary:** this is a catalog snapshot for the roles matching the current Workspace-key prefix, public-schema sequences, and public-schema SECURITY DEFINER routines loaded by the test. It is not a recursive global role-membership audit, does not cover every NOLOGIN identity or non-public schema, does not inventory external credentials, and does not prove service/API command mediation. The pattern used to select Workspace roles is a test harness selector, not a production tenant-discovery mechanism.
## SECURITY DEFINER follow-up — exact-head run #1398

The following hardening was applied and verified on commit bdcf1818e4f11bdefdbc29f4cb8713021502b814; GitHub Actions run #1398 (ID 49458459979) completed SUCCESS, 34/34:

- append_workspace_governance_event and consume_governance_receipt_and_apply now pin search_path=pg_catalog,pg_temp. Their table/function references are schema-qualified.
- receipt_canonical_text_v1 and receipt_payload_digest_v1 also pin pg_catalog,pg_temp; recursive/helper calls are explicitly public.receipt_canonical_text_v1.
- SEC-02c now fails if any public SECURITY DEFINER function includes public on its path. Exact #1398 log: PASS SEC-02c no SECURITY DEFINER function carries public on search_path.
- New SEC-07b asserts the receipt consume command is owned by the constrained NOLOGIN/NOINHERIT receipt_consume_definer; only governance_adapter_rt receives EXECUTE (apart from owner semantics); adapter has no direct receipt/event table access; verifier is INSERT-only. Exact #1398 log: PASS SEC-07b.
- Receipt freshness RC-FRESH-01..04 also passed.

This closes the narrow public search-path hardening debt in the tested receipt/governance functions. It does NOT close RUNTIME-WRITE-01: Function Owner DML mapping, all-identity effective privilege inventory, API command mediation, production verifier trust, and object/tenant/actor authorization remain separate open requirements.


## Privileged function EXECUTE hardening — exact-head review (2026-12-15)

Two additional PUBLIC EXECUTE exposures were identified during the all-Workspace SQL review:

1. `assert_student_not_frozen(uuid)` was SECURITY DEFINER and accepted an arbitrary student UUID. A Runtime caller could use its exception to infer transfer state, case ID and source generation outside RLS. PUBLIC EXECUTE is now revoked. The trigger `student_write_barrier()` is SECURITY DEFINER, owned by NOLOGIN `freeze_owner`, and pinned to `pg_catalog,pg_temp`. The trigger owner alone can execute the assertion. The ownership resolver is executable only by `freeze_owner` and `function_owner` because the latter is the owner of the RLS `iso_principal_may_reach` predicate.
2. `assert_destructive_disposition_allowed(text,uuid,text)` was SECURITY DEFINER with default PUBLIC EXECUTE and could distinguish entity existence, legal-hold state and retention-policy authorization for arbitrary IDs. No destructive-disposition command exists or is authorized in Phase 2; PUBLIC EXECUTE is revoked and no application role receives it.

The transfer helper changes preserve the actual barrier behavior: the trigger executes as freeze_owner, resolves both direct and indirect ownership paths, and refuses writes while frozen. Runtime direct calls to the helper and resolver are denied.

**Exact CI evidence:** #1410–#1418 each completed SUCCESS, 34/34. In particular, #1416 explicitly logged FRZ-ACL-01..03 PASS; #1417 logged OPS-65 PASS; #1418 added and passed the indirect Function Owner membership denial. Intermediate #1406–#1409 failed because PUBLIC EXECUTE had been revoked before the trigger execution identity was converted; the exact logs exposed the missing definer context. This was corrected without weakening tests.

**Disposition:** these two PUBLIC function exposures are closed within the tested synthetic SQL scope only. No table DML grants changed. RUNTIME-WRITE-01 remains HIGH/OPEN: all 18 Runtime table write surfaces and three column-level UPDATE fields remain unmapped to implemented commands. Production principal authenticity and the remaining Critical blockers are unchanged. D-014 synthetic-only.
