# Phase 2 Exit Criteria & Evidence Matrix

**Phase:** Database & Domain Model  
**Current Gate:** NOT READY — independent Supervisor assessment (2026-11-22). H-01..H-04 technical remediations pass CI; unresolved Product Owner, Platform Security and domain-model gates still prevent exit.  
**Scope:** Architecture/domain model, draft schema, constraints, API/service contracts and executable synthetic database tests. This phase does not authorize production deployment or real student data.

## 1. Gate interpretation

Phase 2 must finish the database/domain architecture and define testable contracts before implementation phases. It must not silently absorb full production infrastructure, API service delivery, KMS deployment, distributed worker deployment or live backup/failover drills if those belong to later authorized phases.

However, a later implementation may not begin with an undefined security/domain contract. Phase 2 must define the trust boundaries, data model, invariants, state transitions, failure behavior, acceptance tests and explicit dependencies for those later implementations.

A design contract is not implementation evidence. A draft SQL test is not runtime/API/operational evidence. Each evidence type must be reported separately.

## 2. Phase 2 exit checklist

| Area | Phase 2 design/schema exit requirement | Current status |
|---|---|---|
| Canonical architecture | Workspace-centric Control Plane / Workspace DB ERD and authority boundaries, no false cross-DB atomicity | PARTIAL — root ARCHITECTURE/DATABASE/API/ROADMAP headers reconciled on Supervisor branch; remaining detailed contract and PR integration consistency still require review |
| Product decisions | Collision-free decision crosswalk; no unapproved D-number allocation; all accepted PO choices traced | PARTIAL — crosswalk exists; PR #8–#11 cleanup remains |
| Global identity | Initial admission, mobile+grade uniqueness, HMAC rotation and contact-change data contract | PARTIAL — initial admission/rotation SQL tested; contact-change contract only |
| Approval evidence | Three cumulative approval types, principal/authority binding, revocation/reapproval event model and cutover revalidation | PARTIAL — append-only approval and revocation/reapproval event schema is DONE (APR-01..13, APR-RACE-01, SEP-01..29); authority/legal binding and cutover revalidation remain open (Q-007, transfer contract). §3 schema evidence is not full approval authority. G-33 wording reconciled 2026-11-22. |
| Transfer | Freeze/snapshot/staging/Saga state model, event envelope, outbox/inbox semantics, recovery matrix | PARTIAL — contracts and switch draft exist; schema/runtime boundary needs reconciliation |
| Tenant authorization | Principal, membership, role, permission, assignment, guardian relationship and object scope model | PARTIAL — test-only signed principal assertion and RLS ENABLE+FORCE with mandatory RESTRICTIVE fence verified on every student-scoped table; exact bypass allowlist; unknown/indirect/column/PUBLIC and pg_read/write-all-data controls pass ISO-RLS-C3..C16, Actions run 45030847506 step 15. Production verification remains disabled pending PS-1..PS-5 and M-01 trusted deployment/test-mode separation; student read scope, background identity and manager permission vocabulary remain open. |
| Workspace lifecycle | Activation, suspension, archive/reactivation, transfer projection and capacity invariants | PARTIAL — activation tested; lifecycle closure incomplete |
| Educational domain | Curriculum, planning inputs/items, execution, assessments, analysis, classes, reviews and history | NOT READY — skeleton exists; WS-DOM findings open |
| Versioning | Program/Plan version ownership, immutability, provenance, publication and edit rules | PARTIAL — WS-PLAN-01 A2/B1/C1/D1/E1 enforced; exact 21-edge transition catalog seeded; exhaustive 98-case matrix (21 accepted/77 refused), status race and authorization-revocation races pass PostgreSQL 16 run #912 on exact SHA `377656fdc949fce20834a49aa9450da1048af4bf`; independent Supervisor review passed for synthetic DB guard. Production caller binding/privileged identity operations and student edit authority remain open; runtime writes remain closed. |
| Student Credit | Wallet/ledger, debit, reversal, purchase/refund/renewal boundaries and idempotency | PARTIAL — activation/debit/reversal draft; commercial lifecycle incomplete |
| Capacity | Dimension model, atomic counters, archive adjustment, final-slot races and reconciliation | PARTIAL — archive/reactivation and final-slot race WS-CAP-RACE-01 passed Actions 45030847506; counter reconciliation and suspension policy remain open |
| Files/notifications | Private object metadata, quarantine/scan, authorization, transfer fencing, recipient isolation | PARTIAL — Batch 8: file facts immutable and state forward-only; notification recipient isolation (member / the student / a verified guardian **of that student**), payload contact hygiene and immutability enforced and tested; the transfer barrier now covers notifications (32 tables, 0 holes). Still missing: quarantine-clearing scan service, delivery-time re-authorization (OPS-NOTIF-DELIVERY), and any API/worker |
| Retention/legal hold | Category-based versioned policy model, legal-hold and restore-suppression contract | PARTIAL — Batch 8: immutable category-scoped policy versions (nine categories, all `needs_decision`, nothing approved), enforceable integrity for the legal-hold polymorphic reference, immutable placement with one-way release, and one fail-closed disposition gate with five named refusals, tested to ALLOW only under a synthetic approved policy. Still open: durations (Q-020), hold and disposition authority (OPS-HOLD-AUTH, OPS-DISP-AUTH), and all completeness beyond the primary row — objects, exports, caches, indexes, replicas, backups and restore suppression (OPS-RETENTION-SCOPE) |
| Operations | HA/backup/restore/failover/capacity boundaries and acceptance evidence requirements | PARTIAL — contract only; environment execution belongs to later gate |
| SQL quality | Fresh PostgreSQL 16 CI on exact final tree, role catalog tests, constraints, races, regression | PASS for H-01..H-04 SQL/test tree `cad2c099` — Actions [45030847506](https://github.com/nourihamed/persian-educational-counseling-os/actions/runs/45030847506), PostgreSQL 16.16; steps 15/16/17 and checks 30/31 successful. Exact current PR #14 head `bcb2019383f662ef871ccf124584d37f6946cdc4` and current Supervisor documentation head require fresh exact-head CI; no workflow run was returned for the Supervisor head. |
| Gap matrix | Authoritative requirement-by-requirement matrix built from code and tests | `PHASE2_GAP_MATRIX.md` reconciled 2026-11-22; H-01..H-04 evidence and current blockers recorded; G-15/G-16/G-17/G-26 remain open with separate G-15, G-16, G-17 proposals and G-26 migration acceptance contract. |
| Documentation | Root canonical docs, Project State, Roadmap, Test Plan, Changelog and Supervisor Review agree | PARTIAL — root ARCHITECTURE/DATABASE/API/ROADMAP headers and PROJECT_STATE top snapshot reconciled on the unmerged Supervisor branch; TEST_PLAN, Changelog, PR descriptions, decision crosswalk and Supervisor Review still need final exact-baseline reconciliation. |
| PR integration | PR #8–#11 disposition, PR #12 base/head consistency, no accidental main changes | NOT READY — PR #8–#11 remain open; PR #12 Open/Draft/Unmerged head `78155b62f8830fe84c631100ec37bb236e5332e5`; PR #14 Open/Draft/Unmerged, stacked on PR #12, current head `bcb2019383f662ef871ccf124584d37f6946cdc4`; the unmerged Supervisor documentation branch is divergent (common base `7ea1918`, 32 commits ahead / 25 behind PR #14); `main` remains `5bb8e4ed07a7c770ecba7c506a1d2c278e36b6d6`. No merge or main change performed. |
| Independent review | Final review against exact SHA and evidence; PO accepts gate separately | PARTIAL — H-01..H-04 independently reviewed on `cad2c099` and Actions evidence; exact current PR #14 and Supervisor-head CI, G-15/G-16/G-17, G-26 implementation, production trust boundaries, remaining PO decisions and PR integration remain open. Product Owner acceptance is separate. |

## 3. Findings that block design/schema exit

Status vocabulary, applied to every item: **DONE** (implemented at the schema level and covered by executed
tests), **PARTIAL** (some of the item is implemented, the rest is named below), **NOT IMPLEMENTED**,
**DEFERRED** (allocated to a later phase by an approved decision). A DONE label is the implementation's
assessment of its own work at the database level. It is not a gate decision and does not close a finding:
closure is the independent Supervisor's call. Nothing here claims Phase 2 is approved.

### Supervisor remediation review — 2026-11-22

| Finding | Status | Evidence | Remaining boundary |
|---|---|---|---|
| H-01 — RLS fail-open for unclassified roles | **REMEDIATED / VERIFIED** | Restrictive fence, exact bypass/principal-required catalogs, table+column+PUBLIC+indirect grant audit, `pg_read_all_data` / `pg_write_all_data` controls, ISO-RLS-C3..C16; Actions 45030847506 step 15 | Superuser/Platform Security trust root and production verifier PS-1..PS-5 remain separate gates |
| H-02 — direct published PlanVersion INSERT | **REMEDIATED / VERIFIED** | PLN-H2-01..03; normalized and legacy direct published inserts rejected; publication only guarded normalized draft→published; Actions 45030847506 step 16 | No production runtime write path |
| H-03 — PlanItem/publication race | **REMEDIATED / VERIFIED** | WS-PLN-PUB-RACE-01..11; item-first/publisher-first commit and rollback cases, bounded lock/statement timeouts; Actions 45030847506 step 16 | Applies to draft SQL and synthetic DB only |
| H-04 — actor/target checks without complete transition graph | **REMEDIATED AS FAIL-CLOSED / VERIFIED** | Empty base `plan_item_transition_rules`; exact edge check; test-only synthetic rules; PLN-H4-01..04; Actions 45030847506 step 16 | Exact graph approved by PO on 2026-11-22; approved tuples still require implementation and exhaustive verification |

### HIGH
| Item | Status | Evidence / what remains |
|---|---|---|
| WS-DOM-01 assessment total/response/score integrity | **DONE** (schema) | Version question membership and order are authoritative; responses bound by composite FKs; attempt policy = published policy. AVQ-01..22, ASM-01..30, ASM-RACE-01, WS-ROLE-16/17. The database still does not compute or validate a score — that is by design, per the assessment contract. |
| WS-DOM-02 competing membership role sources of truth | **PARTIAL** | Governance event ledger, receipt command boundary and role catalog tests exist (offered as evidence 2026-11-13). No new work in this batch. The Supervisor has not judged this sufficient. |
| WS-DOM-03 guardian relationship/permission auditability | **DONE** (schema) | Append-only link/permission events, projection change refused without its event, effective view. GDN-01..18. Guardian legal authority remains Q-007 and is not encoded. |
| Transfer approval revoked/replacement approvals as immutable events | **DONE** (schema) | Immutable approval events plus separate revocation events, one current per kind, serialized on the case row. APR-01..13, APR-RACE-01, SEP-01..29. |
| Contact-change schema/function/tests | **DONE** (schema) | One-time proof, atomic command, audit, outbox, separate owner/executor/verifier roles. CC-01..42, CC-RACE-01. Concurrency against HMAC rotation and against an ownership switch is **NOT RUN**. |
| Durable Saga event schema and command/outbox/inbox boundaries | **PARTIAL** | Schema reconciled and per-recipient delivery implemented after C-01: `cp_12_saga_outbox_delivery.sql`, `workspace_inbox_projection.sql`, SAGA-01..11, SAGA-R01..R32, INB-01..22. The **service-level** behaviour of contract section 10 is still **NOT IMPLEMENTED** (snapshot consistency, destination staging, real process crash, partition, chaos, outage/restore/failover, projection-drift repair, quarantine resolution). The inbox application path is **fail-closed** pending a verified transport (H-05). |
| Source Workspace write freeze and in-flight write drain (database half) | **DONE** (schema), **corrected twice** | `workspace_transfer_freeze.sql`: durable freeze record, write-barrier trigger on all **32** student-scoped tables, in-flight transaction barrier with a recorded `barrier_watermark_txid`, token-bound idempotency, pre-switch-only unfreeze, and a permanent fence applied by the inbox projection after the switch. FRZ-01..FRZ-43 and WS-FRZ-BARRIER-01..04 in two modes; the race test's sensitivity was verified (without the barrier the `nofk` mode fails). **Two corrections are part of this row's history and must not be read out of it:** Batch 5 found five per-student tables reached only indirectly and unprotected (26 → 31 tables), and **Batch 8 found the barrier read only the NEW side of an `UPDATE`**, so a frozen student's rows could be moved to another student or orphaned with `student_id = NULL` — demonstrated as accepted, now refused on both sides with a forward-only ownership key (FRZ-38..FRZ-43; the pre-fix function fails FRZ-38). |
| Source Workspace write freeze beyond the database (API, workers, imports, exports, file mutations) | **NOT IMPLEMENTED** | Those surfaces do not exist in this repository (`backend/`, `frontend/`, `scripts/`, `tests/` contain only `.gitkeep`), so they cannot be frozen by Phase 2 work and are not claimed. What is claimed is that any surface reaching this database is refused. The outstanding-work count is reported by the caller, not observed by the database. |
| Freeze duration, drain timeout and acceptance thresholds | **DEFERRED** | OQ-E leaves these to measured design. Nothing is invented or enforced; the freeze has no timeout. |
| Freshness of every time-bounded security decision | **DONE** (schema) | A defect of this class was found three times and each instance was demonstrated before being fixed: the proof-receipt validity window (a receipt was consumed and applied four seconds after expiry), the one-time contact-change proof window, and `guardian_permissions_effective`, which is the guardian authorization read shape. All now read `clock_timestamp()` after the relevant row lock. RC-FRESH-01..04, CC-FRESH-01..03, CLK-01..03, each shown to fail against the pre-fix code. |
| Guard against reintroducing a transaction-start clock | **DONE** (schema) | CLK-01 scans the catalog — every SECURITY DEFINER function and every view — and fails by name, with one reviewed allowlist entry that writes a stored value and decides nothing. CLK-02 separately pins the previously defective windows. |
| Clock-skew tolerance for time-bounded decisions | **DEFERRED** | PS-5. No tolerance is implemented anywhere; comparisons are exact. |
| Authenticated private service channel for the verifier/adapter | **NOT IMPLEMENTED** | PS-6. No transport exists. `verifier_rt` was tested to hold no receipt-consumption and no governance-command privilege. |
| End-to-end revocation freshness across service handoffs | **NOT IMPLEMENTED** | PS-8. The database records revocation; there are no API, export, worker or notification services to propagate it to, so no freshness claim is made. |
| Student Credit ledger: non-negative spendable balance | **DONE** (schema) | Previously **untested** despite the guard existing — CRD-27 covered the balance identity, which is a different claim. Now CRD-39/40/41 serially (including a control that exactly the available balance IS accepted) and WS-CRD-LAST-01..05 concurrently. The no-lock control measures `debits=2 ledger=-1 available=-1`. |
| Student Credit ledger: compensating reversal tied to the original debit, student and entitlement | **DONE** (schema) | A defect was found and fixed: a reversal naming a different student was accepted. CRD-42/43. Bounded in severity by CRD-46c/46d, which prove no application role can write the ledger directly. |
| Student Credit ledger: one authoritative insert guard | **DONE** (schema) | The guard was defined twice, the weak copy reachable by loading the schema draft alone. Consolidated into the file that creates the table; CRD-47 asserts from the catalog that exactly one exists and still carries the balance check, student binding and row lock. |
| Student Credit ledger: append-only on UPDATE as well as DELETE | **DONE** (schema) | CRD-05 covered DELETE only. Now CRD-44/45. |
| OQ-CRD-2 disposition of a reserved entitlement after its period ends | **DEFERRED** | Undecided. No expiry, extension, forfeiture or automatic return is implemented; `expired_reserved_entitlements` only shows the affected rows. Decision request in `UNRESOLVED_ITEM_REGISTER.md`. |
| Workspace lifecycle and capacity archive/reactivation transitions | **DONE** (schema) | Archive with atomic capacity release and the reactivation command with counselor validation. ARC-01..17, CRD-01..31, WS-REACT-RACE-01, WS-CRD-LOCK-01/02. Suspension capacity treatment remains an open policy question. |
| Final-capacity-slot concurrency test | **DONE (schema/test)** | `workspace_capacity_last_slot_race.sh`; WS-CAP-RACE-01 passed in fresh GitHub Actions run 45030847506 on PostgreSQL 16.16; exactly one enrollment wins the final active-student slot. |

### MEDIUM
| Item | Status | Evidence / what remains |
|---|---|---|
| Assessment definition/versioning | **DONE** (schema) | AVQ-01..22. |
| Per-subject exam results | **DONE** (schema) | **This row previously said NOT IMPLEMENTED and that was stale**, which understated the project to a reviewer. `workspace_assessment_exam_draft.sql` implements `exam_definition_versions`, `exam_definition_version_subjects` and `exam_subject_results`, with composite foreign keys refusing cross-exam and cross-student subject rows declaratively, and a DEFERRABLE INITIALLY DEFERRED reconciliation trigger between the subject rows and the aggregate. EXM-01..42. |
| Immutable published exam blueprint | **DONE** (schema) | A published `exam_definition_version` is immutable and undeletable, and publication is refused unless the per-subject counts add up to the exam's own count. EXM-08..15. |
| Test analysis versions | **DONE** (schema) | `test_analysis_versions` and `test_analysis_response_findings` are append-only, so a reclassification is a new version rather than a mutation of an immutable submitted response. EXM-36..41. |
| Scoring algorithm and version recorded in every policy snapshot | **DONE** (schema) | Previously a snapshot only had to be a JSON object, and `{}` published successfully, so a historical score was unattributable. Every snapshot must now name an `algorithm` and a positive integer `algorithm_version`. EXM-42 additionally asserts the predicate is never NULL, because a CHECK constraint passes on NULL and the first version of it did return NULL for `{}`. |
| Which scoring algorithm names are permitted | **DEFERRED** | OQ-ASM-2, raised by this work. The shape is enforced; the value set is deliberately not. |
| Custom error taxonomy (counselor-defined error types) | **NOT IMPLEMENTED** | `test_responses.error_reason` carries a fixed enum plus a free-text `custom_error_reason`. There is no taxonomy table, so custom reasons are not reusable, countable across responses, or reportable as categories. Named in the assessment contract; still absent. |
| Rank, percentile and cohort comparison of exam results | **NOT IMPLEMENTED** | They need a cohort this Workspace may not hold, and no rule for it exists. Not claimed. |
| Scoring formulas, rounding and score validation | **NOT IMPLEMENTED, by design** | The database stores and compares snapshots. It never computes or validates a score, and no row in this table should be read as saying otherwise. |
| Curriculum Subtopic level | **DONE** (schema) | `subtopics` under `topics`, ordered within the parent, archivable rather than deletable. CUR-01..CUR-10. Scope decided by the Product Owner on 2026-11-15: subtopics only. |
| Curriculum Book/Edition, successor mapping, content ownership, subtopic mastery | **DEFERRED to Phase 7** (Product Owner, 2026-11-18, Option A; `LATER_PHASE`) — NOT IMPLEMENTED by decision; four governance questions still open. Earlier text: | WS-DOM-05. The contract is DRAFT / NOT APPROVED and its own open decisions cover these. Consequently the contract's isolation tests (platform content read-only to Workspace runtime; Workspace A cannot reach Workspace B's custom curriculum) **cannot** be run and are not claimed. |
| Deletion behaviour preserves educational history | **DONE** (schema) | There is no `ON DELETE` action anywhere in the Workspace schema, so every foreign key restricts. CUR-09 now asserts this from the catalog; previously it held by convention with nothing checking it. |
| Normalized PlanItem | **PARTIAL — schema/guard mechanics implemented and CI-verified; exact transition graph approved, implementation pending.** Six typed sources, immutable published versions, append-only status events, actor authorization and audit remain. A2/B1/C1/D1/E1 enforced; H-02 direct published inserts and H-03 publication/item races (both lock orders + both rollbacks) pass Actions run 45030847506 step 16. H-04 requires exact `(actor_kind, from_status, to_status)` rule; base `plan_item_transition_rules` remains fail-closed. PO approved exactly 21 tuples on 2026-11-22; exhaustive tests and implementation review remain. Runtime status-write path remains closed; no scheduling logic. |
| Transfer write barrier is asserted on BOTH SIDES of an UPDATE | **DONE** (schema) | **Batch 8 defect, measured before it was fixed.** The barrier resolved the owner from `NEW` on `UPDATE`, so an `UPDATE` rewriting the ownership column was judged by its destination: with the student frozen, moving a file or a study session to another student, and setting the owner to `NULL`, were all **accepted**. Rows could therefore leave a frozen student's dataset after the barrier watermark, which is the property the Saga contract depends on. Now both sides are asserted and the ownership key is forward-only for every writer (`NULL → value` only). FRZ-38..FRZ-43; reverting the function fails FRZ-38. |
| Transfer write barrier covers per-student tables reached INDIRECTLY | **DONE** (schema) | Five tables were unprotected because the barrier's table list came from a column scan: `student_plan_versions`, `test_responses`, `guardian_permissions`, `guardian_link_events`, `guardian_permission_events`. Coverage 26 → 31. FRZ-01b audits indirect reachability from the catalog and fails by name; FRZ-18b/18c test the new paths behaviourally. |
| No SECURITY DEFINER function owned by a superuser | **DONE** (schema) | `receipt_consume_grant_guard()` **was** owned by `postgres` because it is created before the role that should own it exists. Reassigned; search_path tightened to `pg_catalog, pg_temp`. SEC-01 asserts it for every definer function and fails naming any offender. |
| SECURITY DEFINER hygiene: pinned search_path, NOLOGIN owners, no PUBLIC execute | **DONE** (schema) | SEC-02, SEC-03, SEC-07. Two functions still carry `public` on their path; SEC-02b measures that no application role can `CREATE` there, so it is not exploitable, and SEC-02c tracks it as hardening rather than claiming it fixed. |
| Role and grant hardening | **DONE** (schema) | No application role owns a table (SEC-04); no Workspace role holds superuser/createrole/createdb/bypassrls (SEC-05); `PUBLIC` holds no table privilege (SEC-06); every table has a primary key (SEC-09). |
| Counselor-to-counselor isolation within one Workspace | **PARTIAL — schema-level fence verified; production authorization not approved.** Test-only principal assertion; RLS ENABLE+FORCE; mandatory RESTRICTIVE principal fence; exact bypass allowlist; unknown roles and PostgreSQL broad-data roles remain constrained. ISO-RLS-C3..C16 and Actions run 45030847506 step 15 pass. PS-1..PS-5, M-01 deployment separation, student read scope, worker identity and manager permission vocabulary remain open. |
| Object-level authorization, IDOR, uniform 404 | **NOT IMPLEMENTED** | API properties; no API exists in this repository. Not testable here and not claimed. |
| Background-job tenant context; file and notification ownership | **PARTIAL** (ownership only) | No background jobs, no file subsystem, no notification subsystem exist; the worker role's grants are tested but nothing runs as it. What Batch 8 did add is **ownership integrity** for the two tables: a file or notification row is bound to its student, that binding is forward-only, and both are inside the transfer write barrier. Job tenant context remains NOT IMPLEMENTED. |
| Trigger-based guards versus the table owner and superuser | **LIMITATION, RECORDED** | Every guard is a trigger or a CHECK, and a table owner can disable triggers. SEC-08 asserts the limitation is real rather than claiming containment, so the threat model stays honest. Containing these identities is operational credential control, outside the database. |
| Contact change serialized against HMAC rotation | **DONE** (schema) | Designed in and documented, but never executed until Batch 7. CID-RACE-A1/A2/A3: the contact change's `FOR SHARE` on `identity_write_gate` blocks `begin_identity_hmac_rotation()`, and a contact change during maintenance mode is refused. Removing the gate lock fails the race. |
| Contact change serialized against the ownership switch | **DONE** (schema) | CID-RACE-B1/B2/B3: the contact change's `FOR UPDATE` on `student_ownership` blocks `switch_student_ownership()`; the generation then advances, ownership moves, and a contact change citing the pre-switch generation is refused. Removing the ownership lock fails the race. |
| No plaintext contact and no key material in the database | **DONE** (schema) | CID-01..CID-03: no text column can hold a plaintext contact; fingerprints are pinned to 32 bytes and the contact is bytea ciphertext; the key-version tables carry no bytea and text only as an opaque `*_ref` or a CHECK-pinned enum. `key_manager_ref` is a non-secret KMS identifier, the external-custody shape PS-3 should use. |
| Key-version transitions and contact collision handling | **DONE** (schema) | CID-04 exactly one active HMAC key version, a second refused. CID-05 global identity unique per `(key_version, fingerprint, grade)` across `active` and `transfer_pending` claims — so two students may share a fingerprint in `student_contact_index`, but not live claims on it in the same grade under one key. |
| No secret material in the repository | **PARTIAL** (repository check, NOT implementation evidence) | **Failed in CI at `fc3416ed`** (two fixture findings, the local run having been made before `git add`). Corrected: fixtures replaced and marked under a per-line, contact-only exception; history **content** scanning implemented (1,361 blobs; 110 contact-shaped fixture strings excepted individually by hash; no credential, key or PEM block in history); a Batch 7 allowlist defect fixed ("synthetic" anywhere on a line exempted every pattern); shallow clone fails closed; CI checkout `fetch-depth: 0`. Local PASS and GitHub Actions success at `467a029`. Historical fixtures remain in history (REPO-HIST-CONTACTS, Product Owner). A pattern scan proves the absence of shapes, not of secrets. |
| Production key management: algorithm, key policy, rotation schedule, revocation source | **DEFERRED** | PS-1..PS-4. Rotation is tested as a mechanism only. No algorithm, policy, schedule or revocation source is invented, and no cryptographic strength is claimed. |
| Rotation recovery across a process crash | **NOT IMPLEMENTED** | Needs a process; none exists. What is covered is that a refused contact change leaves the proof unconsumed with no command reservation and no audit row. |
| Curriculum subtopics, normalized planning constraints, explicit PlanItem relation | **PARTIAL** (draft schema, synthetic) | Subtopics: CUR-01..10. PlanItem: `workspace_plan_items_draft.sql` per decision WS-PLAN-01/B — exact 21-edge PO-approved graph seeded; PLN-H4 exhaustive 98-combination matrix (21 accepted, 77 refused; 84 setup transitions); WS-PLN-RACE-01..03 and WS-AUTHZ-RACE assignment/role/membership revocation races pass run #912 on `377656fdc949fce20834a49aa9450da1048af4bf`; independent Supervisor review passed for synthetic DB guard. Production caller binding/privileged identity operations and student edit authority remain open. No scheduling constraints or scheduling engine logic. |
| Activity taxonomy and class participants | **DONE** (schema) | Typed FK-backed sources, `class_participants`, `class_session_participants`. ACT-01..26. Class recurrence rules remain open. |
| Credit lifecycle: archive return, reserved entitlement, reactivation | **DONE** (schema) | CRD-01..38, WS-CRD-LOCK-01/02. The reversal window rule is approved and tested to the microsecond including equality at the deadline (OQ-CRD-1 RESOLVED 2026-11-14). The entitlement **period source** is **NOT IMPLEMENTED** and the production path is fail-closed (H-02, OQ-CRD-3 OPEN). What happens to a reserved entitlement after its period ends is **NOT IMPLEMENTED** (OQ-CRD-2 OPEN). |
| Credit purchase, renewal, refund execution and payment reconciliation | **DEFERRED** | Phase 21/22 per PD-2026-11-13-F. |
| File scan/quarantine, notification generation and permission fencing | **PARTIAL** (schema) | Batch 8, OPS-01..OPS-24, OPS-45/46. Enforced: file facts immutable, `quarantined → available → archived` forward-only with `archived` terminal, no file or notification deletion; notification recipient restricted to an active member, the student the notification is about, or a verified guardian **of that student**; no plaintext contact in a payload at any depth; recipient/subject/payload immutable after writing; the transfer write barrier now covers notifications, which was impossible before the table named a student. **Not implemented:** the scan service that clears a quarantine, notification generation itself, and delivery-time re-authorization (OPS-NOTIF-DELIVERY). |
| Retention policy schema integration | **PARTIAL** (schema, fail-closed) | Batch 8, OPS-30..OPS-51. `retention_categories` + immutable `retention_policy_versions` (nine phase 1 categories, every one `needs_decision` with a NULL duration; `approved` impossible without duration, action, approval reference and effective date; status cannot be flipped by UPDATE), `retention_entity_types` giving the legal-hold polymorphic reference enforceable integrity, hardened holds, and `assert_destructive_disposition_allowed()` refusing on non-destructive action / unregistered type / missing target / live hold / no approved policy. **Q-020 is still what blocks everything destructive**, which is the contract's required behaviour rather than a workaround; no role may execute the gate or write a hold (OPS-DISP-AUTH, OPS-HOLD-AUTH). |

