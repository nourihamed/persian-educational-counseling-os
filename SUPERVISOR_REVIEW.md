# SUPERVISOR REVIEW — CURRENT PHASE 2 REVIEW (2026-11-09)

## Phase
Phase 2 — Database & Domain Model, Control Plane / Workspace reconciliation.

## Scope Reviewed
Current PR #12 branch tree, including:
- Product Owner decision consolidation and collision-free decision crosswalk draft.
- Workspace-centric domain model and canonical architecture notes.
- Control Plane schema/function drafts cp_01 through cp_07, transfer state machine, HMAC rotation and initial claim admission.
- Control Plane role provisioning, executor scope and catalog tests.
- Workspace schema, activation/credit/capacity/audit function, per-Workspace role provisioning and regression/race tests.
- Transfer Freeze + Final Snapshot contract, API/authorization and security contracts.
- Project state, roadmap, test plan, changelog and open questions.

Latest successful CI evidence: GitHub Actions Run #336, PostgreSQL 16, exact SHA `52bd0347b3aba4f816d996065122ed0d362bae5f`, completed SUCCESS. It passed the prior CP/Workspace SQL suites and the newly added `WS-CAP-RACE-01` final-capacity-slot race. Run #231 remains historical evidence for its exact earlier tree only. Subsequent commits changed the Workspace role source and fixtures/tests; Run #336 does not cover those changes, and fresh CI for the current HEAD is not yet verified. Subsequent docs were followed by a new capacity last-slot race script and workflow modification, which are not covered by Run #231. Run #336 completed SUCCESS on PostgreSQL 16 at exact SHA `52bd0347b3aba4f816d996065122ed0d362bae5f`, including `WS-CAP-RACE-01` (log explicitly reports PASS). Subsequent Workspace role-source schema and fixture/test changes are not covered by that run; no fresh successful CI is verified for the current branch head. Run #148 is historical evidence for the earlier shared-owner design.

## Summary
The initial PR #12 state had material defects in HMAC uniqueness across key versions, source-claim validation, transfer state transitions, idempotency and incomplete Workspace activation. Corrective draft SQL and regression suites now cover initial Control Plane claim admission, HMAC alias coverage, atomic Workspace activation/debit/capacity/audit, and database-role separation. The synthetic PostgreSQL workflow passes. The result is substantially improved but remains a design/schema-draft delivery, not a runtime authorization system, production migration, distributed transfer implementation or operational readiness approval.

## Passed
- Workspace-centric tenant boundary is Organization Workspace or Independent Counselor Workspace; counselor is a membership/assignment, not the tenant root.
- Control Plane and Workspace DB responsibilities are separated; global ownership and generation are not delegated to Workspace-local projections.
- Initial claim admission creates Platform Student, owner, claim, encrypted contact-index rows and all active/retiring HMAC aliases atomically.
- Initial admission is idempotent; same-key/different-payload and duplicate mobile+grade claims are rejected; concurrent cross-Workspace admission yields one winner.
- HMAC maintenance gate, active-key requirement, alias coverage, key-version overlap and included rotation lifecycle cases pass synthetic SQL tests.
- Transfer switch checks one valid source claim, owner/generation, aliases, three cumulative approvals and required freeze/snapshot/destination evidence before ownership switch.
- Post-switch cancellation is rejected; ownership generation/history/outbox writes are included in the Control Plane transaction.
- Workspace activation checks local generation, active membership and one accepted responsible counselor; credit debit, active-student capacity reservation, enrollment activation and minimal audit event are atomic/idempotent.
- Wallet-row locking and balance guard reject negative Student Credit; Student Credit unit CRD is distinct from fiat currency.
- Per-Workspace PostgreSQL role names derive from canonical Workspace UUID; two synthetic databases reject cross-Workspace CONNECT by catalog privilege checks.
- Control Plane split-owner and Workspace role/privilege catalog suites pass in ephemeral PostgreSQL 16 CI at run #222 / commit `2f60505`.
- Workspace UUID immutability and column-scoped row-lock grants are covered by regression/catalog assertions.
- Workspace schema fixtures cover selected membership, branch, assignment, guardian record, educational domain, versioning, credit ledger, capacity, file, notification, legal-hold and audit constraints.

## Findings

### CRITICAL
- No new CRITICAL defect was demonstrated in the included synthetic SQL scope. This is not a runtime or production security clearance; untested paths remain outside this statement.

### HIGH
- **Control Plane function-owner blast radius — addressed in the tested draft:** transfer, rotation and identity-admission SECURITY DEFINER functions now have separate NOLOGIN owners. Run #222 passed owner-family, representative allow/deny, executor, sequence, helper/trigger-path and column-scoped row-lock assertions. Production credential binding and exhaustive target-environment privilege-drift checks remain open.
- **Contact-change workflow missing:** initial claim admission exists, but changing/re-verifying a student's mobile number and updating all active/retiring aliases/ciphertext atomically is not implemented.
- **Cryptographic trust boundary missing:** no production KMS/HSM, HMAC derivation service, encryption-key lifecycle, authenticated cryptographic backfill or key custody/revocation drill. SQL tests cannot prove two HMAC aliases derive from the same canonical E.164.
- **Approval authority not proven:** guardian legal authority, prior counselor identity/fee confirmation and destination acceptance are stored as references/snapshots; a trusted authentication/authorization service must bind each approval to the authenticated principal and exact case.
- **Distributed transfer not implemented:** Control Plane switch is atomic only inside its own DB. Source write-freeze/drain, final snapshot, destination staging, projection update, durable outbox/inbox delivery, retry/reconciliation and crash recovery across separate databases remain absent.
- **Workspace production credentials not provisioned:** per-Workspace roles/CONNECT ACLs pass catalog tests in synthetic databases, but real login secret binding, KMS, credential rotation/revocation, pool eviction and target-environment verification are NOT RUN.
- **API/object authorization absent:** no executable API tests for counselor assignment scope, manager permission scope, parent per-child permissions, guessed IDs/404 concealment, file/export access or notification isolation.
- **Workspace schema remains a draft skeleton:** full lifecycle/retention/legal matrix, curriculum governance, all planning/test-analysis edge cases, credit purchase/refund/renewal and additional capacity dimensions are incomplete.
- **Operational resilience unverified:** independent backup/restore, failover, split-brain prevention, RPO/RTO, load/capacity benchmark and cell isolation are NOT RUN.

### MEDIUM
- workspace_roles_setup_draft.sql is a privileged provisioning template; exact production PostgreSQL target/version and deployment process need independent review.
- activate_student_enrollment receives debit amount and actor membership from a trusted service. Pricing/entitlement calculation and exact action authorization must be implemented server-side; the function's active-membership check is defense-in-depth, not complete RBAC.
- The Control Plane claim admission function validates alias coverage/length and uniqueness, not E.164 normalization or HMAC correctness.
- cp_07 implements initial admission only; contact changes and recovery operations remain separate.
- The test suite covers activation of the same enrollment concurrently, but not two different enrollments racing for the final capacity slot or archived-capacity exclusion.
- D-028 onward remain unassigned pending crosswalk and individual PO approval; no inferred decision numbering is authorized.

### LOW
- PR #12 contains many incremental commits; if/when the Product Owner authorizes integration, consider a reviewed squash merge after final SHA verification. This is not a reason to merge now.

## Architecture
The high-level Control Plane / Workspace split is appropriate. The global registry is authoritative for owner and generation; Workspace DBs contain local projections. Cross-database atomicity is not claimed. The transfer Saga and fail-closed API behavior still need executable service contracts.

## Database
Control Plane schema now includes initial claim admission and HMAC alias coverage. Workspace schema now includes atomic activation/debit/capacity/audit. The split Control Plane function-owner draft passed synthetic PostgreSQL 16 CI at run #222; production provisioning, credential binding and target-environment privilege-drift verification remain open. Workspace lifecycle/retention and some domain entities/constraints remain incomplete. No production migration is approved.

## API
The database functions define operations, not a complete API. Authentication, object-level authorization, principal-bound approvals, idempotent HTTP contracts, rate limits, pagination, errors and API-level tenant isolation tests remain required.

## Security
Synthetic catalog tests pass for current role drafts. Production identity, secret management, KMS/HSM, API authorization, legal guardian verification, file/export authorization, notification isolation and cross-database pool safety remain unverified. D-014 remains mandatory.

## Testing
Run #222 passes the checked-in PostgreSQL 16 draft SQL workflow at exact branch HEAD `2f60505`. This evidence is limited to the included synthetic fixtures and assertions. API, E2E, crash/recovery, backup/restore, failover, real credentials and target-environment tests remain NOT RUN.

## Documentation
Decision consolidation, crosswalk draft, Control Plane/Workspace contracts and test evidence were updated. Root canonical documents and remaining open questions must continue to be reconciled against the latest branch and PRs #8–#11. Product Owner decisions are not implementation approval.

## Technical Debt
- Split Control Plane function-owner grant matrix passed the synthetic PostgreSQL 16 catalog/regression workflow; production credential binding and target-environment verification remain open.
- Initial admission implemented without contact-change/reverification.
- No durable cross-database outbox/inbox worker or Saga orchestrator.
- No production credential/KMS/backup/restore evidence.
- Some legal/retention/capacity and domain rules remain policy-level or unspecified.

## Required Changes
1. Preserve the tested split-owner boundary during later integration and add target-environment privilege-drift verification before production.
2. Implement mobile contact-change/reverification under the identity gate with all-key alias coverage, idempotency and audit.
3. Define and implement authenticated approval principal/authority verification and exact-case binding.
4. Complete outbox/inbox delivery, cross-database freeze/drain/final-snapshot Saga, projection update and forward recovery.
5. Complete API authentication, RBAC/relationship checks, object-level tenant isolation and IDOR/file/export/notification tests.
6. Complete Workspace domain, retention/legal, credit purchase/refund/renewal and capacity policies without inventing unapproved durations or business values.
7. Run independent backup/restore, failover, load/capacity, pool-isolation and target-environment security tests.
8. Re-fetch all PRs and main, reconcile canonical docs, and repeat independent review on the final exact SHA.

## Recommendation
Do not merge PR #12 or start Phase 3. Continue Phase 2 remediation on the existing draft branch. Keep all real data prohibited. The current SQL test success is meaningful but does not satisfy the outstanding HIGH production-readiness and integration requirements.

## Gate Status
**NOT READY**


## Phase
Phase 1 — Architecture & Multi-Tenancy (design/documentation only)

## Scope Reviewed
Independent follow-up review was performed on `docs/phase1-final-traceability-review`, based on `main` at `aef0848d63cad6443ee870dbe8f9f287397e7d60` after PR #3 merge `b9c7a7f1f67ae7c11058c36d41beb3a32f76f0fa`. The corrections were squash-merged via PR #6 into `main` at `fb16219d506998c9e074971927b55e322f32c21d`; a post-merge read verified the current source-of-truth files. Reviewed Alt-5 design, authorization contract, active acceptance catalog, tenant-path inventory, retention/lifecycle draft, target-environment plan, D-020/D-023/D-024, Q-023, project state, roadmap, security/test plan, hosting compatibility review, restore/offboarding requirements and changelog. Runtime controls remain unimplemented.

## Summary
The independent follow-up review found that `TENANT_PATH_INVENTORY.md` still mapped active paths to retired TI-CTX/TI-CONN/TI-REPO/TI-RPT/TI-EXP/TI-PLAT/TI-FK/TI-BYP/TI-CFG identifiers and described Option C as the selected path; this broke threat/control/contract traceability. It also found stale Option C/TI-CONN references in the retention draft, a stale TI-CONN reference in the load-test plan, obsolete active dependencies for Q-014/Q-016/Q-017/Q-018, an unmarked D-020 review-time gate statement, and ambiguous old gate statements in historical design reviews. The correction pass aligned these records to Alt-5/D-020/D-023/D-024, added explicit active contracts for audit-log reads, file uploads, platform aggregate jobs and privileged/raw-SQL path scanning, and recounted the catalog to 51 unique IDs. These remain specifications only: 0 implemented, 0 executed, 0 passing. D-024 defers provider comparison until hosted-deployment planning; Q-023 remains OPEN and mandatory before hosted deployment. No provider or runtime control is represented as verified. Approval is limited to architecture/design readiness and does not authorize Phase 2, hosting, or real student data.

## Passed
- Alt-5 hybrid isolation cells are the active design; each cell has its own host/VM and network boundary, PostgreSQL cluster/instance, and each tenant has a separate database and runtime credential.
- Trust boundaries cover identity/object authorization, registry/routing, workers/secrets, database/network, migration/ownership, backups/restore, deployment/control plane, break-glass, derived data, offboarding and monitoring.
- D-023 Level 3 production-cell and Level 4 independent critical-backup requirements are explicit, including key/deletion/retention controls and preservation of tenant lifecycle state during restore.
- Global/root/provider control-plane compromise and all-credentials-compromised scenarios are explicitly treated as residual risks, not claimed eliminated.
- Authorization contract rejects request-controlled tenant/cell routing and covers object-level access plus files, exports, reports, jobs, notifications, cache/search and audit paths.
- Static recount of the active catalog found 51 unique active contract IDs and no duplicates. TI-CELL-23 explicitly covers the K-L-N broad credential-compromise residual; TI-API-14, TI-FILE-03, TI-JOB-04 and TI-CODE-01 close the identified category-level traceability gaps. All 51 remain specifications only: 0 implemented, 0 executed, 0 passing.
- Static cross-check of the corrected path inventory found 41 rows: 40 active Alt-5 paths, 39 mapped paths, one intentionally BLOCKED path (P-27/Q-007), and one excluded historical Option D row (P-32). Every one of the 51 active contract IDs appears in at least one active path row; every active path-row contract reference exists in the active catalog. Endpoint/record-level coverage remains deferred to implementation phases.
- D-024, Q-023, design status, tenant-path inventory, retention/lifecycle draft, target-environment plan, project state, roadmap, phase report and hosting review have been aligned to distinguish design approval from deployment validation.
- The stale Roadmap Phase 0 snapshot is explicitly historical; Q-019's old Phase 1 blocker note is superseded by D-024; SECURITY.md no longer treats RLS as the primary Alt-5 isolation boundary.

## Findings

### CRITICAL
- None identified in the reviewed documentation scope. This is not a runtime security assessment.

### HIGH
- None remaining that blocks the Phase 1 provider-neutral design/documentation gate.

### MEDIUM
- Q-023 remains OPEN: provider/account topology, actual administrative separation, backup independence, cost/capacity and environment-only evidence are not yet verified. This is a mandatory pre-hosting deployment gate under D-024 and D-023.
- No executable tests, migrations, infrastructure or runtime security evidence exist. This is consistent with the design-only scope, not a passed security test.

### LOW
- PR #3 was squash-merged into main on 2026-10-24 (b9c7a7f1f67ae7c11058c36d41beb3a32f76f0fa) after the design-only gate was approved; PR #6's documentation-only follow-up was squash-merged at fb16219d506998c9e074971927b55e322f32c21d. Neither merge authorizes Phase 2 or real student data.
- GitHub reported no workflow runs or commit statuses for the PR #6 head; static checks in this review are not a CI run or runtime security test.
- Historical report/review sections retain prior gate snapshots for traceability; the dated current sections supersede them.

## Architecture
The selected architecture is coherent at design level subject to the documented cell, tenant database/credential, network, worker, migration, and backup boundaries. The common global control-plane/root residual remains material and must be evaluated against the eventual hosting candidate.

## Database
No schema or migration exists. Per-tenant database boundaries and tenant-specific credentials are normative. No database implementation, grant configuration or migration safety has been verified.

## API
The contract requires server-verified tenant membership, trusted cell mapping, object-level authorization, non-disclosing handling of invisible objects, and tenant/cell scope across asynchronous and derived-data paths. Q-014 and other later-phase questions remain open for their designated phases and do not block this design gate.

## Security
Design requirements are explicit; implementation is unverified. Critical backups must have independent administration, keys and deletion/retention controls outside ordinary production-account control. A separate bucket/service name alone is insufficient evidence.

## Testing
Active inventory: 51 unique specifications; 0 implemented, 0 executed, 0 passing. Environment-only checks require a representative target and remain mandatory before hosted deployment/pilot. No CI pass or runtime security proof is claimed.

## Documentation
The current normative design and supporting documents distinguish Phase 1 design readiness from Q-023 candidate-specific validation and D-014 real-data authorization. PR #6 is merged, so the corrected path-to-contract mapping and active references are now in `main`. Historical records are retained but explicitly marked non-normative where needed.

## Required Changes
1. **Before hosted deployment:** select a provider/topology and close Q-023 with evidence for Level 3 cell boundaries and Level 4 backup independence.
2. **Before hosted deployment/pilot:** measure capacity/cost and execute required cross-cell, privilege, revocation, backup/restore, failure-containment and incident-stop tests in a representative environment.
3. **Before real student data:** satisfy every D-014 condition and obtain explicit written Product Owner approval.
4. Do not begin Phase 2 automatically; obtain the separate Product Owner authorization required by the project workflow.

## Recommendation
The Phase 1 design/documentation gate remains APPROVED under D-024. The follow-up traceability corrections are merged in PR #6; post-merge static verification passed. Keep Q-023 open as a deployment gate; preserve the D-014 real-data prohibition. PR #3 and PR #6 are merged; this does not authorize Phase 2 or real student data.

## Gate Status
**APPROVED — Phase 1 design/documentation only; traceability corrections merged and verified on `main` at `fb16219d506998c9e074971927b55e322f32c21d`.** This is not runtime-security approval, provider approval, hosted-deployment authorization, Phase 2 authorization, or real-data approval.

---

# HISTORICAL INDEPENDENT REVIEW ADDENDUM (superseded by 2026-10-24 review) — D-023 TARGET RECORDED; VERIFICATION STILL REQUIRED (2026-10-23)

## Decision reviewed
The Product Owner selected a project security target: Level 3 infrastructure/administrative independence for production cells, paired with Level 4 independent control of critical backups/recovery. The normative details are recorded in DECISION_LOG.md D-023.

## Independent assessment
This is a useful and materially clearer target than leaving the required independence level unspecified. It does not prove that ArvanCloud or any other provider/plan can satisfy it. Separate VMs or networks under a common root/organization administrator do not automatically provide independent administrative boundaries. Likewise, a backup stored in another bucket or service is not proven independent if the production account can delete it or control its encryption keys.

## Remaining findings
- **HIGH:** Q-023 remains OPEN until a concrete hosting candidate's cell/account/admin boundary and provider-global residual are documented and independently reviewed.
- **HIGH:** Level 4 backup independence is a target only; backup account/provider, key custody, deletion protection, retention/immutability and restore behavior are not verified.
- **HIGH:** Cost/capacity and target-environment security tests remain NOT MEASURED / NOT RUN.

## Gate and scope
D-020 Alt-5 and D-014's real-student-data prohibition remain unchanged. Phase 1 remains NOT READY / NOT APPROVED; Phase 2 remains unauthorized. The target decision alone does not authorize hosting, implementation beyond the approved phase, or real student data. No code, infrastructure, migrations or executable tests were created or run by this documentation update.

---

# HISTORICAL INDEPENDENT REVIEW ADDENDUM (superseded by 2026-10-24 review) — D-022 / Q-023 DEFERRAL (2026-10-23)

## Decision reviewed
The Product Owner selected Q-023 option A in the sense of deferring the final hosted topology/provider decision until hosted deployment planning, while continuing local-first development under D-021.

## Independent finding
The decision is acceptable as a scheduling decision. It does not, by itself, make the unresolved hosting security boundary safe to defer past Phase 1 approval. The exact vendor, instance sizes, pricing and target-environment capacity measurement can wait until hosted deployment planning; the architecture-level trust boundary cannot be silently waived. Under current D-020, the cell host/network separation and shared/global administrative compromise domain materially affect the Alt-5 security claim. Therefore Q-023 remains OPEN and remains a Phase 1 blocker unless a later explicit, recorded Product Owner decision changes the gate after an independent review demonstrates that no D-020/D-014 security requirement is weakened.

## Findings
- **HIGH:** Q-023's cell hosting and administrative compromise boundary remains unresolved. A shared host with multiple containers cannot be claimed as independent cell isolation against host/root compromise.
- **HIGH:** Cost/capacity remains NOT MEASURED; the two-tenants-per-cell and ten-tenant proposal remains provisional.
- **HIGH:** No runtime implementation or executable security test is evidenced by this documentation decision.

## Required controls and next steps
1. Continue local development only with synthetic data, local-only services and no production secrets.
2. Keep D-020 Alt-5 requirements and D-014 real-data prohibition unchanged.
3. Before Phase 1 approval, specify and independently accept the architecture-level host/network/admin trust boundaries and residuals; the vendor and exact capacity profile may remain deferred if clearly separated from this gate.
4. Before hosted deployment/pilot, resolve the provider/topology, itemized cost and per-cell capacity, and test provisioning, isolation, backup/restore, credential rotation and failure containment.

**Gate: NOT READY / NOT APPROVED.** Phase 2 remains unauthorized; real student data remains prohibited. No existing security condition is removed by D-022.

---

# CURRENT SUPERVISOR ADDENDUM — D-021 LOCAL-FIRST DEVELOPMENT (2026-10-23)

**Scope:** Review of the Product Owner's direction to develop on their laptop now and consider server deployment when the product is sufficiently demonstrable.  
**Reviewed prior branch head:** ee49ff899aff80be2489a66a5bd5385a2d82569c.

## Assessment

The direction is reasonable as a development-cost strategy and is compatible with retaining Alt-5 as the intended pilot isolation direction, provided local development is not confused with the eventual hosted architecture.

- D-021 records local laptop development first and later server planning.
- `docs/phase1/LOCAL_DEVELOPMENT_AND_LATER_DEPLOYMENT.md` defines local-only services, synthetic data, secret hygiene, and future deployment gates.
- Q-023 remains open for the eventual hosted topology; local development does not select Option B/C or remove Alt-5's cell requirements.
- A laptop and its administrator account are one trust boundary. Containers, Compose networks and multiple local databases do not protect against host/root compromise.
- Local tests may validate application behavior but cannot prove production tenant isolation, per-cell capacity, backup recovery or operational resilience.

## Findings

### CRITICAL
- None newly introduced by this documentation-only decision. This is not a runtime security approval.

### HIGH
1. Phase 1 remains NOT READY / NOT APPROVED. D-021 is not authorization to bypass the phase gate.
2. Q-023 and other Phase 1 target-architecture requirements remain open; the eventual server topology still needs a decision and independent review.
3. Real student data remains prohibited until D-014's pre-pilot gates are met and the Product Owner explicitly authorizes the pilot.

### MEDIUM
1. Local setup must bind services to loopback/local interfaces, use synthetic fixtures, keep secrets out of Git/logs and avoid production credential reuse.
2. When implementation is authorized, reproducible local setup, migrations and tests should be version-controlled; passing local tests must not be described as production proof.

## Recommendation and gate

Proceed with the **local-development planning approach** and use synthetic data. Do not start Phase 2 until Phase 1 is independently approved under the project's mandatory gate. Do not provision a server prematurely. Revisit Q-023 when the hosted topology is needed for target-architecture closure and pilot planning.