### Supervisor findings on head `8abbbe3` (remediation batch 2026-11-14)
| Finding | Status | Evidence |
|---|---|---|
| C-01 Saga delivery per recipient | **DONE** (schema) | `outbox_event_recipients`, delivery keyed `(event_id, workspace_id)`, completion only when all recipients acknowledge. SAGA-R01..R32. |
| H-01 archive clock read before the entitlement lock | **DONE** | Clock read after the lock; WS-CRD-LOCK-01/02, sensitivity verified against the pre-fix code. |
| OQ-CRD-1 exact boundary (Supervisor correction, 2026-11-14) | **DONE** | The approved rule is extracted into `credit_reversal_window_end()` / `credit_reversal_eligible()` and tested with explicit timestamps: deadline minus one microsecond eligible, the exact deadline eligible, plus one microsecond ineligible, monotonic across the window, identical in four time zones, and no second copy of the interval inside the command. CRD-32..CRD-38. The command's post-lock `clock_timestamp()` read and WS-CRD-LOCK-01/02 are unchanged. |
| H-02 entitlement period source | **DONE as fail-closed**; the source itself is **NOT IMPLEMENTED** | Production path refuses (OQ-CRD-3); caller-supplied period is synthetic-only and role-gated. CRD-28..31, WS-ROLE-18/19. |
| H-03 outbox acknowledgement authorization | **DONE** | Declared-recipient check, send-before-acknowledge check, per-recipient idempotency and conflict refusal. SAGA-R01..R03, R11, R12. |
| H-04 activation timestamp and lock order | **DONE** | One authoritative timestamp read after the locks, used for enrollment start, entitlement and audit. CRD-01/01b. |
| H-05 inbox trust boundary | **DONE as fail-closed**; verified transport is **NOT IMPLEMENTED** | Production entry point refuses (OQ-SAGA-1, PS-1..PS-4/PS-6); synthetic path role-gated. INB-02a/b/c/d. |
| H-06 / M-01 reactivation counselor and idempotency | **DONE** | Counselor role required, counselor bound to the command and compared on replay. CRD-07a/b/c, CRD-11b, CRD-12b. |

## 4. Later-phase implementation gates (not Phase 2 implementation claims)

The following are required before their corresponding production features/pilot, but Phase 2's responsibility is to define the contract and tests:
- production KMS/HSM, key custody, cryptographic verifier and backfill/revocation drills;
- HTTP API authentication/RBAC/object authorization and E2E IDOR/file/export/notification tests;
- durable Saga workers, the freeze/drain **controller** (the database freeze boundary it drives is implemented; the controller, its outstanding-work accounting and its timeouts are not), snapshot/staging service, crash recovery;
- production Workspace credentials, secret rotation/revocation and pool eviction;
- independent backup/restore, failover, split-brain, RPO/RTO and measured capacity on the selected target;
- legal/tax/privacy approval of numeric retention and Iranian guardian/age rules;
- D-014 written Product Owner authorization before any real student data.

These items must remain visible as downstream gates; their absence must not be described as production readiness.

## 5. Product Owner / legal decisions that must remain explicit

- Q-007: detailed Iran age/guardian/evidence/dispute/student-rights matrix.
- Q-020 / OQ-F2: numeric category retention periods, named legal/privacy reviewer and deletion approver.
- OQ-D: RPO/RTO, replication mode, failover mode and split-brain authority.
- OQ-E: freeze/drain timeout and recovery thresholds.
- OQ-B: production KMS/HSM and key custody implementation details.
- Conflict-of-interest policy if one principal holds multiple transfer approval roles.
- Exact activity/assessment taxonomy where product behavior is not already determined.
- Credit purchase/refund/renewal and cancellation policy values.