**Gate:** Phase 1 remains **NOT READY / NOT APPROVED**. No code, infrastructure, migration or executable test was created by this addendum.

---

# CURRENT INDEPENDENT REVIEW — Q-023 HOSTING / ALT-5 COMPATIBILITY (2026-10-23)

**Repository:** nourihamed/persian-educational-counseling-os  
**Reviewed branch:** docs/phase1-tenant-isolation-design  
**Reviewed pre-review-record head:** f03eb0f894fea69cd59965ced43dbc1a95bf0acc  
**Scope:** D-011/D-017 compatibility with D-020 Alt-5, hosting options, decision documentation and roadmap alignment. Documentation-only review; not a runtime security assessment.

## Summary

The original D-011 product goals (hosting in Iran, portability, low initial complexity and Docker Compose as a starting deployment tool) can be retained, but the prior single-VPS assumption cannot be represented as satisfying Alt-5 cell-host isolation. The new Q-023 review compares four topology patterns and records a recommendation without making the Product Owner's decision.

**Gate remains NOT READY / NOT APPROVED.** Q-023 remains OPEN. No implementation, infrastructure, executable tests, Phase 2 work or real-data pilot is authorized.

## Passed in this review

- D-011 now distinguishes the accepted hosting objective from the unresolved physical/administrative topology; it explicitly states that multiple containers/databases on one shared host do not isolate against host/root compromise.
- Added docs/phase1/HOSTING_CELL_COMPATIBILITY_REVIEW.md with four options, threat-boundary comparison, recommendation, capacity evidence requirements and explicit non-claims.
- Q-023 records the Product Owner decision required: separate host/VM per cell, separate cloud accounts/projects per cell, Alt-4, or another constraint.
- D-017's previous connection arithmetic is treated as a historical estimate, not Alt-5 capacity evidence; the new review requires per-cell recalculation from actual worker/pool topology.
- Final consistency pass at the recorded review head: corrected the PROJECT_STATE update marker and explicitly marked D-017's prior 70/130 connection arithmetic as historical, not Alt-5 capacity.
- PROJECT_STATE.md, ROADMAP.md, CHANGELOG.md and PHASE1_REPORT.md now surface the unresolved hosting topology and the continuing gate.
- No provider, price, measured capacity or runtime security is claimed.

## Findings

### CRITICAL
- None newly identified in the documentation changes reviewed. This is not a statement that the design is runtime-secure.

### HIGH
1. **Hosting topology is still unselected:** Q-023 blocks Phase 1 approval. The recommended separate host/VM per cell has not been accepted by the Product Owner.
2. **Cost and capacity remain unmeasured:** no vendor, instance profile, workload profile, price, load result or restore measurement exists in the reviewed evidence.
3. **Global compromise residual remains:** a global cloud/organization/root administrator or shared control-plane credential could still affect all cells unless permissions and trust boundaries are independently constrained.
4. **Runtime controls remain unimplemented/unverified:** architecture documents and contracts do not prove isolation.

### MEDIUM
1. D-017's pool-size-1-per-tenant-per-process constraint must be recalculated per cell once the worker/process topology is defined; do not reuse the former global 70-connection estimate as a measured result.
2. Cell provisioning, tenant moves, monitoring, secret rotation, backup/restore, failure containment and incident recovery runbooks remain to be specified and tested in their authorized phases.
3. Phase 3's infrastructure implementation must follow the topology chosen under Q-023; Docker Compose must not be treated as the cell security boundary.

### LOW
- None newly identified.

## Required next actions

1. Product Owner decides Q-023 (A/B/C/D in OPEN_QUESTIONS.md).
2. After the decision, update D-011/roadmap/design consistently; do not change D-020 or the two-tenant limit silently.
3. Select a real target provider/profile and produce an itemized cost and per-cell capacity plan; label estimates versus measurements.
4. Recalculate PostgreSQL connections/memory per cell from actual worker/pool counts and admin/monitoring/recovery reserves.
5. Independently review the final topology and maintain D-014's pre-pilot gates.

## Recommendation and gate

**Recommendation:** evaluate Option B (separate host/VM and network boundary per cell, with a narrowly privileged shared control plane); retain Option C as the stronger account/project-boundary alternative if shared administrative compromise cannot be acceptably bounded. This is a recommendation, not an owner decision.

**Gate: NOT READY / NOT APPROVED.** Keep PR #3 open and unmerged. Do not start Phase 2 or use real student data.

---

# FINAL INDEPENDENT DOCUMENT REVIEW — D-020 / Q-022 ALT-5 (2026-10-23)

**Reviewed live PR head:** `8027bd1c6d4002fd7f81a3452b52b48ea6a345d4`  
**Repository:** `nourihamed/persian-educational-counseling-os`  
**Review scope:** GitHub source-of-truth document review after explicit Product Owner selection of Q-022 option A. This is not a runtime security assessment.

## Result
**Gate: NOT READY / NOT APPROVED.** The Q-022 decision is recorded and the active design, authorization contract and test catalog are aligned to Alt-5. The remaining hosting, capacity, cost and security-evidence gates prevent Phase 1 approval.

## Verified source state
- PR #3 is open and unmerged; branch `docs/phase1-tenant-isolation-design` is 101 commits ahead and 0 behind `main`.
- GitHub currently reports `mergeable=false`; this is not itself a merge-conflict diagnosis or a security verdict.
- No PR workflow runs were returned for the reviewed head. This is not a test pass.
- D-020 records the explicit Product Owner decision: Alt-5 hybrid isolation cells, Alt-4 as the security reference, proposed maximum two tenants per cell and a provisional 10-tenant initial pilot cap subject to measured cost/capacity.
- Q-022 is RESOLVED as a design direction. Phase 1 is still NOT READY; Phase 2 and real-data use remain prohibited.

## Passed documentation checks
- D-020 and Q-022 status are present and consistent with the Product Owner's explicit choice.
- The normative tenant-isolation design and authorization contract now describe Alt-5, trusted tenant-to-cell routing, separate tenant database/credential boundaries within a cell, scoped runtime/migration/backup access, and global-root residual risk.
- The pre-Q-022 catalog is archived; the active catalog has **46 unique active contract IDs**. All are specifications only: 0 implemented, 0 executed, 0 passing.
- The active catalog includes an explicit intra-cell test requiring a tenant credential for A to be denied access to tenant B's database in the same cell.
- Project state, roadmap, changelog and Phase 1 report have current addenda reflecting D-020 and the unresolved approval gate.
- No application code, migration, infrastructure, executable test, Phase 2 work, or real student data was created or authorized by these changes.

## Findings

### CRITICAL
- **No critical document contradiction found in the active normative design/auth/test artifacts during this pass.** This does not mean the architecture is runtime-secure.

### HIGH
1. **Hosting boundary unresolved:** D-011's previous single-VPS/Docker Compose assumption is not reconciled with separate PostgreSQL clusters/instances and network boundaries per cell. Containers or databases on one shared host do not protect against host/root compromise.
2. **Capacity/cost unmeasured:** the proposed two-tenants-per-cell and ten-tenant cap are not backed by measurements from an actual target environment.
3. **Global privilege residual:** compromise of all usable tenant credentials or global host/cloud/root controlling cells and keys can still cause broad exposure. This must remain explicit and be included in pre-pilot risk review.
4. **Runtime security unverified:** no implementation or executable security test has been reviewed or run. The active contracts are not evidence of a working control.

### MEDIUM
1. D-017's historical pool-size-1-per-tenant-per-process assumption needs recalculation against tenant-scoped workers, per-tenant databases, per-cell cluster limits and the actual connection budget.
2. Operations must specify cell provisioning, tenant moves, monitoring, backup/restore, credential rotation, incident containment, and recovery ownership before approval.
3. The prior single-VPS hosting decision D-011 and any other hosting-specific assumptions must be explicitly reconciled in the decision log rather than silently treated as compatible.

### LOW
- Older Q-019/Option C analysis remains in the repository for history. Current status notices and the active normative files supersede it; future reviewers should not use historical text as an active contract.

## Required changes before gate reconsideration
1. Reconcile D-011 with the cell topology: specify the intended host/VM/account/network separation and explicitly state which compromise domains remain shared.
2. Produce a target-environment cost/capacity plan for up to five cells and ten tenants; measure connection limits, CPU/RAM/I/O, latency, deployment, backup/restore, and failure containment. Do not claim capacity before the measurements.
3. Reconcile D-017 pool assumptions and specify how a request's worker/credential is tenant-scoped inside its assigned cell.
4. Review the 46 active contracts for complete threat → control → contract → evidence mapping; implement and execute them only after the relevant phase is authorized.
5. Independently review the resulting design/hosting changes and confirm D-014's separate pilot gates remain enforced.

## Final recommendation
Keep PR #3 open and unmerged. Do not start Phase 2 or use real student data. Q-022 selection is recorded, but **Phase 1 remains NOT READY / NOT APPROVED** until the required corrections and independent gate review are complete.

---

# CURRENT SUPERVISOR REVIEW — D-020 / Q-022 ALT-5 DOCUMENT ALIGNMENT (2026-10-23)

## Product Owner decision
Q-022 option A was explicitly selected. D-020 records Alt-5 hybrid isolation cells, Alt-4 as reference, and a proposed maximum of two tenants per cell for the initial pilot, subject to capacity/cost evaluation. Q-022 is resolved as a design direction only; Phase 1 remains NOT READY.

## Work performed
- Replaced the prior normative design with an Alt-5 cell architecture and explicit trust boundaries, residual risks, lifecycle and capacity gates.
- Replaced the authorization contract with trusted tenant-to-cell routing and object-level/derived-data rules.
- Archived the 123 pre-Q-022 test specifications and created an active Alt-5 catalog. The active catalog now contains 46 contracts, all NOT-RUN.
- Tightened the within-cell model: each tenant has a separate database and tenant-specific runtime credential; a normal tenant credential must not access the other tenant in the same cell. A shared cell/host/root compromise remains a separate residual.
- Updated Q-022/D-020, project state, roadmap, and Phase 1 status addendum.
- No application code, migrations, infrastructure, executable tests, Phase 2 work, or real-data use was started.

## Independent findings / blockers
1. **CRITICAL — Phase 1 is not approved.** The rewritten documents require independent review and evidence. Do not merge PR #3 as a proxy for approval.
2. **HIGH — Hosting compatibility unresolved.** D-011's single-VPS/Docker Compose assumption may conflict with separate operational cells. Containers on one host do not isolate against host/root compromise.
3. **HIGH — Capacity/cost unmeasured.** Ten tenants/five cells and two tenants/cell are proposed limits, not measured feasibility.
4. **HIGH — Global privilege residual.** Global host/cloud/root and compromise of all usable credentials remain catastrophic scenarios.
5. **HIGH — Runtime controls unverified.** No implementation or test has run; all 46 active contracts remain NOT-RUN.
6. **HIGH — Within-cell tenant separation must be enforced.** The active design requires separate tenant databases and tenant-specific credentials inside each cell. If the implementation instead shares a tenant-content database or worker identity, it must be reviewed as a design deviation before approval.
7. **MEDIUM — D-017 pool size 1 per tenant per process must be reconciled with tenant-scoped workers, cell placement, and connection budget.**
8. **MEDIUM — Historical Option C references survive in old revision/history sections.** Active normative documents and dated addenda must clearly supersede them.

## Gate
**NOT READY / NOT APPROVED.** Next step is independent review of the rewritten design/contracts and documentary reconciliation of D-011/D-017, target topology, capacity/cost and operations. Phase 2 remains unauthorized; no real student data.
 
---

> **HISTORICAL PRE-DECISION SNAPSHOT:** The following Q-022 recommendation was written before the Product Owner selected option A. It is superseded by D-020 and the current review at the top of this file. Do not interpret the historical 'Q-022 OPEN' statements below as current status.

# HISTORICAL INDEPENDENT ARCHITECTURE REVIEW — Q-022 (pre-D-020, 2026-10-23)

## Result
**Recommendation only — no owner decision and no Phase 1 approval.** The independent review is documented in `docs/phase1/Q022_INDEPENDENT_ARCHITECTURE_REVIEW.md`.

- Recommended candidate: **Alt-5 hybrid isolation cells**, with Alt-4 as the stronger-isolation reference.
- Proposed pilot blast-radius bound: at most two tenants per cell for the provisional 10-tenant pilot (up to five cells), subject to explicit cost/capacity review. This is not measured and is not accepted by the owner yet.
- Every cell needs real separation of database/instance, network, runtime worker, secret access, migration authority, backups, and privileged operations. Different database names or containers on one shared host do not protect against host/root compromise.
- K-L-N is clarified: if every tenant credential is actually stolen and usable against every database, topology alone cannot prevent broad exposure. Design must prevent a single worker/vault policy from collecting all credentials and explicitly document global-root residual risk.
- Source review found stale Option C preference text in the existing 123-contract catalog and historical/normative Option C body text in the old design. These are not current acceptance criteria. After the owner selects Q-022, replace the normative design and reclassify all contracts against the chosen topology.
- Live GitHub at review start: PR #3 open/unmerged, 68 commits ahead and 0 behind `main`; PR metadata `mergeable=true`. No workflow runs returned for the reviewed head. Mergeability is not a quality/security verdict.
- Current gate remains **NOT READY / NOT APPROVED**. Phase 2 remains unauthorized; no code, migration, infrastructure, runtime test, or real student data authorized.

## Decision requested
The Product Owner must choose Q-022:
- **A:** Alt-5 hybrid isolation cells, max two tenants per pilot cell subject to capacity/cost evidence, with mandatory cell-scoped workers/secrets/migrations/backups and audited break-glass.
- **B:** Alt-4 dedicated operational isolation per tenant, higher expected cost/complexity, still with secret/process/global-admin controls.
- **C:** Request another design and specify a different cost or blast-radius target.

Do not treat this recommendation as accepted until the Product Owner explicitly chooses. See `OPEN_QUESTIONS.md` Q-022.

---

# CURRENT SUPERVISOR UPDATE — 2026-10-23 (after Product Owner decision D-019)

## Decision recorded
- The Product Owner explicitly selected **Q-021 option B**: require stronger tenant-isolation architecture before Phase 1 approval.
- Recorded as **D-019** in `DECISION_LOG.md`; Q-021 is resolved by that choice. **Q-022 is OPEN** because the final architecture/topology has not been selected.
- This is not acceptance of the K-L-N or K-O residual risks. It is not approval of Option C, database-per-tenant, separate clusters, or a hybrid.

## Work opened
- Added `docs/phase1/STRONGER_TENANT_ISOLATION_OPTIONS.md` with qualitative comparison of shared DB/per-tenant roles, per-tenant databases on a shared cluster, tenant-scoped runtime credentials, separated clusters, and hybrid groups.
- Preliminary evaluation recommendation: investigate tenant-scoped credentials with database-per-tenant and hybrid isolation first; use separately operated clusters as the stronger-isolation reference. This is a recommendation for evaluation, not a selected architecture.
- D-009's shared-database mechanism is reopened for evaluation; the absolute tenant-isolation requirement is not.

## Gate remains
**NOT READY / NOT APPROVED.** The current Option C design is not accepted as sufficient for the selected risk tolerance. Phase 2 remains NOT STARTED and NOT AUTHORIZED. No code, migration, infrastructure, or runtime tests are authorized by this decision. All 123 existing contracts remain specifications (0 implemented, 0 executed, 0 passing). D-014 continues to prohibit real student data until all pilot conditions are met and written Product Owner approval is recorded.

## Next required steps
1. Independently review the architecture comparison and threat coverage.
2. Resolve Q-022 through an explicit Product Owner decision on the final topology and accepted residuals.
3. Revise the normative Phase 1 design, authorization contract, test contracts, capacity plan, and operational controls to match that decision.
4. Recount/map all contracts and conduct a fresh independent review of the pushed PR head. Do not merge PR #3 as a proxy for approval.

---

# FINAL INDEPENDENT RE-REVIEW — 2026-10-23

## Reviewed revision
- Commit reviewed: `e17be4833c7fff0ea070a4b5388b92ef576cba79` on `docs/phase1-tenant-isolation-design`.
- PR #3: open and unmerged; comparison to `main` reports 52 commits ahead and 0 behind. The PR metadata's `mergeable` field reported false on the same check, inconsistent with the zero-behind comparison; recheck mergeability before any merge.
- GitHub Actions/workflow runs associated with the reviewed commit: none returned. No CI success is claimed.

## Result
**Gate: NOT READY.** The prior Option A GUC versus Option C contradiction has been corrected in the normative design and contracts. The 123 contract IDs are unique and the current routing labels sum to 123. All 123 remain NOT-RUN; 0 implemented, 0 executed, 0 passing. No runtime isolation is proven.

## Remaining blocker — Product Owner decision
Q-021 was added because D-016 prefers Option C but does not explicitly accept two material residuals: (1) theft of all tenant login credentials (K-L-N) can expose multiple tenants, and (2) compromise of the owner/migrator boundary (K-O) can defeat the isolation controls. The contracts and evaluation now label these as expected residuals, not owner-accepted KNOWN-RESIDUAL outcomes. The Product Owner must choose Q-021 option A (explicitly accept the residuals with the required controls) or B (require stronger architecture). I have not made this decision on the owner's behalf.

## Other verified constraints
- D-017 direct PostgreSQL connections, per-tenant pool size 1, and deferred transaction pooling are aligned across the current design and test contracts.
- Tenant data migrations are specified to run tenant-by-tenant through the corresponding tenant login/pool under FORCE RLS; exceptional cross-tenant repair requires a separately approved and audited break-glass decision.
- Q-020 retention durations and named responsibilities remain open but are explicitly pre-pilot deliverables; no automatic role deletion.
- D-014 remains in force: no real student data until implementation security tests pass, blocking findings are fixed, target-host capacity is measured, independent implementation review is complete, and written Product Owner pilot approval is recorded.
- Phase 2 remains NOT STARTED and NOT AUTHORIZED. PR #3 must not be merged as a proxy for approval while Q-021 is open.

## Recommendation
Resolve Q-021 explicitly. After the owner records the decision, re-fetch the latest PR head, inspect the resulting diff and mergeability, and perform the final gate review. No code or runtime test should be added to Phase 1; its approved scope remains design/documentation only.

---
# CURRENT OPERATIONAL STATUS — 2026-10-23 (supersedes older pending-status snapshots below)

## Phase 1 review status

- Repository: `nourihamed/persian-educational-counseling-os`
- PR #3: open, unmerged, base `main`, head branch `docs/phase1-tenant-isolation-design`.
- Latest independently checked pre-correction head: `4715e3d168d3f680ab98b682688980f845a24d45`.
- Corrective changes have been committed to this PR branch. The current live head must be re-fetched from GitHub after the final status-document update before recording a review verdict.
- Gate: **NOT READY pending a fresh independent review of the corrected head.** This status section is not an approval.
- Scope remains design/documentation only. No implementation, migrations, roles, policies, grants, infrastructure, or tests have been created or executed by Phase 1.
- Test contracts are specifications, not evidence: Current CI-column breakdown (123 rows): PR 91; PR (Phase 2-3) 2; ENV:direct-pool (D-017) 2; ENV:direct-pool (Phase 3) 1; ENV:pooler (Q-016) 1; ENV:worker (Q-017) 1; ENV:security-review (Phase 26) 1; ENV:security-review (Phase 3 and 26) 1; BLOCKED:Q-007 1; BLOCKED:implementation (Option C, D-016) 4; BLOCKED:implementation (Option C, D-016); Option D part SPEC-ONLY 1; SPEC-ONLY (Option A not selected) 12; SPEC-ONLY (Option D not selected, D-016) 5. These are execution routing labels, not results. All 123 remain NOT-RUN; 0 implemented, 0 executed, 0 passing. Option A GUC-based TI-CTX-01..10 and TI-CTX-13..14 are SPEC-ONLY; TI-CTX-11..12 are future direct-pool lifecycle checks.
- Option C is the Product Owner's preferred design direction (D-016), pending independent design approval. It is not implemented, test-verified, or proof against application-process compromise.
- D-017 selected direct PostgreSQL connections for pilot with a bounded per-tenant pool size 1 per tenant per process; transaction pooling is deferred. The 10-tenant cap remains provisional and capacity is NOT measured.
- Option D remains not selected and NOT SELECTION-READY. Q-020 retention durations and responsible persons remain unresolved. Q-021 (explicit disposition of K-L-N and K-O residual risks) is OPEN and blocks Phase 1 design approval until the Product Owner decides.
- D-014 remains absolute: no real student data until required implementation security tests pass, blocking findings are fixed, independent implementation review and target-host capacity validation complete, and the Product Owner gives written pilot approval.
- No Phase 2 start authorization is implied. Phase 1 approval requires a separate final independent review and owner acceptance.

## Corrective work completed in this revision

1. Replaced the normative PostgreSQL GUC/current_setting examples with an Option C contract based on dedicated tenant login roles, protected role-to-tenant mapping, current_user, and tenant-specific direct connection pools.
2. Marked GUC-dependent Option A tests as SPEC-ONLY; updated pool lifecycle contracts to test tenant-bound direct connection routing.
3. Corrected the claims ledger and background-job routing wording to avoid describing the superseded GUC mechanism as the selected design.
4. Remaining verification: inspect the complete corrected diff for consistency; reconcile current-state/report/decision documents; recount contract statuses; verify final PR head and workflow evidence. A passing document review cannot establish runtime isolation.

---
# SUPERVISOR_REVIEW.md

این فایل برای ثبت **بازبینی خارجی (External Supervisor Review)** پروژه رزرو شده است، طبق بخش ۵۵ Master Prompt.

این سند محل ثبت بازبینی مستقل Supervisor است. گزارش رسمی زیر توسط Supervisor در 2026-10-12 پس از بررسی مستقیم فایل‌های شاخه PR #1 ثبت شده است؛ ثبت این Review به‌خودی‌خود به‌معنای تأیید نهایی Product Owner یا مجوز شروع Phase 1 نیست.

وضعیت‌های ممکن (طبق Master Prompt):
```
NOT READY
CONDITIONAL PASS
APPROVED
```

`CONDITIONAL PASS` هرگز به‌عنوان تأیید نهایی در نظر گرفته نمی‌شود.

---

## الگوی ثبت هر Review

```text
Phase:
<شماره و نام فاز>

Status:
NOT READY / CONDITIONAL PASS / APPROVED

Critical:
<موارد بحرانی یا None>

High:
<موارد با اولویت بالا>

Medium:
<موارد با اولویت متوسط>

Required Fixes:
- [ ] ...

Tests Required:
- [ ] ...

Final Status:
NOT APPROVED / APPROVED
```

---

## تاریخچه Reviewها

گزارش رسمی مورخ 2026-10-12 در ادامه ثبت شده است. وضعیت فاز پس از این Review برابر `CONDITIONAL PASS` است؛ تأیید Product Owner، Merge شدن PR #1 و پاسخ به سؤالات لازم برای شروع فازهای بعدی همچنان مراحل جداگانه‌اند.