No value may be invented to make the checklist appear complete.

## 6. Integration safeguards

- Work only on the Phase 2 draft branch until a separately approved integration plan exists.
- Do not merge PR #12 or close PR #8–#11 without Product Owner authorization.
- Do not force-push/rebase the long-running branch without an explicit history-rewrite plan.
- Verify exact branch HEAD, base HEAD, compare status and CI on the final SHA.
- Keep D-014 synthetic-only; do not start Phase 3.
- A green mergeability flag is not a phase approval.


## 6A. Newly added contract coverage (2026-11-10)

- `control_plane/CONTACT_CHANGE_REVERIFICATION_CONTRACT.md`
- `transfer/TRANSFER_APPROVAL_IDENTITY_AUTHORITY_CONTRACT.md`
- `transfer/TRANSFER_SAGA_OUTBOX_INBOX_RECOVERY_CONTRACT.md`
- `workspace/WORKSPACE_GOVERNANCE_EVENT_CONTRACT.md`

These contracts improve design completeness but do not satisfy schema, executable-test, CI or runtime evidence rows above. The approval SQL's current non-empty-reference checks remain insufficient; the Workspace governance event model is not yet implemented. Exact branch SHA and CI must be refreshed after all later SQL/test changes.

## 7. Gate rule

Phase 2 may be recommended **APPROVED** only when all Phase 2 design/schema requirements are closed, every unresolved decision is either approved or explicitly deferred with a named downstream gate, the draft schema/test tree passes fresh CI on the exact final SHA, PR/canonical-document reconciliation is complete, and the independent Supervisor review has no open HIGH design/schema findings.