## یادداشت واقعیت‌نگار — فعالیت بازبینی تا این لحظه (نه یک Review رسمی، نه یک Verdict)

**این بخش یک Review رسمی با Status نیست؛ صرفاً یک ثبت واقعیت‌نگار از فعالیت‌هایی است که تا این لحظه رخ داده، تا شفافیت حفظ شود.**

روی شاخه `docs/phase0-correction-pass-3` (PR #1)، چندین دور بازخورد اصلاحی دریافت و پردازش شده است — این بازخوردها طبق چارچوب این پروژه (`ChatGPT به‌عنوان Supervisor مستقل`) از طریق مالک پروژه منتقل شده‌اند، نه این‌که Claude خودش را بازبینی کرده باشد. موضوعاتی که در این دورها مطرح و در Commitهای متوالی روی همان شاخه اصلاح شدند، شامل این موارد بوده (فهرست کامل و دقیق در `CHANGELOG.md`):
- دقت ارجاعات SHA/تاریخچه Commit در `PROJECT_STATE.md` (چندین دور، چون این فایل به‌طور ذاتی مستعد Stale شدن روی یک شاخه طولانی‌مدت است)
- رفع یک تناقض واقعی درباره Versioning بین چند سند (منجر به D-008)
- هماهنگ‌سازی اسناد بعد از تصمیم مالک محصول روی Q-012
- تفکیک دقیق‌تر مالکیت Tenant/Platform برای Program Template (منجر به Q-013)

**یادداشت تاریخی:** این فهرست در زمان نگارش خود به‌معنای تأیید یا رد Phase 0 نبود و تا آن زمان هیچ Status رسمی ثبت نشده بود. پس از آن، گزارش رسمی مستقل با Status `CONDITIONAL PASS` در بخش `SUPERVISOR REVIEW — 2026-10-12` پایین همین فایل ثبت شد. آن گزارش نیز تأیید نهایی Product Owner یا مجوز Phase 1 محسوب نمی‌شود.


---

# SUPERVISOR REVIEW — 2026-10-12 (Historical snapshot; superseded where noted by 2026-10-13 follow-up)

## Phase
**Phase 0 — Product & Business Model Foundation**

## Scope Reviewed
بررسی مستندات Phase 0 در شاخه `docs/phase0-correction-pass-3` و PR #1، با تمرکز مجدد بر `ARCHITECTURE.md`، `DATABASE.md`، `PROJECT_STATE.md`، `OPEN_QUESTIONS.md`، `DECISION_LOG.md`، `CHANGELOG.md`، `ROADMAP.md` و این فایل؛ همچنین تطبیق وضعیت PR و شاخه با GitHub. فاز حاضر مستندات‌محور است و هنوز کد اجرایی ندارد.

## Summary
سه ایراد متوسطِ باقی‌مانده از بازبینی قبلی اصلاح شدند: (1) قرارداد مستقیم/غیرمستقیم `tenant_id` در مدل Planning، (2) اطلاعات تاریخ‌گذشته و ادعای نادقیق در `PROJECT_STATE.md`، و (3) گزارش ناقص از وضعیت واقعی دسترسی Supervisor به GitHub. اصلاحات روی شاخه PR #1 ثبت شده‌اند؛ `main` ادیت نشده و PR ادغام نشده است.

**Gate Status: CONDITIONAL PASS.** مستندات اصلاح‌شده برای ادامه فرآیند بررسی/بستن Phase 0 قابل قبول‌اند، اما این وضعیت نه `APPROVED` است و نه مجوز شروع Phase 1. تصمیم‌های محصولی لازم باید توسط Product Owner پاسخ داده شوند.

## Passed
- مرز Phase 0 مستنداتی حفظ شده؛ هیچ کد برنامه، migration، endpoint یا feature جدیدی اضافه نشده است.
- الزام جداسازی Tenant و لزوم Authorization برای تمام عملیات داده‌های دانش‌آموز و نسخه‌ها در اسناد باقی مانده است.
- D-008 / Q-012 همچنان به‌درستی Accepted/Resolved است؛ Q-001، Q-002، Q-010 و Q-013 به‌جای Product Owner بسته نشده‌اند.
- `PROJECT_STATE.md` میان وضعیت `main`، HEAD شاخه PR، محتوای بررسی‌شده و رأی Supervisor تمایز می‌گذارد و دیگر SHA جاری را به‌صورت ادعای ثابت در متن جاری جا نمی‌زند.
- نتیجه آزمایش Read/Write ابزار GitHub در محیط Supervisor دقیقاً ثبت شده و به محیط Claude یا پایداری بین Sessionها تعمیم داده نشده است.

## Findings

### CRITICAL
- موردی در اسناد Phase 0 بررسی‌شده تأیید نشد. این نتیجه صرفاً درباره اسناد است و امنیت runtime را اثبات نمی‌کند، چون کد اجرایی هنوز وجود ندارد.

### HIGH
- موردی در اسناد Phase 0 بررسی‌شده تأیید نشد. کنترل واقعی tenant isolation، IDOR و مجوزهای API تا زمان پیاده‌سازی و تست قابل ارزیابی اجرایی نیست.

### MEDIUM
- **رفع شد:** تناقض قرارداد `tenant_id` برای `PlanVersion` و `PlanItem` بین `ARCHITECTURE.md` و `DATABASE.md`. اکنون فرض مفهومیِ کاری برای هر سه جدول، ستون مستقیم `tenant_id` است؛ Q-001 همچنان باز است و تصمیم نهایی isolation به آن موکول شده است.
- **رفع شد:** تاریخ `PROJECT_STATE.md` و ادعای منسوخ درباره آخرین محتوای بررسی‌شده به‌روزرسانی شد.
- **رفع شد:** وضعیت دسترسی GitHub در `OPEN_QUESTIONS.md` و `PROJECT_STATE.md` با نتیجه واقعی آزمایش Supervisor در 2026-10-12 هماهنگ شد؛ دوام اتصال بین Sessionها هنوز اثبات نشده است.

### LOW
- Q-013 درباره مالکیت و مجوز `ProgramTemplate`/`ProgramVersion` سطح‌پلتفرم باز می‌ماند؛ طبق اولویت ثبت‌شده، تا زمانی که این قابلیت وارد محدوده اجرا نشود مانع Phase 0 نیست.

## Architecture
لایه‌بندی و اصل deterministic/explainable planning در سطح مستندات حفظ شده‌اند. انتخاب نهایی استراتژی جداسازی Tenant هنوز باز است و فرض `tenant_id` مستقیم نباید به‌عنوان تصمیم قطعی Q-001 تفسیر شود.

## Database
مدل مفهومی Planning اکنون با قرارداد عمومی `tenant_id` هماهنگ است. در طراحی Schema باید سازگاری tenant فرزند با والد با constraint یا سازوکار معادل enforce شود. هیچ migration یا schema اجرایی وجود ندارد؛ بنابراین کلیدهای خارجی، indexها، RLS policyها، تراکنش‌ها و concurrency هنوز قابل آزمون اجرایی نیستند.

## API
در این فاز endpoint اجرایی وجود ندارد. قبل از تأیید پیاده‌سازی، باید object-level authorization، فیلتر tenant در همه queryها، pagination/validation/error handling و تست‌های منفی cross-tenant در طراحی و تست‌ها پوشش داده شوند.

## Security
الزامات عدم دسترسی Counselor به داده Tenant دیگر پابرجاست. هیچ ادعای امنیت runtime صادر نمی‌شود. در فازهای اجرایی باید RBAC، IDOR، background jobs، exports، file access، notifications، audit logs و RLS (در صورت انتخاب Q-001) جداگانه تست شوند.

## Testing
Phase 0 کد اجرایی برای unit/integration/API/E2E ندارد؛ نبودن این تست‌ها در این مرحله نقص اجرایی محسوب نمی‌شود. هیچ ادعایی مبنی بر پاس‌شدن CI یا تست خودکار مطرح نیست. `TEST_PLAN.md` باید در مراحل پیاده‌سازی به تست‌های tenant-isolation و regression قابل اجرا تبدیل شود.

## Documentation
سه ناسازگاری شناسایی‌شده در این دور اصلاح شدند و در `CHANGELOG.md` ثبت شدند. تاریخچه قبلی حفظ شده است؛ یادداشت‌های تاریخیِ قدیمی درباره آزمایش‌های Claude به‌عنوان تاریخچه باقی مانده‌اند و با نتایج فعلی Supervisor خلط نشده‌اند.

## Technical Debt
- هیچ کد اجرایی وجود ندارد؛ بدهی runtime هنوز قابل ارزیابی نیست.
- Q-011: موفقیت Read/Write در Session جاری اثبات شده، اما تکرارپذیری در Sessionهای آینده هنوز نیازمند آزمون است.
- Q-001/Q-002/Q-010 پیش‌نیازهای تصمیم‌گیری قبل از Phase 1 هستند.

## Required Changes
1. **انجام شد:** همسان‌سازی قرارداد tenant در `DATABASE.md` با فرض کاری ثبت‌شده در `ARCHITECTURE.md`، بدون بستن Q-001.
2. **انجام شد:** اصلاح تاریخ و ادعاهای stale در `PROJECT_STATE.md`.
3. **انجام شد:** ثبت آزمون واقعی GitHub Supervisor در `OPEN_QUESTIONS.md` و `PROJECT_STATE.md`.
4. Product Owner باید پیش از شروع Phase 1 به Q-001 (استراتژی Tenant Isolation)، Q-002 (مرز MVP) و Q-010 (میزبانی/Deployment) پاسخ دهد یا تصمیمات را صریحاً اصلاح کند.
5. Product Owner باید جداگانه درباره بستن Phase 0 و Merge شدن PR #1 تصمیم بگیرد. این Review خودکار Merge انجام نمی‌دهد.

## Recommendation
**اجازه شروع Phase 1 هنوز صادر نمی‌شود.** ابتدا Product Owner باید تصمیم‌های Q-001، Q-002 و Q-010 را ثبت کند و صریحاً بستن Phase 0 را تأیید کند؛ سپس PR #1 و آخرین diff باید قبل از Merge دوباره بررسی شوند.

## Gate Status
**CONDITIONAL PASS**


---

## Product Owner Decision Addendum — 2026-10-12

The Product Owner has explicitly accepted the recommended choices for Q-001, Q-002, and Q-010. The decisions and their operational boundaries are recorded in `OPEN_QUESTIONS.md`, with scope and implementation constraints reflected in `PROJECT_SCOPE.md`, `ARCHITECTURE.md`, `DATABASE.md`, `SECURITY.md`, `ROADMAP.md`, `PROJECT_STATE.md`, and `CHANGELOG.md`.

- Q-001: shared PostgreSQL with direct `tenant_id`, application authorization, and RLS defense in depth. This is not evidence of runtime implementation or security testing.
- Q-002: controlled MVP scope in `PROJECT_SCOPE.md`; out-of-scope integrations and advanced features remain deferred.
- Q-010: initial Pilot target is a portable Docker Compose deployment on an Iran-based VPS; no provider or plan has been selected.
- **Gate remains CONDITIONAL PASS.** These product decisions do not themselves close Phase 0, merge PR #1, or authorize Phase 1. A fresh review of the final PR diff and explicit Product Owner closure/authorization remain separate steps.


## Follow-up Review Findings — 2026-10-12

The Product Owner identified two substantive documentation inconsistencies and one checklist/status issue. They are treated as real findings, not dismissed as wording-only.

### MEDIUM — Tenant-column rule insufficiently qualified against Q-013
`DATABASE.md` §3 stated that every tenant-scoped table must have a non-null `tenant_id`, while the Programs section leaves the ownership model for a possible platform-owned `ProgramTemplate` and its `ProgramVersion` rows unresolved under Q-013. The universal rule could be read as prematurely deciding how platform-owned catalog rows are represented. Corrected on the PR branch by qualifying the rule to tenant-owned rows, explicitly preserving Q-013, prohibiting inference of nullable/mixed-ownership schema, and keeping student-facing plans/enrollments tenant-owned without exception. `ARCHITECTURE.md` now contains the matching qualification.

### MEDIUM — PROJECT_STATE commit attribution conflated main with branch review
The commit-tracking section could be read as treating the latest verified `main` SHA as the latest commit whose content Claude read/authored, despite the separate PR branch. Corrected to distinguish the last-known `main` checkpoint, live PR branch head/diff, verified Claude authorship/read evidence, and the Supervisor gate. The recorded `main` SHA is explicitly historical and must be live-verified before being treated as current.

### LOW — Contradiction checklist asserted completion prematurely
The Phase 0 checklist item claiming no known contradiction was checked while these findings remained. It has been unchecked and marked pending until a fresh full cross-document contradiction review is completed. `PROJECT_STATE.md` already reports `Last Updated: 2026-10-12`; that date is current for this correction round.

**Disposition:** The targeted corrections are recorded on the PR branch. This does not establish that every contradiction in all 15 documents has been found, and the Phase 0 gate remains **CONDITIONAL PASS** pending a fresh full review and explicit Product Owner closure.


## Follow-up Review Findings — 2026-10-13

### MEDIUM — TEST_PLAN.md did not operationalize accepted D-009 controls

**Finding:** The prior tenant-isolation checklist did not explicitly require checking the runtime database role's table ownership/effective BYPASSRLS privileges, inspecting RLS policy configuration, or separating RLS-only tests from Application-authorization-only tests.

**Correction recorded:** `TEST_PLAN.md` now requires (1) verifying the runtime role is not owner of tenant-owned tables and has no effective BYPASSRLS privilege, (2) checking RLS enablement, FORCE ROW LEVEL SECURITY where applicable, policies, and policy roles, (3) isolated negative tests of RLS without application filtering, (4) isolated tests of Application/Repository authorization without relying on RLS, and (5) integrated tests with both layers enabled. It also explicitly forbids weakening production security or making the runtime role privileged to run tests. The matching change is recorded in `CHANGELOG.md` dated 2026-10-13.

**Verification boundary:** This fixes the planned test specification only. There is no runtime implementation, database role, RLS policy, or executable test suite in Phase 0; none of these controls has been implemented or proven operational by this documentation change.

### LOW — CHANGELOG granularity and history claims

**Finding:** `PROJECT_STATE.md` described `CHANGELOG.md` as a complete per-commit history, although entries are sometimes grouped by correction pass and do not map one-to-one to commits.

**Correction required/recorded:** The state document now distinguishes the human-readable, dated summary of correction rounds in `CHANGELOG.md` from the authoritative per-commit record in GitHub/`git log`. The changelog remains append-only, but is not represented as a substitute for commit history.

### LOW — Isolated GitHub write-test branch remains

The branch `test/github-write-access-20261012` was reported as isolated and with no net file changes, but remains a remote branch. The available GitHub connector in this session does not expose a branch-delete operation, so it was not deleted. This is housekeeping only; do not merge or use it as a delivery branch. The repository owner may delete it in GitHub after confirming it is no longer needed.

### Disposition

The MEDIUM test-plan documentation finding is corrected on the PR branch. The changelog/history wording mismatch is corrected. The test branch cleanup remains outstanding due to tool capability limits. No runtime security claim is made. Phase 0 remains **CONDITIONAL PASS** pending the full cross-document recheck and explicit Product Owner closure; PR #1 remains unmerged and Phase 1 remains unauthorized.


---

# SUPERVISOR REVIEW — 2026-10-13 Final Documentation Consistency Pass

## Phase
**Phase 0 — Product & Business Model Foundation**

## Scope Reviewed
Live GitHub branch `docs/phase0-correction-pass-3` and all 15 foundation documents: `PRODUCT_REQUIREMENTS.md`, `PROJECT_SCOPE.md`, `ARCHITECTURE.md`, `DATABASE.md`, `API.md`, `ROADMAP.md`, `PROJECT_STATE.md`, `DECISION_LOG.md`, `OPEN_QUESTIONS.md`, `TEST_PLAN.md`, `SECURITY.md`, `CHANGELOG.md`, `SUPERVISOR_REVIEW.md`, `DEVELOPMENT_GUIDE.md`, and `README.md`. The live PR/branch relationship was also checked through GitHub. This was a documentation-only review; there is no application code, migration, or executable test suite to validate.

## Summary
This pass found and corrected six current-state documentation inconsistencies: (1) stale tenant-isolation wording in `PRODUCT_REQUIREMENTS.md`; (2) stale approval-dependency/placeholder wording in `PROJECT_SCOPE.md`; (3) Q-003 not reconciled with the accepted MVP boundary; (4) README still describing the review as a placeholder; (5) ambiguous placement of the MVP credit ledger versus Phase 21 in `ROADMAP.md`; and (6) older review text that could still be read as current operational guidance. The active open-question summary in `PROJECT_STATE.md` was also reconciled with Q-003's resolution. The full 15-document consistency checklist is now marked complete for the current documentation pass, not as a claim that every possible future ambiguity is impossible.

**Gate remains CONDITIONAL PASS.** The targeted documentation corrections are recorded on the existing PR branch. This is not final `APPROVED`, does not close Phase 0 on the Product Owner's behalf, and does not authorize Phase 1.

## Passed
- The accepted D-009 tenant-isolation mechanism is consistently described as a decision, not as proof of implementation.
- D-010's MVP boundary includes the minimum auditable `StudentCredit`/`CreditTransaction` ledger and excludes a real payment gateway.
- Q-003 now records the MVP billing-depth decision as resolved; Q-004 remains open for selection of a future real payment provider.
- Minimum auditable Program Template and Student Plan versioning remains an MVP requirement under D-008; advanced version tooling remains deferred.
- Q-013 remains open for the two separate platform-owned `ProgramTemplate` and `ProgramVersion` ownership/authorization questions. No ownership model was guessed or silently chosen.
- Historical changelog entries and the original 2026-10-12 review are retained as history, but are explicitly not allowed to override the current decision state.
- No application code, migrations, endpoints, executable tests, CI workflows, or deployment configuration were added.

## Findings

### CRITICAL
None confirmed in the documentation reviewed. This is not a runtime security verdict.

### HIGH
None confirmed in the documentation reviewed. Runtime tenant isolation and object-level authorization remain untested because the implementation does not exist.

### MEDIUM
- **Corrected:** `PRODUCT_REQUIREMENTS.md` now states the accepted D-009 mechanism and its implementation/testing boundary.
- **Corrected:** `PROJECT_SCOPE.md` no longer describes the MVP boundary as an unresolved placeholder or conditions it on already-resolved Q-001/Q-002.
- **Corrected:** Q-003 was moved from Open to Resolved under D-010; the decision explicitly leaves Q-004 (future gateway provider) open.
- **Corrected:** `README.md` now describes `SUPERVISOR_REVIEW.md` as a real review log with a current CONDITIONAL PASS gate.
- **Corrected:** `ROADMAP.md` now states that the minimum credit ledger is an MVP deliverable and Phase 21 covers complementary Billing work, not deferral of the MVP ledger.
- **Corrected:** the 2026-10-12 review is labeled as a historical snapshot; this 2026-10-13 review records the current findings and disposition.

### LOW
- **Outstanding housekeeping:** remote branch `test/github-write-access-20261012` still exists. The available GitHub connector tools in this session do not expose branch deletion; it was not deleted and must not be represented as deleted. The repository owner can delete it manually if it is no longer needed.
- **Q-011 remains open:** successful access in a single session does not prove cross-session persistence or define a long-term operating policy.
- **Q-013 remains open:** resolve before implementing platform-owned catalog templates/versions; it is not silently resolved by this review.

## Architecture
The documented architecture remains layered and keeps planning deterministic/explainable. Tenant isolation is a non-negotiable requirement; D-009 chooses the MVP mechanism. The mechanism still needs detailed policy design and executable tests in later authorized phases. The accepted minimum versioning policy is distinct from its detailed schema design.

## Database
The conceptual model describes tenant-owned rows as directly scoped and keeps student plans/enrollments tenant-isolated. No migration, live schema, constraints, indexes, or database transactions were available to inspect. Platform-owned template/version ownership remains unresolved under Q-013.

## API
The API document remains conceptual; no endpoints are implemented. Object-level authorization, tenant filtering, validation, pagination, error behavior, idempotency, and negative cross-tenant tests must be verified against the future implementation.

## Security
No runtime security claim is made. D-009's defense-in-depth design still requires checking runtime role ownership and effective `BYPASSRLS`, RLS policies, trusted tenant context, and cross-tenant access through APIs, jobs, exports, files, and notifications.

## Testing
`TEST_PLAN.md` now specifies separate RLS-only tests, application-authorization-only tests, and integrated tests. These are requirements only: no executable tests or CI results exist in Phase 0.

## Documentation
All 15 foundation documents were re-read for current-state contradictions, decision/open-question status, scope, unsupported implementation claims, and stale operational instructions. The six current-state inconsistencies listed above were corrected and recorded in `CHANGELOG.md`. Historical entries remain intact as history. The full semantic recheck item in `PROJECT_STATE.md` is marked complete for this pass.

## Technical Debt
- Runtime architecture, database, API, security, and test quality cannot yet be assessed through code because implementation is intentionally not authorized in Phase 0.
- The isolated GitHub test branch cleanup is still outstanding due to tool capability limits.
- Q-011 remains operationally open; Q-013 remains a future ownership/authorization decision.

## Required Changes
1. **Completed in this pass:** six documentation corrections listed above.
2. **Owner housekeeping (optional):** delete `test/github-write-access-20261012` through GitHub if confirmed unnecessary.
3. **No further Phase 0 document edit is identified by this pass**, subject to the explicit limitation that this is a bounded documentation review, not proof of runtime correctness or absence of all conceivable ambiguities.
4. Product Owner must independently decide whether to close Phase 0 and merge PR #1. Phase 1 requires separate explicit authorization.

## Recommendation
The identified documentation inconsistencies have been corrected. Keep the gate at **CONDITIONAL PASS** pending Product Owner review/closure and the separate PR merge decision. Do not begin Phase 1 automatically.

## Gate Status
**CONDITIONAL PASS**

---

# SUPERVISOR FOLLOW-UP — 2026-10-13 (Q-013 Decision and Documentation Recheck)

## Phase
**Phase 0 — Product & Business Model Foundation**

## Scope Reviewed
Follow-up against the Product Owner's explicit Q-013 decision (Option A), D-012, and the current PR branch copies of `OPEN_QUESTIONS.md`, `DECISION_LOG.md`, `DATABASE.md`, `SECURITY.md`, `CHANGELOG.md`, and PR #1 metadata. This is a documentation-only review; no application implementation or executable tests are present.

## Summary
The Product Owner resolved Q-013 by selecting Option A: the MVP supports only Tenant-owned `ProgramTemplate` and `ProgramVersion`; each version must belong to a template owned by the same Tenant. Platform-owned/shared catalog templates and versions are out of MVP. D-012 records this decision. The earlier Q-013-open statements in the 2026-10-13 Final Documentation Consistency Pass above are historical snapshots and are superseded only with respect to Q-013 by this addendum; the earlier review text is retained to preserve the audit trail.

The targeted documentation follow-up is now recorded in `DATABASE.md`, `SECURITY.md`, and `CHANGELOG.md`. Live reads confirmed Q-013 is marked Resolved in `OPEN_QUESTIONS.md` and D-012 exists in `DECISION_LOG.md`.

## Passed
- Q-013 is resolved by the Product Owner; no platform-owned template/version model is implied for MVP.
- `DATABASE.md` no longer has the identified stray closing parenthesis in the ProgramVersion ownership description.
- `SECURITY.md` now states the same-Tenant Template/Version relationship and keeps Student enrollment/Plan data Tenant/Student-scoped.
- `CHANGELOG.md` contains the dated D-012/Q-013 resolution entry.
- PR #1 remains open and unmerged; `main` has not been merged with this branch.

## Findings

### CRITICAL
None confirmed in this documentation-only follow-up. This is not a runtime security verdict.

### HIGH
None confirmed in this documentation-only follow-up. Runtime tenant isolation, authorization, database constraints, and executable tests remain unverified because implementation is not in scope and no runtime code was reviewed.

### MEDIUM
- **Corrected:** `SECURITY.md` previously described three ownership cases despite listing two numbered cases and did not clearly state the same-Tenant relationship. The section is now aligned with D-012 and the MVP boundary.
- **Corrected:** `DATABASE.md`'s identified punctuation typo is removed.
- **Corrected:** the dated `CHANGELOG.md` entry records the Product Owner decision and its limits.

### LOW
- The PR description still requires a final metadata recheck so it does not imply that a current review record or review comment exists where it does not. This is documentation/PR metadata housekeeping, not a reason to merge.
- Q-011 remains open: a successful GitHub operation in one session does not prove cross-session persistence or establish a durable operating policy.
- No claim is made that every conceivable documentation inconsistency or runtime issue has been ruled out.

## Architecture
MVP ownership is now unambiguous for program templates and versions: both are Tenant-owned, and each version must belong to a template in the same Tenant. Platform/shared catalog ownership is out of scope. This is a domain rule to enforce in the eventual schema, repositories, API authorization, and tests; it is not evidence of implementation.

## Database
The documentation must enforce same-Tenant consistency between `ProgramTemplate` and `ProgramVersion`, using a database constraint or an equivalent reliable mechanism in the future implementation. `Plan`, `PlanVersion`, and student enrollments remain Tenant/Student-scoped. No live schema or migrations were reviewed.

## API
No endpoints are implemented. Future endpoints must enforce object-level authorization and Tenant scoping for template/version reads and writes, including attempts to reference another Tenant's template ID.

## Security
The D-009 defense-in-depth mechanism remains a design decision, not proof of runtime security. Future implementation must enforce trusted Tenant context, authorization, RLS role/policy requirements, and negative cross-Tenant tests. The versioning wording update does not replace those checks.

## Testing
No executable tests were added or run in this follow-up. Future regression tests must cover same-Tenant template/version ownership, cross-Tenant ID substitution, immutable published versions, and Tenant isolation for student plans/enrollments.

## Documentation
The Q-013 decision is recorded in `OPEN_QUESTIONS.md` and `DECISION_LOG.md`; the corresponding database/security descriptions and changelog are synchronized. Earlier statements that Q-013 remained open are retained as dated historical records and must not be read as the current decision.

## Required Changes
1. **Completed:** synchronize `DATABASE.md`, `SECURITY.md`, and `CHANGELOG.md` with D-012/Q-013.
2. **Still to verify:** final PR description accurately reflects the current branch and does not imply a review comment or file update that has not actually landed.
3. Product Owner must separately decide whether to close Phase 0 and merge PR #1. Phase 1 remains unauthorized unless explicitly approved.

## Recommendation
**CONDITIONAL PASS.** The identified Q-013-related documentation cleanup is recorded. Do not merge PR #1 or start Phase 1 automatically. A final live diff review and explicit Product Owner phase-closure/merge decision remain separate requirements.

## Gate Status
**CONDITIONAL PASS**


---

# SUPERVISOR REVIEW — 2026-10-14 (Live PR #1 Recheck)

## Phase
**Phase 0 — Product & Business Model Foundation**

## Scope Reviewed
Live PR #1 metadata and description; current branch HEAD and comparison with `main`; all 15 changed-file names and aggregate diff; current review history; current workflow/status results; targeted re-read of `PROJECT_STATE.md`, `ROADMAP.md`, and `OPEN_QUESTIONS.md`; verification of the latest documentation-only follow-up changes.

## Summary
The review found and corrected two documentation/process ambiguities:
1. The PR description incorrectly said no separate formal review comment was claimed even though a GitHub `COMMENTED` review exists. The description now accurately identifies that review as submitted by repository owner `nourihamed`, not by a distinct Supervisor GitHub account.
2. `PROJECT_STATE.md` described Phase 1 as “design + implementation,” while `ROADMAP.md` described Phase 1 as architecture and tenant-isolation design. Both documents now define Phase 1 as design artifacts and test contracts only; code, migrations, and infrastructure implementation remain unauthorized unless the Product Owner explicitly changes and records the scope before work starts.

The PR remains documentation-only. No runtime implementation or security can be approved from these documents.

## Passed
- The PR description now matches the observed GitHub review history.
- `PROJECT_STATE.md` and `ROADMAP.md` have aligned Phase 1 scope boundaries.
- The new corrections are recorded in `CHANGELOG.md`.
- The PR still lists the expected 15 foundation documents; `main` is the comparison base and is reported as 0 commits behind the PR branch.
- No application code, migrations, endpoints, executable tests, CI workflows, or deployment configuration were added by this follow-up.
- Q-011 remains explicitly open and is not treated as a Phase 0 documentation blocker.

## Findings

### CRITICAL
None confirmed in this documentation-only review. This is not a runtime security verdict.

### HIGH
None newly confirmed in the documentation-only follow-up. Runtime tenant isolation and authorization remain unverified because no executable implementation is present.

### MEDIUM
- **M-01 — PR mergeability state requires verification.** GitHub's PR metadata currently reports `mergeable: false`, while the live compare reports the PR branch as 89 commits ahead and 0 behind `main`, with `main` as the merge base. The available connector results do not establish why these signals differ. Do not merge until the live GitHub merge-conflict/status view resolves this discrepancy; do not infer a conflict-free merge from the compare result alone.
- **M-02 — Phase gate is not a runtime approval.** No workflow runs or commit status checks were returned for the current HEAD. This is not evidence that tests passed; the PR is documentation-only and no executable tests are expected in Phase 0.

### LOW
- The branch contains 89 commits ahead of `main` but the PR diff is limited to 15 documentation files. Commit count alone is not a defect; the actual diff and file list remain the review surface.
- Historical review entries are retained as dated history and are not current-state claims where superseded by this review.

## Architecture
The selected tenant-isolation and version-ownership decisions are documented, but this review cannot establish that they are correctly implemented. Phase 1 is now explicitly design-only under the current roadmap.

## Database
No live schema, migration, constraint, index, or transaction implementation was available to inspect.

## API
No endpoints are implemented. Future object-level authorization and cross-tenant negative tests remain required.

## Security
No runtime security claim is made. RLS, application authorization, trusted tenant context, and cross-tenant isolation are design requirements only.

## Testing
No executable tests were run. GitHub returned no workflow runs and no commit statuses for the reviewed HEAD; do not represent this as a passing test result.

## Documentation
The PR-description/review-history mismatch was corrected. The Phase 1 scope wording in `PROJECT_STATE.md` and `ROADMAP.md` was aligned, and the change was recorded in `CHANGELOG.md`.

## Required Changes
1. Resolve or explain GitHub's current `mergeable: false` result using the live PR conflict/status details before merge.
2. Product Owner must separately decide whether to close Phase 0 and whether to merge PR #1.
3. Phase 1 remains unauthorized until separately approved by the Product Owner.

## Recommendation
**CONDITIONAL PASS.** The two identified documentation/process ambiguities have been corrected. Keep PR #1 open and unmerged until the mergeability discrepancy is understood and the Product Owner makes the separate Phase 0 closure and merge decisions. Do not start Phase 1 automatically.

## Gate Status
**CONDITIONAL PASS**


---

# SUPERVISOR GATE UPDATE — 2026-10-14 (Final Live Recheck)

The live PR metadata has returned both `mergeable: true` and `mergeable: false` across recent reads/HEADs. At the latest check for HEAD `174b75f9b586ef688a58250ea24e11b633cd0c8f`, it reports `mergeable: false`, while the compare reports `main` as the merge base and 0 commits behind. The available connector does not expose enough detail to explain this disagreement. Treat mergeability as unresolved and do not merge until the live GitHub PR conflict/status view is checked. This operational merge caution does not change the documentation-readiness gate below.

## Final Phase 0 Assessment

- The two documentation/process ambiguities identified in the live review have been corrected and verified on the current PR branch.
- The current diff remains limited to the 15 Phase 0 foundation documents; no application implementation, migration, endpoint, executable test, CI workflow, or deployment configuration has been added.
- No workflow runs or commit statuses were returned. Because this is a documentation-only phase, that is not a missing runtime-test pass; it must not be represented as tests passing.
- Q-011 remains open for durable cross-session GitHub access policy, but the documents explicitly record the limitation and it does not block Phase 0 documentation readiness.
- Runtime tenant isolation, authorization, RLS, and data integrity remain unverified by design and are not approved by this gate.

## Required Owner Actions

1. The Product Owner must explicitly confirm Phase 0 closure.
2. The Product Owner must separately decide whether to merge PR #1.
3. Phase 1 remains unauthorized until separately approved.

## Recommendation

**APPROVED — Phase 0 documentation/architecture foundation only.** At the time this review was recorded, the Product Owner had not yet separately confirmed phase closure. The Product Owner subsequently closed Phase 0 on 2026-10-14 (see the dated addendum below). This is not runtime security approval, does not merge PR #1, and does not authorize Phase 1.

## Gate Status

**APPROVED — Phase 0 documentation scope only**


## Product Owner Phase 0 Closure — 2026-10-14

The Product Owner explicitly confirmed: **“فاز صفر مورد تایید است”** (Phase 0 is approved). This is recorded as formal closure of Phase 0's documentation/product/business-model foundation, following the Supervisor's `APPROVED` documentation gate.

- **Phase 0 status:** CLOSED by Product Owner on 2026-10-14.
- **Supervisor documentation gate:** APPROVED, limited to documentation/architecture readiness.
- **PR #1:** still open and unmerged; merge is a separate decision and was not authorized by this confirmation.
- **Phase 1:** not started and not authorized; requires a separate explicit Product Owner authorization.
- **Implementation/security boundary:** no runtime code, migrations, executable tests, or runtime security proof exists from Phase 0. Closure does not claim those things are implemented or tested.


---

# POST-MERGE RECONCILIATION REVIEW — 2026-10-14

## Scope
Live verification of PR #1 after the Product Owner requested its merge, followed by a targeted reconciliation of current-state documentation on a new branch. Historical reviews below are preserved as dated snapshots and must not be interpreted as the current repository state when superseded by this addendum.

## Verified GitHub facts
- PR #1 is **closed and merged** (state: closed, merged: true, merged_at: 2026-10-14T10:21:09Z).
- Merge method: squash.
- Merge commit: d68fde54b4e4c86642b74c3bf1ef20fe18edf12b.
- PR #1 source head at merge: b2b7f67c7024292c9357617482d16b69b0091b09.
- The PR changed 15 documentation files; it did not add application code, database migrations, endpoints, executable tests, CI workflows, or deployment configuration.
- GitHub returned no workflow runs and no commit statuses for the reviewed PR head. This is not evidence that tests passed.

## Findings

### CRITICAL
None identified in this post-merge documentation-state reconciliation. Runtime security has not been tested or approved.

### HIGH
None newly established from the documentation-only merge-state check. Tenant isolation, authentication, authorization, RLS, and data integrity remain unimplemented/unverified runtime requirements.

### MEDIUM
- **M-POST-01 — Stale merge state:** PROJECT_STATE.md, ROADMAP.md, and historical-facing summaries still said PR #1 was open/unmerged or merge was pending after GitHub had merged it. Corrected in this reconciliation branch.
- **M-POST-02 — Stale Phase 0 status:** README.md still marked Phase 0 as in progress, and the roadmap still described the foundation documents as in progress. Corrected.
- **M-POST-03 — Conflicting current review gate:** README.md and ROADMAP.md referred to CONDITIONAL PASS as the current gate even though the latest dated Supervisor gate and Product Owner closure record say APPROVED for documentation readiness only. Corrected in current-state summaries; older review entries remain historical.
- **M-POST-04 — Pending-approval labels:** PRODUCT_REQUIREMENTS.md, SECURITY.md, and TEST_PLAN.md still said Phase 0 approval was pending. Their status labels now state that the documentation baseline was approved/closed while clarifying that requirements are not implementation or test evidence.

### LOW
- Older dated entries in CHANGELOG.md and earlier review sections contain statements that were true at the time, such as “PR #1 not merged.” They are retained as history, not rewritten; a dated post-merge entry and this addendum establish the current state.
- **Resolved during this pass:** PR #1's description was updated after this review note was drafted to state the final closed/merged status, merge commit, open questions, and runtime-verification boundary.

## Architecture, Database, API, and Security
The merged documents specify intended architecture and security controls only. No runtime implementation was added by PR #1 or by this documentation reconciliation. Do not treat the design of tenant_id, PostgreSQL RLS, object-level authorization, versioning, or the credit ledger as proof of implementation.

## Testing
No executable tests were run in this documentation-only reconciliation. No workflow runs or status checks were reported for the merged PR head. No test-pass claim is made.

## Required Changes / Disposition
1. **Completed on the reconciliation branch:** synchronize PROJECT_STATE.md, README.md, ROADMAP.md, PRODUCT_REQUIREMENTS.md, SECURITY.md, and TEST_PLAN.md with the actual Phase 0 closure and PR #1 merge state.
2. **Completed during this pass:** update PR #1's description to identify it as merged and distinguish documentation approval from runtime security verification.
3. Perform a final cross-document scan after the corrections are committed and review the resulting follow-up PR before merging it.
4. Phase 1 remains **not started and not authorized** until the Product Owner separately authorizes it.

## Gate Status
**APPROVED for the Phase 0 documentation foundation only.** This addendum does not approve runtime implementation/security and does not authorize Phase 1.

---

# HISTORICAL REVIEW SNAPSHOT — Phase 1 Pending Supervisor Review (revision 5; superseded by the dated 2026-10-24 gate above)

> **Historical status marker — superseded.** The statements in this section record the earlier review state before D-020/D-023/D-024 and before PR #3 was merged. They are retained for traceability only; do not use them as current gate status. The current verdict is the dated 2026-10-24 review at the top of this file.

## Phase
PHASE 1 — Architecture & Multi-Tenancy (design and documentation only)

## Reviewer-Stated Gate History
- Revision 2: CONDITIONAL PASS (reviewer-stated).
- Revision 5 (PR #3): **NOT READY** (reviewer-stated). The reviewer reported PR #3 at commit `10cb7a5`. The developer's current revision is commit `4ea224e`. The next review must state the commit it reviews.

## Current Gate
NOT READY (reviewer-stated). Re-review PENDING. NOT APPROVED.

## Owner Decisions Recorded (D-016, 2026-10-17) — for supervisor review
- Option C selected as the preferred design direction, subject to design review. Not runtime security. Not pilot authorization.
- Option D not selected; NOT SELECTION-READY until seven points are resolved and independently reviewed.
- Provisional cap of 10 tenants (A1), subject to capacity analysis and owner confirmation.
- HISTORICAL (superseded by D-017): bounded, lazy, per-tenant pools; pooler mode not yet selected (Q-016). Current pilot mode is direct PostgreSQL connections, pool size 1 per tenant per process; transaction pooling is deferred.
- Tenant role lifecycle specified (design §5.5); contracts TI-CONN-04, 05, 06 added.
- Shared-role fallback prohibited.
- Capacity rule accepted as a constraint; measurement required before any real-data pilot.
- D-014 unchanged. Phase 1 unapproved. Gate NOT READY until the supervisor re-reviews the corrected commit.

## Current Review Entry (for commit 61aed53adfde65504c97177667a425f02e717ab2)
- Reviewer-stated gate: **NOT READY** (reviewer comment 5625838668 on PR #3; recorded as a COMMENT, not a formal REQUEST_CHANGES review).
- Open reviewer findings for this commit: H-05 (capacity assumption alignment with D-017), H-06 (stale Q-016 and Q-019 text, now labelled historical), M-06 (load-scenario order and L-10 dependency), M-07 (named responsibilities, now a readiness checklist with NOT ASSIGNED placeholders), M-08 (operational status, now updated with this entry).
- This entry does NOT approve Phase 1. Phase 2 has not started.

## Revision 8 Response to Review ID 5573172802 (NOT READY)
- H-01: credential-class analysis made equivalent (common scenarios K-L-1 and K-L-N; Option D no-token case explicit) — Q019 §4.4.
- H-02: Option D classified NOT SELECTION-READY with seven open points and owners — Q019 §6.3; criterion 1 of §6.1 not met for D.
- M-01: Option C capacity ESTIMATE — NOT MEASURED with assumptions and arithmetic — Q019 §6.2, PHASE1_REPORT §19.1.
- M-02: contract counts reconciled (120; groups and CI categories sum to 120) — PHASE1_REPORT §3, §19.2.
- Gate: NOT READY remains. Re-review of the new commit required. Phase 1 not approved.

## Owner Acceptance Recorded (2026-10-17)
- The separation of design-selection criteria and pilot-validation criteria (Q019 evaluation §6.1) is ACCEPTED by the Product Owner as D-015. Test execution belonging to later phases is not a precondition for design decisions or for starting those phases.
- This acceptance does NOT approve Phase 1, does NOT select a Q-019 mechanism, and does NOT change D-014.
- The reviewer must still re-review the new commit (1c36dc5) and record a verdict. The owner must still decide Q-019 and the capacity rule (§6.2).

## Revision 7 Response to the Re-Review (NOT READY, commit cc4b576)
- C-01 (deadlock): design-selection criteria separated from pilot-validation criteria (Q019 evaluation §6.1). Proposed; reviewer and owner to accept or reject.
- H-01 (credential classes): analysed separately for login, token, signing key and owner role (Q019 evaluation §4.4).
- H-02 (TI-ADV-02): same attacker assumption and object for every option; TI-ADV-04 and 05 added.
- M-01 (capacity fallback): rule defined in Q019 evaluation §6.2; measurement is a pilot criterion.

## Revision 6 Response to the Latest Review Instructions
- Q-019: technical evaluation of A, C and D against AM1 to AM5 provided (`Q019_MECHANISM_EVALUATION.md`). The mechanism is NOT selected; the recommendation is for independent review and owner decision.
- Test contracts: result vocabulary added (PASS, FAIL, KNOWN-RESIDUAL, BLOCKED, NOT-RUN, SPEC-ONLY). TI-ADV-01 and 02 state expected results per option. Under Option A the result is KNOWN-RESIDUAL, never PASS.
- Security docs: §1.3 precedes §1.4; claims ledger assigns one status per claim; no document states RLS alone isolates tenants.
- Status alignment: OPEN_QUESTIONS, DECISION_LOG, PROJECT_STATE, ROADMAP and PHASE1_REPORT describe the same state.

## Owner Decisions Applied
- Q-015: RESOLVED — Option A (D-013): read-only, audited platform-admin access; no BYPASSRLS role; no platform writes in MVP.
- Q-019 (historical, 2026-10-15 state): D-014 recorded the strengthening direction and the real-data pilot gate. Mechanism direction was later decided by D-016 (Option C preferred, subject to design review); D-014 does not select a mechanism.
- Pilot rule (D-014): no real student data until independent security review, required security tests passing, blocking findings fixed, and written owner approval.

## Reviewer Findings and Response

| ID | Finding | Response |
|---|---|---|
| C-01 | T4 combined three threats; Option C claim overstated | Decomposed into T4a, T4b, T4c (design §1.2, §1.4); Option C limits stated (§2.4); claims ledger split (§2.5); TI-ADV-01 to 03 added. Mechanism still OPEN, so C-01 is addressed in documentation but NOT closed as a decision |
| H-01 | Endpoint inventory contradiction | Clarified: endpoint inventory is a Phase 2 and Phase 4 deliverable; not a Phase 1 approval criterion; no endpoint coverage claimed |
| H-02 | Option C claim must match its limits | Addressed in design §1.4 and §2.4 |
| M-01 | Q-007 gate | Reviewer confirmed: TI-API-09 blocks Phase 23 closure, not Phase 1 approval, provided parent access is not implemented in Phase 1. Recorded here. Q-007 product question remains OPEN |
| M-02 | D-001 to D-006 status | Corrected: D-004 Accepted (2026-10-12); D-001, D-002, D-003, D-005 Proposed; D-006 Proposed, requires Phase 2 confirmation |
| M-03 | PROJECT_STATE vs PR status | PROJECT_STATE updated: design submitted for review; not authorized or approved |

## Scope Under Review
- `docs/phase1/TENANT_ISOLATION_DESIGN.md`
- `docs/phase1/AUTHORIZATION_CONTRACT.md`
- `docs/phase1/TENANT_ISOLATION_TEST_CONTRACTS.md` (123 contracts: 105 PR; 4 ENV:pooler; 1 ENV:worker; 2 ENV:security-review; 1 BLOCKED:Q-007; 5 BLOCKED:implementation; 5 SPEC-ONLY). Specified 123; implemented 0; executed 0; passing 0.
- `docs/phase1/Q019_MECHANISM_EVALUATION.md` (new; technical evaluation, not a decision)
- `docs/phase1/TENANT_PATH_INVENTORY.md` (33 paths: 30 mapped, 3 blocked, 0 unmapped)
- `docs/phase1/PHASE1_REPORT.md`
- `OPEN_QUESTIONS.md`, `DECISION_LOG.md` (D-013, D-014), `PROJECT_STATE.md`

## Explicitly Out of Review Scope
- No code, migration, role, policy, grant, or infrastructure exists or was created.
- No test has been executed. All contracts are specifications.
- No CI status is claimed. The reviewer found no CI status in the information reviewed; absence of status is not success.
- No runtime, production, or T4 security is claimed.
- D-009 unchanged.
- Phase 2 not started and not authorized.

## Items Blocking Approval
- Q-019: direction decided (D-016, Option C preferred, subject to design review). Design review of this document is the gate (a) item. Implementation evidence is gate (b); real-data pilot is gate (c) (D-014).
- Reviewer re-review of the commit that is actually pushed.

## Items Not Blocking Phase 1 Design Approval
- Endpoint-level inventory (Phase 2 and Phase 4).
- Q-007 product decision (gate already confirmed by the reviewer).
- Q-014, Q-016, Q-017, Q-018 (owning phases).
- Process isolation for T4b (Phase 3 and Phase 26).

## Supervisor Verdict
**Reviewer-stated (PR #3): NOT READY.** Final verdict: **[PENDING — reviewer re-review of the pushed commit]**

Allowed values: `NOT READY` / `CONDITIONAL PASS` / `APPROVED`

## Product Owner Acceptance
**Q-015: DECIDED (D-013). Q-019: strengthening direction (D-014) and mechanism direction (D-016, Option C preferred, subject to design review); Option D not selected. Phase 1 acceptance: [PENDING].**

## Final Gate Status
**PENDING.** No approval is recorded. Phase 2 is not authorized.

## Finalization Procedure
1. The developer pushes the revision and states its commit hash.
2. The reviewer re-reviews that commit and records a verdict.
3. If the verdict is not `APPROVED`, the listed fixes are made and this section is updated again.
4. If `APPROVED`, the owner records acceptance (Q-019 direction is already recorded in D-016); then a separate commit replaces this section with a dated final entry.
5. The independent reviewer records APPROVED only when the gate criteria are satisfied; the Product Owner retains PR-merge and next-phase authorization.


---

# SUPERVISOR REVIEW ADDENDUM — Mobile Contact Change Design (2026-11-09)

## Scope
Reviewed the current Control Plane initial-claim and HMAC-rotation drafts and added `docs/phase2/control_plane/CONTACT_CHANGE_REVERIFICATION_CONTRACT.md`.

## Finding — HIGH (still open)
Initial identity admission and HMAC rotation have database-side draft functions, but no operation changes the mobile contact for an existing student. Without a separately specified path, the product cannot safely handle a legitimate contact update while preserving global mobile+grade uniqueness, active/retiring HMAC alias coverage, ciphertext consistency, idempotency and ownership fencing.

## Design contract delivered
The new contract requires:
- step-up authentication and verified possession of the proposed contact;
- one-time proof bound to exact student, Workspace, ownership generation, purpose and contact fingerprint;
- one active encryption key and aliases for every active/retiring HMAC version;
- atomic updates of all contact-index and claim-alias rows, with uniqueness conflict rollback;
- serialization against rotation through the identity gate and against transfer through the student ownership row;
- append-only command/audit evidence and transactional outbox;
- no plaintext mobile, OTP or key material in DB, source control, logs or events.

## Explicit limitations
This is a design-only deliverable. No SQL implementation, trusted proof verifier, API, service identity or executable contact-change tests exist. Account recovery without the current contact, guardian-age/authority requirements, notification disclosure and numeric retention periods remain open; no policy was inferred. The existing initial-admission CI does not test this new contract.

## Gate impact
This addendum does not close the HIGH finding. Control Plane identity readiness remains **NOT READY**. D-014 synthetic-only restriction remains in force; no real data or production operation is authorized.


---

# SUPERVISOR REVIEW ADDENDUM — Transfer Approval Identity & Authority (2026-11-09)

## Scope
Reviewed Control Plane transfer approval schema and ownership-switch function. Added `docs/phase2/control_plane/TRANSFER_APPROVAL_IDENTITY_AUTHORITY_CONTRACT.md`.

## HIGH findings
1. **Approval authenticity is not enforced by SQL:** `switch_student_ownership` currently checks that three approval kinds exist, that references are non-empty, and that approvals are not expired/revoked. It does not cryptographically verify issuer, audience, signature, nonce, authenticated subject or exact authority. The function header itself delegates caller authorization to a later identity layer. A trusted verifier/service boundary and narrowly scoped recording command are required.
2. **Approval event model cannot support safe re-approval:** `transfer_approvals UNIQUE(case_id, approval_kind)` plus mutable `revoked_at` prevents recording a replacement approval after revocation while preserving the old evidence. Use append-only approval and revocation events or a versioned equivalent; switch must select one current valid event per kind.
3. **Cutover TOCTOU risk needs explicit serialization:** authority/assignment/guardian relationship may be revoked after initial approval. The case-level switch and revocation commands must serialize and revalidate authority at cutover.

## Contract delivered
The new contract fixes the required trust boundary and exact role semantics: verified per-child guardian authority, exact source counselor assignment plus explicit fee-received attestation, and destination representative permission. It prohibits Platform Admin substitution and keeps Q-007/legal and conflict-of-interest policy unresolved rather than guessing.

## Gate impact
No runtime verifier, approval API, revised schema or executable regression tests were implemented in this documentation step. The HIGH findings remain open. Phase 2 Gate remains **NOT READY**; D-014 synthetic-only restriction remains in force.


---

# SUPERVISOR REVIEW ADDENDUM — Cross-Workspace Transfer Saga (2026-11-09)

## Scope
Added `docs/phase2/transfer/CROSS_WORKSPACE_TRANSFER_SAGA_CONTRACT.md` after reviewing the existing transfer workflow contract and Control Plane switch/outbox/inbox drafts.

## HIGH finding — distributed transfer remains design-only
The Control Plane switch is one local transaction and writes an outbox row, but there is no verified publisher/consumer runtime, source write-freeze/drain controller, final-snapshot service, destination staging importer, durable Saga orchestrator or reconciliation worker. The presence of outbox/inbox tables does not implement delivery or crash recovery.

## Design refinement delivered
The new contract specifies at-least-once delivery with lease-fenced publishers, idempotent inbox/projection transactions, exact case/student/Workspace/generation event binding, source-side transactional freeze barriers, drain-before-snapshot, isolated destination staging, cutover revalidation and forward-only post-switch recovery. It explicitly rejects cross-database atomicity claims and source fallback after cutover.

## Gate impact
No runtime worker or executable distributed failure-injection test was implemented. Numeric operational thresholds remain unselected. The HIGH finding remains open and Phase 2 Gate remains **NOT READY**. D-014 synthetic-only restriction remains in force.


---

# SUPERVISOR REVIEW ADDENDUM — Workspace Domain Schema Completeness (2026-11-09)

## Scope
Inspected the actual `workspace_schema_draft.sql` table/constraint definitions and companion schema test inventory. Added `docs/phase2/workspace/WORKSPACE_DOMAIN_SCHEMA_REVIEW.md` with reproducible file-level findings and remediation order.

## Findings
### HIGH
- WS-DOM-01: assessment attempt counters, response rows, total question count and stored score are not reconciled; inconsistent results can be persisted.
- WS-DOM-02: membership role exists both as scalar `workspace_memberships.role_key` and as `membership_roles`, with no synchronization constraint; authorization has competing sources of truth.
- WS-DOM-03: guardian relationship/permission records lack sufficient append-only grant/revocation evidence and authenticated authority proof; Q-007 legal matrix remains open.

### MEDIUM
- WS-DOM-04..09: assessment version/per-subject result/custom error taxonomy; curriculum subtopics and normalized planning inputs/PlanItem; activity taxonomy; class participation/recurrence; final-slot capacity races and credit purchase/refund/renewal; file scan and notification generation/recipient lifecycle remain incomplete.

## Gate impact
The current Workspace schema is a useful skeleton but cannot be called a complete domain model. No SQL changes or executable tests were made in this review step. Phase 2 remains **NOT READY**; D-014 synthetic-only restriction remains in force.


---

# SUPERVISOR REVIEW ADDENDUM — Operational Resilience & Backup (2026-11-09)

## Scope
Added `docs/phase2/operations/OPERATIONAL_RESILIENCE_BACKUP_RECOVERY_CONTRACT.md` to translate OQ-D Option A and D-023 into provider-neutral acceptance criteria.

## HIGH finding — no operational evidence
Independent backup custody, restore drills, primary fencing, failover, split-brain prevention, pool/credential eviction and measured capacity remain unimplemented/unverified. A primary/replica pair is not a backup; same-account backups do not satisfy the independent backup target.

## Design delivered
The contract defines failure domains, single-writer/fencing rules, restore quarantine and authoritative ownership reconciliation, encryption-key recovery, isolated restore drills, load/connection measurements and 16 environment-level acceptance criteria. It does not choose unapproved RPO/RTO, replication mode, retention periods, failover automation, provider or capacity values.

## Gate impact
No infrastructure, operational drill or environment evidence was created. Phase 2 remains **NOT READY**; D-014 synthetic-only restriction remains in force.


## Workspace capacity concurrency follow-up (2026-11-09)

Added `workspace_capacity_last_slot_race.sh` and wired it into the PostgreSQL 16 workflow. The test uses two distinct enrollments and sufficient wallet balance so the losing transaction must fail on capacity rather than credit exhaustion. Expected invariant: one active enrollment, one debit, one capacity reservation, one command and one audit event; losing attempt fully rolls back. This is implemented in the branch but is **not yet marked PASS** until a fresh CI run on the exact updated head succeeds.


---

# SUPERVISOR REVIEW ADDENDUM — Phase 2 Exit Criteria Baseline (2026-11-09)

Added `docs/phase2/PHASE2_EXIT_CRITERIA.md` as the single Phase 2 exit/evidence matrix. It distinguishes design/schema completion from later runtime/production implementation gates, enumerates current HIGH/MEDIUM blockers, keeps PO/legal decisions explicit, and defines the exact-SHA CI, PR reconciliation and independent-review conditions for a final gate. This does not change the gate: **NOT READY**.


---

# SUPERVISOR REVIEW ADDENDUM — Open Decision Register (2026-11-09)

Added `docs/phase2/PHASE2_OPEN_DECISIONS.md` to consolidate unresolved Product Owner and specialist inputs without inventing policy. It distinguishes business/legal choices from technical closure work and recommends a sequencing order. Q-007, Q-020/OQ-F2, OQ-D/OQ-E, approval conflict policy, recovery path, assessment semantics, activity taxonomy, credit lifecycle, capacity, notifications and file-provider parameters remain open. No new decision is made; Gate remains **NOT READY**.


---

# SUPERVISOR REVIEW ADDENDUM — Membership Role Source (2026-11-09)

## Change reviewed
The Workspace schema draft now removes scalar `workspace_memberships.role_key`; `membership_roles` is the sole role-assignment relation. The schema test suite adds `WS-ROLE-SOURCE-01` to assert that the scalar column is absent and the canonical relation exists. All known synthetic fixture inserts were updated.

## Finding status
WS-DOM-02 is **PARTIALLY ADDRESSED**: competing role sources are removed in the draft schema. Append-only grant/revocation event history, authenticated actor attribution and direct-DML denial tests remain open. Do not mark role lifecycle auditability complete. Fresh CI on the exact latest tree is pending.


---

# SUPERVISOR REVIEW ADDENDUM — Educational Domain Contracts (2026-11-09)

Added three design contracts: `ASSESSMENT_DOMAIN_CONTRACT.md`, `DETERMINISTIC_PLANNING_DOMAIN_CONTRACT.md` and `CURRICULUM_DOMAIN_CONTRACT.md`. They specify immutable assessment versions and response/score integrity, normalized planning inputs/PlanItems with deterministic replay, and complete curriculum hierarchy with Book/Edition/Subtopic and ownership/versioning. The current Workspace SQL skeleton remains incomplete and these documents do not close WS-DOM-01/04/05/06/07. No executable test or implementation is claimed. Gate remains **NOT READY**.


---

# SUPERVISOR REVIEW ADDENDUM — Activity, Credit & Capacity Lifecycle (2026-11-09)

Added three Workspace domain contracts: `ACTIVITY_CLASS_DOMAIN_CONTRACT.md`, `STUDENT_CREDIT_COMMERCIAL_LIFECYCLE_CONTRACT.md` and `CAPACITY_LIFECYCLE_CONTRACT.md`. They define typed Activity/Class/Assignment links, the separation of fiat billing from CRD wallet ledger, and capacity reservation/archive/reactivation/transfer boundaries. They deliberately leave refund, suspension, class-scope and numeric capacity policies unresolved. The current SQL skeleton and tests do not yet implement these lifecycles. Phase 2 remains **NOT READY**.


---

# SUPERVISOR REVIEW ADDENDUM — Workspace Authorization-Table Privileges (2026-11-09)

## Finding — HIGH: runtime authorization-table mutation
The prior Workspace provisioning draft granted the general runtime role INSERT/UPDATE on membership, role, permission, branch, counselor assignment and guardian relationship/permission tables. A compromised runtime could self-assign a role, alter a responsible counselor assignment or grant guardian scope. This violates least privilege and undermines object-level authorization.

## Remediation committed
- Runtime now receives SELECT only on workspace_memberships, membership_roles, membership_permissions, branches, counselor_assignments, student_guardian_links and guardian_permissions.
- Activation function owner also has read-only access to those authorization tables; it cannot mutate them.
- Activation function owner grants were narrowed to required SELECT/INSERT and column-level UPDATE for enrollment state/start time, capacity counters and lock-only columns. Immutable wallet/ledger/command triggers prevent actual writes through lock-only privileges.
- Catalog tests now assert runtime/function-owner write denial and required read/column grants. A wallet immutability regression test was added.

## Remaining gap
A dedicated audited authorization-management command/function owner and append-only role/permission/guardian grant-revocation event model are not yet implemented. Authorization mutations are intentionally fail-closed/unavailable to runtime until that path exists. These changes are in the latest branch tree but have not yet been covered by a fresh CI run.

## Gate impact
This addresses the excessive runtime DML grant in the draft but does not establish API authorization or complete authorization lifecycle. HIGH finding remains partially open pending exact-SHA CI and audited management workflow. Phase 2 remains **NOT READY**.


---

# SUPERVISOR REVIEW ADDENDUM — Transfer Approval Identity & Authority (2026-11-10)

## Scope
Added `docs/phase2/transfer/TRANSFER_APPROVAL_IDENTITY_AUTHORITY_CONTRACT.md` and cross-linked it from the transfer workflow and Control Plane README.

## HIGH finding confirmed in current SQL
`transfer_approvals` stores `approver_ref`, `authn_event_ref`, and `authority_snapshot`, but these are text/JSON references. `switch_student_ownership` currently counts three distinct approval kinds with non-empty reference strings and validity timestamps. This does not cryptographically authenticate the issuer/subject, prove the principal's current authority, bind the approval payload to the exact student/source/destination/generation, or revalidate changed authority at cutover. A caller-supplied or forged non-empty string could satisfy the current database predicate if it reaches the privileged workflow boundary.

## Required target
Trusted issuer/audience-pinned assertion or equivalent opaque proof verification; exact-case/student/direction/generation/payload binding; single-use nonce; append-only approval and revocation events; authority validation at approval and immediately before cutover; guardian legal-authority matrix gated by Q-007; negative, replay, revocation-race and stale-assignment tests.

## Gate impact
The contract is design-only. No verifier, schema migration, API integration or executable approval-authority tests were implemented in this change. Existing transfer SQL tests do not close this finding. Transfer authority remains **NOT READY**. Synthetic-only D-014 remains mandatory.


---

# SUPERVISOR REVIEW ADDENDUM — Cross-Workspace Transfer Saga (2026-11-10)

## Scope
Added `docs/phase2/transfer/TRANSFER_SAGA_OUTBOX_INBOX_RECOVERY_CONTRACT.md` and cross-linked it from the transfer workflow and Control Plane README.

## HIGH finding — distributed transfer remains unimplemented
The current Control Plane switch is a single-database transaction. It does not perform source-side mutation freeze/drain, a consistent final snapshot, destination quarantine/staging and integrity validation, durable Workspace inbox projection updates, retry/reconciliation, or crash recovery across separate databases. A CP outbox row alone is not proof of end-to-end delivery or projection correctness.

## Contract delivered
Defined stable event/command identity, generation fencing, source write barrier, snapshot manifest, destination staging receipts, CP cutover revalidation, transactional outbox and idempotent inbox, at-least-once delivery, dead-letter/manual intervention, deterministic forward-only recovery, completion predicates, observability and fault-injection test requirements. No numeric timeout/SLO/retention values were invented.

## Gate impact
Design contract only; no distributed worker, Workspace freeze controller, snapshot/staging service, inbox consumer, chaos tests or production topology was implemented. This HIGH finding remains open. Phase 2 remains **NOT READY** and D-014 synthetic-only remains in force.


---

# SUPERVISOR REVIEW ADDENDUM — Workspace Governance Event Model (2026-11-10)

## Scope
Reviewed `workspace_schema_draft.sql`, `WORKSPACE_DOMAIN_SCHEMA_REVIEW.md` and the Workspace authorization/domain contracts. Added `WORKSPACE_GOVERNANCE_EVENT_CONTRACT.md` and cross-linked it from the Workspace database design and schema review.

## Findings
- WS-DOM-02: removal of scalar `workspace_memberships.role_key` establishes `membership_roles` as the single role projection. This is partial remediation only. Append-only grant/revoke events, authenticated actor/authentication evidence, narrow command functions and direct-DML denial tests remain absent.
- WS-DOM-03: guardian relationship and permission projections remain mutable records. They lack sufficient append-only grant/revoke history and trusted legal-authority revalidation. Q-007 remains open and no Iranian age/custody rules are inferred.

## Contract delivered
Specified event-sourced grant/revoke evidence, projection consistency, actor/evidence provenance, scoped authority, idempotency, event sequence concurrency, suspension/end behavior and fail-closed guardian permission checks. No legal policy values were invented.

## Gate impact
Design-only. No event DDL, command functions, API enforcement or executable governance tests were added. WS-DOM-02 and WS-DOM-03 remain HIGH and open. Phase 2 remains **NOT READY**. D-014 synthetic-only remains mandatory.


---

# SUPERVISOR REVIEW ADDENDUM — Transactional Workspace Governance Projections (2026-11-10)

## Scope
Extended the append-only Workspace governance event function to atomically materialize membership role, permission and membership lifecycle projections. Added a dedicated per-Workspace non-login governance owner and synthetic tests.

## Passed in the draft design
- Role grant/revoke and permission grant/scope-change/revoke are applied in the same transaction as their immutable event.
- Membership suspension/end removes current role and permission projections.
- Same-intent idempotent replay returns the original event without repeating effects, including after the original actor is later suspended; mismatched replay intent rejects.
- Guardian projection commands fail closed pending Q-007/legal verification.
- The materializer owner is separated from activation function owner; service roles receive no execute/event-ledger access.

## Remaining findings
- HIGH: No cryptographic/issuer/subject/scope validation for authn/authority references; these are references, not proof.
- HIGH: No role-grantability matrix, self-grant/privilege-escalation prevention policy, or trusted authorization service/API adapter.
- HIGH: Guardian legal authority and permission projection remain unresolved (Q-007); guardian events are intentionally unsupported.
- HIGH: No concurrent authorization-read vs revoke linearization/freshness test at the API/service boundary.

## Verification status
CI #474 passed the previous event-ledger-only commit. The projection materializer, dedicated owner provisioning and expanded tests are newer changes; fresh CI is pending. Do not mark them passed until the current branch head completes all workflow steps.

## Recommendation
Treat this as partial remediation only. Do not grant application execute or begin Phase 3. Phase 2 remains **NOT READY**; D-014 synthetic-only remains mandatory.


## Verification update — CI #519 (2026-11-10)

Latest branch commit tested: `d45753924513f9920f714b966361b9697e8264d5`. GitHub Actions run #519 passed all 13 steps. The governance event/projection test step and per-Workspace role boundary step both passed, as did the complete Control Plane, activation, concurrency and capacity suites.

The SQL draft now enforces locked membership state transitions and rejects grants/scope changes for inactive targets. Reactivation does not resurrect old grants. A dedicated governance owner is isolated from the activation function owner; service roles cannot execute the materializer.

**Independent review conclusion:** partial remediation verified at the PostgreSQL draft/test level. The trusted authorization service, cryptographic assertion validation, grantability/anti-escalation policy, API object-level authorization, guardian legal policy and concurrency at the service boundary remain HIGH. Phase 2 remains **NOT READY**; do not start Phase 3.


---

# SUPERVISOR REVIEW ADDENDUM — Trusted Governance Authorization Assertion Contract (2026-11-10)

## Scope
Added `docs/phase2/workspace/WORKSPACE_GOVERNANCE_AUTHORIZATION_ASSERTION_CONTRACT.md` to define the trusted verifier/adapter boundary before membership role/permission commands can be exposed to an application.

## Review
The contract requires a signed, versioned assertion bound to exact issuer, audience/Workspace, actor and active membership, authentication event/assurance, action, target, role/permission, canonical scope digest, authority basis, policy version, payload digest, nonce and bounded validity. It defines a single-use verification receipt and atomic consume + event + projection boundary. It explicitly prohibits runtime execute and leaves signature algorithm/key lifecycle to Platform Security rather than guessing.

## Product Owner decision — CLOSED (2026-11-10)
The Product Owner accepted the MVP role grantability matrix in `docs/phase2/workspace/PO_DECISION_ROLE_GRANTABILITY_MATRIX_2026-11-10.md`: Organization Manager may invite/activate/revoke counselors only within its own Workspace; Counselor cannot delegate; Branch Manager is operational-only within assigned Branch; other staff are operational-only and cannot delegate; Platform Admin is limited to narrow Governance operations, including Organization Manager appointment approval, without general Workspace write or student-data access. Deny-by-default, no self-grant, no privilege escalation, strict scope and revocation freshness are mandatory. This closes the policy decision, not implementation.

## Gate impact
Contract only; no verifier, proof schema, adapter, credential, API or tests implemented. Q-007 guardian policy remains open. WS-DOM-02/03 remain HIGH; Phase 2 remains **NOT READY**.

## Implementation agent self-assessment — Issue #13 corrective patch (NOT a supervisor review)
- Changes: see CHANGELOG and receipts/README.md.
- Local runs: see TEST_PLAN.md (author-executed; not independently reproduced).
- Known limitations: production verifier and cryptographic policy deferred (PS-1..PS-8); revocation freshness not implemented; duplicate-key rejection must occur at ingress; CI for this commit not yet observed.
- Independent review: PENDING. This section records no supervisor approval.


---

# SUPERVISOR REVIEW ADDENDUM — PHASE 2 RECONCILIATION (2026-12-03)

The current independent review is recorded in [docs/phase2/SUPERVISOR_REVIEW_2026-12-03.md](docs/phase2/SUPERVISOR_REVIEW_2026-12-03.md).

**Gate: NOT READY.** A CRITICAL lifecycle-command actor-authorization gap was found: the shared runtime role can execute SECURITY DEFINER archive/reactivation functions that trust caller-supplied actor membership IDs without binding them to a verified principal or the target student's responsible-counselor scope. Immediate containment and full remediation are required before runtime use.

G-16 remains Revision 3 and NOT APPROVED. Ownership-generation proof, Read Fencing, LE-1/LE-2/LE-3 lock-order remediation and WS-AUTHZ-RACE-01 remain open. The Review Series data model and duplicate-generation invariant are Phase 2 requirements. Alembic is classified as a mandatory first task / entry gate for Phase 3.

GitHub evidence: PR #14 head bcb2019383f662ef871ccf124584d37f6946cdc4 passed Actions run 45033036753 (#702); the reviewed Workspace SQL blobs are identical on the G-16 branch. This does not close the new actor-authorization finding because the suite lacks impersonation and cross-counselor negative tests. G-16 head 909b76c209b007eadcefa82d221e426befefe265 has no workflow run/status. main remains unchanged; PR #12/#14 remain unmerged. D-014 synthetic-only; Phase 3 not authorized.


## Supervisor follow-up — lifecycle containment implementation (2026-12-03)

On this branch, runtime/application EXECUTE on archive_student_enrollment and reactivate_student_enrollment has been revoked; only the dedicated NOLOGIN synth_exec identity receives EXECUTE. Archive, credit, Inbox and transfer-freeze tests now use the synthetic identity for lifecycle assertions and include runtime-denial checks. A catalog-level test checks NOLOGIN and that runtime/worker/exporter cannot assume the synthetic role or execute either function.

The first run after the role change, Actions #709 on 91a0cd1, failed at step 10 / INB-16 because the Inbox test still called archive as runtime. The Inbox and transfer-freeze callers were corrected afterward. No exact-head run has been observed for containment commit 116b30e6918f0d82128db813defb16ca3a7f8b8e or later documentation-only commits. **Containment is implemented but not CI-verified.** Do not merge or deploy it until exact-head PostgreSQL 16 CI is green and effective grants are independently checked. Full principal equality and object-level authorization remain open; runtime access must not be restored until those are implemented.


## Supervisor follow-up — G-15/G-17 Product Owner decisions recorded (2026-12-03)

- G-15 Review Series decisions are recorded in docs/phase2/PO_DECISION_G15_REVIEW_SERIES_2026-12-03.md and DECISION_LOG.md. Approved semantics are now reflected in REVIEW_DOMAIN_G15_PROPOSAL.md; schema and duplicate-generation implementation remain Phase 2 blockers.
- G-17 Option A approval from 2026-11-22 is recorded in docs/phase2/PO_DECISION_G17_PROGRESS_RISK_BOUNDARY_2026-12-03.md. Phase 2 typed Progress facts are required; Phase 16 owns formulas and the Risk Engine. Mastery scale and manual risk observation permission remain open; Risk Assessment writes stay fail-closed.
- These records resolve only the named Product Owner decisions. They do not close implementation findings or change the Phase 2 NOT READY / Phase 3 NOT AUTHORIZED gate.


---

# SUPERVISOR REVIEW ADDENDUM — G17 Five-Family RLS Regression Review (2026-12-15)

## Scope reviewed

Reviewed the current implementation branch head `4702dff469b535b0b5f49b3a6c9c54574b01930b`, the five-family synthetic isolation fixtures/assertions, the role privilege test harness, the G-17 unresolved register, the G-16 design status, the G-26 migration acceptance contract, the RF-01 Platform Security decision matrix, and the lifecycle trusted-command decision brief.

## Passed — bounded synthetic evidence

- Direct SELECT isolation assertions cover all five Progress source families: `study_sessions`, `test_attempts`, `exam_results`, `reviews`, and `class_session_participants`. The test establishes verified synthetic counselor A/B principals and checks own-row visibility plus reciprocal cross-counselor hiding.
- The no-principal case asserts no rows are visible in those five families.
- Application-role table/column DML privilege checks cover the four newly added source families. The StudySession test-only grant is confined to the disposable isolation harness and is not part of normal role bootstrap.
- The Test Definition Version fixture follows its actual guarded lifecycle: create draft, insert the complete ordered question set, then publish. The fixture does not bypass the publication guard.
- Exact code/test commit `4507d3e3c811cfd0bf9e359856043b926f52214d` passed Actions run #1376 / ID `49328381770`, 34/34 steps.
- Documentation reconciliation commit `4702dff469b535b0b5f49b3a6c9c54574b01930b` passed exact-head Actions run #1377 / ID `49329944755`, 34/34 steps.

## Findings — still open

### CRITICAL

- **RF-01 — OPEN / BLOCKING:** the PO selected online authoritative Control Plane ownership checks, but Platform Security has not approved the serialization, exact-read proof binding, full read mediation, outage/failover behavior, or deterministic cutover/read race evidence. Synthetic RLS tests do not establish this property.
- **LIFECYCLE-ACTOR-01 — OPEN / BLOCKING:** production trusted actor binding and responsible-counselor object authorization are not established. Lifecycle command execution remains synthetic-only; no caller-supplied actor identifier may be treated as proof.
- **WS-ISO-01 production verifier — OPEN / BLOCKING:** test-only HMAC/principal establishment does not approve production algorithm, issuer registry, key lifecycle, transport identity, revocation freshness or deployment separation.

### HIGH

- **RUNTIME-WRITE-01 — OPEN:** the 11-table fail-closed overlay and selected PlanVersion/notification/preference/file/mastery/lifecycle write restrictions have evidence, but the remaining table/column authority matrix is not fully approved or implemented. The catalog diagnostics are not a substitute for per-operation actor contracts.
- **G17-H04 — OPEN:** immutable Assignment/Activity lifecycle event ledger and atomic verified-principal command path remain absent.
- **G-26 / WS-MIG-01 — OPEN, mandatory Phase 3 entry gate:** repository tree has no Alembic configuration or revision chain. SQL draft load order and migration fixtures are not a migration system. Clean install, supported-baseline upgrade, concurrency serialization, interruption/recovery, role separation, RLS/grant preservation and lock-impact evidence remain absent.
- **G-16 — DESIGN ONLY / NOT APPROVED:** the current design remains separate from the implementation branch and depends on unresolved Platform Security, transfer, configuration and ownership-generation controls. No SQL, API, migration or runtime write path is approved.

### MEDIUM

- **G17-M01 — OPEN:** source actor/provenance is not complete across all five source families. Unknown actor must remain NULL; no inferred actor or backfill is acceptable.
- **M-05 / M-06:** duplicate raw JSON key rejection and shared SQL/Python canonicalization vectors remain technical debt unless separately closed by evidence.

## Independent architecture assessment

The new five-family assertions materially improve behavioral RLS coverage, but they prove only the tested PostgreSQL draft paths and synthetic principals. They do not prove API/service object authorization, production identity authenticity, views/functions/search/report/export/file/notification/worker read mediation, or ownership cutover serialization. The no-principal test is a useful fail-closed regression but is not a substitute for testing the full production connection and pool lifecycle.

The G-26 migration gap must not be hidden by treating CI SQL load order as a migration chain. Introducing migrations before the schema/security baseline and required owners are stable would create upgrade risk; however, G-26 must be completed before Phase 3 entry.

## Required changes / next work

1. Continue synthetic-only RUNTIME-WRITE-01 least-privilege review without changing unresolved business authority or enabling writes.
2. Add/retain executable negative privilege tests for each approved write freeze and verify effective grants after the complete role bootstrap, including inherited memberships, PUBLIC and column-level grants.
3. Keep G17-H04 event/command writes disabled until Platform Security approves the trusted command boundary and all unresolved G-17 policies remain fail-closed.
4. Obtain the RF-01 and lifecycle trusted-command design/approval packages from Platform Security; independently review before implementation.
5. Prepare G-26 migration implementation only after the schema baseline and role/security ownership are stable; require clean-install, upgrade, failure/recovery and lock-impact evidence.
6. Reconcile this review with the canonical unresolved register and project state only after exact-head CI.

## Recommendation

Continue Phase 2 remediation on the implementation branch only. Do not merge PR #15, do not modify `main`, do not enable production writes/keys/migrations or real student data, and do not start Phase 3.

## Gate Status

**Phase 2: NOT READY. Phase 3: NOT AUTHORIZED. D-014: synthetic-only.** Green exact-head CI confirms the scoped regression suite, not production readiness or Phase 2 approval.

---

# SUPERVISOR REVIEW ADDENDUM — RUNTIME-WRITE-01 & SECURITY DEFINER HARDENING (2026-12-15)

## Phase
Phase 2 — Database & Domain Model.

## Scope reviewed
Implementation branch `implementation/phase2-supervisor-remediation-2026-12-04`, current reviewed snapshot `7c37bf3c9a7c9ed1ca005a580c341bf1eb3970e1`; effective Runtime/Function Owner grants, Workspace role catalog diagnostics, SECURITY DEFINER routines, receipt-consume adapter boundary, SEC-10 test fixture scope, API/service implementation presence, command-authority mapping and G-26 migration contract.

## Summary
The latest work materially improves visibility into effective database privileges and closes the narrow `public` search_path hardening debt in the tested governance/receipt functions. It does not establish an approved Runtime write allowlist or command-level authorization. The repository has no executable backend/frontend/API service implementation to trace; database grants remain draft-schema capabilities without demonstrated API mediation.

## Passed — bounded synthetic evidence

- PUBLIC table/column write assertions passed exact-head run #1380; PUBLIC sequence USAGE/UPDATE assertion passed #1382.
- Workspace role/schema/database/sequence/SECURITY DEFINER diagnostic passed #1386, 34/34. Job logs showed expected Workspace login-to-group memberships without ADMIN OPTION; only Table Owner and Function Owner had CREATE on `public`; PUBLIC had no CREATE/CONNECT/CREATE/TEMPORARY in the test database; no public sequence privileges were emitted for enumerated Workspace roles.
- The diagnostic emitted exact effective EXECUTE for the three SECURITY DEFINER routines loaded in that harness. This is bounded to that fixture and does not enumerate every role/function in all schemas.
- Per-command candidate authority map added in `docs/phase2/RUNTIME_WRITE_01_COMMAND_AUTHORITY_MAP_2026-12-15.md`. All 18 table-level Runtime write surfaces and three column-level UPDATE fields are explicitly UNMAPPED / NOT APPROVED; no API route or service handler is claimed.
- SEC-10 was corrected to describe its actual isolated `receipt_test` fixture. It is an expected negative control without counselor RLS drafts, not an end-state claim about the separate counselor-RLS harness. The separate harness continues to show positive synthetic ISO-RLS/G17-RLS assertions.
- SECURITY DEFINER search paths and helper resolution were hardened: `append_workspace_governance_event`, `consume_governance_receipt_and_apply`, `receipt_canonical_text_v1`, and `receipt_payload_digest_v1` use `pg_catalog,pg_temp`; custom helper references are schema-qualified.
- Exact-head Actions run #1398 / ID `49458459979` on commit `bdcf1818e4f11bdefdbc29f4cb8713021502b814` passed 34/34. Job logs explicitly show SEC-02c (no SECURITY DEFINER function carries `public` on search_path), SEC-07b (receipt consume exact NOLOGIN definer, adapter-only EXECUTE, no adapter table access, verifier INSERT-only), and RC-FRESH-01..04 success.
- The temporary SQL delimiter regression in commits tested by #1393–#1397 was traced to an incomplete dollar-quote opener in the canonical payload draft and fixed using named dollar-quote delimiters. Those failed CI runs are not represented as successful evidence; #1398 is the exact corrected-head success.
- PR #15 remains Open/Draft/Unmerged and still targets `supervisor/phase2-independent-review-2026-12-03`. No `main` change or merge occurred.

## Findings

### CRITICAL

- **RF-01 — OPEN / BLOCKING:** Platform Security still has not approved the online ownership/read-fencing protocol, proof binding, full mediation, outage/failover behavior or executable cutover/read race evidence.
- **LIFECYCLE-ACTOR-01 — OPEN / BLOCKING:** verified actor binding and responsible-counselor object authorization are not established. Lifecycle execution remains NOLOGIN synthetic-only.
- **WS-ISO-01 production verifier — OPEN / BLOCKING:** test-only key and synthetic assertions do not approve production algorithm, issuer/key lifecycle, transport identity, revocation freshness or deployment separation.

### HIGH

- **RUNTIME-WRITE-01 — OPEN:** 18 effective table-level Runtime write surfaces and three column-level UPDATE fields are observed. The SQL bootstrap's broad grant plus selective revokes is not an approved command allowlist. No API/service implementation exists in `backend/` or `frontend/`; those directories contain only `.gitkeep`. Each command still needs verified actor, object/tenant authorization, audit/provenance, atomicity/idempotency, concurrency tests and exact grant allowlisting. No grants were revoked or expanded in this review.
- **G17-H04 — OPEN:** immutable Assignment/Activity lifecycle event ledger and atomic verified-principal command path remain absent.
- **G-26 / WS-MIG-01 — OPEN, mandatory Phase 3 entry gate:** no migrations directory, Alembic configuration or revision chain exists. SQL load order is not a migration history. Clean-install, baseline-upgrade, concurrency serialization, interruption/recovery, role separation, RLS/grant preservation and lock-impact evidence remain absent.
- **G-16 — DESIGN ONLY / NOT APPROVED:** no SQL/API/migration/runtime write path is approved; trusted-principal, transfer/read-fencing and Platform Security dependencies remain unresolved.

### MEDIUM

- **Receipt + RLS combined fixture:** receipt consume/SEC-01..10 run in isolated `receipt_test`, while counselor RLS is exercised in a separate Workspace harness. The scope is now documented accurately; a future combined integration fixture would add evidence but is not claimed to exist.
- **G17-M01 — OPEN:** source actor/provenance remains incomplete; unknown actor stays NULL.
- **M-05 / M-06:** raw duplicate JSON-key rejection and shared SQL/Python canonicalization-vector source remain separate technical debt unless independently closed.

## Architecture / security assessment
The effective privilege diagnostic is materially better, and the receipt consume function now has a narrowly asserted adapter boundary. The remaining Runtime table grants still lack an implemented command surface. A database role's ability to INSERT/UPDATE is not equivalent to a legitimate counselor operation. RLS tests establish synthetic database row filtering for the covered tables and principal contexts; they do not prove production verifier authenticity, API-level IDOR protection, read mediation across every export/report/file/notification/worker path, or RF-01 ownership fencing.

The SECURITY DEFINER path correction removes a concrete hardening weakness in the tested routines, but it does not make Function Owner's DML safe by itself. Its write set and every other privileged identity still require their own exact authority contract.

## Required changes

1. Continue mapping each of the 18 Runtime table writes and three column updates to an implemented command, or keep it explicitly unapproved and fail-closed.
2. Build the complete privileged identity inventory, including receipt-consume definer, governance owner, migration/transfer owners, sequence grants and non-public schemas.
3. Do not expose Runtime writes for G-16/G-17 or lifecycle operations until verified principal, object scope and immutable event contracts are approved and tested.
4. Keep RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 production trust fail-closed pending Platform Security artifacts.
5. Complete G-26 migration implementation and clean-install/upgrade/recovery/lock-impact evidence before Phase 3 entry.
6. Re-run independent review on the exact final commit after pending Actions runs complete.

## Recommendation
Continue Phase 2 remediation on the existing implementation branch only. Do not merge PR #15, do not modify `main`, do not enable production writes/keys/migrations or real student data, and do not start Phase 3.

## Gate Status
**Phase 2: NOT READY. Phase 3: NOT AUTHORIZED. D-014: synthetic-only.** Exact-head green CI verifies only the tested synthetic scope, not production readiness or Phase 2 approval.


---

# SUPERVISOR REVIEW ADDENDUM — PRIVILEGED FUNCTION EXECUTION BOUNDARIES (2026-12-15)

## Phase
Phase 2 — Database & Domain Model / Workspace security hardening.

## Scope Reviewed
- SECURITY DEFINER inventory in Workspace SQL drafts.
- Transfer write-barrier predicate, ownership resolver, trigger execution identity and effective EXECUTE reachability.
- Destructive-disposition policy gate and its PUBLIC/application EXECUTE ACL.
- Role setup, RLS dependency, negative tests and exact-head PostgreSQL 16 CI.

## Summary
Two non-trigger SECURITY DEFINER helpers were reachable through PUBLIC EXECUTE and exposed protected state for arbitrary IDs. Both exposures have been remediated in the synthetic draft. The transfer write barrier was moved to a dedicated NOLOGIN definer identity so application roles can no longer invoke the status predicate directly while the trigger still evaluates every protected write.

## Passed
- `student_write_barrier()` is SECURITY DEFINER, owned by the dedicated `freeze_owner`, and pins `search_path=pg_catalog,pg_temp`.
- `assert_student_not_frozen(uuid)` is private to freeze_owner; `resolve_student_for_barrier(text,uuid)` is private to freeze_owner and function_owner, the latter being required by `iso_principal_may_reach`.
- Runtime cannot directly call the transfer-state assertion or ownership resolver (FRZ-05b/05c).
- Existing transfer-barrier behavioral tests continue to reject writes through the trigger, including writes from the Runtime role and SECURITY DEFINER commands.
- FRZ-ACL-01..03 passed: trigger owner/config, private helper ACLs, and no application-role membership path to freeze_owner.
- `assert_destructive_disposition_allowed(text,uuid,text)` is private to Function Owner; OPS-65 passed, including denial of direct application execution and indirect Function Owner assumption.
- Exact-head Actions #1410–#1418 passed, 34/34 each. #1416 log explicitly reports FRZ-ACL-01..03 PASS; #1417 log reports OPS-65 PASS; #1418 includes the no-indirect-owner-assumption check.

## Findings

### CRITICAL
- No new Critical defect remains open from this narrow remediation. This does not close RF-01, LIFECYCLE-ACTOR-01 or WS-ISO-01, which remain separate Critical blockers.

### HIGH
- **Transfer-state SECURITY DEFINER oracle — REMEDIATED IN TESTED SYNTHETIC DRAFT:** PUBLIC EXECUTE on `assert_student_not_frozen(uuid)` allowed an application role to probe arbitrary student IDs and distinguish transfer state/case/generation outside RLS. The trigger now executes under freeze_owner; the assertion and resolver are private. Production identity and deployment review remain open.
- **RUNTIME-WRITE-01 — OPEN:** the 18 table-level Runtime write surfaces and three column-level UPDATE fields remain UNMAPPED / NOT APPROVED. No backend/frontend API/service implementation exists to trace commands and actor authorization.

### MEDIUM
- **Retention/legal-hold SECURITY DEFINER oracle — REMEDIATED IN TESTED SYNTHETIC DRAFT:** PUBLIC EXECUTE on `assert_destructive_disposition_allowed` could reveal arbitrary entity existence, active legal hold and retention-policy state. No application command is authorized; PUBLIC execution is revoked and OPS-65 verifies the boundary.
- The full privileged-identity and SECURITY DEFINER inventory is not yet a production-wide audit. The added diagnostics cover synthetic Workspace fixtures and selected non-system schemas only.

## Architecture
The trigger now runs under a narrowly scoped, non-login owner. Its helper execution is limited to the two trusted owner paths that require it: transfer trigger enforcement and the RLS reachability predicate. This preserves the write barrier without exposing its SECURITY DEFINER status oracle to application roles.

## Database
No table DML grants were changed. The trigger's definer identity received SELECT only on the direct/indirect ownership-resolution tables, and explicit EXECUTE on the two private helpers. The retention gate has no PUBLIC or application EXECUTE.

## API
No executable API/service layer exists in this repository snapshot. Therefore this review does not establish command mediation, verified human actor binding or object-level API authorization.

## Security
The two function-execution exposures are closed only in the tested synthetic SQL draft. Production principal authenticity, Platform Security approval, key lifecycle, privileged deployment separation and the remaining RUNTIME-WRITE-01 authority map remain open.

## Testing
- Intermediate runs #1406–#1409 failed after PUBLIC was revoked but before the trigger itself was converted to SECURITY DEFINER. The log showed a real permission-denied path; no tests were weakened.
- The corrected trigger path passed #1410 onward.
- #1416: FRZ-ACL-01..03 PASS.
- #1417: OPS-65 PASS.
- #1418: 34/34 exact-head workflow PASS.

## Documentation
The exact-head results and the remaining evidence boundary are recorded in this addendum and the updated RUNTIME-WRITE-01 review document.

## Technical Debt
- RUNTIME-WRITE-01 command/API mediation remains absent.
- RF-01, LIFECYCLE-ACTOR-01, WS-ISO-01 production verifier, G17-H04, G-16 and G-26 remain open as recorded in PROJECT_STATE.md.
- The Phase 2 SQL remains a draft test harness, not a production migration or deployment.

## Required Changes
1. Keep the two helper ACL boundaries and the freeze-owner trigger identity under regression tests; do not re-open PUBLIC EXECUTE.
2. Complete the remaining per-command Runtime authority map with executable API/service paths before approving any grants.
3. Obtain Platform Security review of the production principal and privileged-owner trust boundary.
4. Keep Phase 3 blocked until all Critical/High gate findings and G-26 migration evidence are independently closed.

## Recommendation
Accept the two narrow function-ACL remediations within the synthetic draft scope. Do not treat them as production approval or as closure of RUNTIME-WRITE-01.

## Gate Status
**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**


---

# SUPERVISOR REVIEW ADDENDUM — PROGRAM TEMPLATE / STUDENT PLAN AUTHORITY (2026-12-17)

## Phase
Phase 2 — Database & Domain Model.

## Scope Reviewed
- `workspace_schema_draft.sql` ProgramTemplate, ProgramVersion, StudentPlan and StudentPlanVersion structures.
- `workspace_roles_setup_draft.sql` Runtime table and column grants.
- `workspace_role_privilege_tests.sql` and all 39 files in the Workspace test directory.
- Exact PR #15 head `46e674a54067637e74f2bf6950cfbbd2b2dd072d`; Actions run #1433.

## Summary
The schema contains basic template and plan version tables and a published-row mutation trigger. However, the authority contract is incomplete: Runtime retains broad UPDATE on ProgramTemplate and ProgramVersion; the StudentPlanVersion INSERT allowlist accepts caller-provided creator/approver membership IDs without demonstrated verified-principal binding; and there are no dedicated tests for template/plan lifecycle, ownership or actor provenance.

## Passed
- ProgramVersion and StudentPlanVersion carry per-parent version numbers with uniqueness constraints.
- Both version tables use the shared trigger to reject UPDATE/DELETE of rows whose OLD status is already published.
- Runtime UPDATE on StudentPlanVersion is narrowed to `status,published_at` in the base role bootstrap and tested for Runtime and Runtime-login.
- Per-Workspace database-local foreign keys provide a useful coarse boundary for local template/student references.
- Actions #1433 passed on exact reviewed head `46e674a54067637e74f2bf6950cfbbd2b2dd072d` (34/34 workflow steps).

## Findings

### CRITICAL
- No new Critical finding is introduced by this narrow schema review. RF-01 and LIFECYCLE-ACTOR-01 remain separate CRITICAL/OPEN/BLOCKING gate items.

### HIGH
- **PROGRAM-PLAN-AUTHORITY-01 — OPEN:** Runtime retains broad table-level UPDATE on `program_templates` and `program_versions`; Runtime INSERT on `student_plan_versions` includes caller-supplied creator/approver membership IDs without verified-principal binding evidence. No dedicated program/template/plan lifecycle or authority test file exists in the 39-file Workspace test directory.
- **RUNTIME-WRITE-01 — OPEN:** this is an additional per-command authority gap within the existing Runtime write inventory. No grant changes are approved by this review.

### MEDIUM
- Parent-level StudentPlan provenance/responsible-counselor lifecycle and the product distinction between Workspace-owned versus Platform reference templates are not fully represented or decided in the reviewed schema.

## Architecture
The per-Workspace database provides a coarse tenant partition, but not counselor-level authorization within a Workspace. Template source ownership and parent-plan authority must be explicit; creator/approver values must be derived by a trusted command boundary, not trusted as caller-supplied foreign keys.

## Database
The published-version trigger is useful but narrow: it rejects later mutation of already-published versions. It does not establish a trusted publication actor, state-transition authorization, version sequencing under concurrency, or immutable parent ownership. No schema or grant changes were made.

## API
No executable backend/service route is present to prove authenticated actor binding, responsible-counselor authorization, object-level checks or transaction coupling.

## Security
Do not accept `created_by_membership_id` or `approved_by_membership_id` as authoritative values from Runtime request input. RF-01 and LIFECYCLE-ACTOR-01 remain blockers to trusted protected reads and lifecycle commands.

## Testing
The 39-file Workspace test directory has no program/template/student-plan-specific test file. Add positive and negative tests for wrong counselor/student, revoked membership, wrong Workspace, forged creator/approver, publication races, replay, and direct-SQL privilege misuse.

## Documentation
Finding recorded in `docs/phase2/PROGRAM_PLAN_AUTHORITY_FINDING_2026-12-17.md`. This addendum is a supervisor assessment, not a Product Owner or Platform Security approval.

## Technical Debt
- Program/template and plan authority mapping is incomplete.
- Parent StudentPlan provenance and counselor-transfer visibility semantics need reconciliation.
- API/service mediation remains absent.
- RUNTIME-WRITE-01, RF-01 and LIFECYCLE-ACTOR-01 remain open.

## Required Changes
1. Define Platform versus Workspace template ownership and parent StudentPlan authority.
2. Bind creator/approver to a verified principal inside a trusted command.
3. Narrow Runtime grants for template/version tables only after approved command contracts exist.
4. Add dedicated PostgreSQL negative and concurrency tests.
5. Keep all writes synthetic-only; obtain Platform Security review before enabling trusted commands.

## Recommendation
Continue Phase 2 remediation on the existing PR branch only. Do not merge, change `main`, enable production writes/keys/migrations or use real student data.

## Gate Status
**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**


## Scope clarification — PROGRAM-PLAN-AUTHORITY-01

D-012 / Q-013 already settle the MVP product scope: ProgramTemplate and ProgramVersion are tenant/Workspace-owned only; Platform/shared templates are outside MVP. No new PO choice is requested. The open technical issue is enforcement/testing of Workspace-local isolation and member write authority, together with StudentPlan responsible-counselor and trusted creator/approver provenance. This supersedes any sentence above that could imply the template source scope is undecided.


---

## CI #1442 failure and documentation repair (2026-12-17)

Actions #1442 on exact head `dca15c9b14f028f7a801b512588cc6351f1bf58d` failed only at the unresolved-register consistency check. The checker reported (1) the new JSON item had an empty `options` array, which its schema treats as missing, and (2) no corresponding row existed in the Markdown classification table. The preceding PostgreSQL draft-test and security/role steps completed; the job log identifies the documentation check as the failed step.

Both discrepancies have been corrected:
- JSON item now contains a non-empty N/A statement explicitly saying this is an implementation/evidence finding and not a new Product Owner choice.
- Markdown classification row added with `IMPLEMENTATION_DEFECT, SUPERVISOR_FINDING`, `partly`, `BLOCKING`.

Commits: `f0fda7a0b5092395574a2434217dbfcf7f139e34`, `8032c4844933e7d0d32822a0ee51831d430e3478`.

The repair is not yet accepted as passing CI. New exact-head CI is required. Phase 2 remains NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


---

# SUPERVISOR REVIEW ADDENDUM — PRIVATE FILES, EXPORTS AND NOTIFICATIONS (2026-12-17)

## Phase
Phase 2 — Database & Domain Model.

## Scope Reviewed
- `private_file_objects`, `notification_preferences`, `in_app_notifications`, `legal_holds` schema.
- Runtime/Worker/Exporter/Function Owner role grants and role-privilege assertions.
- Counselor scope/RLS draft, principal assertion tests, operations tests, transfer write barrier and API/security/retention contracts.
- Exact prior PR head `dca15c9b14f028f7a801b512588cc6351f1bf58d`; PR #15 remains Draft/unmerged.

## Summary
The SQL draft has useful fail-closed metadata controls: private file metadata is student-scoped under test-key RLS, Runtime is read-only, Exporter has no base-table access, and notification recipient checks run at insertion. However, the actual protected-data byte/export/delivery paths do not exist. There is no storage adapter, ingestion/scanning service, signed-URL issuer/download gateway, export service or notification delivery worker. Therefore immediate access revocation after counselor reassignment or transfer cannot be demonstrated for already-issued object-store URLs, exports or queued notifications.

## Passed
- `private_file_objects` stores a Workspace-prefixed object key rather than a URL, plus hash, size, content type, encryption-key version and state.
- Runtime has SELECT but no INSERT/UPDATE/DELETE on file metadata; role tests inspect table and Runtime column DML.
- Student-scoped RLS test checks that another counselor's file is invisible and that no-principal Runtime sees no file rows, using test-only principal assertions.
- Exporter has no base-table grants by design.
- Notification recipient checks include counselor scope, guardian-of-that-student, active membership, immutable recipient/payload, and sensitive mobile payload rejection.
- Worker notification access remains fail-closed without a trusted job principal; Worker cannot UPDATE notification rows.
- File metadata and notifications are covered by the student transfer write barrier.

## Findings

### CRITICAL
- RF-01 remains CRITICAL/OPEN/BLOCKING: end-to-end authorization across storage, downloads, exports, notifications, jobs, caches and support paths is not implemented or independently proven.

### HIGH
- **PRIVATE-DATA-ACCESS-01 — OPEN**, tracked under RF-01: no actual byte-serving, upload/scanning, KMS, signed-URL/download, export or notification delivery path exists. A pre-signed URL is a bearer capability and may survive revocation/transfer until expiry; the repository has no proven invalidation or bounded TTL policy.

### MEDIUM
- `OPS-NOTIF-DELIVERY` remains OPEN: insert-time recipient validation is not delivery-time authorization; queued notifications need current recipient/consent/assignment/ownership-generation checks.

## Architecture
Keep file metadata and object bytes separate. A database RLS check on metadata does not automatically protect an object-store URL. Prefer an authorization-checking gateway that resolves the file row, verifies current principal and Control Plane ownership generation, and only then streams bytes. If pre-signed URLs are chosen, their residual validity window must be explicit, bounded and approved.

## Database
The current fail-closed role grants are appropriate as a draft boundary. Do not grant Runtime/Worker file writes or Exporter base-table access. File lifecycle state transitions need a trusted ingestion/scanning command and auditable state changes.

## API
No executable API exists to prove fresh authorization at download, export artifact creation/download or notification delivery. Security contract requires fresh auth before URL issuance; implementation and tests are absent.

## Security
The test-only principal key is not production identity proof. PS-1..PS-4 production verification and key lifecycle remain unresolved. Do not claim immediate revocation for an already-issued bearer URL.

## Testing
Add negative tests for cross-counselor/workspace file IDs and object keys, archived/quarantined files, stale generation, revoked membership, URL reuse after transfer, expired URL, export artifact scope, and delivery after guardian/counselor authority changes.

## Documentation
Finding recorded in `docs/phase2/PRIVATE_DATA_ACCESS_REVIEW_2026-12-17.md`. This is a Supervisor security finding, not a Product Owner/Platform Security approval.

## Technical Debt
Storage provider selection, scanning pipeline, KMS integration, download model, export pipeline, notification delivery worker and revocation semantics remain unimplemented.

## Required Changes
1. Keep file metadata writes, export base-table access and notification delivery fail-closed.
2. Define and implement private storage + trusted ingestion/scanning.
3. Choose download gateway or explicitly bounded/approved signed-URL semantics.
4. Implement export views/artifacts with fresh authorization.
5. Implement notification delivery with current authority/generation revalidation.
6. Obtain Platform Security approval for production principal/key/storage trust.

## Recommendation
Continue Phase 2 documentation and disposable PostgreSQL test work only. Do not enable object storage, signed URL issuance, export or delivery paths until RF-01 and Platform Security prerequisites close.

## Gate Status
**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**


---

## NOTIFICATION-RECIPIENT-READ-01 — recipient-level disclosure gap (2026-12-17)

The generic `iso_counselor_scope` restrictive policy checks only whether the verified counselor can reach the subject student. It does not require `in_app_notifications.recipient_platform_user_id` to equal the Platform User bound to the verified principal. Thus the same counselor may see notifications about an assigned student addressed to a guardian or another recipient. Existing ISO-RLS-04a only tests another counselor's student's notification and does not cover same-student/different-recipient isolation.

Also, `notification_preferences` is not student-scoped, has Runtime SELECT, and has no self-only RLS read policy in the reviewed SQL. This is HIGH/OPEN under RF-01. Required: recipient-bound restrictive RLS, self-only preferences RLS or revoke Runtime SELECT, and synthetic same-student/different-recipient negative tests. No grants/schema changes made. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


---

# SUPERVISOR REVIEW ADDENDUM — EXACT-HEAD VERIFICATION AND REMAINING PROTECTED ACCESS GAPS (2026-12-17)

## Phase
Phase 2 — Database & Domain Model.

## Scope Reviewed
- Live PR #15 metadata and exact head/base SHAs.
- Exact-head GitHub Actions run #50039670062 and all 34 job steps.
- Workspace role bootstrap, private file/notification metadata grants, protected-read inventory, current unresolved findings and repository tree for backend/frontend/tests/deployment.

## Summary
The latest PR head `78ab3dd04a02eed7cd923c691c582024d5193d41` has a successful exact-head CI run (#50039670062; 34/34 steps). The green run is limited to the currently wired synthetic PostgreSQL draft suites and repository checks. It does not prove end-to-end protected-data release or close open authorization findings.

The repository tree still contains only `.gitkeep` under backend, frontend, tests and deployment. Therefore no executable API, storage/download, export, notification delivery or cache/search service can be independently reviewed or tested at this stage.

## Passed
- Exact-head CI #50039670062: SUCCESS on the exact PR head; all 34 steps succeeded.
- Exporter has no base-table grants in the reviewed role bootstrap.
- Worker is limited to notification-related SELECT grants and has no student-domain table access through the reviewed grants.
- Runtime file metadata and notification/preference writes remain revoked.
- D-012/Q-013 already settle MVP ProgramTemplate/ProgramVersion as Workspace-owned only; the current review does not reopen that Product Owner decision.

## Findings — still OPEN
### CRITICAL
- RF-01 — authoritative online ownership/read fence and complete mediation remain unimplemented/unproven.
- LIFECYCLE-ACTOR-01 — verified human actor binding, object authorization and authorization-before-replay remain unproven.
- WS-ISO-01 production principal trust — production verifier, key lifecycle and deployment separation remain unapproved.

### HIGH
- PRIVATE-DATA-ACCESS-01 — no storage byte-serving, signed URL/download gateway, export pipeline or notification delivery service; no revocation proof for already-issued capabilities.
- NOTIFICATION-RECIPIENT-READ-01 — same-student/different-recipient confidentiality is not enforced by the generic student-scope policy; preferences lack self-only read enforcement.
- AUDIT-ACTOR-ATTRIBUTION-01 — Runtime direct audit INSERT remains caller-attributed and not bound to a verified principal.
- PROGRAM-PLAN-AUTHORITY-01 — broad template/version write authority and creator/approver attribution lack trusted command enforcement and dedicated regression tests.
- CURRICULUM-OWNERSHIP-01 — Platform-reference versus Workspace-custom write boundaries and child ownership are not fully enforced/tested.
- RUNTIME-WRITE-01 and G17-H04 remain open as tracked.

## Required Changes
1. Keep Exporter base-table access, file metadata writes, notification writes/delivery, and untrusted audit writes fail-closed.
2. Resolve recipient-bound notification RLS and preference self-read policy before enabling reads through Runtime.
3. Revoke or replace direct Runtime audit INSERT with a verified-principal command before relying on audit_events for accountability.
4. Narrow curriculum/program/plan write grants only after the approved per-command actor/object/tenant contract and PostgreSQL regression suite exist.
5. Implement service-level authorization and revocation tests for every protected API, file, export, notification, worker and cache path after Platform Security approves the trust boundary.
6. Re-run CI on the resulting exact head and repeat independent review.

## Recommendation
Continue only documentation and synthetic disposable PostgreSQL work. Do not enable production reads/writes, external storage, signed URLs, exports, delivery workers, migrations or deployment. Do not merge PR #15 or modify main.

## Gate Status
**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**


---

## 2026-12-17 — Final G17-H04 Product Owner decision update

The Product Owner approved the consolidated G17-H04 policy set on 2026-12-17. Correction authority, `reviewed` semantics, due-date request/approval authority/history, and Platform-only reason-code governance are now DECIDED at policy level. See `docs/phase2/G17_H04_PRODUCT_OWNER_DECISIONS_SUPPLEMENT_2026-12-17.md`.

This does not close the G17-H04 implementation/security finding. Trusted verified-principal command execution, append-only event tables, atomic commands, complete actor provenance, due-date request/history implementation, code-catalogue specification, exact-head tests and independent review remain open. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING. The PR remains Draft/unmerged. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

**Integration review note:** The GitHub compare endpoint reports the PR head/base histories as diverged (626 commits ahead, 2 behind) and a broad changed-file set. This is not itself proof of a defect, but before any merge the PR ancestry, base intent and full diff must be reconciled against the intended integration target. Do not retarget or merge automatically.


---

# SUPERVISOR REVIEW ADDENDUM — G17-M01 PRODUCT OWNER POLICY DECISIONS (2026-12-17)

## Scope
Product Owner's nine final G17-M01 policy selections and their security/implementation boundary.

## Decisions recorded
StudySession A3; TestAttempt B1; ExamResult C4; Review D3; ClassSessionAttendance E2; correction policy A (no MVP correction); historical actor visibility A (protected audit, former counselor identity hidden from destination counselor); historical backfill A (never infer/backfill); external/automated writers prohibited in MVP, with future integrations only via separately approved authenticated APIs and no direct database writes.

## Supervisor assessment
The selections are coherent with event-specific provenance and fail-closed trust boundaries, subject to the constraints in the decision supplement. E2 requires a defined authorized verifier role and anti-abuse controls; it does not make self-check-in equivalent to verified attendance. Future integrations are not pre-approved: each needs a distinct integration principal, scoped authorization, source/evidence attribution, replay protection, tests and Platform Security approval.

## Remaining findings
G17-M01 is policy-decided but implementation/evidence OPEN. No per-family trusted command/API path, complete provenance schema/constraints, protected-read enforcement, verifier-role implementation or full negative/concurrency tests are accepted by this decision. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; WS-ISO-01 production trust remains open. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## Required changes
1. Translate each selected policy into an exact per-family command/authority contract.
2. Define the authorized attendance verifier role and self-check-in abuse controls before implementing E2.
3. Keep ExamResult and all untrusted/automated writes fail-closed in MVP.
4. Design future integrations as API-only, with separate approval per integration; never grant direct table/database write access.
5. Add cross-tenant, wrong-student, revoked-membership, forged-actor, replay, concurrency and provenance-integrity tests.
6. Obtain Platform Security approval and independent Supervisor review before enabling any application write path.

## Recommendation
Record the Product Owner policy choices and continue only safe documentation/synthetic test work. Do not merge PR #15 or modify main; do not enable production writes, keys, migrations, deployment or real data.

## Gate Status
**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**


---

# SUPERVISOR REVIEW ADDENDUM — G17-M01 IMPLEMENTATION CONTRACT (2026-12-17)

## Scope reviewed
Exact PR #15 head `189ab45b16bb7788ae0d843ccb145193d00b7e16`; G17-M01 PO decision supplement; Workspace schema; Progress view; PostgreSQL acceptance suite; Actions run #1491.

## Evidence
Actions #1491 (ID `50081115530`) completed SUCCESS on the exact head. The existing suite enforces Runtime DML denial on the five source families and checks that all five Progress branches emit NULL actor values. G17-23..25 check branch count/table shape. The inspected row-level provenance fixture is NULL-only.

## Findings
- **MEDIUM / OPEN — G17-M01 implementation:** PO policy selection is complete, but there are no event-specific actor columns/ledger or trusted-principal command paths implementing StudySession A3, TestAttempt B1, Review D3 or Attendance E2. ExamResult C4 correctly remains fail-closed. No positive authenticated actor workflow tests were found.
- **HIGH / OPEN — Review semantic mismatch risk:** existing `reviews` row/status cannot be treated as proof of both student completion and separate counselor review. The two actions must be separately represented and mapped to the approved G-15 Review state contract.
- **HIGH / OPEN — Attendance verification:** existing `class_session_participants.attendance` plus `classes.instructor_label` do not represent separate self-check-in/verification events. Product Owner decision is now CLOSED: MVP verifier is only the currently responsible counselor for the exact student; authenticated instructor verification is out of scope. Anti-abuse controls and event representation remain unimplemented.
- **CRITICAL / OPEN / BLOCKING — RF-01:** complete API/service/storage/notification/export/cache/read mediation cannot be verified; repository still has placeholder-only backend/frontend directories.
- **CRITICAL / OPEN / BLOCKING — LIFECYCLE-ACTOR-01:** trusted principal binding and lifecycle actor/object authorization remain unresolved.

## Required changes
1. Implement only after Platform Security approves verified-principal command execution, revocation freshness and serialization semantics.
2. Define whether Attendance verifier is the responsible counselor only or includes a separately authenticated instructor role.
3. Design normalized typed provenance/events; preserve performer/recorder, submitter, completion/review, and check-in/verification as distinct semantics.
4. Add positive and negative per-family PostgreSQL tests, including wrong student/Workspace, forged actor, revocation, replay, concurrency, protected reads and transfer races.
5. Keep ExamResult and all external/automated writers disabled in MVP; later API integrations require separate per-integration approval.
6. Reconcile PR #15 ancestry and mergeability in a separate reviewed plan; GitHub currently reports `mergeable=false`. Do not merge/rebase/retarget automatically.

## Recommendation
G17-M01 policy decision portion may be marked closed. Its implementation/evidence remains open. Continue design-only and synthetic fail-closed testing. No DML/grants/schema migration/production trust/deployment/real-data authorization.

## Gate
**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**


### Product Owner decision closure — Attendance verifier (2026-12-17)

The Product Owner selected **A — currently responsible counselor only** for MVP ClassSessionAttendance verification.

- The student may create only their own self-check-in claim; the claim alone is not verified attendance.
- Only the currently responsible counselor for that exact student may create the separate verification event, after verified-principal resolution and current responsibility/object checks at command serialization time.
- Other counselors, instructors, parents, Workers, system actors and integrations are denied.
- `classes.instructor_label` remains display text and grants no authority.
- A future instructor-verification role requires a separate Product Owner decision and Platform Security review.

This closes the product-policy question only. Separate claim/verification event representation, anti-abuse controls, trusted-principal command implementation and positive/negative acceptance tests remain OPEN. No schema change, DML, grants, migration, production enablement or real-data use is authorized.


### Attendance claim/verification contract — 2026-12-17

The Product Owner's Attendance verifier decision (A: currently responsible counselor only) is now reflected in the G17-M01 implementation contract and unresolved-item register. Added `docs/phase2/G17_ATTENDANCE_CLAIM_VERIFICATION_CONTRACT_2026-12-17.md` as a design-only contract. It separates student self-check-in claim from counselor verification, prohibits instructor authority inferred from `instructor_label`, defines command-time responsibility freshness and transfer-race acceptance cases, and specifies negative tenant/student/replay/abuse tests.

This is documentation and test-design work only. The existing `class_session_participants.attendance` single-value representation remains insufficient; no new event tables, commands, RLS/grants, API or tests were implemented. Anti-abuse thresholds and Platform Security trust approval remain open. No runtime writes or real data authorized.

Latest PR #15 head: `f88af99d549a50d7a207a9803a0360df1a8dc8ab`. No push-triggered workflow run was returned for this exact SHA at review time. PR remains Draft/Open/Unmerged and GitHub reports `mergeable=false`; branch comparison is diverged (646 ahead / 2 behind). Do not merge, rebase or retarget automatically. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

 
---

# SUPERVISOR REVIEW ADDENDUM — G17-M01 STUDYSESSION A3 PERFORMER/RECORDER CONTRACT (2026-12-17)

## Scope reviewed
PR #15 exact head `58cfcac9811b43dcabe18d34d91f940a417ad69a); Workspace schema; StudySession/Review Progress tests; G17-M01 implementation contract; exact-head Actions run #1500.

## Summary
StudySession A3 requires the student performer and the actual recorder to remain separate. The current `study_sessions` row stores `student_id` and execution facts but no recorder actor/provenance. The Progress view emits NULL actor attribution, and existing tests verify the fail-closed NULL projection and Runtime DML denial only. No positive student-self or counselor-on-behalf recorder workflow is implemented.

## Passed
- Actions run #1500 succeeded on exact PR #15 head `58cfcac9811b43dcabe18d34d91f940a417ad69a` (push event).
- Existing source-family DML freeze remains in place.
- Historical actor remains NULL where not source-evidenced; no inference/backfill.

## Findings
### MEDIUM / OPEN
- G17-M01 StudySession A3 implementation: no recorder provenance or trusted-principal command path.
- Student account-to-student-record identity mapping must be demonstrated before defining the student recorder binding.

### CRITICAL / OPEN / BLOCKING
- RF-01 protected-read and complete-mediation gap.
- LIFECYCLE-ACTOR-01 verified-principal and object-authorization gap.
- WS-ISO-01 production principal trust remains unapproved.

## Architecture / Database
A design-only contract now separates performer (student), recorder (verified student or currently responsible counselor), and technical executor. It rejects a generic ambiguous actor field and requires exact student/Workspace referential integrity, immutable provenance, no MVP correction, authorization-before-replay and transfer-safe command serialization. No schema or migration was changed.

## Testing
A3 acceptance cases are specified for student-self, counselor-on-behalf, forged actor, wrong student/Workspace, non-responsible counselor, revocation, replay, transfer races, immutable history, NULL historical actor and protected reads. They are design cases, not executable tests.

## Required changes
1. Platform Security to approve verified student/counselor principal mapping and trusted command execution.
2. Resolve and test the student account-to-student-record identity relation.
3. Review the normalized provenance schema and same-student/Workspace constraints before any migration proposal.
4. Implement positive/negative PostgreSQL and service-level tests only after trust-boundary approval.
5. Keep application DML disabled for the five source families.

## Recommendation
Continue with TestAttempt B1 and Review D3 as separate design-only contracts. Do not merge PR #15, change main, enable writes, run migrations, deploy, introduce production trust material or use real student data.

## Gate
**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**

 
---

# SUPERVISOR REVIEW ADDENDUM — G17-M01 TESTATTEMPT B1 STUDENT-ORIGIN CONTRACT (2026-12-17)

## Scope reviewed
Workspace TestAttempt schema and triggers; `workspace_assessment_exam_draft.sql`; Runtime role bootstrap; assessment/guardian test suites; new B1 design contract.

## Summary
The database has useful structural controls for published-version binding, response/question integrity, submission completeness, scoring snapshot consistency and submitted-record immutability. Runtime direct DML on attempts/responses is revoked. However, the existing `submit_test_attempt` SECURITY INVOKER function does not verify that its caller is the student owning the attempt, and the schema has no verified student/submitter provenance. Thus structural correctness is not equivalent to B1 actor authorization.

## Passed
- Attempt and response rows are bound to student/version/question identities through existing keys and triggers.
- Submission and response integrity tests cover multiple invalid structural states and idempotent retry.
- Runtime direct DML remains denied.

## Findings
### MEDIUM / OPEN
- G17-M01 TestAttempt B1: no trusted student-originated start/submit command or verified student provenance.
- Existing `analyst_membership_id` is not itself verified analyst attribution; analysis remains a separate authority contract.

### CRITICAL / OPEN / BLOCKING
- LIFECYCLE-ACTOR-01: no verified business actor binding for attempt start/submit.
- RF-01: protected reads across direct/indirect surfaces remain unproven.

## Required changes
1. Platform Security to approve student-principal mapping and trusted command execution.
2. Do not expose `submit_test_attempt` to Runtime as a stand-in for actor authorization.
3. Add positive verified-student start/submit tests and counselor/other-student/guardian/Worker negative tests.
4. Add authorization-before-replay, revocation, transfer-race and protected-read tests.
5. Keep ExamResult C4 and all external/automated source writes fail-closed.

## Recommendation
Continue with Review D3 design next. No schema, API, grant, migration, production trust or real-data change is approved.

## Gate
**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**

 
---

# SUPERVISOR REVIEW ADDENDUM — G17-M01 REVIEW D3 DUAL-ACTION CONTRACT (2026-12-17)

## Scope reviewed
Review table/state contract, Review Series generation guards, `review_effective_status`, Progress projection and `workspace_review_progress_tests.sql`.

## Summary
The current Review row has a single persisted state and completion timestamp, but no event-specific student completion actor or separate counselor assessment event. Review Series and generation records contain technical executor metadata, not human completion provenance. Existing tests prove schedule/state and immutability behavior, not positive D3 workflows.

## Proposed G-15 mapping
Student acknowledgement is proposed as the only action that drives the existing `scheduled` → `completed` transition. Counselor assessment is a distinct immutable event and must not alter Review state or imply mastery. This mapping must be checked against the approved G-15 lifecycle contract before implementation; it is not silently accepted as a schema change.

## Findings
### HIGH / OPEN
- Review D3 semantic gap: current schema cannot represent both actions independently; no positive actor tests.
- G-15 state mapping needs explicit compatibility sign-off before implementation.

### CRITICAL / OPEN / BLOCKING
- RF-01 protected-read/complete-mediation gap.
- LIFECYCLE-ACTOR-01 trusted-principal and object-authorization gap.

## Required changes
1. Validate the proposed student-acknowledgement-to-completed mapping against G-15.
2. Keep counselor assessment separate and do not infer mastery or alter Review state.
3. Approve verified student/counselor principal mapping and serialization semantics with Platform Security.
4. Add positive/negative, transfer-race, replay, immutability and protected-read tests before any write path.
5. Keep application DML disabled.

## Recommendation
G17-M01 policy is decided, but all three detailed family contracts remain design-only. Continue with the remaining cross-family reconciliation and exact-head verification; no Phase 3 start.

## Gate
**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**

 
---

# SUPERVISOR REVIEW ADDENDUM — G17-M01 FIVE-FAMILY MATRIX AND EXAMRESULT C4 (2026-12-17)

## Scope reviewed
ExamResult schema, assessment constraints/triggers, Workspace role setup, Runtime privilege tests, five family-specific design contracts and consolidated matrix.

## Summary
All five G17-M01 Product Owner policy families are now documented as separate design contracts. ExamResult C4 is a deliberate no-application-write policy, not a pending positive write workflow. A consolidated matrix records 93 proposed family-specific acceptance cases; these are not yet executable or run.

## ExamResult C4 — evidence and limitations
- `exam_results` stores aggregate counts, score, scoring-policy snapshot and recorded_at; it has no actor field.
- Workspace role setup revokes INSERT/UPDATE/DELETE from Runtime, Worker, Exporter and Function Owner.
- NOLOGIN synthetic domain writer has SELECT only on ExamResult.
- Existing Progress tests assert Runtime SELECT/no DML and Runtime-login inherited no DML. Direct Runtime INSERT and UPDATE are expected to fail; combined privilege assertions include DELETE.
- Assessment test fixtures write synthetic rows to validate score/subject reconciliation under test setup. This is not application-write authorization.
- No inspected evidence yet proves exhaustive absence of indirect API/function/import/worker write paths or complete RF-01 protected-read correctness.

## CI
Run #1512 passed on exact HEAD `832ba45dd61a6c3818fc376627cbdc3ad2c13832`. All 34 steps in the single PostgreSQL draft-test job completed successfully. This run predates the new C4 and matrix documentation commits and does not execute the 93 proposed G17 acceptance cases.

## Passed
- Five family policy distinctions are captured without collapsing performer, recorder, submitter, analyst, completion actor, verifier or technical executor.
- ExamResult remains fail-closed for application writes in the inspected role bootstrap.
- Historical actor NULL/no-backfill and external integration MVP prohibition are explicitly recorded.

## Findings
### HIGH / OPEN
- 93 proposed G17 family-specific acceptance cases remain design-only.
- ExamResult indirect write-path absence and exhaustive effective-privilege tests remain incomplete.
- Review D3 mapping still requires G-15 compatibility validation.
- Attendance anti-abuse numeric policy remains unspecified.

### CRITICAL / OPEN / BLOCKING
- RF-01 protected reads / complete mediation.
- LIFECYCLE-ACTOR-01 verified-principal and object-level command authorization.
- WS-ISO-01 production principal trust remains unapproved.

## Required changes
1. Platform Security to approve verified student/counselor principal mapping and trusted command execution.
2. Resolve student principal → local student identity mapping.
3. Validate Review D3 state mapping against G-15.
4. Add exhaustive effective-privilege and no-indirect-write evidence for ExamResult C4.
5. Implement and execute the proposed family-specific acceptance suites after the trust boundary is approved.
6. Keep application DML disabled for the five source families; do not promote test-only keys or use real data.

## Recommendation
G17-M01 policy/design documentation is complete enough for a consolidated design review, but implementation and acceptance are not complete. Do not merge PR #15 or start Phase 3.

## Gate
**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**

 
### Review D3 / G-15 compatibility correction (2026-12-17)

The G-15 PO decision records `scheduled/completed/cancelled` as persisted values and `missed` as derived, but leaves exact actor authority for status transitions unresolved. G17-M01 D3 adds separate student completion and counselor assessment actions; it does not grant either action status-transition authority. The Review D3 contract was corrected so neither event mutates `reviews.state` or `completed_at`. A separate G-15-compatible decision is required before implementing a status transition. The existing status vocabulary/read model remains unchanged.

 
## Exact PR/CI status after G17-M01 consolidation — 2026-12-17

- PR #15 remains Open / Draft / Unmerged; GitHub reports `mergeable=false`.
- Current head: `fc784e63ec43cd7ba6ba3205ee885f5c84477d37`.
- Base: `supervisor/phase2-independent-review-2026-12-03` at `421b4f04e6a3478d735af094d13f21ba322384d1`.
- PR reports 669 commits and 111 changed files.
- Exact-head push and pull_request workflow lookup for `fc784e63...` returned no runs. Therefore current HEAD CI is **NOT VERIFIED**.
- Previous run #1512 succeeded on earlier HEAD `832ba45dd61a6c3818fc376627cbdc3ad2c13832`; it does not validate commits after that SHA.
- Do not infer success from the previous CI. No merge, rebase, retarget, or main-branch change is authorized.


## 2026-12-17 — Focused LIFECYCLE-ACTOR-01 remediation review

Reviewed the exact draft implementations of `archive_student_enrollment` and `reactivate_student_enrollment`, principal assertion helpers and role EXECUTE containment. Confirmed: both lifecycle SECURITY DEFINER functions accept caller-supplied actor membership UUIDs; Archive returns an idempotency replay before Student-first locks and current actor authorization; Reactivation returns a replay before current actor authorization/target-counselor validation. The synthetic principal helper is not a production verifier and does not yet expose an approved command-specific trusted actor boundary.

Added `docs/phase2/LIFECYCLE_ACTOR_BINDING_REMEDIATION_CONTRACT_2026-12-17.md` with normative design ordering, actor/executor separation, command-specific current authorization, Student-first locking, authorization-before-replay, intent-bound idempotency and 26 proposed acceptance tests. This is documentation-only. No SQL/API/schema/grant/migration/runtime change; no test in the new contract has been run. Existing NOLOGIN synthetic-only containment remains mandatory. Lifecycle actor policy itself is not changed by this technical contract.

### CRITICAL
- **LIFECYCLE-ACTOR-01 — OPEN / BLOCKING:** concrete actor-parameter and replay-order defects remain in the draft SQL; remediation is specified but not implemented or tested.
- **RF-01 — OPEN / BLOCKING:** authoritative online ownership read fence and complete API/service/storage/notification/export/cache/worker mediation remain unimplemented or unverified.

**Gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. PR #15 remains Draft/Open/Unmerged. No production verifier/key, runtime grants, migrations, deployment, merge or real student data is authorized.


## 2026-12-17 — Existing lifecycle test coverage gap review

Added `docs/phase2/LIFECYCLE_ACTOR_BINDING_EXISTING_TEST_GAP_REVIEW_2026-12-17.md`. Static inspection confirms `workspace_lifecycle_containment_tests.sql` LCP-01..LCP-11 is an EXECUTE/role/SECURITY DEFINER containment suite: it proves ordinary app roles are denied and the NOLOGIN synthetic identity can enter command bodies, but it does not prove authenticated actor equality, student/object authorization, current authority, authorization-before-replay, transfer race safety or business-actor audit attribution. The inspected `workspace_operations_tests.sql` does not supply those missing Archive/Reactivation acceptance tests. Existing LCP suite remains valuable and must not be relabeled as actor-authorization coverage. LA-01..LA-26 remain proposed, not executable, not run, not passed. No SQL/API/schema/grant/migration/runtime change. LIFECYCLE-ACTOR-01 remains CRITICAL/OPEN/BLOCKING; RF-01 remains CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. Exact-head CI for current documentation commits remains pending/NOT VERIFIED.


---

# SUPERVISOR REVIEW ADDENDUM — RF-01 CURRENT-HEAD READ-FENCE REVIEW (2026-12-17)

## Scope reviewed
Current PR #15 source at pre-review head `0430737463280cd5d41809f5e50f6953e7702734`: Control Plane ownership switch, outbox/inbox Saga, Workspace counselor scope/RLS, transfer write barrier, RF-01 decision matrix, protected-read inventory and Saga delivery tests. Recursive repository tree inspected for service implementation.

## Summary
Control Plane ownership generation update and outbox event are committed atomically. Per-recipient outbox delivery has leases, retries, acknowledgements and recovery tests. These are positive transfer-workflow controls but do not constitute immediate source-side read revocation.

The Workspace counselor predicate still authorizes using local active/accepted assignment and membership. It does not consult authoritative Control Plane ownership or bind a current-generation proof to the protected read. The transfer freeze is a write barrier, and inbox projection is asynchronous. The source may therefore retain stale local read authorization between authoritative cutover and source inbox application.

The repository tree does not contain executable backend/deployment, file-serving, signed-URL, export, cache/search or notification delivery implementation. These surfaces cannot be independently verified from this repository; this does not assert they do not exist externally.

## Passed
- Control Plane ownership generation and outbox event are written in one Control Plane transaction.
- Per-recipient delivery state, leases, acknowledgements, retry/recovery and dead-letter behavior have meaningful synthetic tests.
- Product Owner's Option A direction (online authoritative ownership check for every protected read) is recorded.
- Existing local object-level counselor scope and RLS remain useful cumulative controls; they are not treated as global ownership proof.

## Findings

### CRITICAL / OPEN / BLOCKING
- **RF01-CUR-01:** Workspace RLS does not validate current authoritative ownership generation.
- **RF01-CUR-02:** transfer freeze protects writes, not reads; existing freeze test contract explicitly permits reads during freeze.
- **RF01-CUR-03:** delayed inbox is a local projection and cannot provide immediate source read revocation.
- **RF01-CUR-04:** atomic ownership switch/outbox does not serialize read authorization or protected-data release with cutover.
- **RF01-CUR-05:** complete mediation across API, storage/signed URLs, notifications, exports, workers, cache/search/replicas and support paths is not verifiable from the current repository tree.
- **RF-01 remains CRITICAL / OPEN / BLOCKING.**

### HIGH / OPEN
- Service-level, object-storage and indirect data-release integration tests are absent from this repository's visible executable source.
- Exact approved read/cutover serialization mechanism, fail-closed behavior, proof binding, capacity and operational design remain Platform Security decisions.

## Architecture
Do not add an unapproved local cache, TTL lease, stale replica, caller-supplied generation or inbox-based fallback. Keep ordinary counselor/student scope checks cumulative with authoritative ownership proof. Do not select protocol, cryptographic mechanism, key custody or topology without Platform Security approval.

## Testing
Saga tests validate event delivery mechanics, not read fencing. Required new evidence includes deterministic cutover/read races, source inbox withholding, direct/indirect SQL and API reads, signed URL issue/use, queued notification delivery, export generation/download, worker retry, cache/search/replica and fail-closed authority failures. Proposed RF01-READ labels are not execution evidence.

## Required changes
1. Platform Security approves the versioned design matrix/checklist, especially the exact cutover linearization point and protected-read serialization guarantee.
2. Implementation owner supplies the authoritative service repository/commits if these components are external to this repository.
3. Map every protected release path to an enforcement point and executable negative test.
4. Implement only against the approved design; retain synthetic-only/test-only trust.
5. Run exact-head PostgreSQL 16 and service integration CI, then obtain independent review.

## CI / repository state
Push run #50108436797 was in progress for pre-review head `0430737463280cd5d41809f5e50f6953e7702734`; no PR-event run was returned for that SHA. The review document commit is `eedfb15fc9f63b9dd262e0cab83ab2e95e3ede7b`, followed by PROJECT_STATE reconciliation commit `fac983c5340e75bc2cf818d5e5251dd041403dd6`. Exact-head CI for the latest branch head must be verified; do not infer success from an earlier SHA.

## Recommendation
RF-01 remains blocking. Do not merge PR #15 or start Phase 3.

## Gate
**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**



---

# SUPERVISOR REVIEW ADDENDUM — RF-01 PLATFORM SECURITY DECISION READINESS (2026-12-17)

## Scope reviewed
Compared the Product Owner's RF-01 Option A decision, the 12-row Platform Security decision matrix, the design acceptance checklist and the current-head RF-01 source review.

## Summary
The Product Owner decision is clear: every protected student-data read requires an online authoritative ownership check, with no stale local projection/cache fallback and fail-closed behavior. This resolves the product direction, not the technical design. No completed Platform Security approval response for RF01-D01..D12 is evidenced in the inspected repository. All twelve remain OPEN.

Added `docs/phase2/RF01_PLATFORM_SECURITY_RESPONSE_TEMPLATE_2026-12-17.md` to make the response actionable and auditable. It assigns accountable role categories without inventing individual approvers and specifies approval evidence and Product Owner escalation boundaries.

## Critical design point
A request-start ownership check alone does not satisfy the PO invariant if the protected bytes can be released after the cutover commit. Platform Security must define the read and cutover linearization points and prove the release/cutover serialization for buffered responses, streaming, files and queued notifications. A pre-cutover authorization cannot be treated as an indefinite post-cutover release permission.

## Decision status
- RF01-D01 authority/consistency: OPEN.
- RF01-D02 read/cutover serialization: OPEN.
- RF01-D03 proof/request binding: OPEN.
- RF01-D04 enforcement location: OPEN.
- RF01-D05 caller identity: OPEN.
- RF01-D06 failure semantics: OPEN.
- RF01-D07 pooling/transaction context: OPEN.
- RF01-D08 complete mediation: OPEN.
- RF01-D09 destination activation: OPEN.
- RF01-D10 concurrency/recovery: OPEN.
- RF01-D11 audit/operations: OPEN.
- RF01-D12 capacity/availability: OPEN.

No named Platform Security approver was found in the reviewed decision records; only the accountable team/role is recorded. Do not assign a person by inference. If the proposed design changes the Product Owner's invariant or requires a material product/cost/availability trade-off, return that exact trade-off to the Product Owner.

## Required changes
1. Platform Security completes the response register with named accountable approvers, versioned design references and evidence for each decision.
2. Provide the full read-path inventory, including external repositories/services if any.
3. Prove deterministic read-release/cutover serialization and fail-closed behavior.
4. Implement only after design approval; then execute exact-head PostgreSQL and service integration tests.
5. Obtain independent Supervisor review before closing RF-01.

## Gate
**RF-01 CRITICAL / OPEN / BLOCKING. Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only.**


# SUPERVISOR REVIEW ADDENDUM — EXACT-HEAD CI AND RF-01 RECONCILIATION (2026-12-18)

## Scope reviewed

- Live PR #15 metadata and exact current head/base.
- GitHub Actions run #1539 (ID `50126673030`) and its job summary.
- RF-01 Platform Security response template, current-head RF-01 review, unresolved-item register and Project State snapshot.

## Verified

- PR #15 remains Open / Draft / Unmerged; head `7487b436737442f1d0913f4535a9cc702f395f27`; base `supervisor/phase2-independent-review-2026-12-03`; mergeable=false.
- Actions run #1539 is a `push` event on the exact current PR head, linked by GitHub metadata to PR #15. The PostgreSQL 16 `postgres-draft-tests` job completed SUCCESS with 34 steps and zero failures.
- No `pull_request`-triggered run was returned for this SHA. Do not mislabel run #1539 as a PR-event run.
- The current run tests only the workflow's wired draft suites. It does not prove proposed lifecycle actor tests, full G17-M01 acceptance, RF-01 complete mediation or read-release/cutover serialization.
- RF01-D01..D12 remain OPEN; no Platform Security approval or named individual approver is evidenced.
- The earlier RF-01 source review remains scoped to its stated historical source SHA. No implementation change to the RF-01 read fence is present in the documentation-only commits reviewed here.

## Findings and gate

RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL / OPEN / BLOCKING. WS-ISO-01 production principal trust remains CRITICAL / OPEN / BLOCKING. RUNTIME-WRITE-01 and G17-H04 remain HIGH / OPEN. Green exact-head CI is useful draft regression evidence, not phase approval or production readiness.

## Required changes

1. Obtain Platform Security's versioned, evidence-backed decisions for RF01-D01..D12, including deterministic read-release/cutover serialization.
2. Supply any external service repositories and map every protected-data release path before implementation.
3. Keep actor-bound lifecycle commands fail-closed until verified-principal and object-level authorization are implemented and tested.
4. Require a new exact-head CI run after these documentation commits; do not reuse run #1539 as evidence for their SHA.

## Gate Status

**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only. PR #15 Open/Draft/Unmerged.**

# SUPERVISOR REVIEW ADDENDUM — G15 TEMPLATE TIME-OF-DAY DECISION AND IMPLEMENTATION GAP (2026-12-28)

## Phase
Phase 2 — G15 Review Template / Review Series (synthetic draft only).

## Scope reviewed
- Live PR #15 metadata, changed-file inventory and current branch documents.
- G15 versioned Template design, Workspace schema draft, Series command draft and Review progress tests.
- Product Owner's 2026-12-28 selection of Option A for local time-of-day source.

## Summary
The Product Owner resolved the G15 time-of-day source decision: the exact Published Template Version owns the local clock time used by all Reviews in its Series. The Workspace IANA timezone is captured when the Series is created. This is policy clarification only; inspected SQL still models Series-generated Reviews as date-only and does not resolve or persist per-occurrence UTC instants.

## Passed
- The decision is consistent with immutable Published Template Versions and non-retroactive Series snapshots.
- The design separates Template clock time from Workspace timezone context, avoiding caller/viewer-controlled timezone selection.
- DST gap/fold behavior and immutable UTC preservation are specified as acceptance requirements.

## Findings

### CRITICAL
- Existing blockers remain: RF-01 authoritative ownership/read fencing, LIFECYCLE-ACTOR-01 verified actor binding/current authorization/replay ordering, and WS-ISO-01 production principal/verifier trust. No evidence in this G15 review closes them.

### HIGH
- **G15-TIME-01 remains OPEN.** Series-generated Review rows require scheduled_at IS NULL and store only scheduled_local_date + timezone_name. The start command derives local start date from current date/Workspace timezone rather than consuming the approved Template Version's local time and a fully captured schedule intent. Current tests leave wall-clock/DST resolution out of scope.
- **G15-TEMPLATE-01 remains OPEN.** The inspected schema has no implemented Review Template / immutable Template Version linkage proving which Published Version supplied cadence and local time.
- **G15-IDEMPOTENCY-01 remains OPEN.** The narrow unique-key correction does not implement the full canonical request hash containing exact Template Version, local time, captured timezone/policy, occurrence-level DST disambiguation, replacement intent and current actor authorization.
- **G15-OUTBOX-01 remains OPEN.** The approved Workspace-local transactional Outbox and central least-privilege Relay topology is policy/design, not verified executable delivery.

### MEDIUM
- The schema needs a normalized immutable schedule-occurrence record (one per generated Review), with constraints tying the occurrence to its Series, Student and Review.

## Architecture / Database / API
- Template Version is authoritative for local time-of-day; Workspace configuration is authoritative for the IANA timezone captured at Series creation.
- Resolve every cadence occurrence before persistence. Reject nonexistent local datetimes; ambiguous local datetimes require an explicit offset/instant for that occurrence.
- Persist local date/time, timezone, resolved UTC instant, offset and disambiguation evidence. UTC is authoritative after creation and must not be rewritten by timezone database updates.
- The command must accept the exact Published Template Version and any required fold-disambiguation map, not caller-authoritative cadence offsets or timezone values.
- All resolved scheduling inputs belong in the versioned canonical idempotency hash.
- Series, all Reviews, occurrence snapshots, permanent idempotency outcome and Workspace-local Outbox event must commit atomically.

## Security / Testing
- Do not use caller-supplied membership IDs, role strings, timezone or template identifiers as proof of authorization.
- Revalidate verified principal, current responsible-counselor authority, Student eligibility, Template visibility/publication and captured Workspace temporal policy at the serialization point.
- Required tests include version immutability/non-retroactivity, timezone capture, DST gap/fold, invalid offsets, tzdb-change UTC preservation, duplicate dates, same-key identical replay, changed-intent conflict, concurrent requests, rollback/retry and Outbox atomicity.
- These are requirements, not evidence that tests currently exist or pass.

## Required changes
1. Reconcile Template Version schema and Publish lifecycle with the exact existing Workspace role/authorization model.
2. Add immutable local_time_of_day to Template Version and exact Series-to-Version linkage.
3. Replace date-only Series occurrence representation with normalized per-Review local/UTC snapshots and DST validation.
4. Implement full canonical idempotency and atomic Series + Reviews + Outbox creation.
5. Add executable regression/race/security tests and run them on the exact PR head.
6. Keep all work synthetic-only; do not enable Production principals, DML, migrations or deployment.

## Recommendation
Continue G15 implementation design/remediation on PR #15 only. The PO decision is recorded; no further PO clarification is required for the time-of-day source. Do not treat this policy decision as implementation acceptance.

## Gate Status
**Phase 2 NOT READY. Phase 3 NOT AUTHORIZED. D-014 synthetic-only. PR #15 must remain Open/Draft/Unmerged.**