If a bounded set of non-critical design details remains but is explicitly constrained and does not block the next phase, a **CONDITIONAL PASS** may be considered. Any unresolved HIGH security/data-integrity/tenant-boundary defect means **NOT READY**.

**Current status: NOT READY.**


## 8. Open decision register

The consolidated list of unresolved Product Owner and specialist inputs, with recommendations and required authority, is maintained in `PHASE2_OPEN_DECISIONS.md`. This register does not make decisions or assign unapproved values.


## 9. Educational domain contract references

The required educational-domain design targets are now explicit:
- `workspace/ASSESSMENT_DOMAIN_CONTRACT.md` — assessment versioning, response integrity, deterministic scoring and per-subject exam results.
- `workspace/DETERMINISTIC_PLANNING_DOMAIN_CONTRACT.md` — normalized planning inputs, explicit PlanItems, replayability and explainability.
- `workspace/CURRICULUM_DOMAIN_CONTRACT.md` — complete curriculum hierarchy, ownership, versioning and mastery evidence.

The current Workspace SQL skeleton has not yet been reconciled with these contracts; design documents do not close WS-DOM findings.


## 10. Additional Workspace domain contracts

- `workspace/ACTIVITY_CLASS_DOMAIN_CONTRACT.md` — activity taxonomy, class participation, recurrence, attendance and assignment scope.
- `workspace/STUDENT_CREDIT_COMMERCIAL_LIFECYCLE_CONTRACT.md` — CRD vs fiat separation, payment-to-credit reconciliation and commercial lifecycle.
- `workspace/CAPACITY_LIFECYCLE_CONTRACT.md` — capacity dimensions, reservations, archive/reactivation and transfer capacity coordination.

The current SQL skeleton does not implement these complete lifecycles; all open product values remain explicit in `PHASE2_OPEN_DECISIONS.md`.


## 11. Governance event/projection status — 2026-11-10

The Workspace event ledger now has a draft transactional projection materializer for membership roles, permissions and lifecycle. Its dedicated non-login owner and least-privilege grants are part of the provisioning draft. This is not a trusted authorization service and no application role is granted execute.

Exit criteria still require:
- cryptographic or otherwise independently verifiable authentication and authority assertions bound to actor, target, action, scope, policy and event;
- explicit role/permission grantability matrix and anti-self-escalation rules; **Product Owner policy decision now accepted 2026-11-10** in `workspace/PO_DECISION_ROLE_GRANTABILITY_MATRIX_2026-11-10.md`; enforcement, trusted adapter and executable tests remain NOT IMPLEMENTED;
- trusted API/service adapter and object-level authorization tests;
- concurrent revoke-vs-read freshness/linearization tests;
- guardian legal authority, per-child permissions and revocation semantics after Q-007 is resolved;
- fresh CI on the latest branch head.

Until these pass, WS-DOM-02/03 remain HIGH and the phase gate remains **NOT READY**.


### 11.1 Latest verification — 2026-11-10

CI run #519 passed all 13 PostgreSQL workflow steps on commit `d45753924513f9920f714b966361b9697e8264d5`. Governance projection and role-privilege assertions passed. This is evidence for the SQL draft only. The remaining exit criteria listed above are still open; WS-DOM-02/03 remain HIGH and the phase gate remains **NOT READY**.


### 11.2 Trusted governance assertion contract

`workspace/WORKSPACE_GOVERNANCE_AUTHORIZATION_ASSERTION_CONTRACT.md` is now the required design target for authenticated governance commands. It does not close the gate: signature/issuer verification, proof receipt storage/consumption, role grantability policy, trusted adapter, API tests and guardian legal policy remain unimplemented. Application EXECUTE remains prohibited.


---

## 12. Supervisor reconciliation — 2026-12-03

This section supersedes earlier status snapshots where they conflict with the current exact-branch evidence.

### Current gate and evidence
- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**. D-014: synthetic-only.
- G-16 branch head 909b76c209b007eadcefa82d221e426befefe265 remains Revision 3, not Revision 4; no workflow run/status was returned for that SHA.
- PR #14 head bcb2019383f662ef871ccf124584d37f6946cdc4 passed Actions run #702 (45033036753). The reviewed Workspace SQL blobs are identical on the G-16 branch. This is synthetic SQL evidence only.
- Supervisor branch containment run #709 on 91a0cd1 failed at INB-16 because the Inbox test still called archive as runtime after runtime EXECUTE was revoked. Follow-up test callers were corrected; no exact-head CI run has been observed after those fixes. Containment is implemented but not CI-verified.

### Current blockers
1. **CRITICAL — WS-LIFECYCLE-ACTOR-01:** pre-remediation runtime grants let SECURITY DEFINER archive/reactivation commands trust caller-supplied actor membership IDs without verified-principal or object-scope checks. Supervisor branch revokes application EXECUTE and grants only the dedicated NOLOGIN synthetic identity; exact-head CI and full principal/object authorization remain required.
2. **HIGH — G-16:** ownership-generation proof, independent Read Fencing, LE-1/LE-2/LE-3 lock-order remediation and X-05/X-06/X-07 remain open. Revision 3 is not approved.
3. **HIGH — WS-AUTHZ-RACE-01:** plan-item guards evaluate authority without locking the dependent authorization rows. Remediation is mandatory before production plan writes; keep writer NOLOGIN synthetic-only.
4. **HIGH — WS-REV-01:** approved G-15 decisions are now recorded: multiple explicit Review Series per Activity, series-start anchor, calendar-day offsets from Workspace-local start date, separate execution/result, approved result vocabulary and independent mastery_before/mastery_after. The Phase 2 Review Series/Review schema and duplicate-generation invariant remain unimplemented.
5. **HIGH — WS-PROGRESS-RISK-01:** G-17 Option A was approved: Phase 2 typed Progress base facts; Phase 16 formulas/indicators/thresholds/Risk Engine. Opaque progress_snapshots.metrics JSONB is insufficient. Mastery scale and manual Risk Assessment permission remain open; risk writes fail-closed.
6. **WS-ISO-01:** production verification remains fail-closed pending Platform Security decisions.
7. **WS-MIG-01:** Alembic is the mandatory first Phase 3 entry task, not a Phase 2 exit deliverable.

### Required disposition
No Phase 2 approval, no Phase 3 start, no production lifecycle/plan/G-16/Risk writes and no real student data until the blocking items are implemented, exact-head tested and independently accepted.


## Supervisor follow-up — 2026-12-04

The implementation branch now contains synthetic-only G-15/G-17 slices, PlanItem K1-K4 authorization locking, and LE-1/LE-2/LE-3 lifecycle lock-order remediation. Actions run #788 has passed the G-15/G-17, PlanItem race and lifecycle lock-order steps at the latest observation; full workflow is still in progress.

The following remain mandatory before Phase 2 approval:
1. Full lifecycle authenticated-principal equality and object-level authorization; runtime EXECUTE stays revoked.
2. G-16 ownership-generation proof, independent Read Fencing and transfer lifecycle matrix.
3. Production WS-ISO-01 verifier/key lifecycle approval and implementation.
4. G-15 starter authority, execution vocabulary and correction-history decisions.
5. G-17 full typed Progress inventory/provenance, mastery scale and manual Risk Assessment policy.

D-014 synthetic-only remains mandatory. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED. This implementation branch and Draft PR #15 are not approval to merge or deploy.

## Final CI reconciliation — 2026-12-04

Full PostgreSQL 16 workflow run **#797** succeeded on implementation commit `787ce67f40154b6a0637705118dab94c57bcce93`. It covered the Control Plane and transfer suites, Workspace RLS/tenant isolation, write-barrier races, WS-PLAN-01, G-15/G-17 domain tests, PlanItem authorization revocation races, LE-1/LE-2/LE-3 lifecycle lock ordering, Student Credit entitlement lifecycle and the credit lock-boundary race.

The only change after that tested commit is test-script cleanup (removing an unused role variable and clarifying that the credit lock probe must use the NOLOGIN synthetic executor). Exact-current-head run **#798** is pending; do not label the current head green until it completes.

**Gate remains Phase 2 NOT READY / Phase 3 NOT AUTHORIZED.** CI success verifies the synthetic test suite, not production readiness.

### Current verification
PostgreSQL 16 full workflow run #797 succeeded on commit 787ce67f40154b6a0637705118dab94c57bcce93, including G-15/G-17, WS-PLAN-01/WS-AUTHZ-RACE-01, lifecycle lock-order, credit lifecycle and credit lock-boundary tests. Current head run #798 is pending.

### Gate blockers
Full lifecycle principal/object authorization, G-16 ownership-generation proof and Read Fencing, production WS-ISO-01 verifier/key approval, and open G-15/G-17 PO policies remain unresolved. Keep runtime writes disabled and D-014 synthetic-only.

---

## 2026-12-10 current implementation evidence addendum

This addendum supersedes older CI/status statements above only where they conflict. The implementation branch is PR #15 (`implementation/phase2-supervisor-remediation-2026-12-04`). PostgreSQL 16 Actions run #851 succeeded on exact implementation SHA `adf788457d8bb0350dc1d1ba696647a8acead53f`, including the Review/Progress test file, PlanItem authority-race suite, lifecycle lock-order suite and lifecycle containment tests. This is synthetic-only database evidence; it does not demonstrate a production service, trusted caller path or production data safety.

### Updated blockers confirmed by the current branch

1. **G-15 — OPEN/BLOCKING:** synthetic Review Series schema and idempotent generation are present and tested in run #851. Starter authority, execution vocabulary/actor authority, correction/reschedule/result history, offset configuration, midnight/DST and mastery scale remain open.
2. **G-11 / WS-PLAN-01 — SYNTHETIC DB IMPLEMENTATION / TEST / REVIEW PASS; PRODUCTION BOUNDARY OPEN/BLOCKING:** the exact 21 PO-approved tuples are seeded and immutable to application/runtime identities; the exhaustive 98-combination matrix (21 accepted, 77 refused), 84 setup transitions, WS-PLN-RACE-01..03 and WS-AUTHZ-RACE assignment/role/membership revocation races passed run #912 on `377656fdc949fce20834a49aa9450da1048af4bf`. Independent Supervisor review passed for the synthetic DB guard and tests. Production caller binding/privileged NOLOGIN identity operations (Platform Security / Operations) and student edit authority (Product Owner) remain unresolved; runtime remains synthetic-only.
3. **G-16 — OPEN/BLOCKING:** normalized DailyRoutine counter/event model, trusted actor path, ownership-generation proof and independent Read Fencing remain unimplemented/unapproved. No runtime path is enabled.
4. **G-17 — OPEN/BLOCKING:** typed read-only Progress projection and fail-closed legacy Progress/Risk writes are tested. Assignment/Activity append-only event history is not implemented. Product Owner decisions require immutable event history and derived-only overdue, but transition/actor/system trust/time policies and stored-overdue schema reconciliation remain unresolved.
5. **Lifecycle — CRITICAL/BLOCKING for runtime:** synthetic-only EXECUTE containment and LE-1/LE-2/LE-3 lock-order tests passed. Verified-principal equality, responsible-counselor scope, reactivation authority and the Platform Security command-execution boundary remain unresolved.
6. **Production trust boundary — BLOCKING:** WS-ISO-01 production verifier/key, authenticated adapter and background identity remain fail-closed pending Platform Security decisions. D-014 synthetic-only continues.
7. **Integration and documentation:** PR #15 is still Draft/unmerged and targets the Supervisor review branch. PR disposition/integration and final independent exact-head review remain required.

**Gate decision:** Phase 2 **NOT READY**. Phase 3 **NOT AUTHORIZED**. No merge, production deployment, real student data or production write path is authorized by this evidence.

## 2026-12-10 — G-17 overdue schema Option A implementation note

Product Owner selected Option A and the canonical schema/test change is present on PR #15. This closes only the persisted-enum/index mismatch at draft-schema level, verified by PostgreSQL 16 Actions run #946 on exact SHA 57ae0f2cabb4db19b8dc094fe5caa2f022080f50. A later documentation-only reconciliation requires a fresh exact-head run. It does not close G-17 Assignment/Activity event history, transition graph, actor/system identity, overdue calculation semantics, G-16 ownership/read-fencing, Lifecycle actor/object authorization, WS-ISO-01 production controls, G-15 remaining policy, G-26 migration evidence, or PR integration. Phase 2 remains NOT READY; Phase 3 is not authorized; D-014 synthetic-only remains mandatory.


## 2026-12-10 — G-17 overdue schema decision and implementation

The Product Owner explicitly selected Option A for the separate G-17 overdue schema reconciliation. The canonical Workspace draft schema excludes `overdue` from persisted Assignment/Activity lifecycle states, and the Activity due-date partial index excludes it. G17-OVERDUE-01..03 were added to the Activity source regression suite. Exact-head PostgreSQL 16 CI for this implementation is pending. Historical run #946 tested a withdrawn experiment and is not current evidence. This closes only the schema-level mismatch after CI and independent review; overdue read-model semantics and Assignment/Activity event implementation remain open. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## 2026-12-10 — G-15 independent review gate update

G-15 has a synthetic-only implementation and earlier CI evidence, but is not accepted for Phase 2 exit. G15-M01 Option A `(original_activity_id, idempotency_key)` is implemented and verified by PostgreSQL 16 run #1061 on exact HEAD `cb87f22522167223df71fa047b9411114651b507`; G15-M02 two-session concurrency/rollback/negative-control coverage passed run #1042 and reran in #1061. Remaining Product Owner semantics and human actor authority stay fail-closed. No production Review writes. Phase 2 remains NOT READY.

## 2026-12-10 — G-26 phase boundary clarification

`MIGRATION_G26_ACCEPTANCE_CONTRACT.md` remains a later-phase acceptance contract. G-26 migration implementation, clean-install/upgrade/recovery evidence and lock/volume measurement are **LATER_PHASE**, not Phase 2 exit deliverables. Alembic is a stated project preference; the framework and pinned version are not yet a verified approved implementation choice. At Phase 3 entry, confirm the framework/version and execute the full acceptance contract before any runtime deployment. This does not authorize migration implementation or production DDL during Phase 2.

## 2026-12-10 — G-16 independent review gate update

G-16 revision 3 received an independent static review (`G16_INDEPENDENT_REVIEW_2026-12-10.md`). The design is suitable only for continued documentation/decision work; it is not approved for implementation or runtime. X-06 ownership-generation currency proof and post-switch Read Fencing are absent; X-03 / PS-1..PS-8 production principal and Platform projection trust channel remain unavailable; the 299 test IDs are planned, with zero G-16 tests executed. PO decisions X-01, U-01..U-10, X-02, X-04 and X-05 remain open; LE-1..LE-3 are not all closed/accepted. G-16 remains OPEN/BLOCKING. No SQL, migration, runtime grants or production keys. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-10 — G-17 and Lifecycle review gate

G-17 and Lifecycle remain Phase 2 blocking gates. G-17 requires explicit PO schema reconciliation for overdue, approved Assignment/Activity transition and actor matrices, trusted worker/system identity, effective-time semantics, then immutable event-ledger implementation and PostgreSQL 16 acceptance tests. Lifecycle requires Platform Security approval of a trusted command boundary, PO authorization matrix for Archive/Reactivation, verified-principal binding, target-level counselor/manager checks, and clean-database non-superuser end-to-end tests. Current lifecycle containment must remain unchanged; do not grant Runtime EXECUTE. The latest review documents are `G17_INDEPENDENT_REVIEW_2026-12-10.md` and `LIFECYCLE_AUTHORIZATION_INDEPENDENT_REVIEW_2026-12-10.md`. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-10 — Exact-head test evidence and remaining gates

PR #15 exact HEAD `574cf33e018f3f96de3617920b9ef9e71dbc27fb` passed Actions runs #1022/#1023. This is positive evidence for the existing PostgreSQL 16 workflow, including sequential Review Series tests; it does not close G15-M02 because no two-session Review generation race is wired. G15-M01 still requires a PO decision on idempotency namespace. G-16 remains design-only with 299 planned and zero executed tests; ownership/read fencing, trusted projection/principal channel, PO semantics and lock-order gates remain open. No phase gate is changed: Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-10 — G15-M02 concurrency closure

PR #15 exact HEAD `8843aa16953d4c7dda4fb98dea6b328c7b9f1db8` passed GitHub Actions run #1042 (`48610738567`). Four new G-15 two-session assertions passed: same-key replay, alias-key generation, rollback recovery, and a measured no-lock negative control. G15-M02 is closed for the tested scenarios. G15-M01 remains open pending PO decision on the Series-start idempotency namespace. G-16 remains design-only with 299 planned acceptance IDs and zero executable G-16 tests. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.



## Run #1082 exact-head verification — 2026-12-11

GitHub Actions workflow run **#1082** (run ID `48629267389`) completed with **SUCCESS** on exact commit `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`. The `postgres-draft-tests` job completed successfully, including step 17, **Apply Workspace draft and run schema regression suite**. This verifies that the current Workspace draft schema and the wired schema regression suite execute successfully on PostgreSQL 16 at that exact commit. The run did not execute a separate G-17 Assignment/Activity event-ledger suite because no such event implementation exists. G17-OVERDUE-01..03 are part of the Activity source test suite wired by the schema/source test step; the workflow step passed.

**G17-H01:** schema-level reconciliation is now implemented and CI-verified on the exact commit; pending independent static review only. No production migration or retained legacy data conversion is covered.

The earlier pending-decision statement is superseded. Phase 2 remains NOT READY because G-17 policy/event gates, G-16 and lifecycle gates remain open. Phase 3 remains NOT AUTHORIZED.

## 2026-12-11 — G17-H01 closed for draft-schema scope

Product Owner Option A has been implemented and independently re-reviewed. Exact-head PostgreSQL 16 Actions run #1082 (`48629267389`) on `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778` passed G17-OVERDUE-01..03, as shown in the job log. G17-H01 is closed only for the draft-schema and synthetic test scope. No production migration or retained historical-data conversion was reviewed.

Phase 2 remains NOT READY because G-17 transition/actor/event/provenance/read-model gates, G-16 and lifecycle security gates remain open. Phase 3 remains NOT AUTHORIZED; D-014 synthetic-only.

## 2026-12-11 — G-17 exit-criteria correction after Product Owner Option A

The Product Owner has now approved the Assignment/Activity MVP transition and actor matrix (Option A) in `G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`. This resolves the **policy-definition** portion of the transition graph requirement; unlisted edges remain denied. Parent/guardian and Worker/system have no state-changing authority. Caller-supplied actor IDs are prohibited; actor and object scope must be derived/checked at the trusted command boundary.

The G-17 exit criterion is still **NOT MET**: Platform Security has not approved the trusted command-execution boundary; overdue read-model semantics and `as_of` rules remain open; append-only Assignment/Activity event schema/commands and their PostgreSQL 16 acceptance tests are absent; actor provenance and complete typed Progress source coverage are incomplete. No runtime grant, production key, migration, API/Worker write or real data is authorized.

The earlier statements that the transition matrix is still awaiting Product Owner approval are superseded by this addendum. Overall Phase 2 remains NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-11 — G-17 overdue policy criterion update

The Product Owner approved Option A for deterministic overdue read-model semantics. Mark the **policy decision** subcriterion complete; do not mark the G-17 exit criterion complete. G-17 still requires Platform Security approval of the trusted command boundary, append-only Assignment/Activity event schema/commands, exact-head PostgreSQL 16 acceptance tests, actor provenance, typed Progress source completeness and independent review. This approval is policy-only and authorizes no production write path, grant, key, migration, deployment or real data. Phase 2 remains NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


---

## 2026-12-11 — Current G-17 exit-criteria disposition

This addendum supersedes older G-17 policy-status text above while preserving historical review evidence.

| G-17 criterion | Current status | Exit evidence still required |
|---|---|---|
| Assignment/Activity transition and actor policy | **POLICY APPROVED** (PO Option A, 2026-12-11) | Trusted authenticated command boundary; verified principal binding; object/tenant scope guards; executable positive/negative tests |
| Overdue schema reconciliation | **CLOSED — draft-schema scope** | No production migration or historical-data conversion is covered |
| Overdue read-model policy | **POLICY APPROVED** (PO Option A, 2026-12-11) | Read-model/API implementation; `as_of` reproducibility tests; DST/local-time validation tests |
| Append-only Assignment/Activity event ledger | **NOT IMPLEMENTED / BLOCKING** | Typed event schema, DB-enforced append-only rules, atomic event+projection commands, idempotency, concurrency, RLS and rollback tests |
| Progress source/provenance | **PARTIAL / BLOCKING** | Assignment/Activity event facts; verified actor provenance for new events; preserve unknown historical actor/time |
| G-17 independent acceptance | **NOT ACCEPTED** | Exact-head PostgreSQL 16 CI and independent static/security review after implementation |

G-17 remains OPEN/BLOCKING. The approved policy matrix does not authorize implementation until Platform Security approves the trusted command boundary. No Phase 2 exit approval follows from policy closure alone.

**Other blockers:** G-16 ownership currency and post-switch Read Fencing; PS-1..PS-8 production principal/projection trust channel; Lifecycle trusted execution and actor/object authorization; WS-ISO-01 production controls; G-15 remaining policy; retention/legal authority; migration and PR integration evidence.

**Current gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


---

## 2026-12-11 — G-16 lock-order remediation closure (bounded)

The previous exit-criteria text that marked LE-1/LE-2 unproven and LE-3 pending is superseded for the current PR #15 source by `G16_LOCK_ORDER_REVIEW_FOLLOWUP_2026-12-11.md`.

| Finding | Current disposition | Evidence boundary |
|---|---|---|
| LE-1 archive lock order | **CLOSED — draft SQL + synthetic test** | Separate Student-then-Enrollment locks; exact-head run #1126 logged PASS. |
| LE-2 synthetic activation lock order | **CLOSED — draft SQL + synthetic test** | Separate Student-then-Enrollment locks; exact-head run #1126 logged PASS. |
| LE-3 activation wrapper pre-lock | **CLOSED — wrapper remediation + fail-closed test** | Unlocked identity read; resolver still raises under OQ-CRD-3. No successful activation accepted. |
| G16-M02 | **CLOSED for LE-1..LE-3 only** | Does not certify all R-ORD-1..4 obligations or other Workspace commands. |

Exact evidence: Actions run #1126, run ID `48729867486`, exact SHA `67db835b7f3279196264bbb317bcc5c6e300de5b`; job `postgres-draft-tests` ID `149796295090`; dedicated lifecycle lock-order step SUCCESS. Logs report PASS for WS-ACT-RACE-01 and LE-1/LE-2/LE-3.

**Unchanged blockers:** G16-H01 X-06 currency proof and post-switch Read Fencing / X-07 transfer; G16-H02 X-03 and PS-1..PS-8; G16-H03 no implementation and 299 planned/zero executable G-16 acceptance tests; G16-M01 remaining detailed semantics; lifecycle trusted principal/object authorization.

**Gate remains:** G-16 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-11 — Critical G-16 post-cutover Read Fencing finding (RF-01)

Independent review of the current Workspace and Control Plane drafts identified **RF-01 — CRITICAL / OPEN / BLOCKING**. The source freeze is a write barrier only: FRZ-21 permits reads while frozen; counselor RLS does not check the current Control Plane owner/generation; the permanent local fence is applied only after the ownership-switch inbox event is processed. If delivery is delayed after the Control Plane N→N+1 switch, the old source Workspace may still allow former-counselor reads.

Required before Phase 2 approval:
1. Platform Security approves an explicit read-ownership proof (online authoritative check or signed bounded-freshness read lease); otherwise source reads must be deny-all.
2. Every direct SELECT, guessed-ID, list/search, report/aggregate, export, file, notification and worker read path is inventoried and enforces the same trusted fence.
3. PostgreSQL 16 and service-level tests withhold source inbox delivery after cutover and prove old-source denial, including stale/expired proof, Control Plane outage, replay, revocation, pooled connections and cutover/read races.
4. Independent review confirms RLS, SECURITY DEFINER functions, role grants, object-storage authorization, queues and background jobs cannot bypass the fence.

The detailed finding is `G16_TRANSFER_READ_FENCING_INDEPENDENT_FOLLOWUP_2026-12-11.md`; proposed test requirements RF-READ-01..10 are in `G16_ACCEPTANCE_TEST_PLAN.md` and are not yet executable.

X-07 is separately open: `G16_TRANSFER_DATA_PRODUCT_OWNER_DECISION_2026-12-11.md` presents A-D for G-16 definitions/versions/events and actor/idempotency mapping. No option is selected; manifest exclusion remains temporary fail-closed behavior. OWN-24 is blocked.

**Gate:** G-16 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. No production trust, keys, grants, transfer import, migrations or real data.


---

## 2026-12-17 — G17-H04 Product Owner policy closure (implementation remains open)

The Product Owner explicitly confirmed the final G17-H04 policy set on 2026-12-17. This addendum supersedes only statements that describe the following Product Owner policy inputs as unresolved; it does not close G17-H04 implementation or security acceptance.

- **Correction authority — B:** original event author or currently responsible counselor may append a corrective event, with mandatory Platform-controlled reason code and explicit reference to the original event; current verified identity and scope are rechecked. Original event remains immutable.
- **Assignment `reviewed` — B:** responsible counselor confirms actual performance of the reported activity, not quality, correctness, mastery or learning outcome.
- **Due-date change — B:** student may request; only currently responsible counselor may approve and change the official due date. Request, rejection/approval and change history are auditable.
- **Reason-code governance — A:** Platform alone defines/manages the official controlled vocabulary; Workspace/counselor cannot add or modify codes. Applicable code mandatory; explanatory note optional.

**G17-H04 remains HIGH/OPEN/BLOCKING for implementation acceptance:** Platform Security-approved trusted command boundary, append-only Assignment/Activity event schema, atomic event/projection commands, due-date request/history implementation, code catalogue specification, exact-head PostgreSQL acceptance tests, actor provenance and independent review remain required. No SQL/API/runtime write/grant/production trust/migration/deployment/real-data authorization follows from these policy decisions.

**Unchanged gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING.
