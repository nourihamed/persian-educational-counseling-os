<!-- supervisor continuation overlay 2026-12-28 — normalized G15 occurrence schema -->
## Supervisor continuation overlay — 2026-12-28 (G15 Template/Occurrence structural increment)

- Added `workspace_review_series_occurrences_draft.sql` and `tests/workspace_review_series_occurrences_tests.sql`; wired a dedicated PostgreSQL 16 CI step in `.github/workflows/phase2-schema-tests.yml`.
- The new structure adds a `legacy_date_only` / `template_versioned` discriminator. Existing Series default to legacy and are not reinterpreted. Template-versioned Series carry composite Template/Version identity and local-time/temporal-rule snapshot columns.
- `review_series_occurrences` stores one normalized occurrence record with local date/time, IANA timezone, UTC offset, UTC instant, DST-fold choice/evidence, resolver version and tzdb release. `reviews.occurrence_id` is composite-FK bound to the same Series and Student. Occurrence rows reject UPDATE/DELETE/TRUNCATE and validate persisted UTC/local/offset consistency. FORCE RLS has no policies and no application grants.
- The legacy `start_review_series` and `generate_review_for_offset` commands are unchanged. No trusted command yet creates a Template-versioned Series and all its occurrences/Reviews atomically. Exact Published-Version/active-Template validation and actor authorization are not implemented at the command boundary; DST-fold resolver truth also requires a trusted versioned resolver.
- WS-REV-01 remains **OPEN / BLOCKING**. This is partial synthetic schema work, not G15 acceptance. Dedicated occurrence CI run is pending on current exact head; do not claim tests passed until exact-head run and job logs confirm.
- G15-OUTBOX-01 remains **OPEN / BLOCKING**. RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 remain CRITICAL / OPEN / BLOCKING. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
- No migration, deployment, production Runtime/Worker grant, notification delivery, merge, main-branch change or real student/customer data is authorized.

---

<!-- supervisor current-head overlay 2026-12-27; supersedes prior head/CI summaries where they conflict -->
## Supervisor current-head overlay — 2026-12-27 (G15 review)

- PR #15 is OPEN / DRAFT / UNMERGED; base `supervisor/phase2-independent-review-2026-12-03`; head branch `implementation/phase2-supervisor-remediation-2026-12-04`; reviewed head `1979b838112146fa40522c606a1b6d5309879c1e`; `mergeable=false`.
- GitHub Actions run #1571 (ID `52148925406`) completed SUCCESS on that exact head via `push`, job `postgres-draft-tests`. It runs existing draft suites and the register consistency check; it does not contain dedicated G15 Template lifecycle, atomic Series+all-Reviews, notification Outbox/Relay/Inbox, Dispatcher, or delivery-vs-transfer race suites.
- Added `docs/phase2/G15_CURRENT_HEAD_SUPERVISOR_REVIEW_2026-12-27.md`. G15 policy decisions are approved, but current implementation remains partial synthetic-only. `start_review_series` accepts caller-supplied cadence offsets; it does not resolve a Published Template version; Series creation is separate from per-offset Review generation; approved cancellation/replacement/completion and date/time+UTC/DST behavior are not implemented in the inspected G15 SQL.
- **WS-REV-01 remains OPEN / BLOCKING** with its acceptance evidence expanded to cover approved Template/version, atomic Series+Reviews, lifecycle, temporal, idempotency and cadence-bound contracts.
- **G15-OUTBOX-01 is OPEN / BLOCKING**: the Workspace-local Outbox/Relay/central Inbox topology is documented but no G15 Outbox/Relay implementation or dedicated tests were found. Keep notification writes and delivery disabled.
- RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 Production principal/verifier trust remain CRITICAL / OPEN / BLOCKING. RUNTIME-WRITE-01 and G17-H04 remain HIGH / OPEN. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
- No migration, deployment, production key/verifier, Runtime/Worker write enablement, notification delivery, merge, main-branch change or real student/customer data is authorized.

---

<!-- supervisor exact-head overlay 2026-12-23; supersedes prior 2026-12-23 overlay -->
## Supervisor exact-head overlay — 2026-12-23 (run #1550 reconciliation)

This overlay supersedes older CI/head metadata and policy-status summaries below where they conflict; it does not close technical/security blockers.

- PR #15 is **OPEN / DRAFT / UNMERGED**, base `supervisor/phase2-independent-review-2026-12-03`, head branch `implementation/phase2-supervisor-remediation-2026-12-04`; intermediate PR HEAD after the first documentation reconciliation pass was `9d26f6d7925417e6d3f5111d7de23f366e8af7e7`; subsequent register/state reconciliation commits advanced the branch; `mergeable=false`.
- GitHub Actions run #1550 (ID `51291647723`) completed **SUCCESS** on the immediately preceding code/documentation SHA `dbc6658b619543af2dcaed86e1879d9cd244aa6f`, event `push`, job `postgres-draft-tests`; all 34 workflow steps completed successfully. The subsequent two commits only reconcile `UNRESOLVED_ITEM_REGISTER.md` and `PROJECT_STATE.md`; exact-head CI for the new documentation head is pending. Run #1550 is draft PostgreSQL regression evidence only, not production trust/read mediation or Phase 2 acceptance.
- G-15 Product Owner policy decisions were approved on 2026-12-12. Older entries below that describe starter/status/correction/cadence/mastery policy as undecided are superseded by `PRODUCT_OWNER_APPROVAL_G15_G17_2026-12-12.md` and the approved G-15 brief. Product approval does not close implementation/security dependencies.
- G-15 implementation remains incomplete: `start_review_series` accepts caller-supplied cadence offsets rather than resolving a selected validated/versioned Workspace/counselor template and recording its version snapshot. Trusted responsible-counselor binding, event/correction infrastructure and production authorization remain absent. Keep these paths synthetic-only/fail-closed.
- G17-M01 Product Owner policy decisions are approved, but the 93 family-specific acceptance cases remain design-only. Existing G17 tests prove selected RLS/privilege containment and explicit NULL actor projection, not positive A3/B1/D3/E2 business-actor workflows. ExamResult C4 remains no-application-write/fail-closed.
- **RF-01**, **LIFECYCLE-ACTOR-01**, and **WS-ISO-01 production principal/verifier trust** remain **CRITICAL / OPEN / BLOCKING**.
- **RUNTIME-WRITE-01** and **G17-H04** remain **HIGH / OPEN**. G-16 remains **DESIGN ONLY / NOT APPROVED**. D-014 remains synthetic-only.
- Phase 2 remains **NOT READY**; Phase 3 remains **NOT AUTHORIZED**. No real student/customer data, production keys/verifier, runtime write enablement, migrations, deployment, merge or main-branch change is authorized.

---

<!-- supervisor exact-head overlay 2026-12-18 -->
## Supervisor exact-head overlay — 2026-12-18

This overlay supersedes older CI/head metadata and status summaries below where they conflict; it does not silently close any item.

- PR #15 remains **OPEN / DRAFT / UNMERGED**, base `supervisor/phase2-independent-review-2026-12-03`, head branch `implementation/phase2-supervisor-remediation-2026-12-04`.
- Exact reviewed pre-reconciliation head: `be5fd728e301128bd05fcaeb6a2904f8507509d4`.
- Actions run #1546 (ID `50250151661`) passed on that exact SHA: `postgres-draft-tests`, 34 successful workflow steps. This is draft PostgreSQL regression evidence only.
- A documentation-only update to `PROJECT_STATE.md` has since been committed as `281cbfce5f2d476f8483bf98fea64252274fcf13`; exact-head CI for that newer commit was not yet returned at the time this overlay was prepared. Do not attribute run #1546 to the newer SHA.
- G17-M01 Product Owner policy choices are recorded, but the 93 family-specific acceptance cases remain design-only. Existing G17 tests prove selected RLS/privilege containment and explicit NULL actor projection, not positive A3/B1/D3/E2 business-actor workflows. ExamResult C4 remains no-application-write/fail-closed.
- **RF-01** and **LIFECYCLE-ACTOR-01** remain **CRITICAL / OPEN / BLOCKING**; **WS-ISO-01 production principal/verifier trust** remains **CRITICAL / OPEN / BLOCKING**.
- **RUNTIME-WRITE-01** and **G17-H04** remain **HIGH / OPEN**. G-16 remains **DESIGN ONLY / NOT APPROVED**. D-014 remains synthetic-only.
- Phase 2 remains **NOT READY**; Phase 3 remains **NOT AUTHORIZED**. No real student/customer data, production keys/verifier, runtime write enablement, migrations, deployment, merge or main-branch change is authorized.

---

# Unresolved-item register — Phase 2

**Date:** 2026-11-18
**Updated:** 2026-12-18 — exact PR #15 head `7487b436737442f1d0913f4535a9cc702f395f27` passed push-triggered PostgreSQL 16 draft CI run #1539 (ID `50126673030`), 34 steps / 0 failures. The run is linked by GitHub metadata to PR #15; no pull_request-event run was returned. This register update is a later documentation-only commit and requires its own exact-head CI. Production trust boundaries remain open.
**Written by:** the implementation agent. This is **not** a Supervisor review and **not** a Product Owner decision.
**Machine-readable twin:** `docs/phase2/unresolved_items.json` (same items, same fields; the JSON is authoritative for tooling, this file for reading).

## How to read this register

Three rules govern it, and they are the reason it exists:

1. **Documenting an item does not close it.** Every item below is closed only by its named decision owner.
2. **Nothing here has been decided by the implementation.** Where a recommendation appears, it is a recommendation *to* the decision owner and nothing in the code assumes it.
3. **"Implementation may continue" is not "the question is answered."** It means the undecided part is held fail-closed and only the safe, unrelated part of the work proceeds. The fail-closed behaviour of each item is stated under *Held how*.

One item below is marked **FACTUALLY CORRECTED** rather than open or resolved: a claim this project had been repeating turned out to be false when measured. It is flagged rather than quietly fixed.

---

## Summary table

| Item | Title | Status | Impact | May work continue | Decision owner |
|---|---|---|---|---|---|
| Q-007 | Parent/guardian access matrix and legal authority | PARTIALLY DECIDED | HIGH | Yes, fail-closed | Product Owner + Iranian legal counsel |
| Q-020 | Tenant data-retention periods | PARTIALLY DECIDED | MEDIUM now, HIGH at offboarding | Yes | Product Owner + legal/tax/privacy |
| OQ-CRD-2 | Reserved entitlement after its period ends | OPEN | Billing correctness HIGH | Yes, nothing implemented | Product Owner |
| OQ-CRD-3 | Source of the entitlement duration | OPEN | Billing correctness HIGH | Yes, fail-closed | Product Owner |
| OQ-SAGA-1 | Canonical wire format and signing | OPEN | HIGH | Yes, fail-closed | Platform Security + Product Owner |
| OQ-SAGA-2 | Resolution of a quarantined inbox event | OPEN | HIGH | Yes, no release path | Product Owner + Platform Security |
| OQ-ASM-1 | Item-bank ownership and `item_ref` | OPEN | MEDIUM | Yes, no cross-boundary reference | Product Owner |
| OQ-ASM-2 | Which scoring algorithms are permitted | OPEN | MEDIUM (correctness) | Yes, shape enforced, values not | Product Owner |
| WS-DOM-05 | Curriculum Book/Edition, successor mapping, content ownership | PARTIALLY DECIDED | MEDIUM (correctness, isolation later) | Yes — Phase 7 | Product Owner; four governance questions remain |
| WS-PLAN-01 | Normalized PlanItem versus opaque `plan_content` JSON | PARTIALLY DECIDED | HIGH for the product promise | Yes — implementation required in Phase 2 | Product Owner decision recorded; implemented at `d75d039`; F-01..F-04 at `8df7d5e`; F-05 at `38f2561` and `fe08a77`, accepted at architecture-review level; decisions A2/B1/C1/D1/E1 implemented 2026-11-20; WS-PLAN-01 not accepted |
| WS-ISO-01 | Counselor-to-counselor isolation inside one Workspace | PARTIALLY DECIDED | **CRITICAL, BLOCKING** — decision B (test-only key) implemented 2026-11-20 at schema level; production verification fail-closed (PS-1..PS-4); not independently reviewed | Other work only; gate may not pass | Product Owner (decided B) + Platform Security (PS-1..PS-4) |
| OQ-D | Control Plane topology — numeric objectives | PARTIALLY DECIDED | HIGH at operation | Yes, schema only | Product Owner + operations |
| OQ-E | Transfer cutover — boundary, duration, thresholds | PARTIALLY DECIDED | HIGH | Yes; boundary now implemented | Product Owner + operations |
| PS-1 | Signature algorithm | DEFERRED | HIGH | Yes, fail-closed | Platform Security + Product Owner |
| PS-2 | Algorithm allowlist values | DEFERRED | HIGH | Yes, nothing hard-coded | Platform Security |
| PS-3 | Issuer-key registry | DEFERRED | HIGH | Yes, no key material stored | Platform Security |
| PS-4 | Key provisioning, rotation, revocation | DEFERRED | HIGH | Yes, mechanism only | Platform Security |
| PS-5 | Clock-skew allowance | DEFERRED | MEDIUM | Yes, zero tolerance | Product Owner + Platform Security |
| PS-6 | CA, trust store, mTLS identity | DEFERRED | HIGH | Yes, no transport exists | Platform Security |
| PS-7 | Verifier/adapter deployment topology | DEFERRED | MEDIUM | Yes, nothing to deploy | Platform Security + Product Owner |
| PS-8 | Revocation source and propagation | DEFERRED | HIGH | Yes, no freshness claimed | Product Owner + Platform Security |
| M-05 | Duplicate JSON object keys not rejected at raw ingress before JSONB | OPEN | MEDIUM (technical debt) | Yes, non-blocking | Supervisor (closure review) |
| M-06 | No single canonicalization vector source shared by SQL and Python | OPEN | MEDIUM (technical debt) | Yes, non-blocking | Supervisor (closure review) |
| WS-DOM-02 | Role source of truth and trusted authorization | PARTIALLY DECIDED | HIGH | Yes, fail-closed | Platform Security + Product Owner (Issue #13) |
| TRANSFER-EXC-AUTH | Who may authorize an approval-conflict exception | OPEN | HIGH | Yes, exception impossible to enable | Product Owner |
| PR-8-11-DISPOSITION | Disposition of PR #8–#11 | OPEN | Process only | Yes, no PR touched | Product Owner on Supervisor advice |
| BRANCH-SYNC | PR #12 branch is behind main by 2 commits, zero net content | OPEN | None technical; reporting integrity | Yes | Product Owner |
| WS-REV-01 | G15 Template/version, atomic Series+Reviews, lifecycle, temporal and full-intent idempotency implementation gaps | OPEN | HIGH / BLOCKING; no production write authority | Yes, synthetic-only only | Implementation agent / Supervisor / Product Owner / Platform Security |
| G15-OUTBOX-01 | Workspace-local transactional notification Outbox and tenant-scoped Relay are design-only | OPEN | HIGH / BLOCKING; notification delivery disabled | Yes, synthetic-only only | Implementation agent / Supervisor / Platform Security |
| WS-MIG-01 | No migration framework; drafts plus a CI load order | DEFERRED | Schema drift risk; mandatory Phase 3 entry gate | Yes, draft-only until migrations exist | Supervisor (phase) |
| OPS-HOLD-AUTH | Who may place and who may release a legal hold | OPEN | HIGH at pilot; zero today | Yes, nobody can write the table | Product Owner + legal |
| OPS-DISP-AUTH | Who authorizes and who executes an irreversible disposition | OPEN | HIGH at pilot; zero today | Yes, the gate is uncallable | Product Owner + operations |
| OPS-RETENTION-SCOPE | Disposition completeness beyond the primary row | OPEN | HIGH at pilot, as incompleteness | Yes, completeness not claimed | Product Owner + operations (after OQ-D) |
| OPS-NOTIF-DELIVERY | Delivery-time re-check of notification authority and generation | OPEN | HIGH once delivery exists | Yes, insert-time rule only | Product Owner + Platform Security |
| REPO-HIST-CONTACTS | Contact-shaped test fixtures remain in Git history | OPEN | LOW; not credentials | Yes, each excepted by hash | Product Owner |
| WS-AUTHZ-RACE-01 | K1 Student -> K2 Assignment -> K3 Membership -> K4 Role locks implemented with revocation races | OPEN | Production plan writes remain blocked; exact-head CI pending | Yes, only while plan writes stay NOLOGIN synthetic-only | Supervisor |
| WS-LIFECYCLE-ACTOR-01 | Lifecycle actor binding incomplete; runtime EXECUTE contained; LE-1/LE-2/LE-3 lock-order tests passed exact-head run #1126 | OPEN | CRITICAL: verified-principal/object-scope authorization still absent | Only NOLOGIN synthetic execution; no operational runtime use | Supervisor / Platform Security / PO |
| WS-PROGRESS-RISK-01 | Typed read-only Progress projection implemented; source actor/provenance and policy gaps remain | PARTIALLY_DECIDED | HIGH: complete typed fact set, actor provenance and G-17 event/time policy incomplete; Risk writes fail closed | Synthetic read-only projection only; no Risk writes or mastery formulas | Implementation agent / Product Owner / Supervisor |
| G-16 | DailyRoutine counter ledger design, ownership-generation proof and Platform trust dependencies | OPEN | HIGH / BLOCKING for G-16 | Design-only; no schema/runtime writes; synthetic-only | Supervisor / Product Owner / Platform Security |
| PROGRAM-PLAN-AUTHORITY-01 | ProgramTemplate, ProgramVersion and StudentPlan authority/provenance | OPEN | HIGH / BLOCKING under RUNTIME-WRITE-01 | Synthetic-only; no production writes | Supervisor / Product Owner / Platform Security |
| NOTIFICATION-RECIPIENT-READ-01 | Recipient-level notification and preference read isolation | OPEN | HIGH under RF-01 | Fail-closed; no notification delivery | Supervisor / Platform Security |
| AUDIT-ACTOR-ATTRIBUTION-01 | Verified-principal binding for Runtime audit-event actor attribution | OPEN | HIGH | Synthetic-only; direct Runtime INSERT remains a draft finding | Supervisor / Platform Security |

---

## 1. Product Owner decisions

### Q-007 — Parent/guardian access matrix and legal-authority verification
**Status:** PARTIALLY DECIDED. The high-level policy is accepted (Option A, per OQ-G and the 2026-11-07 decisions): access is scoped per child and per permission, with expiry, revocation and audit; private counselor notes are hidden by default; sensitive, financial and assessment data need independent permission.
**Why it is still unresolved:** the detailed matrix by age and legal status under Iranian law, the acceptable evidence of guardianship and the process for verifying it, the conflict and revocation rules, and the exact read/action scopes.
**Impact:** HIGH. Guardian authority is an authorization input. A guessed matrix discloses a minor's educational, financial and assessment data to a third party, and disclosure cannot be undone.
**Held how:** `student_guardian_links` carries no effective permission grant, guardian projections are fail-closed, and no parent-facing surface exists.
**Options:** (A) commission the legal review now and derive the matrix from it; (B) ship a minimum matrix — overall progress, weekly execution, exam trend, critical alerts — under written acceptance of the legal risk; (C) drop the parent panel from the MVP.
**Recommendation: A.** Phase 23 is far away, so nothing is blocked by waiting, and a legally wrong matrix cannot be corrected after the data has been shown.

### Q-020 — Tenant data-retention periods and criteria for dropping tenant roles
**Status:** PARTIALLY DECIDED. D-017/D-018 settled the principle: no automatic role deletion, a five-step lifecycle, data minimisation, per-category rules, extensions only by recorded decision.
**Why it is still unresolved:** every duration is NEEDS-DECISION or LEGAL-REVIEW, the reviewers are not appointed, and the approver of role deletion is not recorded.
**Impact:** MEDIUM for Phase 2; HIGH at first offboarding, where the choice is between destroying audit evidence too early and keeping personal data indefinitely.
**Held how:** no Phase 2 artifact deletes tenant data or drops a tenant role, and no duration is enforced anywhere.
**Options:** (A) set per-category durations now, after legal and tax review; (B) one conservative interim period for everything; (C) wait until the offboarding feature is scheduled.
**Recommendation: A.** The draft schedule already enumerates the categories, so what remains is review, not design — and a single interim number would be wrong for billing and audit records in particular.

### OQ-CRD-2 — Disposition of a reserved entitlement after its original period ends
**Status:** OPEN. Archiving inside the reversal window returns the credit; outside it, the entitlement is held as reserved. What happens when that reserved entitlement's original period elapses is undecided.
**Impact:** low for security, high for billing correctness: the wrong rule silently gives away or silently destroys paid credit.
**Held how:** reactivation against a reserved entitlement is implemented and tested; no expiry, extension or automatic return exists, and nothing reads the elapsed period.
**Options:** (A) expire, no return; (B) expire, return the credit; (C) hold indefinitely until reused or released; (D) extend the period by the archived duration.
**Recommendation: D.** It matches what the counselor paid for — a quantity of service rather than a wall-clock window — it cannot destroy paid credit, and unlike (C) it stays bounded.

### OQ-CRD-3 — Source of the entitlement duration
**Status:** OPEN. Activation must set a period; whether it comes from the product, the counselor's plan, the program, or an explicit parameter is undecided.
**Impact:** low for security, high for billing correctness.
**Held how:** the production entry point `activate_student_enrollment()` is fail-closed — `resolve_student_entitlement_period()` raises `feature_not_supported` and names OQ-CRD-3. The working path exists only as `activate_student_enrollment_synthetic()`, which demands the period explicitly and is restricted to the synthetic executor role under D-014.
**Options:** (A) the purchased product/plan carries it; (B) the counselor sets it per student within plan bounds; (C) the program template carries it; (D) a platform default with per-product override.
**Recommendation: A.** It keeps the billing rule in the billing domain, where the money and the audit trail already live, and leaves (B) available later as a bounded override.

### OQ-SAGA-2 — Resolution of a quarantined inbox event
**Status:** OPEN. An event that fails verification or integrity is quarantined; who may inspect, release or discard it, and on what evidence, is undecided.
**Impact:** HIGH in both directions. A release path is an authenticated-transport bypass if its authority is undefined; with no path at all, one bad event can strand a student's ownership.
**Held how:** quarantine records the outcome and stops the projection. No release or discard command exists. Forward recovery is operator re-drive at the Control Plane, which never alters the event.
**Options:** (A) no release path — the Control Plane re-issues a new event; (B) two-person operator release with recorded evidence; (C) platform-admin release with audit.
**Recommendation: A.** It preserves the immutable-event guarantee and needs no new authority, because re-drive and re-issue already exist. (B) and (C) both create a privileged path that would then have to be defended.

### OQ-ASM-1 — Item-bank ownership and the meaning of `item_ref`
**Status:** OPEN. Whether the item bank is platform-owned, Workspace-owned or external is undecided, and that determines what referential integrity is even possible.
**Impact:** MEDIUM. A Workspace-owned bank referenced without integrity is exactly the unrestricted polymorphic reference the brief forbids; a platform-owned bank crosses the tenant boundary and needs its own authorization rule.
**Held how:** `item_ref` is a constrained text reference inside the Workspace, with no cross-database foreign key and no claim of integrity against an external bank. The immutable question set itself is implemented and tested.
**Options:** (A) Workspace-owned with a real foreign key; (B) platform-owned shared bank with licensing and read authorization; (C) both, distinguished by a reference kind with integrity enforced per kind.
**Recommendation: A.** It is the only option that yields enforceable integrity inside Phase 2's tenancy model, and (C) can be added later without rewriting it.

### OQ-ASM-2 — Which scoring algorithms are permitted, and how their versions are governed
**Status:** OPEN, raised by the Batch 4 work on 2026-11-14. Nothing recorded which algorithm produced a
score: a scoring policy snapshot of `{}` was accepted and published. Every snapshot must now name an
`algorithm` and a positive integer `algorithm_version`.
**Why it is still unresolved:** the database deliberately does not constrain *which* algorithm names are
permitted, who may introduce one, or what a version increment means. Those are product decisions about
scoring behaviour, and the database never computes or validates a score.
**Impact:** low for security, medium for correctness and auditability — without a governed set, two
Workspaces could use one name for different behaviour, and a historical score would stop being
attributable to a known rule.
**Held how:** the shape is enforced (EXM-01..07, EXM-42); the value set is not. No scoring algorithm is
implemented anywhere.
**Options:** (A) a platform-level registry of algorithm names and versions that the snapshot references;
(B) a fixed allowlist in the schema, extended only by migration; (C) free-form names, governed by process.
**Recommendation: A.** It makes a historical score attributable to a named, versioned rule without
freezing the set in the schema, and it is the only option under which a reviewer can later tell what
`algorithm_version: 2` actually meant.

### TRANSFER-EXC-AUTH — Who may authorize a transfer approval-conflict exception
**Status:** OPEN. Separation of duties forbids the same actor from both requesting and approving a transfer. Whether an exception may ever be granted — by whom, on what evidence, with what audit — is undecided.
**Impact:** HIGH. An exception path is a bypass of the one control that stops a single actor moving a student between Workspaces unilaterally.
**Held how:** `transfer_approval_conflict_exceptions` exists with `CHECK (enabled = false)`, so no role can enable an exception. The table exists only to give the decision somewhere to land; today it grants nothing.
**Options:** (A) no exception, ever — a conflict is resolved by involving a second actor; (B) platform-admin exception with recorded justification; (C) two-person platform-admin exception.
**Recommendation: A.** The control exists precisely for the single-actor case. If operations genuinely require an exception, (C) is preferable to (B) because it does not rest on one administrator's judgement.

---

## 2. Architecture decisions with open numbers

### WS-DOM-05 — Curriculum Book/Edition, version successor mapping and content ownership
**Product Owner decision (2026-11-18): Option A — DEFER TO PHASE 7. Gate impact: `LATER_PHASE`.** Book/Edition, explicit curriculum-version successor mapping, and platform-versus-Workspace content-ownership metadata are not to be implemented in Phase 2. This resolves the Phase 2 blocker classification, not the four governance questions below.

**Still requiring explicit Product Owner decisions before Phase 7:** (1) source of reference-content ingestion; (2) whether Workspace may fork reference nodes or only overlay them; (3) who approves curriculum changes; (4) whether subtopic-level mastery is mandatory in MVP. No proposed default is approved by this decision. Until then, retain Topic-level mastery as the MVP requirement and do not invent a content licensing/ownership policy.

**Status:** OPEN. `CURRICULUM_DOMAIN_CONTRACT.md` is marked **DRAFT / NOT APPROVED**. Its canonical
hierarchy is Grade → Subject → Book/Edition → Chapter → Topic → Subtopic, and the contract itself records
that the skeleton had Subject → Chapter → Topic with "no Book/Edition or Subtopic".
**What was built on 2026-11-15, and what was not.** The Product Owner scoped the work to **subtopics only**.
`subtopics` exists, is ordered within its parent topic, is archivable rather than deletable, and is tested
(CUR-01..CUR-10). **Not built:** Book/Edition, explicit curriculum version successor mapping,
platform-versus-Workspace content ownership metadata, and subtopic-level mastery evidence.
**Why the rest is still unresolved:** the contract's own section 7 leaves open whether books/editions are
MVP-managed or imported from a controlled source, whether a Workspace may fork reference nodes or only
overlay them, who approves curriculum changes, and whether subtopic-level mastery is mandatory in MVP.
**Impact:** low for security as it stands; medium for correctness and for tenant isolation once shared
reference curriculum exists, because "platform content is read-only to Workspace runtime roles" and
"Workspace A cannot read or write Workspace B's custom curriculum" cannot be tested while the ownership
structures are absent.
**Held how:** mastery stays at topic level. Every foreign key restricts deletion, so no curriculum node can
be deleted out from under the history referencing it — CUR-09 asserts that from the catalog rather than
trusting it, by failing if any foreign key in the schema has a non-default delete action.
**Options:** (A) approve the contract and build this in **Phase 7 (Curriculum)**, where the roadmap puts it;
(B) build Book/Edition now, deferring only mastery and licensing; (C) drop Book/Edition from MVP.
**Recommendation: A.** Phase 7 is the roadmap's own home for curriculum, and the open items are licensing
and governance questions needing the content owner rather than a schema decision. Building Book/Edition now
would commit to an import model and an ownership model nobody has chosen, and that is hard to reverse once
curriculum rows reference them.

### WS-PLAN-01 — Normalized PlanItem versus today's opaque `plan_content` JSON
**Product Owner decision (2026-11-18): Option B — BUILD THE DATA MODEL IN PHASE 2. Gate impact: `BLOCKING` until implementation and tests pass.** The approved PlanItem source set is `topic`, `subtopic`, `activity`, `exam`, `review`, `assignment`. Each PlanItem must reference exactly one source through a typed nullable FK; unrestricted polymorphic `source_type/source_id` is prohibited.

**Approved item statuses:** `planned`, `in_progress`, `completed`, `partially_completed`, `deferred`, `skipped`, `cancelled`. **Approved deferral reasons:** `insufficient_time`, `schedule_conflict`, `prerequisite_not_mastered`, `difficulty`, `illness_or_absence`, `resource_unavailable`, `higher_priority_task`, `student_requested`, `counselor_adjustment`, `other`. `deferred` requires a reason; `other` may carry an explanatory note. These vocabularies do not authorize scheduling logic in Phase 2.

**Decisions implemented 2026-11-20 (Product Owner: WS-PLAN-01 A2/B1/C1/D1/E1; WS-ISO-01 "B with a test-only key").**
- Plan actors and item authors must be the **verified principal**.
- A2, B1, C1, D1 and E1 are enforced.
- Undetermined transitions are refused and recorded as open.
- Both items are **NOT ACCEPTED** and `BLOCKING` until independent review.

**F-05 accepted 2026-11-20 at architecture-review level (Supervisor review of `fe08a77`; CI runs 44705627331, 44705633469 success).** WS-PLAN-01 as a whole is **not** accepted and stays `BLOCKING`. Open decisions (not made by the implementation agent):
- who may provision or assume `ws_<key>_synth_plan_writer` and `ws_<key>_plan_migrator` (Platform Security / Operations);
- a non-superuser provisioning procedure (Platform Security / Operations);
- production superuser control and audit (Operations / Platform Security);
- WS-ISO-01 caller binding, with ISO-GAP-01, ISO-GAP-02 and ISO-GAP-03 (Platform Security).

**F-05 follow-up 2026-11-20 (Supervisor review of `38f2561`: F-05 not closed).** Owner roles were checked only for a direct member. Now:
- every membership chain from the nine application roles is walked, whatever the INHERIT/SET/ADMIN options, and any path to an owner or privileged identity is named;
- all nine roles must match their expected attributes;
- their memberships must be exactly the three login → service grants;
- the bootstrap aborts on any pre-existing mismatch.

Tests: F05-17..23 and F05-BOOT-15..20, with negative controls.

**Corrected 2026-11-19 for Supervisor finding F-05 (HIGH) on `8df7d5e` — still NOT ACCEPTED, still `BLOCKING`.** The privileged identities were checked with `pg_has_role(current_user, role, 'MEMBER')`, which any direct or indirect member passes, and the bootstrap trusted an existing role as it found it. Now:
- the session must **be** the role, and on every write the role must have no membership in either direction and none of LOGIN, SUPERUSER, CREATEROLE, BYPASSRLS, REPLICATION, CREATEDB or INHERIT;
- the bootstrap aborts on an unsafe existing role and repairs nothing;
- it then checks the whole boundary (`plan_identity_boundary_violations`) in the same transaction, so a violation leaves no identity record.

Tests: F05-00..F05-16 and F05-BOOT-01..14, each with a negative control. **Open (Platform Security / Operations):** who may provision, hold or assume these identities outside the synthetic test harness.

**Corrected 2026-11-18 for Supervisor findings F-01..F-04 on `d75d039` — still NOT ACCEPTED, still `BLOCKING`.** F-01 (CRITICAL, actor impersonation): the runtime could write plan items and transitions and the actor was whatever the row said; now no application identity may write either (a NOLOGIN synthetic identity is the only writer, then checked by role membership — tightened by F-05 to identity), and `actor_kind='student'` is refused outright. F-02 (HIGH): the runtime may no longer name `content_model`, and `legacy_json` is accepted only from the NOLOGIN migration identity. F-03 (MEDIUM): publishing an empty normalized version and recording status on draft items are refused pending Product Owner decisions. F-04 (MEDIUM): historical rows are classified `legacy_json` when the column is added; `WS_PLAN_01_MIGRATION_NOTES.md`, PLN-M01..M08.

**Implemented 2026-11-18 (draft SQL; local evidence only; NOT yet independently verified — the gate impact stays `BLOCKING` until CI on the resulting SHA and the Supervisor's review confirm it).** `workspace_plan_items_draft.sql`: `plan_items` with the six typed, student-bound source foreign keys and an exactly-one-source CHECK; item definitions insert-only, added only to a draft; a change is a new version naming the version it supersedes, with a reason and an author; status transitions append-only, sequence-numbered, with actor, timestamp and reason, and current status derived; normalized versions carry no JSON, output JSON derived (`plan_version_rendered`); legacy JSON only on explicit `legacy_json` versions, which cannot follow a normalized one. Tests: PLN-C1..C4, PLN-01..PLN-63 (61 PASS lines) and WS-PLN-RACE-01..03, each rule with a measured negative control. **Not built, because the decision does not cover it:** scheduling, ranking, conflicts, generation, a transition graph, priority, dependencies, provenance, carry-forward.

**JSON policy:** normalized PlanItem is authoritative for new plan versions. Preserve legacy `plan_content` only for historical compatibility/migration. Do not keep two independently editable sources of truth; any JSON needed for printing/output must be derived. Published PlanVersions remain immutable. Item changes and status transitions must be auditable with actor, timestamp and reason.

**Status:** OPEN. `DETERMINISTIC_PLANNING_DOMAIN_CONTRACT.md` is marked **DRAFT / NOT APPROVED**. Its
section 1 requires that planning inputs and outputs "must be modeled as first-class domain data, not hidden
inside an opaque JSON blob", and section 4 specifies a normalized PlanItem with **typed nullable foreign
keys and exactly-one-source constraints** — explicitly not an unrestricted polymorphic reference. Today
`student_plan_versions.plan_content` is `jsonb`, which is the shape the contract rejects.
**Impact:** low for security; **high for the product's core promise.** With the plan in a blob there is no
referential integrity from a plan item to the topic, activity, exam or review it schedules, no per-item
status, no machine-readable deferral reason, and no way to answer "what was originally planned, what
changed and why" by query — which the master prompt's sections 31, 72 and 81 require.
**Held how:** Plan and PlanVersion identity, version numbering, immutability of a published version and
version history all exist and are tested. `plan_content` is stored but **nothing in the database interprets
it**, so no scheduling behaviour is implied or claimed. `student_plan_versions` is now covered by the
transfer write barrier through its plan (FRZ-01c, FRZ-18b).
**Options:** (A) build normalized `plan_items` in **Phase 12 (Planning Engine)**; (B) build the plan_items
**data model** now in Phase 2 — typed FKs and exactly-one-source constraints, no scheduling logic;
(C) keep `plan_content` as the authority and accept that plan contents have no referential integrity.
**Recommendation: B.** The data model is a Phase 2 concern and the engine is not — the same split already
worked for Activity, whose typed source columns and exactly-one-source CHECK were built in Phase 2 while
nothing generates activities yet. Deferring the shape is what makes it expensive, because by then
`plan_content` blobs exist and must be migrated. (C) is the only option that conflicts with the contract
outright. Nothing is built against this recommendation.

### WS-ISO-01 — Counselor-to-counselor isolation inside one Workspace — CRITICAL, BLOCKING
**Status:** OPEN. **Severity: CRITICAL as a design finding, and BLOCKING for the Phase 2 gate** (Supervisor
instruction of 2026-11-18: it must not be treated as an ordinary future enhancement). The requirement is
approved and unambiguous — master prompt §3; `API_AUTHORIZATION_CONTRACT.md` §4 *"Counselor reads/writes are
restricted to students with active counselor assignment"* and §6 *"Counselor cannot read another counselor's
student absent explicit scope"*; the role-grantability matrix *"a Counselor is confined to assigned students"*.
**What the database does about it, measured:** it **fails OPEN**. The single Workspace runtime role, shared by
every counselor, holds `SELECT` on 47 tables in full; no student-scoped table has row-level security
(ISO-GAP-03: 0 of 32); and that role reads counselor B's study session and every author's
`private_to_author` note directly (ISO-GAP-01, ISO-GAP-02). This is the **only** register item whose current
state fails open rather than closed. Exposure today is nil only because no API or deployment exists; the
first code path built on this schema would inherit cross-counselor access by default.
**The exact missing boundary, in two halves.** (1) *Which* students a counselor membership may reach: the
schema **recorded** the assignment (`counselor_assignments`) and **nothing consumed it** — no policy, view,
function or grant was keyed to it. (2) *Which* membership is calling: the database has no notion of it.
**What was built on 2026-11-18** (`workspace_counselor_scope_draft.sql`, ISO-C1..ISO-54, 42 PASS lines):
half (1), completely — `counselor_may_access_student` (active **and accepted** assignment, active membership,
counselor role; managers denied until an explicit-permission vocabulary exists, which is the contract's own
default), the list (`counselor_visible_students`), any row of any of the 32 student-scoped tables by its own
id (`counselor_may_access_row`, sharing the transfer barrier's owner resolution so the two boundaries cannot
disagree, with `private_to_author` notes visible to their author only), a report
(`counselor_caseload_report`), and two write paths that need no caller identity because the row names the
actor: counselor notes, and the notification recipient rule — which **Batch 8 itself had left open to any
active member** (corrected; OPS-13c). Every one of those has a measured negative control.
**What is NOT built, and why:** half (2). Every boundary function takes the membership as an **argument**, and
nothing stops a caller passing someone else's. Binding the caller is a Platform Security decision.
**Options for half (2):** (A) per-membership database login roles mapped to memberships, with row-level
security reading `session_user` — PostgreSQL verifies the identity, at the cost of one role per staff member
and constraints on pooling; (B) a short-lived signed principal assertion verified **inside** the database by a
SECURITY DEFINER function (the receipt-verifier pattern this project already has), recording the verified
membership for the current transaction only, with row-level security reading that — works with pooling,
depends on PS-1..PS-4; (C) API-only enforcement with the database functions as defence in depth — leaves the
database failing open, which is the finding; (D) one Workspace per counselor — contradicts the Organization
model.
**Recommendation: B, with A as the fallback** if PS-1..PS-4 cannot be decided in time. Session GUCs are **not**
an option: H-03 already rejected them, because the application sets them and can therefore forge them.
**Minimum safe correction once decided:** enable row-level security on every table in `student_scoped_tables`
with one policy shape, `USING (counselor_may_access_student(current_verified_membership(), <owner>))`, the
owner resolved as the barrier resolves it; give the runtime role no `BYPASSRLS`; route any legitimate
cross-student operation (transfer export, reporting to a manager with explicit permission) through reviewed
SECURITY DEFINER functions; then turn ISO-GAP-01..03 into failing-if-reachable assertions and re-run the
ISO suite **as each counselor's own identity**. Full proposal: `docs/phase2/workspace/WS_ISO_01_COUNSELOR_ISOLATION_PROPOSAL.md`.
**Held how:** SEC-10 and ISO-GAP-01..03 assert the residual as OPEN lines (not PASS lines) that fail the suite
if the measurement changes; nothing claims the isolation is enforced.
**Not decided here (sub-questions):** whether a suspended or awaiting-consent enrollment narrows access (the
approved rule names the assignment, so the predicate uses exactly that); the explicit permission that lets a
manager reach a student.

### OQ-D — Control Plane topology and recovery
**Status:** PARTIALLY DECIDED (Option A accepted): independent infrastructure, primary plus replica, independently controlled encrypted backups with restore drills, and student access fail-closed when ownership cannot be validated.
**Still open:** RPO, RTO, retention, failover consistency, split-brain prevention, and measured capacity and cost.
**Impact:** HIGH at operation, not at schema. With no split-brain rule, two Control Plane primaries could each grant ownership.
**Held how:** Phase 2 produces schema and commands only — no deployment, no replication configuration, no availability claim. The fail-closed ownership rule is implemented.
**Options:** (A) set RPO/RTO now from business tolerance; (B) measure a representative workload first; (C) defer to Phase 28.
**Recommendation: B for the numbers, but decide split-brain prevention earlier.** Inventing SLOs is forbidden and numbers set without measurement are either unachievable or meaningless — but split-brain prevention constrains the design, so it should not wait for Phase 28.

### OQ-E — Transfer cutover: freeze boundary, duration, recovery, thresholds
**Status:** PARTIALLY DECIDED (Option B accepted): controlled source write freeze, final snapshot, destination staging and import, integrity validation, then the atomic Control Plane ownership switch. Freeze duration, the precise freeze boundary, failure recovery and acceptance thresholds were explicitly left to detailed design and tests.
**What changed on 2026-11-14:** the **database half of the freeze boundary is now implemented and tested** — `docs/phase2/workspace/workspace_transfer_freeze.sql` adds a durable freeze record, a write barrier on all student-scoped tables (27 at the time; 31 after Batch 5 found five indirectly reached tables unprotected; 32 after Batch 8 gave notifications a student reference), an in-flight transaction barrier with a recorded watermark, and a permanent fence once the source observes the switch. Before this, the Control Plane recorded that a freeze had happened and the Workspace database enforced nothing, so a source Workspace could keep writing a student straight through cutover.
**Still open and NOT implemented:** freeze duration, drain timeout, acceptance thresholds, and the freeze of application, worker, import and export surfaces — those surfaces do not exist in this repository (`backend/`, `frontend/`, `scripts/`, `tests/` contain only `.gitkeep`), so they are not claimed.
**Options:** (A) set a maximum freeze duration and acceptance threshold now as a product promise; (B) derive both from measured transfer runs once a service layer exists; (C) leave the freeze open-ended with manual operator confirmation per transfer.
**Recommendation: B, with C as the interim operating rule.** A duration invented without a measured workload is the kind of number the brief forbids, and the database already supports (C) because the freeze has no timeout.

---

## 3. Platform Security deferrals (Issue #13, Decision C)

None of PS-1..PS-8 is answered, and none is assumed. The production verifier is fail-closed; every test that touches this area uses test doubles and is labelled as such. `verifier_rt` was tested to hold **no** receipt-consumption and **no** governance-command privilege.

| Item | Question | Impact | Recommendation (not a decision) |
|---|---|---|---|
| PS-1 | Signature algorithm for assertions | HIGH — blocks all production verification | Ed25519: small keys, no parameter footguns, wide support |
| PS-2 | Algorithm allowlist values | HIGH — algorithm substitution | A single algorithm with no negotiation; negotiation is where these bugs live |
| PS-3 | Issuer-key registry | HIGH — no issuer-to-key authority | An external KMS/HSM as the authority, with a Control Plane table holding references only |
| PS-4 | Provisioning, storage, rotation, revocation | HIGH — rotation is an outage without a procedure | KMS-managed rotation with overlapping validity, designed before the first key is issued |
| PS-5 | Clock-skew allowance | MEDIUM — too wide extends a revoked assertion's life | A configurable allowance with an upper bound |
| PS-6 | CA, trust store, mTLS identity | HIGH — the authorization channel is unauthenticated | Private CA with mTLS; a bearer token authenticates only one side |
| PS-7 | Verifier/adapter deployment topology | MEDIUM — blast radius of a compromised adapter | A separate verifier service, keeping key access out of application processes |
| PS-8 | Revocation source and propagation | HIGH — blocks any end-to-end freshness claim | Short-lived receipts *and* a revocation list for emergencies |

### OQ-SAGA-1 — Canonical wire format and signing for Saga envelopes
**Status:** OPEN, dependent on PS-1..PS-4. The envelope carries `payload_hash`, `schema_version` and correlation identifiers, but the canonical byte encoding and the hash and signature algorithms are undecided.
**Impact:** HIGH. Without authenticated transport a Workspace cannot distinguish a genuine ownership-switch event from a forged one — a cross-tenant takeover path.
**Held how:** `apply_inbox_event()` is fail-closed through `assert_inbox_transport_verified()`; the working projection exists only as `apply_inbox_event_synthetic()` under the synthetic inbox role (D-014). No signature is invented and no authenticity is claimed.
**Options:** (A) decide PS-1..PS-4 first; (B) define the canonical encoding now and leave the algorithms to PS-1/PS-2; (C) keep the whole item closed until Phase 18/19.
**Recommendation: B.** Canonical encoding is independent of the cipher and is the part that silently breaks compatibility if left late; settling it does not pre-empt Platform Security.

### WS-DOM-02 — Role source of truth and trusted authorization
**Status:** PARTIALLY DECIDED. The competing-role-source half **is closed**: the scalar `workspace_memberships.role_key` is gone and `membership_roles` is the canonical projection.
**Still open:** the trusted authorization adapter. Authenticated actor evidence is not cryptographically verified, no grantability/anti-self-escalation matrix is enforced, and no application role may execute the governance commands. This depends on Issue #13 and PS-1..PS-8.
**Impact:** HIGH. Until it closes, a governance command carries no verifiable authority, so role grants cannot be trusted as an authorization basis.
**Held how:** governance commands are restricted to dedicated owner roles, no application role can append events, and the production verifier refuses.
**Options:** A1/B3 as proposed in Issue #13 (a trusted governance authorization adapter with a fail-closed verifier); a database-only authority model; or deferring governance commands out of Phase 2.
**Recommendation: A1/B3.** It is the option already proposed and reviewed in Issue #13, and the only one under which a role grant carries evidence of who authorized it. A database-only model would make the database its own authority, which is exactly what the current fail-closed design avoids.

---

## 4. Supervisor findings whose text was never supplied

### M-05 and M-06 — defined by the Supervisor on 2026-11-18: MEDIUM technical debt / security hardening
**Status:** OPEN, now **actionable** — the Supervisor supplied both definitions with closure criteria. **Gate impact:
`NON_BLOCKING_TECHNICAL_DEBT`.** Neither is implemented, and neither is claimed as addressed.

- **M-05 — reject duplicate JSON object keys at raw ingress, before JSONB.** PostgreSQL's `jsonb` silently keeps the
  last of duplicate keys, so a document an upstream signer or verifier read one way can be stored another way. The check
  must run on the raw text, where duplicates still exist; a CHECK on a `jsonb` column cannot see them. No raw-ingress
  layer exists in this repository, and the inbox production path is fail-closed. **Closure (Supervisor):** duplicate
  keys rejected at raw ingress before JSONB, shown by a duplicate-key document refused at every ingress path.
  **Recommendation:** one shared strict parser used by every ingress path.
- **M-06 — one shared machine-readable canonicalization vector source for SQL and Python.** The canonical form is
  exercised today by Python vectors (`receipts/verifier_interface/canonical/test_vectors_v1.py`) and by SQL receipt
  tests separately, so the two could drift and each still pass its own vectors. **Closure (Supervisor):** a single
  machine-readable vector source consumed by both suites, with a check that no independent copy exists.
  **Recommendation:** one versioned vector file read by both suites.

The earlier text of this section said both were undefined; that was true until 2026-11-18 and is kept in Git history.

## 5. Repository and process items

### PR-8-11-DISPOSITION — Disposition of pull requests #8, #9, #10, #11
**Status:** OPEN. Verified against the repository on 2026-11-14: all four are open drafts based on `main@ba5e9d8`, and PR #12 neither merges nor supersedes their Git history.

| PR | Branch | Head |
|---|---|---|
| #8 | `docs/phase2-database-domain-model` | `7d1ce9f` |
| #9 | `docs/product-owner-decisions-2026-11-05` | `d72c401` |
| #10 | `docs/workspace-centric-canonical-reconciliation` | `30cc32f` |
| #11 | `docs/transfer-control-plane-architecture` | `ce20f5f` |

**Impact:** no security impact; a process risk, because four open drafts of the same documentation leave it ambiguous which text is current.
**Held how:** no PR has been merged, rebased, force-pushed or closed. Work continues only on the PR #12 branch.
**Options:** (A) close #8–#11 as superseded by #12, after confirming no unique content is lost; (B) merge them in order and then rebase #12; (C) leave all five open until Phase 2 is approved.
**Recommendation: A.** Their content has been consolidated into the #12 branch, and stale drafts invite a reviewer to read superseded text. The "no unique content lost" diff should be produced before closing; the implementation can prepare it on request.

### BRANCH-SYNC — The PR #12 branch is behind `main` by two commits whose net content change is zero
**Status: OPEN. This entry previously claimed the branch was NOT behind `main`, and that claim was wrong.
It is retracted here.**

**The error.** `main`'s tip was read from the `base.sha` field of the open pull request objects. That field
records the base commit **as it stood when each PR was created** (`ba5e9d8`), not `main`'s current tip.
Four PRs all reporting the same `base.sha` looked like confirmation; it was the same stale value four times.

**Measured correctly on 2026-11-15:**

```
main tip:                                      5bb8e4ed07a7c770ecba7c506a1d2c278e36b6d6
merge base with the PR #12 branch:             ba5e9d8a9577e5b87e2fc27caaf0bfb07f929114
git merge-base --is-ancestor 5bb8e4e HEAD   -> fails  (the branch does NOT contain main)

commits on main and not on the branch:
  4004360  test(phase2): verify claim admission executor is isolated   (added cp_30_role_privilege_tests.sql)
  5bb8e4e  revert: remove accidental malformed Phase 2 test from main  (removed it again)

git diff ba5e9d8 5bb8e4e  ->  0 changed files
```

**So both halves of the statement matter.** Formally the branch **is** behind `main` by two commits. But
`main` added a file and then reverted it, so the net content difference is **zero** and nothing from `main`
is missing from the branch. Merging `main` would bring no file changes. The branch's own
`docs/phase2/control_plane/tests/cp_30_role_privilege_tests.sql` was written independently on this branch
and is unaffected by either commit.

**Impact:** none technically. The real damage was to the integrity of this project's own reporting: a false
"corrected" claim sat in this register and in `PROJECT_STATE.md` across several batches, and a reviewer
relying on it would have believed the branch was synchronized when it was not.

**Held how:** no rebase, no merge and no force-push, per the standing constraint. Nothing on this branch
depends on resolving it.

**Options:** (A) leave it — behind only in history, with no missing content; (B) merge `main` so the history
is strictly ahead, once the Product Owner lifts the no-merge constraint for that one operation;
(C) resolve it together with the PR #8–#11 disposition, which will move `main` anyway.

**Recommendation: C.** The divergence is harmless today, so a merge on its own gains nothing, and rebasing
or force-pushing is forbidden. Dispositioning PR #8–#11 moves `main` regardless, so this decision belongs
with that one rather than being taken twice. Whichever option is chosen, the record must now say
"behind by two commits, zero net content difference" and never "not behind".

### OPS-HOLD-AUTH — who may place and who may release a legal hold
**Status:** OPEN. The retention contract §9 still lists *"Legal hold categories, triggers, release authority
and dispute handling"*, and §5 adds that *"a hold cannot be released by the same unrestricted deletion job
that it blocks."* Neither authority has been decided.
**What Batch 8 did build:** the hold *mechanism*. A hold must resolve to an existing row of a registered
entity type — the polymorphic `(entity_type, entity_id)` now has enforceable referential integrity through
`retention_entity_types`, so a hold on a mistyped id is refused instead of silently protecting nothing.
Placement facts are immutable, release is one-way, and the record can be neither deleted nor truncated.
**Impact:** HIGH at pilot, **zero today**. A hold the wrong party can place is a denial of service on lawful
deletion; one the wrong party can release is the removal of a legal control. Neither is possible now.
**Held how:** no application role holds `INSERT`, `UPDATE` or `DELETE` on `legal_holds` — only the NOLOGIN
table owner can write it, which is a synthetic posture and is labelled as one in the roles draft. **OPS-51
asserts this from the catalog** and fails if any application role is granted a write.
**Options:** (A) Platform Admin places and releases, with a second Platform Admin approving the release;
(B) a dedicated compliance role, separate from both the counselor roles and the deletion executor;
(C) the Workspace owner may place, Platform Admin must release; (D) holds placed only by an operational
runbook outside the application.
**Recommendation: B.** The contract's own rule is that the releasing authority must be separable from the
deletion job, which is separation of duties — and this project already has that pattern in the transfer
approval separation, where it is a grant rather than a convention. (A) conflates platform administration
with legal custody. (C) lets the party with an interest in deleting the data also lift the control over it.
(D) leaves no trail inside the system, which contradicts the contract's own requirement to preserve who
placed and released a hold, when, and under what authority reference.

### OPS-DISP-AUTH — who authorizes and who executes an irreversible disposition
**Status:** OPEN. The retention contract §4 requires independent approval for irreversible actions
*"according to the approved authority matrix"* and that *"the requester cannot approve their own
high-impact deletion."* That matrix does not exist, and this repository contains no disposition executor:
no job runner, no object-store client, no worker.
**What Batch 8 did build:** `assert_destructive_disposition_allowed()`, the fail-closed gate that any
future executor must pass. It refuses, with a distinct named reason for each, when the action is not
destructive, the entity type is unregistered, the target row is absent, **any** legal hold is live, or no
approved retention policy version authorizes the action. Today the last condition refuses everything,
because no period is approved anywhere (Q-020).
**Impact:** HIGH at pilot, **zero today**: nothing can call the gate and nothing deletes any registered
entity — the file, notification and hold guards refuse `DELETE` outright and the audit log refuses
`UPDATE`, `DELETE` and now `TRUNCATE`.
**Held how:** `EXECUTE` on the gate is revoked from `PUBLIC` and granted to no role; **OPS-50 asserts
that**. OPS-48 shows the gate *allows* when a synthetic approved policy exists, which is how its refusals
are shown to be decisions rather than an unconditional raise — that synthetic policy is a test fixture,
labelled as such in its own `approval_ref`, and **OPS-40 asserts the schema draft approves nothing**.
**Options:** (A) two-party: compliance requests, Platform Admin approves, a narrow executor identity
performs; (B) single approver with an append-only audit trail; (C) no automated destructive disposition in
the first release — restrict and archive only, erasure by reviewed runbook; (D) the Workspace owner
authorizes disposition of their own data.
**Recommendation: C first, then A.** An executor that cannot verify completeness across objects, exports,
caches, indexes, replicas and backups (OPS-RETENTION-SCOPE) would report deletions it did not complete,
which is worse than not deleting. Then (A), which satisfies the requester-is-not-approver rule as a grant
and keeps the executor's privileges narrow enough to review. (B) relies on detecting an irreversible act
after it happens. (D) puts the decision with the party least likely to know the legal obligations.

### OPS-RETENTION-SCOPE — disposition completeness beyond the primary row
**Status:** OPEN. The contract is explicit that *"deletion from the primary row alone is not complete
disposition"* (§2) and that a restore must re-apply post-backup suppression before recovered data is
served (§7). No object store, export pipeline, cache, search index, replica or backup tooling exists in
this repository, and the mechanics depend on the hosting target, which is itself undecided (OQ-D).
**Impact:** HIGH at pilot, as an **incompleteness** rather than a hole: a deletion reported as done while
copies survive is a false compliance statement. Nothing deletes anything today, so the system makes no
such statement.
**Held how:** Batch 8 claims the **database half only**, and says so in the draft, in the test header and
in `PHASE2_EXIT_CRITERIA.md`. Passing the gate is documented as *not* evidence that a deletion would be
complete, and §7 of the contract is recorded as unimplemented.
**Options:** (A) a durable suppression ledger every restore and derived copy must consult before serving
data; (B) cryptographic erasure, with the key-scope, shared-object and backup dependencies the contract
requires to be proven first; (C) bounded backup rotation with residual copies disclosed until expiry;
(D) defer entirely and document that erasure is partial.
**Recommendation: A with C.** A suppression ledger is the only option that survives a restore, which is
the case the contract names and the one most likely to resurrect deleted data silently. (C) is
complementary and honest about residuals. (B) cannot be relied on until the proofs the contract demands
exist. (D) alone leaves a compliance claim nobody can support.

### OPS-NOTIF-DELIVERY — delivery-time re-check of notification authority and generation
**Status:** OPEN. Four contracts require a notification to be re-authorized **at delivery**, not only when
it is created: the guardian authority matrix, the role-grantability matrix, the Saga recovery contract and
the API authorization contract, which names *"stale queued notification after transfer"* as a threat.
**What Batch 8 did build:** the **insert-time** half, which did not exist. A notification now names the
student it concerns, so the transfer write barrier covers it (that could not even be expressed before:
the table had no reference to a student). Its recipient must be an active member of this Workspace, the
student it is about, or a **verified guardian of that student** — a guardian verified for student A is
refused as a recipient for student B. Its payload may not carry a plaintext contact number, at any depth.
Its recipient, subject and payload are immutable once written; only `read_at` may be set, once.
**Impact:** HIGH once a delivery path exists, zero until then: nothing delivers a notification, so nothing
can deliver a stale one. The specific risk is a notification queued before a guardian's permission was
revoked, or before a student's ownership moved, being delivered afterwards.
**Held how:** the insert-time rule is implemented and tested (OPS-10..OPS-24, OPS-45, OPS-46), and the
draft and test header both state that delivery-time re-authorization is not implemented and not claimed.
It overlaps PS-8, which holds the same gap for revocation freshness generally.
**Options:** (A) the worker re-evaluates recipient authority, student lifecycle and current ownership
generation inside the delivery transaction; (B) notifications carry the generation they were created at
and delivery refuses on a mismatch; (C) queue invalidation on revocation and transfer; (D) a short queue
lifetime so stale entries expire.
**Recommendation: A with B.** (A) is what the contracts require, and this project's repeated lesson is that
a check performed only at creation binds only the creator. (B) makes the transfer case deterministic and
matches the generation fencing the inbox projection already uses, so recording the generation on the row
is worth doing when the worker is built. (C) is a useful optimization but fails open if an invalidation is
missed. (D) narrows the window without closing it.

### REPO-HIST-CONTACTS — contact-shaped test fixtures remain in Git history
**Status:** OPEN. The history content scan added on 2026-11-18 found **110 contact-shaped strings in old blobs
and nothing else** — no credential, no key, no PEM block anywhere in the history. They are six repeated-digit
Iranian-mobile-shaped fixtures from the 2026-10-27..31 constraint tests, two committed test-run logs that
echoed them, and the two Batch 8 OPS-17/OPS-18 fixtures that failed CI. None was taken from data. **They are
not claimed to be unassigned:** the 0912–0917 prefixes are allocated, so a repeated-digit body may belong to a
real subscriber. (One Batch 8 value is in the North American fictional range 555-01xx.)
**Impact:** LOW — not credentials, nothing to rotate or revoke. **Held how:** each finding is excepted
individually by (blob SHA, pattern, SHA-256 of the value) in `secret_scan_history_exceptions.json`, so a
different finding in the same blob still fails; the working tree holds no such literal; the scanner never
prints a detected number in full. **Options:** (A) accept and keep the hashed exceptions; (B) rewrite history
and force-push — prohibited on this branch, so only the Product Owner can lift that; (C) record repository
access restrictions as the compensating control. **Recommendation: A, with C recorded**: a rewrite breaks every
clone and invalidates every SHA cited in this project's evidence trail, for values that are not secrets.

## 5a. Security finding registered during the G-16 design review (2026-11-28)

### WS-AUTHZ-RACE-01 - Unlocked authorization evaluation in the plan-item guards

Registered at the Supervisor's direction (G-16 revision 3, observation OBS-2). It is a **separate** finding from G-16 and must not be read as part of, or as fixed by, the G-16 design.

**Predicate evaluated.** `guard_plan_item_status_event` evaluates `counselor_is_responsible_for(NEW.actor_membership_id, NEW.student_id)` for a counselor actor (active membership, the `counselor` role, an active, accepted, `is_responsible` assignment of the student's enrollment) and only `current_principal_student() = NEW.student_id` for a student actor. `guard_plan_item` evaluates `counselor_may_access_student(...)` after locking the plan-version row `FOR SHARE`.

**Rows not locked.** `students`, `enrollments`, `counselor_assignments`, `workspace_memberships` and `membership_roles`. The write barrier's `students ... FOR SHARE` is taken by a trigger that sorts after the guard, so it is taken only after the predicate has been read.

**Race.** A suspension, termination, role revocation, assignment end, responsibility change or student archive that commits after the predicate read but before the writer commits is not observed. The event is then committed as authorized by an actor who no longer held authority. A transfer freeze is not affected, because the barrier lock is held until commit.

**Why separate from G-16.** The G-16 lock protocol (design sections 8.3 and 10) applies only to G-16 commands and changes no plan object. G-16 neither fixes nor depends on this finding.

**Current exposure.** Plan writes require the NOLOGIN synthetic writer identity and principal verification is disabled in production (PS-1..PS-4), so no application identity can reach the path today.

**Bounded remediation proposal (not implemented).** Apply lock-then-evaluate to both guards through one shared, reviewed helper (option A in the register data): `students FOR SHARE`, the counselor's assignment rows `FOR SHARE` in primary-key order, the membership row `FOR SHARE`, the counselor role row `FOR SHARE`, then evaluate in a later statement. Lock order: the existing plan-version lock, then those four. No change to vocabularies, transitions, the identity boundary or the recorded decisions. Until accepted, containment: keep the writer closed and enable no production plan write path.

**Regression-test requirements.**
1. Characterization first: demonstrate the current defect for each revoker (suspension, termination, role revocation, assignment end by fixture, responsibility change by fixture, student archive).
2. After the fix: each revoker, both guards, both actor kinds, four commit orders (append commits, append rolls back, revoker commits, revoker rolls back); the event is retained only if the append serialized first.
3. Negative controls: remove each lock in turn, and evaluate before locking; the named race test must fail.
4. Lock-order conformance and randomized interleavings against publication, freeze, archive and governance: no deadlock involving the plan guards.
5. The existing plan-item suites pass unchanged; nothing refused as undecided becomes an accept.

**Sibling occurrences (decision for the Supervisor).** `reactivate_student_enrollment` reads the actor's and the proposed counselor's membership status and role without locks; `archive_student_enrollment`, `activate_student_enrollment` and `append_workspace_governance_event` read the actor's membership status without a lock.

**Supervisor decision (2026-12-03):** containment Option C applies now; the shared lock-then-evaluate remediation is mandatory before any production PlanItem/status-event write. This is separate from G-16 and does not approve the production writer.


## 5b. CRITICAL lifecycle-command actor authorization finding (2026-12-03)

### WS-LIFECYCLE-ACTOR-01 — Caller-supplied actor membership is trusted by runtime lifecycle commands

**Verified original defect.** The pre-remediation `workspace_roles_setup_draft.sql` granted the Workspace `runtime` role EXECUTE on both SECURITY DEFINER functions. Their bodies accepted `p_actor_membership_id` from the caller and checked only active membership; they did not bind it to `current_principal_membership()` or verify responsible-counselor scope for archive.

**Containment implementation on this Supervisor branch.** Commit `2185ddc6a884c7c4bf6e444f03be244da352879e` changes the role bootstrap: EXECUTE is granted only to the dedicated NOLOGIN `synth_exec` identity and revoked from PUBLIC, runtime, worker, exporter and function_owner. Tests were moved to the synthetic identity; explicit runtime-denial checks and a catalog-level role/privilege assertion were added. Follow-up fixes moved the Inbox and transfer-freeze archive assertions to the synthetic identity.

**CI evidence.** The first run after the role change, Actions run #709 on commit `91a0cd1b97204c04b13333b500ca4b7b9f854772`, failed at step 10 / INB-16 because the Inbox test still called archive as runtime and expected a stale-generation error instead of permission denied. The affected Inbox and transfer-freeze test callers were corrected afterward. No workflow run or commit status has been observed for final containment commit `116b30e6918f0d82128db813defb16ca3a7f8b8e`. Therefore the containment is **IMPLEMENTED, NOT CI-VERIFIED**. The earlier run #702 on the prior PR #14 tree does not verify this patch.

**Impact.** The original grants allowed potential actor impersonation and cross-counselor lifecycle mutation. The current Supervisor branch removes the application execution path, but the full verified-principal and object-level authorization contract is still absent. Classification remains **CRITICAL**, Phase 2 **BLOCKING** until exact-head CI verifies containment and the full command-boundary contract is implemented before runtime access is restored.

**Supervisor decision.** Immediate containment Option A is implemented but unverified. Full production restoration requires Option B: authenticated principal equality, object-level scope checks, approved manager authority if applicable, row locks and revocation-race tests. API-only validation is rejected.

**Required regression coverage.** Absent/mismatched principal; actor UUID spoofing; active counselor assigned to a different student; manager without explicit permission; assignment/role/membership revocation racing with the command; runtime/PUBLIC/worker/exporter execute denial; audit actor equals authenticated principal; lock-order/deadlock tests. Existing billing, idempotency, capacity and archive/reactivation tests must continue to pass under the dedicated synthetic identity.

**Gate.** No production runtime use of these functions until containment and full remediation are independently verified. D-014 synthetic-only remains mandatory.


## 5c. G-17 Progress/Risk boundary — Product Owner Option A recorded (2026-12-03)

### WS-PROGRESS-RISK-01 — Typed Progress base facts; Risk Engine deferred

**Product Owner decision.** Option A was explicitly approved on 2026-11-22: Phase 2 stores structured, validatable, reportable and auditable Progress base facts; Phase 16 owns composite indicators, analysis formulas, weighting, thresholds and the Risk Engine. The decision is recorded in `PO_DECISION_G17_PROGRESS_RISK_BOUNDARY_2026-12-03.md`.

**Current gap.** The current schema still stores `progress_snapshots.metrics` as opaque JSONB and has a `risk_assessments` table. That does not satisfy the approved typed Progress contract and does not authorize risk writes.

**Supervisor/PO boundary.** Implement only typed Progress facts and their provenance/ownership/audit constraints in Phase 2. Keep raw facts distinct from computed results. No formulas, weights, thresholds or educational scales are approved. Mastery scales/ranges/versioning remain open. Whether manual counselor Risk Assessments may be stored before Phase 16 remains open; until decided, all Risk Assessment write paths must remain disabled/fail-closed.

**Gate.** G-17 implementation remains OPEN/BLOCKING. The boundary decision is resolved; schema work and tests are not. No Phase 3 or production data authorization is implied. D-014 synthetic-only remains mandatory.


## 5e. Exact-head G-15-M03 follow-up — 2026-12-12

### G-15-M03 — timezone-stable idempotency and concurrent race recovery

- Commit `b0453dda7a891642b1cd494fbb3f534dbf7629e5` changes the existing-key path to resolve the Activity-scoped idempotency key before reading the current Workspace timezone. Same student + normalized cadence offsets returns the original Series identity and immutable timezone snapshot; changed offsets are rejected.
- The unique-violation race-recovery path now uses the same stable request-input comparison rather than comparing a fingerprint containing the caller's current Workspace timezone.
- Regression assertions G15-17 (retry after timezone change) and G15-18 (changed-offset rejection after timezone change) are included in the exact-head CI-tested draft.
- PostgreSQL 16 Actions run #1187, ID `48981395920`, completed SUCCESS on exact commit `b0453dda7a891642b1cd494fbb3f534dbf7629e5`. The complete `postgres-draft-tests` job passed, including Workspace draft/schema regression step 17 and unresolved-register consistency step 31.
- **Disposition:** G15-M03 CLOSED WITHIN TESTED DRAFT-SQL SCOPE only. G-15 remains OPEN/BLOCKING due unresolved human start/execution/correction, timezone/DST and mastery semantics. No production write authority is approved.

### G-17 and lifecycle remain blocking

- G17-M01 MEDIUM/OPEN: all five Progress source branches lack recorded business-actor provenance; existing tests exercise StudySession only, not full five-family provenance/RLS.
- G17-H04 HIGH/OPEN: Assignment/Activity append-only event ledger and atomic lifecycle commands remain absent.
- LIFECYCLE-ACTOR-01 CRITICAL/OPEN/BLOCKING: caller-supplied actor UUID is not bound to verified principal and object-level authority is incomplete. NOLOGIN synthetic-only boundary remains mandatory.
- RF-01 CRITICAL/OPEN/BLOCKING remains separate and unresolved.

## 5d. Implementation follow-up — 2026-12-04

### G-15 — Review Series/Review synthetic implementation
The branch now contains `review_series`, `review_generation_commands`, Review linkage and cadence-offset/local-date/timezone fields, separate result/method/mastery fields, idempotent start/generation functions, per-Series serialization and immutable history. Only the NOLOGIN synthetic domain writer can execute the functions. G15-01..15 passed CI run #797 before that run failed later at LE-3. Starter authority, execution-status vocabulary/authority, correction/reschedule/result history, offset configuration and midnight/DST details remain open.

### G-17 — Progress/Risk synthetic implementation
A read-only `security_invoker` typed `progress_base_facts` projection now covers Study Sessions, Test Attempts, Exam Results, completed Reviews and Class Session attendance. It retains source references and effective/recorded timestamps, applies source-table RLS, and does not infer an actor from Activity authorship. Legacy `progress_snapshots.metrics` writes and all `risk_assessments` writes fail closed. G17-01..05 passed CI run #778 before the later LE-3 failure. Full fact inventory, source actor provenance, mastery scale and manual-risk permission remain open.

### WS-AUTHZ-RACE-01 — PlanItem authorization locking
Both PlanItem guards now acquire K1 Student -> K2 Assignment -> K3 Membership -> K4 MembershipRole shared locks before authorization predicates. The role setup grants only the required lock privileges to the NOLOGIN synthetic writer. Assignment-revocation, role-revocation, membership-suspension and append-first races passed CI run #778. Runtime remains read-only.

### LE-1/LE-2/LE-3 — Lifecycle lock order
Archive and synthetic activation now read immutable enrollment.student_id without a lock, then lock Student before Enrollment in separate statements. The production activation wrapper no longer pre-locks Enrollment before the fail-closed entitlement resolver. LE-1 and LE-2 passed CI run #778. The LE-3 holder test had a dollar-quote syntax defect; corrected in commit `e07517bfa27d2c17416ffff75e4bd3c80cdb22b3`. Exact-head CI is pending.

**Evidence boundary:** CI run #778 failed only at the LE-3 test-harness SQL syntax, after the above G-15/G-17/PlanItem/LE-1/LE-2 suites passed. Run #797 is the full successful PostgreSQL 16 verification run. Do not treat any of these results as Phase 2 approval or production authorization.

## 6. Classification of every item (Supervisor reconciliation 2026-12-03)

Requested by the Supervisor: for every item, its kind, whether code can resolve it, and what closes it. The
recommended gate impact is the implementation agent's **recommendation** for items owned by the Product Owner or Platform Security. Explicit `supervisor_decision` fields record the Supervisor's own scope/gate rulings; they do not resolve Product Owner or Platform Security decisions.
`BLOCKING` items keep the Phase 2 gate closed; `NON_BLOCKING_FAIL_CLOSED` items are held by a database
behaviour that refuses rather than guesses; `LATER_PHASE` items belong to a phase that has not started;
`NON_BLOCKING_TECHNICAL_DEBT` items are Supervisor-defined hardening that does not block the gate.
**Not every item is a decision only.** `code_can_resolve` is `partly` or `yes` for 24 of the 41: after the
named decision, the remaining work is ordinary implementation with tests.

| ID | Kind | Code can resolve | Recommended gate impact | Closure evidence |
|---|---|---|---|---|
| Q-007 | PRODUCT_OWNER_DECISION | partly | NON_BLOCKING_FAIL_CLOSED | An approved guardian access matrix with Iranian legal review, then one test per scope asserting allow and deny. |
| Q-020 | PRODUCT_OWNER_DECISION | no | NON_BLOCKING_FAIL_CLOSED | Approved period per category R1..R9 recorded as approved policy versions; OPS-40 updated deliberately; the disposition gate's positive path exercised against the real policy. |
| OQ-CRD-2 | PRODUCT_OWNER_DECISION | no | NON_BLOCKING_FAIL_CLOSED | A Product Owner rule for post-period disposition, then implementation and CRD tests for each outcome. |
| OQ-CRD-3 | PRODUCT_OWNER_DECISION | partly | NON_BLOCKING_FAIL_CLOSED | A decided entitlement-duration source, resolve_student_entitlement_period() implemented against it, and the fail-closed test replaced by allow/deny tests. |
| OQ-SAGA-1 | PLATFORM_SECURITY_DECISION, PRODUCT_OWNER_DECISION | partly | NON_BLOCKING_FAIL_CLOSED | Approved canonical format and signature scheme, published test vectors, and verifier tests that reject every malformed or mis-signed envelope. |
| OQ-SAGA-2 | PRODUCT_OWNER_DECISION, PLATFORM_SECURITY_DECISION | no | NON_BLOCKING_FAIL_CLOSED | A decided release authority and procedure, then tests that only that authority can release and that release is audited. |
| OQ-ASM-1 | PRODUCT_OWNER_DECISION | no | NON_BLOCKING_FAIL_CLOSED | Decided ownership and item_ref semantics, then schema constraints and ASM tests. |
| OQ-ASM-2 | PRODUCT_OWNER_DECISION | no | NON_BLOCKING_FAIL_CLOSED | An approved algorithm list with versioning rules, then tests that refuse anything else. |
| WS-DOM-05 | PRODUCT_OWNER_DECISION | partly | LATER_PHASE | Before Phase 7 implementation: explicit Product Owner decisions for the four governance questions and approved Curriculum contract; then Book/Edition and successor-mapping schema, ownership/authorization model, migration notes and CUR tests. This item does not block the Phase 2 gate. |
| WS-PLAN-01 | PRODUCT_OWNER_DECISION | partly | BLOCKING | Normalized PlanItem schema with typed FKs and exactly-one-source constraint; approved status and deferral-reason vocabularies; referential, tenant/authorization, immutability, migration and audit-history tests; evidence that legacy JSON is not a second writable authority. |
| WS-ISO-01 | IMPLEMENTATION_DEFECT, PLATFORM_SECURITY_DECISION | partly | BLOCKING | A decided caller-binding mechanism; row-level security on every student-scoped table keyed to counselor_may_access_student; ISO-GAP-01..03 turned from OPEN into failing-if-reachable assertions; cross-counselor negative tests run AS each counselor's own identity rather than as the shared runtime role; independent review. |
| PROGRAM-PLAN-AUTHORITY-01 | IMPLEMENTATION_DEFECT, SUPERVISOR_FINDING | partly | BLOCKING | Enforce the approved tenant/Workspace-only template boundary; bind StudentPlan responsible-counselor and creator/approver provenance to trusted authority; narrow Runtime grants to approved commands; add wrong-counselor/student/Workspace, revoked-membership, forged-actor, publication concurrency/replay and direct-SQL negative tests; exact-head CI and independent Supervisor review. |
| NOTIFICATION-RECIPIENT-READ-01 | IMPLEMENTATION_DEFECT, SUPERVISOR_FINDING | partly | BLOCKING | Recipient-bound restrictive RLS for notifications; self-only preferences RLS or Runtime SELECT revoked; same-student/different-recipient, Workspace-level, no-principal, revoked, wrong-Workspace and stale-generation negative tests; exact-head CI and independent review. |
| AUDIT-ACTOR-ATTRIBUTION-01 | IMPLEMENTATION_DEFECT, SUPERVISOR_FINDING | partly | BLOCKING | Direct Runtime INSERT denied or verified-principal command-only writes; forged/NULL/revoked/wrong-Workspace actor denial; target-scope validation; atomic audit+state transition; concurrency/revocation tests; exact-head CI and independent Supervisor review. |
| OQ-D | PRODUCT_OWNER_DECISION, LATER_OPERATIONAL_DEPENDENCY | no | LATER_PHASE | Decided objectives, then an operations phase with measured restore and failover drills. |
| OQ-E | PRODUCT_OWNER_DECISION, LATER_OPERATIONAL_DEPENDENCY | partly | LATER_PHASE | Decided thresholds, a controller implementation, and end-to-end cutover tests including timeout and recovery. |
| PS-1 | PLATFORM_SECURITY_DECISION | no | NON_BLOCKING_FAIL_CLOSED | A recorded Platform Security decision, then verifier tests against the chosen algorithm. |
| PS-2 | PLATFORM_SECURITY_DECISION | no | NON_BLOCKING_FAIL_CLOSED | A recorded allowlist and tests refusing everything outside it. |
| PS-3 | PLATFORM_SECURITY_DECISION | partly | NON_BLOCKING_FAIL_CLOSED | A decided registry design, implementation, and tests that a revoked or unknown key is refused. |
| PS-4 | PLATFORM_SECURITY_DECISION, LATER_OPERATIONAL_DEPENDENCY | no | LATER_PHASE | Documented procedures and a rotation drill. |
| PS-5 | PRODUCT_OWNER_DECISION, PLATFORM_SECURITY_DECISION | no | NON_BLOCKING_FAIL_CLOSED | A decided value and boundary tests at exactly the allowance. |
| PS-6 | PLATFORM_SECURITY_DECISION, LATER_OPERATIONAL_DEPENDENCY | no | LATER_PHASE | Deployed channel with tests that an unauthenticated peer is refused. |
| PS-7 | PLATFORM_SECURITY_DECISION, LATER_OPERATIONAL_DEPENDENCY | no | LATER_PHASE | A decided topology and its threat review. |
| PS-8 | PRODUCT_OWNER_DECISION, PLATFORM_SECURITY_DECISION | partly | NON_BLOCKING_FAIL_CLOSED | A decided revocation source, propagation implementation, and tests that a revoked membership cannot use a receipt or be notified after revocation. |
| M-05 | SUPERVISOR_FINDING | yes | NON_BLOCKING_TECHNICAL_DEBT | Supervisor-defined: duplicate JSON object keys are rejected at raw ingress before JSONB — evidenced by tests that submit a duplicate-key document to every ingress path and observe a refusal before storage. |
| M-06 | SUPERVISOR_FINDING | yes | NON_BLOCKING_TECHNICAL_DEBT | Supervisor-defined: a single machine-readable canonicalization vector source consumed by both SQL and Python tests, with a check that no independent copy exists. |
| WS-DOM-02 | PLATFORM_SECURITY_DECISION, PRODUCT_OWNER_DECISION | partly | NON_BLOCKING_FAIL_CLOSED | A verified authorization adapter, an enforced grantability/anti-self-escalation matrix, and tests that a forged or self-granted role is refused. |
| TRANSFER-EXC-AUTH | PRODUCT_OWNER_DECISION | no | NON_BLOCKING_FAIL_CLOSED | A decided authority, then tests that only it can authorize and that every exception is audited. |
| PR-8-11-DISPOSITION | PRODUCT_OWNER_DECISION | no | BLOCKING | A Product Owner instruction per PR (merge, close as superseded, or rebase) and its execution by the Product Owner. |
| BRANCH-SYNC | PRODUCT_OWNER_DECISION | partly | NON_BLOCKING_FAIL_CLOSED | An authorized merge (or the PR #8-#11 disposition moving main) and a re-verification that the branch contains main. |
| WS-REV-01 | IMPLEMENTATION_DEFECT, SUPERVISOR_FINDING | yes | BLOCKING | Template/Version schema and visibility; one atomic command creating Series plus all Reviews; approved cancellation/replacement/completion; full-intent idempotency and authorization-before-replay; local date/time + IANA zone + offset/UTC/DST; Platform cadence max/min; exact-head CI and independent review. |
| G15-OUTBOX-01 | IMPLEMENTATION_DEFECT, SUPERVISOR_FINDING | yes | BLOCKING | Workspace-local Outbox atomic with Series mutation; tenant-scoped Relay claim/ack; central Inbox deduplication; crash/replay/uncertain-ack recovery; cross-Workspace denial; exact-head synthetic CI; actual delivery separately gated by RF-01/Platform Security. |
| WS-MIG-01 | IMPLEMENTATION_DEFECT | yes | LATER_PHASE | Alembic is the first mandatory Phase 3 entry task; before runtime work, prove clean upgrade, catalog diff, latest-revision rollback and migration lock/rewrite safety. |
| OPS-HOLD-AUTH | PRODUCT_OWNER_DECISION | no | NON_BLOCKING_FAIL_CLOSED | A decided authority, a grant to exactly that role, and tests that every other role is refused. |
| OPS-DISP-AUTH | PRODUCT_OWNER_DECISION, LATER_OPERATIONAL_DEPENDENCY | no | NON_BLOCKING_FAIL_CLOSED | A decided authority matrix with requester != approver, an executor identity, and tests that self-approval is refused. |
| OPS-RETENTION-SCOPE | LATER_OPERATIONAL_DEPENDENCY | partly | LATER_PHASE | An implemented suppression ledger, a restore drill that re-applies suppression, and a verification report per disposition. |
| OPS-NOTIF-DELIVERY | LATER_OPERATIONAL_DEPENDENCY | yes | LATER_PHASE | A notification worker that re-checks authority and ownership generation in the delivery transaction, with tests for revocation and transfer between queueing and delivery. |
| REPO-HIST-CONTACTS | PRODUCT_OWNER_DECISION | no | NON_BLOCKING_FAIL_CLOSED | A recorded Product Owner decision; if B, a post-rewrite scan with zero history exceptions. |
| WS-AUTHZ-RACE-01 | IMPLEMENTATION_DEFECT, SUPERVISOR_FINDING | yes | NON_BLOCKING_FAIL_CLOSED | K1-K4 shared-lock helper is implemented and revocation/append-first races passed CI run #778; exact-head CI remains pending; keep the NOLOGIN synthetic writer only. |
| WS-LIFECYCLE-ACTOR-01 | IMPLEMENTATION_DEFECT, SUPERVISOR_FINDING | yes | BLOCKING | Exact-head CI verifies NOLOGIN-synthetic-only EXECUTE containment and LE-1/LE-2/LE-3 locks; full verified-principal equality, responsible-counselor/approved-manager scope, revocation-safe authorization and audit actor binding remain mandatory before runtime access. |
| G-16 | IMPLEMENTATION_DEFECT, SUPERVISOR_FINDING, PRODUCT_OWNER_DECISION | partly | BLOCKING | Approved ownership-generation proof and post-switch read fencing; production principal/projection trust channel; PO decisions; lock-order resolution; executable PostgreSQL 16 acceptance suite and independent SQL/RLS/grants review. |
| WS-PROGRESS-RISK-01 | IMPLEMENTATION_DEFECT, PRODUCT_OWNER_DECISION | partly | BLOCKING | Typed read-only source projection with RLS and timestamp provenance; no formulas/mastery/Risk Engine; legacy metrics and Risk writes fail-closed; PO has approved immutable append-only Assignment/Activity event history (corrections append new events), but transition graph, actor/system authority, overdue effective-time policy, actor attribution and full typed fact inventory remain open. |

## What this register deliberately does not do

- It does not close any item. Every status above is the status as found, not as wished.
- It does not convert a recommendation into an implementation. Where the code had to behave somehow in the absence of a decision, it refuses — and the refusal names the open question.
- It does not claim production readiness for anything held fail-closed or restricted to synthetic data under D-014.
- It does not treat a CONDITIONAL PASS, a green CI run, or this document as approval of Phase 2.


## 5e. G-17 Product Owner decision — overdue is derived (2026-12-10)

The Product Owner approved the derived-status model: `overdue` is not a stored Assignment/Activity state-transition event; passing the due time alone must not create an event or mutate the source state. The read/report layer may derive the indication from due-time data and an explicit reference time.

The current schema still enumerates `overdue` as a state. This discrepancy requires explicit schema/domain reconciliation and historical-data policy. Comparison boundary, timezone/DST, eligible states, due-date changes, deferrals/pauses/cancellations and report reference-time authority remain open. G17-1 remains BLOCKED.

## 5f. WS-PLAN-01 Product Owner transition-graph decision and implementation update — 2026-12-10

The Product Owner approved Option A on 2026-11-22: **all and only the 21 actor/from/to tuples** in `PO_DECISION_WS_PLAN_01_TRANSITIONS_2026-11-22.md` and `WS_PLAN_01_TRANSITION_GRAPH_PROPOSAL.md` are permitted. Every other tuple remains denied. The actor label `membership` in the database rule catalog represents the approved responsible-counselor actor category. This decision supersedes older statements in this register that the exact transition graph remained undecided.

The implementation branch now seeds the exact 21 tuples in `workspace_plan_items_draft.sql`. `workspace_plan_items_tests.sql` includes a symmetric-difference assertion (`PLN-H4-05`) proving the base catalog has exactly those tuples and no extras. The prior negative test that incorrectly rejected the approved counselor `partially_completed -> deferred` edge was corrected; a student `deferred -> skipped` attempt remains a negative case, while student `deferred -> completed` is now exercised as an approved edge.

**Not yet closed:** exhaustive positive guard-path tests for every one of the 21 tuples and negative tests for all other actor/from/to combinations; exact-head PostgreSQL 16 CI after these changes; independent Supervisor review of the schema, grants, guard and tests. The PlanItem/status writer remains NOLOGIN synthetic-only; this does not authorize runtime writes, merge, Phase 2 exit or Phase 3. WS-PLAN-01 remains OPEN/BLOCKING pending the remaining evidence.

## 5g. WS-PLAN-01 exact transition graph implementation and CI reconciliation — 2026-12-10

The Product Owner approved exactly 21 actor/from/to tuples on 2026-11-22. The implementation branch now seeds those exact tuples in `workspace_plan_items_draft.sql`; `PLN-H4-05` compares the complete catalog against the canonical decision and passes only when no tuple is missing or extra. The actor key `membership` represents the responsible counselor.

The representative guard tests now correctly accept counselor `partially_completed -> deferred` and student `deferred -> completed`, while refusing student `deferred -> skipped` under the earlier A2 actor restriction. Both `workspace_plan_item_status_race.sh` and `workspace_plan_authority_race.sh` now consume the base approved graph rather than inserting duplicate fixture rows.

**CI evidence:** GitHub Actions run **#884** (`48535282748`) succeeded on exact commit `e1919a6a53e776338a260d792398eb0ca4bd5c5e`: one PostgreSQL 16 job, 34/34 returned steps successful. The WS-PLAN-01 step and both PlanItem race scripts passed. Runs #879 and #881 exposed test-only defects (incorrect expected error text; duplicate fixture inserts); both were corrected before #884.

**Still OPEN/BLOCKING:** exhaustive positive guard-path tests for every approved edge, exhaustive negative guard-path tests for every denied actor/from/to tuple, and independent Supervisor review of the schema, trigger, grants and tests. The PlanItem/status writer remains NOLOGIN synthetic-only. No runtime write path, merge, Phase 2 approval or Phase 3 authorization is implied.

## 5h. WS-PLAN-01 exhaustive transition verification and independent synthetic-boundary review — 2026-12-10

This section supersedes the earlier partial-coverage status in §5g. The Product Owner's exact 21-tuple graph remains the sole approved policy. The base `plan_item_transition_rules` catalog contains exactly those 21 tuples; runtime/application and synthetic writer identities cannot mutate the catalog.

`workspace_plan_items_tests.sql` now executes the full 2 actor × 7 from-status × 7 to-status matrix: **98 cases total**, with all **21 approved** edges accepted and all **77 non-approved** tuples refused. The suite creates 84 separate approved setup transitions to put items into each tested non-`planned` source state, and uses an isolated PlanVersion so the matrix does not alter existing rendering fixtures. The matrix count assertion and final PlanItem suite completion marker both passed.

**Exact CI:** GitHub Actions run **#912** (`48578751078`) passed on commit `377656fdc949fce20834a49aa9450da1048af4bf`: PostgreSQL 16, one job, 34/34 returned steps successful. WS-PLAN-01 step 16 passed. The same run passed WS-PLN-RACE-01..03 and WS-AUTHZ-RACE assignment, role and membership revocation races.

**Independent Supervisor review:** PASS for the synthetic DB transition catalog, trigger ordering, actor/principal binding, K1..K4 authority locks, responsible-counselor check, published-version/terminal/stale-state guards, append-only event history, role grants and exhaustive tests.

**Review artifact:** `docs/phase2/SUPERVISOR_REVIEW_2026-12-10_WS_PLAN_01.md`.

**Still OPEN/BLOCKING for production/overall WS-PLAN-01:** Platform Security / Operations must define and verify production caller binding and provisioning/control of privileged NOLOGIN identities. Product Owner authority for student edits to generated PlanItems is also unresolved. Runtime writes remain disabled; no merge, Phase 2 approval or Phase 3 authorization is implied. D-014 synthetic-only remains mandatory.

## 5i. G-17 overdue schema reconciliation options prepared — awaiting Product Owner decision (2026-12-10)

The approved derived-overdue decision conflicts with the current stored `overdue` values in `assignments.state` and `activities.state`. The Supervisor recorded the verified columns/indexes and compared two options in `docs/phase2/G17_OVERDUE_SCHEMA_RECONCILIATION_OPTIONS_2026-12-10.md`:

- **A (recommended):** remove `overdue` from persisted lifecycle state vocabularies; derive the read-model indication using an explicit `as_of`; rebuild disposable synthetic databases or quarantine retained legacy values without inferring prior state.
- **B:** retain `overdue` only as a legacy value, prohibit new writes, and add a separate derived read-model indication.

**No option is selected.** Product Owner decision is required before SQL or index changes. Due-time boundary, timezone/DST, eligible states, due-date changes, deferrals/pauses/cancellations, report reference time and API representation remain separate open questions. G17-1 remains BLOCKED; no event SQL or Worker mutation is authorized.

## 2026-12-10 — G-15 independent review follow-up

The independent static review is recorded in `G15_INDEPENDENT_REVIEW_2026-12-10.md`. G15-M01 (MEDIUM) is CLOSED: the Product Owner selected Option A `(original_activity_id, idempotency_key)`, implemented in the unique constraint, initial lookup, race recovery and sequential regression; exact-head PostgreSQL 16 run #1061 on `cb87f22522167223df71fa047b9411114651b507` explicitly passed the cross-Activity and changed-payload tests. G15-M02 (MEDIUM) is CLOSED for tested scenarios: deterministic same-key replay, alias-key generation, rollback recovery and measured no-lock negative control passed run #1042 and reran in run #1061. G-15 remains OPEN/BLOCKING for remaining human actor and policy gates; none of this authorizes an application Review write path. D-014 synthetic-only.

## 5j. G-16 DailyRoutine Counters — independent review (2026-12-10)

Independent review is recorded in `G16_INDEPENDENT_REVIEW_2026-12-10.md`. G-16 revision 3 is a coherent design proposal, not implementation. The design and acceptance plan explicitly state that no G-16 SQL, migration, roles/grants, API or tests have been implemented/executed; the 299 acceptance IDs are planned only. Findings:

- **G16-H01 (HIGH):** ownership-generation currency proof and post-switch Read Fencing are not established in Workspace drafts. X-06 and X-07 remain open; Control Plane freeze-before-switch is a contract premise, not evidence in this Workspace review.
- **G16-H02 (HIGH):** production principal verification and the signed/versioned Platform projection channel (X-03 / PS-1..PS-8) do not exist; event commands must fail closed.
- **G16-H03 (HIGH):** no implementation or G-16 execution evidence exists; 299 test IDs are not executed tests.
- **G16-M01 (MEDIUM):** PO semantics remain open for X-01, U-01..U-10, X-02, X-04 and X-05; design recommendations are not decisions.
- **G16-M02 (MEDIUM):** LE-1/LE-2 lock order remains unproven absent accepted retry semantics/measurement; LE-3 must be remediated before its resolver can return.
- **G16-M03 (MEDIUM):** project-wide status records need exact current-state reconciliation.

G-16 is DESIGN ONLY / NOT APPROVED. No SQL, migration, runtime grant, production key, read/write path or real student data is authorized. D-014 synthetic-only. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


---

## 2026-12-11 — Supervisor reconciliation of G-17 decisions

The Product Owner approved two distinct G-17 Option A decisions on 2026-12-11:
1. `G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md`: exact MVP Assignment/Activity transition and actor policy; all unlisted edges denied; no parent/guardian or Worker/system state-changing authority; actor identity from verified principal only.
2. `G17_OVERDUE_READ_MODEL_POLICY_DECISION_2026-12-11.md`: strict `due_at < as_of`; eligible Assignment `assigned/in_progress`; eligible Activity `planned/in_progress`; null due dates and terminal/submitted/cancelled states excluded; instant comparison; explicit timezone/DST validation; auditable due-date edits; immutable historical `as_of` and due-date basis; no inferred deferral/pause/carry-forward/reschedule.

These approvals close policy subquestions only. They do not close the G-17 implementation/security blockers:
- Platform Security trusted command boundary and verified principal/request binding.
- Append-only typed Assignment/Activity event tables and atomic commands.
- Reason vocabulary, due-date edit authority/history, effective-time semantics and correction/reversal authority where not already decided.
- PostgreSQL 16 positive/negative/concurrency/RLS/provenance/rollback tests and independent exact-head review.
- Complete typed Progress source coverage and verified actor provenance for new facts.

G-17 remains OPEN/BLOCKING. G-16 remains OPEN/BLOCKING: ownership-generation currency proof, post-switch Read Fencing, production principal/projection channel and 299 planned/zero executed acceptance tests remain unresolved. Lifecycle and WS-ISO-01 production trust boundaries remain fail-closed. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


---

## 2026-12-11 — G-16 / Lifecycle lock-order follow-up

The earlier register text that marked LE-1/LE-2 unproven and LE-3 pending is superseded for the current PR #15 source by `G16_LOCK_ORDER_REVIEW_FOLLOWUP_2026-12-11.md`.

- LE-1 archive and LE-2 synthetic activation now lock Student before Enrollment in separate statements.
- LE-3 activation wrapper reads immutable enrollment.student_id without locking Enrollment; the entitlement resolver remains fail-closed under OQ-CRD-3.
- Exact PR #15 SHA `67db835b7f3279196264bbb317bcc5c6e300de5b` passed Actions run #1126 (run ID `48729867486`). The job log explicitly reports PASS for WS-ACT-RACE-01 and LE-1/LE-2/LE-3.
- The same exact-head workflow completed lifecycle containment and role privilege tests. Lifecycle commands remain restricted to the per-Workspace NOLOGIN synthetic executor; Runtime/Worker/Exporter production authority is not granted.

**Disposition:** LE-1, LE-2 and LE-3 are CLOSED for the named current draft SQL and synthetic regression scope. G16-M02 is CLOSED for those exceptions only. This does not certify every R-ORD-1..4 obligation, enable successful entitlement activation, or close WS-LIFECYCLE-ACTOR-01.

WS-LIFECYCLE-ACTOR-01 remains OPEN/CRITICAL because authenticated-principal equality, responsible-counselor/object scope, revocation-safe command execution and approved reactivation authority remain unresolved. G-16 remains OPEN/BLOCKING due X-03/X-06/X-07, PS-1..PS-8, G-16 implementation and 299 planned/zero executable acceptance tests. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-11 — G-16 RF-01 critical Read Fencing and X-07 decision brief

- **RF-01 / X-06 — CRITICAL / OPEN / BLOCKING:** source freeze blocks writes but does not block reads. FRZ-21 proves reads remain possible while frozen; counselor RLS does not verify current Control Plane owner/generation; source permanent fencing depends on delayed inbox delivery. See `G16_TRANSFER_READ_FENCING_INDEPENDENT_FOLLOWUP_2026-12-11.md`.
- Proposed RF-READ-01..10 acceptance requirements were added to `G16_ACCEPTANCE_TEST_PLAN.md`; they are not implemented or executed and are additional to the original 299 planned IDs.
- Closure requires Platform Security-approved online owner check or signed bounded-freshness read lease, deny-all fallback, full read-path inventory and delayed-inbox PostgreSQL/service tests. Do not accept local freeze state or caller-supplied generation as proof.
- **X-07 — OPEN / HIGH:** `G16_TRANSFER_DATA_PRODUCT_OWNER_DECISION_2026-12-11.md` presents A-D for transfer of definitions/versions/events and identity/idempotency mapping. No PO option selected. Exclusion by manifest absence is temporary fail-closed behavior; OWN-24 remains blocked.
- Source retained-history access must separately satisfy Q-020 and RF-01; retention does not authorize stale source counselor reads.

G-16 remains OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


---

## 2026-12-12 — Authoritative reconciliation of superseded G-17, X-07 and G-16 register text

This section is the current authoritative status where older dated sections below conflict with later Product Owner decisions or verified implementation evidence. Historical sections are retained for auditability; they must not be read as current status where this section marks them superseded.

### G-17 overdue schema decision — supersedes §5i

The statement in §5i that **“No option is selected”** is **SUPERSEDED**. The Product Owner approved Option A on 2026-12-11: remove `overdue` from persisted Assignment/Activity lifecycle state vocabularies and derive overdue in the read model using the approved `due_at < as_of` policy. The canonical draft-schema change is recorded at commit `f5e6e4937c97b2a51f8cabc6ceb83d101d0b1778`; G17-OVERDUE-01..03 passed PostgreSQL 16 Actions run #1082 (ID `48629267389`) on that exact SHA. This closure is limited to the canonical draft schema and those synthetic regression cases. It does not convert retained historical data, authorize a production migration, or close the G-17 event/command implementation gate.

The approved overdue read-model policy also remains distinct from schema reconciliation: strict `due_at < as_of`; Assignment eligible states `assigned/in_progress`; Activity eligible states `planned/in_progress`; null due dates and terminal/submitted/cancelled states excluded; instant comparison; timezone/DST validation; auditable due-date edits; immutable historical `as_of` and due-date basis; no inferred deferral, pause, carry-forward or reschedule.

### X-07 history transfer — supersedes the “No PO option selected” text in §2026-12-11 RF-01/X-07 brief

The statement that **“No PO option selected”** is **SUPERSEDED**. On 2026-12-11 the Product Owner selected the policy to transfer the complete G-16 DailyRoutine historical record to the destination counselor while concealing the former counselor's identity. Historical actor attribution must not be rewritten as the destination counselor. Original provenance may be retained only in a separately protected and audited Platform-level record.

This is policy approval only. Platform Security co-approval remains OPEN for destination field allowlisting, pseudonymization/redaction, protected provenance access, Q-020 retention, idempotency/replay, staging/import trust, disclosure-surface coverage and acceptance tests. No importer, runtime write path, production grant/key, migration, deployment or real data is authorized. OWN-24 remains blocked. The decision applies to G-16 only, not all educational history.

### G-16 lock-order finding — supersedes the old G16-M02 wording in §5j

The statement in §5j that LE-1/LE-2 remained unproven and LE-3 required remediation is **SUPERSEDED for the named current draft SQL and synthetic regression scope only**. LE-1/LE-2/LE-3 passed Actions run #1126 (ID `48729867486`) on exact SHA `67db835b7f3279196264bbb317bcc5c6e300de5b`; G16-M02 is closed for those lock-order exceptions only. Broader R-ORD-1..4 obligations and other lifecycle commands are not thereby certified. WS-LIFECYCLE-ACTOR-01 remains OPEN/CRITICAL.

### Current G-16 and RF-01 disposition

G-16 remains DESIGN ONLY / NOT APPROVED: no G-16 SQL/schema, functions, roles/grants, API, migration or executable acceptance tests exist; 299 acceptance IDs are planned and zero are executable G-16 tests. X-07's Product Owner policy is selected but its Security co-approval and implementation acceptance remain open. X-06/RF-01 remains CRITICAL/OPEN/BLOCKING because the static source review found that a delayed source inbox can leave the former counselor's local active assignment authorizing reads after the authoritative Control Plane ownership switch. Local freeze state or local generation is not an acceptable substitute for authoritative read fencing.

### CI evidence boundary — 2026-12-12

PR #15 exact HEAD `fc221205e3c2472f9d0ec1d714af341346a563b7` passed push-triggered Actions run #1169 (ID `48863819248`), PostgreSQL 16, one job, 34/34 returned steps successful. The workflow's unresolved-item register consistency step also passed. This is evidence for the existing wired draft workflow only; it did not execute RF-READ-01..10, X-07 checklist cases, G-16 acceptance tests, or any production trust-boundary verification. No matching `pull_request` event run was found for this SHA.

**Gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 remains Open/Draft/Unmerged; D-014 synthetic-only. No merge, rebase, `main` update, production keys/grants, migration, deployment or real student data is authorized.


---

## 2026-12-12 — G-17 and Lifecycle independent source review

Static source review is recorded in `G17_LIFECYCLE_INDEPENDENT_SOURCE_REVIEW_2026-12-12.md`.

- **LIFECYCLE-ACTOR-01 — CRITICAL / OPEN / BLOCKING:** the archive and reactivation SECURITY DEFINER commands accept caller-supplied actor UUIDs and do not compare them with the verified principal. Archive checks active membership only and lacks counselor-role/responsible-counselor scope. Reactivation checks the proposed counselor's role, but not the authenticated identity or authority of the actor requesting reactivation. Existing NOLOGIN-synthetic-only EXECUTE containment remains in force and is a valid current barrier; LCP-08/LCP-09 do not prove actor equality/object authorization. No production exploit is claimed.
- **G17-M01 — MEDIUM / OPEN:** all five typed Progress source branches return NULL for `source_actor_membership_id`; source schema currently lacks actor membership for the five reviewed fact families. Existing G17 tests cover StudySession only, not all five branches or their actor provenance.
- **G17-H04 — HIGH / OPEN:** Assignment/Activity event ledger and atomic commands remain absent from the reviewed schema; approved transition policy is not implementation.

Required closure: approved trusted command boundary, verified principal-to-actor equality, explicit Archive/Reactivation authority and object scope, revocation-safe checks, source actor provenance design, all-five-family RLS/provenance tests, append-only event ledger and exact-head PostgreSQL 16 acceptance evidence. No fresh database execution was performed for this static review.


---

## 2026-12-12 — G-17 provenance, lifecycle replay authorization and RF-01 read-path inventory

### G17-M01 — five-family source provenance review

The source/view review is recorded in `G17_PROGRESS_PROVENANCE_FIVE_FAMILY_ACCEPTANCE_MATRIX_2026-12-12.md` (commit `ae44e9981333ae1ad5a3629a4150f04b4b9ecf64`). All five Progress branches (StudySession, TestAttempt, ExamResult, Review and ClassSessionAttendance) currently emit NULL for `source_actor_membership_id`. Existing Activity/TestDefinition creator fields, timestamps and database-role metadata do not establish the business actor for the represented fact. The NULL behavior is the correct non-inference fallback for historical unknown provenance.

The new acceptance matrix specifies common and per-family positive, negative, same-Workspace/student, revocation, replay, correction/retention and direct/indirect RLS cases. These are proposed requirements, not executed tests. Exact-head PostgreSQL 16 Actions run #1192 (ID `48983844961`) passed on the document commit; it does not execute the full proposed matrix. **G17-M01 remains MEDIUM / OPEN.**

### LIFECYCLE-ACTOR-01 — authorization before replay

The static follow-up is recorded in `LIFECYCLE_AUTHORIZATION_REPLAY_ORDERING_FOLLOWUP_2026-12-12.md` (commit `c6950cd9b2f864229f458de74d60f0dec820f5c0`). Lifecycle commands still accept caller-supplied actor UUIDs without equality to verified principal context. Archive lacks responsible-counselor enforcement; Reactivation's requesting-actor authority remains unresolved/fail-closed. Both command bodies resolve and return an idempotent replay before actor authorization. Any future enabled command must authenticate and authorize the current caller and target before disclosing a prior result. Idempotency is not authorization.

Existing Runtime/Worker/Exporter ACL denial and NOLOGIN synthetic-only containment remain in force. LCP-08/LCP-09 do not prove principal equality, business authorization, or successful authorized replay. No current Runtime exploit is claimed. **LIFECYCLE-ACTOR-01 remains CRITICAL / OPEN / BLOCKING.** No production grant or lifecycle enablement.

### RF-01 — protected read-path inventory

The inventory is recorded in `RF01_PROTECTED_READ_PATH_INVENTORY_2026-12-12.md` (commit `fbcbe2de0ad699f13402a3378dd74c1818f0658e`). It maps 18 read surfaces and 16 proposed test IDs, separating Workspace-local RLS/assignment checks and transfer write freeze from authoritative Control Plane ownership/read fencing. API/service, object storage, signed URL, queue, cache/index/replica, support and some operational paths remain NOT VERIFIED where current source evidence was unavailable. Proposed tests are not executable evidence.

Product Owner Option A remains the approved direction. Platform Security still owns the versioned authority/consistency/read-serialization, principal/proof binding, full mediation, fail-closed, audit and operational design. No protocol, crypto, trust topology, grant, SQL or deployment is approved. **RF-01 remains CRITICAL / OPEN / BLOCKING.**

### Project-state reconciliation

`PROJECT_STATE.md` now records the three deliverables, exact evidence boundaries and current gates at commit `bf97e38b7cc1580d12fb7d5b5c2b1d4f1fef5856`. The two later documentation commits (`c6950cd...` and `fbcbe2d...`) have no CI success claim. The successful run #1192 is exact to `ae44e998...` only.

**Gate:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only. No real data, production keys/grants, migration, deployment or Runtime/Worker/Exporter production read/write enablement.


---

## 2026-12-12 — G17-H04 Assignment/Activity event-ledger blueprint

Added `G17_ASSIGNMENT_ACTIVITY_EVENT_LEDGER_DESIGN_BLUEPRINT_2026-12-12.md` at commit `94e1e9081bd0412a9ebdcdb7c192e5417b039d61`. It compares the existing PlanItem append-only event pattern with the missing Assignment/Activity event ledger and records typed event integrity, verified business actor vs technical executor separation, atomic command ordering, replay-after-authorization, concurrency/RLS/transfer-barrier tests, and open policy inputs. It does not import PlanItem's separate reason, correction, terminal or actor rules into G-17.

The blueprint deliberately leaves event-derived status vs atomic current-state projection as alternatives for technical evaluation. Reason vocabulary, correction/reversal, review semantics, due-date edit authority/effective time, historical backfill and trusted principal boundary remain unresolved. No schema, SQL, API, grant, migration or write path was implemented. The 24 G17-EVT acceptance IDs are proposed, not executed tests.

**Disposition:** G17-H04 remains HIGH / OPEN. LIFECYCLE-ACTOR-01 remains CRITICAL / OPEN / BLOCKING. RF-01 remains CRITICAL / OPEN / BLOCKING. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.

**CI boundary:** Actions run #1196 (ID `48985203815`) for the earlier state/register reconciliation commit `acc44a3...` was still in progress at last poll; no failures had been observed, but it was not complete and does not include blueprint commit `94e1e908...`. No CI success is claimed for the blueprint or subsequent state/register commits.


---

## 2026-12-12 — G17-H05 Runtime direct lifecycle-write gap

**G17-H05 — HIGH / OPEN.** Static review of `workspace_roles_setup_draft.sql` lines 139–143 found that the general Runtime role receives table-level `SELECT,INSERT,UPDATE` on `activities` and `assignments`, including their lifecycle `state` columns. The reviewed schema contains no Assignment/Activity append-only lifecycle event ledger or state-transition guard; Activity's immutability trigger only protects student_id and activity_kind. Therefore a Runtime DB session can directly update a scoped row's lifecycle state without the Product Owner-approved actor/from/to matrix or immutable event record. RLS can restrict row scope but does not enforce column/transition policy. API behavior and production reachability were not verified; no deployed exploit is claimed.

Evidence and remediation are documented in `G17_H05_RUNTIME_LIFECYCLE_DIRECT_WRITE_FINDING_2026-12-12.md` (commit `e415ae88831ba719ddfcd765623c153ae47261b0`). Required: remove broad Runtime UPDATE for lifecycle columns while preserving only explicitly justified non-lifecycle writes; enumerate all effective role grants; implement a Platform-Security-approved trusted command boundary; append immutable typed events atomically; and add direct Runtime UPDATE denial, transition, actor, revocation, replay, concurrency, rollback, RLS and transfer-barrier tests.

This finding is related to, but does not replace, **LIFECYCLE-ACTOR-01 — CRITICAL / OPEN / BLOCKING** and **G17-H04 — HIGH / OPEN**. No SQL, schema, API or grants were changed. Do not enable lifecycle writes pending closure. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


### G17-H05 — Least-privilege target and DB acceptance tests (2026-12-12)

Added `G17_H05_RUNTIME_LIFECYCLE_HARDENING_TEST_MATRIX_2026-12-12.md` (commit `2d1fbf8d34eca82f1a4a46d2cb3d29fd284aba2b`). Clarification: `activities` and `assignments` are in `student_scoped_tables`; RLS/transfer barrier limit row reachability but do not enforce lifecycle column/edge authorization. Proposed tests G17-H05-DB-01..24 cover effective privileges, direct Runtime state UPDATE denial, alternate paths, append-only ledger, actor/edge checks, idempotency/revocation, concurrency, transaction atomicity and transfer race. These IDs are proposed only; no executable tests were added. General Runtime must not receive table-level UPDATE on lifecycle-bearing tables; any future non-lifecycle column grants require documented/approved operations. Due-date authority remains unresolved and is not presumed granted.

CI #1202 succeeded on parent `17e2a1c7a4c9565365286e64473d2908286bcbcf`; it does not cover this later document commit. No implementation/grants changed. G17-H05 HIGH/OPEN; LIFECYCLE-ACTOR-01 CRITICAL/OPEN/BLOCKING; G17-H04 HIGH/OPEN. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


### G15-M03 — CLOSED (reconciled 2026-12-12)

The older G15_TIMEZONE_IDEMPOTENCY_INDEPENDENT_FOLLOWUP_2026-12-12.md OPEN status is stale. At review head 4482a2e, both workspace_review_progress_draft.sql (blob 7bdbaf178d462f8e29a0b120a965664e0ec7cfec) and workspace_review_progress_tests.sql (blob 3a59fadddba710b3b8815db8e143c8892a010c58) are identical to exact tested commit b0453dda. Actions run #1187 (48981395920) SUCCESS logs PASS G15-17 and G15-18. Existing idempotency replay is resolved before current Workspace timezone read; stable student/offset inputs are compared; original timezone snapshot is preserved. G15-M03 CLOSED for these tested scenarios. See G15_M03_STATUS_RECONCILIATION_2026-12-12.md (commit efdbb2c). G-15 remains OPEN/BLOCKING for separate policy/authority items. No production writes authorized.


### G-16 current status reconciliation (2026-12-12)

The 2026-12-10 independent review's LE-1/LE-2/LE-3 OPEN statement is superseded by G16_LOCK_ORDER_REVIEW_FOLLOWUP_2026-12-11.md for the specific tested lock-order draft behavior: LE-1..LE-3 CLOSED within stated scope; LE-3 entitlement resolver remains fail-closed. No production authorization follows. Current tree has no G-16 SQL implementation or executable G-16 acceptance test file; 299 IDs remain planned only. RF-01/X-06, X-03/PS-1..PS-8, G16-H03 and X-07 Platform Security co-approval remain open. X-07 PO policy is selected (full G-16 history transfer, former counselor identity hidden from destination), but no implementation authorized. See G16_STATUS_RECONCILIATION_2026-12-12.md (commit 64f01ac).


### Runtime domain write-grant inventory — 2026-12-12

**HIGH / OPEN — RUNTIME-WRITE-01.** At PR #15 head `d9f79b5c30ad72662b2b0818c8edc3d54e6bfd02`, `workspace_roles_setup_draft.sql` grants table-level SELECT/INSERT/UPDATE to the general Runtime role over a broad list of educational and student-related tables. Subsequent grant blocks narrow selected objects, but `workspace_role_privilege_tests.sql` does not assert an exhaustive per-table/per-column least-privilege matrix for the remaining grant set. In addition to G17-H05's confirmed Assignment/Activity state-column gap, tables with sensitive workflow or record fields include test_attempts/test_responses/exam_results, class_participants/class_session_participants, daily_routines, risk_assessments/progress_snapshots, counselor_notes, study_sessions and student_topic_mastery. This is a coverage/authority gap requiring table-by-table adjudication; it does not prove every listed privilege is exploitable or incorrect.

Evidence and proposed remediation/test IDs RUNTIME-WRITE-01..10 are in `docs/phase2/RUNTIME_DOMAIN_WRITE_GRANT_INVENTORY_2026-12-12.md` (commit `6f6488112c0869486a69a25d21e0b166026a8014`). Proposed tests are not executable or passed. Required: replace blanket Runtime UPDATE with documented column allowlists, explicitly fail closed for undecided writes, and add catalog-driven effective privilege + direct-DML regression tests. No SQL, schema, API or grants changed. Related blockers G17-H05 HIGH/OPEN; LIFECYCLE-ACTOR-01 CRITICAL/OPEN/BLOCKING; G17-H04 HIGH/OPEN; RF-01 CRITICAL/OPEN/BLOCKING. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.


### RF01-SRC-02 — service implementation/read-path evidence absent from current Source of Truth (2026-12-12)

**CRITICAL / OPEN / BLOCKING.** Recursive tree inspection at PR #15 head `3ad83b4cde651a288cb447ae61e41b6553e26b83` found only `backend/.gitkeep` under backend and `deployment/.gitkeep` under deployment. No executable route handlers, service middleware, query layer, object-storage/signed-URL service, notification delivery, export, cache/search or worker implementation is present in this repository tree. This does not prove that no external or deployed service exists; it means complete read mediation cannot be independently verified from the current GitHub Source of Truth. SQL RLS cannot prove that indirect service/data-release paths are fenced. Evidence and required source/commit/read-path mapping are recorded in `docs/phase2/RF01_IMPLEMENTATION_EVIDENCE_BOUNDARY_2026-12-12.md` (commit `43bd9defb9425037a60c8f90a8269a6dc5b8df69`). No SQL/API/grants/runtime behavior changed. RF-01 remains CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.


## 2026-12-12 — Exact-head reconciliation at c3f8ef2

See `EXACT_HEAD_SUPERVISOR_REVIEW_2026-12-12_C3F8EF2.md` (created at commit `b50eeb99c4bd5e1626bd344ed9fad953e10862ca`; state reconciliation follows). PR #15 exact head `c3f8ef2c6b7dc06612f7f1f33a879035411b9558` was rechecked. Push Actions run #1217 (ID `48988995696`) succeeded on that exact head with all 34 returned steps successful; no matching pull_request event run was found. This verifies only the existing wired draft workflow.

- **RUNTIME-WRITE-01 — HIGH / OPEN:** broad general Runtime table-level SELECT/INSERT/UPDATE grant remains on 29 educational/domain tables. Current role tests are targeted and do not enumerate a complete expected per-table/per-column privilege matrix. This is a least-privilege assurance gap; it is not a claim that every grant is exploitable. G17-H05 remains included.
- **LIFECYCLE-ACTOR-01 — CRITICAL / OPEN / BLOCKING:** principal helper exists but archive/reactivation still accept caller-supplied actor UUIDs; Archive lacks responsible-counselor scope; Reactivation requester authority is not established; replay resolution precedes current actor authorization. NOLOGIN synthetic-only containment remains; no production enablement.
- **RF01-SRC-02 / RF-01 — CRITICAL / OPEN / BLOCKING:** backend/deployment service source remains absent from this repository tree, so complete API/storage/signed URL/notification/export/cache/worker/support read mediation cannot be verified from the Source of Truth. No claim is made about external systems.
- **G-16 — DESIGN ONLY / NOT APPROVED:** 299 planned acceptance IDs, zero executable G-16 tests, no G-16 SQL implementation. The selected X-07 transfer policy remains policy-only pending Platform Security co-approval and implementation acceptance.
- **G17-H04 — HIGH / OPEN; G17-H05 — HIGH / OPEN; G17-M01 — MEDIUM / OPEN.** Assignment/Activity event ledger and commands remain absent; direct Runtime lifecycle writes remain possible under the broad grant; Progress source actor provenance remains unknown and correctly non-inferred.
- **G15-M03 — CLOSED** only for the tested timezone-stable same-key replay cases. G-15 overall remains OPEN/BLOCKING for separate Product Owner policy/authority items.

No SQL, schema, API, grants, migrations, production keys, deployment or runtime behavior changed. PR #15 remains Open/Draft/Unmerged; D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-12 — Platform Security approval handoff

Prepared `PLATFORM_SECURITY_APPROVAL_PACKAGE_2026-12-12.md` at commit `db1fd71b35656ef71be3df0819ad4c2336975615`. It consolidates Platform Security decisions/evidence for RF-01 authoritative ownership/read serialization, WS-ISO-01 trusted principal and lifecycle actor binding, and G-16 history-transfer confidentiality. It is not approval and does not authorize implementation. No crypto/topology/key/API choice is made. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; G-16 transfer security co-approval remains OPEN/BLOCKING. Synthetic-only containment remains mandatory.


## 2026-12-12 — G-15/G-17 Product Owner decision briefs

- **G-15:** `G15_REMAINING_PRODUCT_DECISIONS_BRIEF_2026-12-12.md` (commit `4b7dc3850d83255b4bf2ae0f9963f5a3dad439a3`) consolidates the still-open Review Series authority/reason, execution status, corrections/cancellation/rescheduling, local-time/DST, cadence default/versioning and mastery scale decisions. Existing approved G15 decisions and G15-M01/M02/M03 tested closures are preserved; no policy is silently selected.
- **G-17:** `G17_PROGRESS_PROVENANCE_PRODUCT_DECISIONS_BRIEF_2026-12-12.md` (commit `00cb4b99086146203e973fbf3292b1f7578510ca`) separates five source-family actor semantics, event-specific provenance, mastery scale and manual Risk Assessment policy. Unknown actors remain NULL; no inferred attribution or backfill is authorized.

Both documents are decision briefs, not approvals or implementation authorization. G-15 remains OPEN/BLOCKING; G17-M01 remains MEDIUM/OPEN; G17-H04/H05 and LIFECYCLE-ACTOR-01 remain separate blockers. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-12 — Product Owner approval: G-15 and G-17 policy decisions

**Status: APPROVED (Product Owner policy only).** See `PRODUCT_OWNER_APPROVAL_G15_G17_2026-12-12.md`.

- G-15 approvals: PO-01 A; PO-02 C; PO-03 A target model with C as interim fail-closed implementation boundary; PO-04 A with exact DST gap/fold resolution still pending technical/Platform Security decision; PO-05 A; PO-06 C.
- G-17 approvals: PO-01 A (C allowed for strictly read-only projection without actor detail); PO-02 C; PO-03 A; PO-04 approved as safe baseline only. Per-family authority matrix remains unresolved.
- Do not infer actors, backfill history without source evidence/approval, or add write authority while source-family authority and trusted principal boundaries remain unapproved.
- This approval supersedes the “decision required” status in the two decision briefs, but does not close independent technical/security findings or authorize implementation beyond existing safe draft/test boundaries.
- RF-01, WS-ISO-01, LIFECYCLE-ACTOR-01, G17-H04/H05, RUNTIME-WRITE-01 and Platform Security approvals remain open. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.

## 2026-12-12 — Exact-head G-15/G-17 implementation verification

Product Owner approval of the G-15/G-17 policy packages remains recorded in `PRODUCT_OWNER_APPROVAL_G15_G17_2026-12-12.md`.

- G-15 draft now requires/stores a normalized non-empty Review Series reason code and binds it into idempotency. Persisted Review state excludes `missed`; `review_effective_status` derives it read-only. Date-only timezone/DST interpretation is documented in `G15_TIMEZONE_DST_SEMANTICS_DECISION_2026-12-12.md`.
- G-17 source-family and Activity/Assignment application DML is denied by the Workspace role bootstrap; G-16 DailyRoutine, Progress snapshots and manual Risk Assessment writes are also denied. SELECT remains governed by existing RLS/security-invoker controls.
- GitHub Actions run #1271 passed on code commit `bf7bc128cad4f1a08ab66d898ecb72b1106fa658`, including PostgreSQL 16 draft schema tests, G-15/G-17 regression tests, Workspace role privilege/cross-database tests, WS-ISO-01 test-only RLS, transfer freeze and both in-flight barrier modes.
- **G17-H05 direct Runtime lifecycle DML gap: CLOSED in the synthetic draft role boundary only.** This does not close G17-H04's event ledger, and does not authorize production writes.
- **G17-H04 HIGH/OPEN; G17-M01 MEDIUM/OPEN; RUNTIME-WRITE-01 HIGH/OPEN; LIFECYCLE-ACTOR-01 CRITICAL/OPEN/BLOCKING; RF-01 CRITICAL/OPEN/BLOCKING.** G-16 remains design-only pending Platform Security.
- Two disposable test databases temporarily grant only the DML needed to exercise transfer-freeze and RLS behavior; these test-only grants do not exist in the normal Workspace role bootstrap.
- D-014 synthetic-only. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged.

## 2026-12-12 — RUNTIME-WRITE-01 remaining matrix and CI diagnostic

`RUNTIME_WRITE_REMAINING_TABLE_AUTHORITY_MATRIX_2026-12-12.md` now enumerates the 19 remaining targets from the original Runtime table-level write grant after the 11-table deny overlay. It identifies known guard evidence and marks unresolved actor/tenant/column/correction authority without silently changing grants.

`workspace_role_privilege_tests.sql` now emits a catalog-driven diagnostic for Runtime table-level and column-only write privileges in PostgreSQL 16 CI. This is visibility/reporting only, not an approval allowlist.

**RUNTIME-WRITE-01 remains HIGH / OPEN.** No additional Runtime grant change is authorized by this inventory. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.



## 2026-12-12 — RUNTIME-WRITE-01 effective identity audit expansion

The prior RUNTIME-WRITE-01 entries are historical snapshots and must be read with the later 2026-12-12 reconciliation below. The current fail-closed bootstrap denies DML on the 11 protected tables listed in the G17 implementation record. The privilege test now additionally asserts that these tables are non-writable by Runtime/Runtime login, Worker/Worker login, Exporter/Exporter login and Function Owner, and emits table-level plus column-only effective write privileges for all seven identities. The remaining 19 Runtime grant targets are still unresolved and are not approved by this diagnostic.

**G17-H05 status clarification:** the direct Runtime Activity/Assignment lifecycle DML gap is CLOSED only within the synthetic draft role boundary after the exact-head CI run #1275 on PR head `1e2d4c2f5b308701d085e120be723b82c3b91ce5`. Older statements that H05 remains open predate this narrow closure. G17-H04 remains HIGH/OPEN; LIFECYCLE-ACTOR-01 and RF-01 remain CRITICAL/OPEN/BLOCKING. No production lifecycle command or protected-read path is enabled.

The expanded all-identity assertions and diagnostic passed in GitHub Actions run #1280 on commit `c0d76f9179b63850e01c71d5913f472a06509669` (34/34 workflow steps, no failures). Subsequent documentation-only reconciliations record this evidence. They do not close RUNTIME-WRITE-01. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.


## 2026-12-12 — Protected-table column-grant assertion follow-up

A second-pass review found that table-level effective privilege checks alone could miss surviving column-only INSERT/UPDATE grants on a protected table. The test now checks every column of each of the 11 protected tables for all seven identities (Runtime, Runtime login, Worker, Worker login, Exporter, Exporter login, Function Owner), in addition to table-level INSERT/UPDATE/DELETE.

This changes tests only; no grants were changed. The preceding all-identity table-level audit passed in Actions run #1280 on `c0d76f9179b63850e01c71d5913f472a06509669`. The new column-level assertions passed exact-code-head CI run #1286 on `872f747d05907cdad9880f025d25cd4b214a7b84` (34/34 workflow steps, no failures). Exact-head CI is still required for the later documentation-only reconciliation.

RUNTIME-WRITE-01 remains HIGH/OPEN for the 19 remaining Runtime grant targets. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; G17-H04 HIGH/OPEN; G17-M01 MEDIUM/OPEN; G-16 design-only. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-12 — RUNTIME-WRITE-01 per-table authority review

A supervisor review of the exact role bootstrap, schema and plan-item guards produced `docs/phase2/RUNTIME_WRITE_01_PER_TABLE_AUTHORITY_DECISION_MATRIX_2026-12-12.md`. It covers all 19 remaining Runtime broad-grant targets with candidate command owners, column/transition boundaries, scope checks, audit/idempotency requirements and acceptance tests. It is explicitly a proposal, not PO or Platform Security approval; no SQL grants changed.

This review identified four HIGH design/authorization concerns requiring remediation before the relevant grants can be accepted: (1) Worker has table-level UPDATE on `in_app_notifications`, while the schema exposes `read_at` but no distinct delivery-state fields, so Worker can mutate recipient/student/payload/recipient-read fields; (2) Runtime still has table-level UPDATE on `student_plan_versions` despite the later narrow INSERT list, leaving draft mutable columns broader than a reviewed command contract; (3) platform-reference curriculum ownership is not enforced by the broad Runtime grants/parent FKs alone; and (4) counselor notes/private file metadata require verified-principal and sensitive-data command boundaries. Class ownership/scheduling is also under-specified (MEDIUM).

The preceding exact-head CI for documentation/code head `cc5c5e59c8d3b9103867d269771cd24f8a6878d5` passed as Actions run #1296 (34/34 steps). The new authority matrix is a later documentation commit and requires its own exact-head CI. RUNTIME-WRITE-01 remains HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-12 — PlanVersion UPDATE least-privilege follow-up

The base Workspace role bootstrap now revokes table-level Runtime UPDATE on `student_plan_versions` and grants only `UPDATE(status,published_at)`. This occurs immediately after the base broad grant and outside the optional PlanItem extension block, so it applies even in databases where that extension is not installed. The PlanItem extension block additionally revokes UPDATE from all other known version columns. Tests cover Runtime and Runtime-login effective column privileges, plan publication, legacy migration denial, and independent table-owner trigger checks for legacy/published immutability.

GitHub Actions run #1312 passed on functional code commit `1ca2f3b851ddda605190250063db66ce9e7257d3` (34/34 steps). Temporary ACL diagnostic output was removed afterward in test-only cleanup commit `386d1053460bf10b6b640c76be01b32b086fdd06`; exact-head CI for the cleaned-up and documentation-reconciled head is still required. This closes only the broad UPDATE sub-issue. Runtime INSERT remains explicitly column-scoped but its verified-author/command authority is unresolved; RUNTIME-WRITE-01 remains HIGH/OPEN for the other targets and unresolved INSERT authority.


## 2026-12-12 — Phase 2 mastery write freeze

The base role bootstrap now revokes INSERT/UPDATE/DELETE on `student_topic_mastery` from Runtime, Worker, Exporter and Function Owner while preserving Runtime SELECT. Mastery score/confidence are treated as derived educational interpretations until Phase 16 defines source assessment, provenance, calculation version and recomputation. CI role tests assert table-level and per-column write denial for Runtime and Runtime login. This is a Phase 2 synthetic-draft containment boundary, not a Phase 16 product decision; writes remain disabled until the Phase 16 model and authorized command are approved.


## 2026-12-12 — Notification table write freeze

The base role bootstrap now revokes INSERT/UPDATE/DELETE on `in_app_notifications` from Runtime, Worker, Exporter and Function Owner. Runtime and Worker retain SELECT only. The current schema exposes `read_at` but no distinct delivery-state/attempt fields; the prior Worker table-level UPDATE could therefore mutate recipient-owned read state and immutable recipient/payload fields. Role tests now assert table-level and per-column DML denial for Runtime/Runtime login/Worker/Worker login and preserve SELECT. This is a fail-closed synthetic-draft boundary; notification writes may return only after a typed creation/recipient command, explicit delivery-state schema and Platform Security-approved principal binding. Exact-head CI passed in run #1335 on code/test commit `11cb249f15f50d786ab445b47c060b1f23097796` (34/34 steps); exact-head CI is still required for subsequent documentation reconciliation.


## 2026-12-12 — Notification write freeze exact-head verification

GitHub Actions run #1335 passed on code/test commit `11cb249f15f50d786ab445b47c060b1f23097796` (34/34 workflow steps, no failures). It verifies Runtime/Worker SELECT-only notification access, table-level and per-column DML denial, and the updated WS-ROLE-10 / WS-ISO-09 test expectations. The earlier failure was an obsolete test expecting Worker UPDATE to reach RLS; it has been corrected to assert privilege denial. No notification write grant was restored. Exact-head CI is still required for the documentation-only reconciliation that follows this code/test commit.


## 2026-12-12 — Preference and file-object write freezes

The base role bootstrap now revokes INSERT/UPDATE/DELETE on `notification_preferences` and `private_file_objects` from Runtime, Worker, Exporter and Function Owner. Runtime SELECT remains; Worker retains preference SELECT as previously granted. Preferences store `platform_user_id` without a self-principal RLS policy/verified self-service command, so direct writes could target another platform user. File objects have no approved ingestion/scanning/key-management writer or object-store client; direct Runtime writes could set metadata/state without the approved pipeline. Role tests assert table-level and per-column DML denial. File reads/downloads still require Platform Security approval; the write freeze does not approve read access. Exact-head CI passed in run #1348 on `9408829e181434451ac471ed842b768df8a5f211` (34/34 workflow steps).


## 2026-12-12 — Preference and file-object write-freeze CI result

GitHub Actions run #1348 passed on exact head `9408829e181434451ac471ed842b768df8a5f211` (34/34 workflow steps, no failures). This includes Runtime/Worker/Exporter/Function Owner DML revocation on `notification_preferences` and `private_file_objects`, per-column role assertions, and the disposable transfer-freeze test harness's temporary Runtime UPDATE grant used only to reach the row trigger. The normal bootstrap remains read-only for application identities; the temporary grant exists only in `workspace_freeze_test` and is not part of production or normal role setup.


## 2026-12-12 — Documentation exact-head CI result

GitHub Actions run #1353 passed on exact documentation head `9acf1b9f942fa800306565fadf2f78c411f45e72` (34/34 workflow steps, no failures). This confirms the current state/security/authority reconciliation after the notification, preferences and file-object write freezes. The disposable transfer-freeze test harness's temporary UPDATE grant remains limited to `workspace_freeze_test`; normal role bootstrap continues to deny application DML on private file objects.


---

## 2026-12-15 — WS-MIG-01 Product Owner decision: Alembic selected

The Product Owner approved **Alembic** as the migration framework for the PostgreSQL/SQLAlchemy stack.

This resolves only the framework-selection question. The repository still has no implemented migration chain, supported-baseline upgrade, concurrency serialization, or interruption/recovery evidence. Therefore:

- WS-MIG-01 remains **DEFERRED / mandatory first Phase 3 entry gate**.
- This is not a Phase 2 exit blocker while the schema remains draft-only and synthetic-only.
- No migration execution, schema/role/grant change, deployment, or real student/customer data is authorized.
- Required closure evidence is the pinned Alembic/SQLAlchemy compatibility matrix; immutable ordered revisions; clean install; data-preserving upgrade from the supported existing baseline; database-level concurrent-run lock; interruption and transactional/non-transactional DDL recovery tests; catalog equivalence including RLS/grants/role membership/SECURITY DEFINER/tenant boundaries; measured lock/table-rewrite/WAL impact; per-revision downgrade or forward-fix policy; application/migration role separation; exact-head PostgreSQL CI; and independent Supervisor review.

The detailed acceptance contract is docs/phase2/MIGRATION_G26_ACCEPTANCE_CONTRACT.md. The machine-readable record is docs/phase2/unresolved_items.json. The phase scope classification remains Option B; Product Owner approval of Alembic does not select Option A (moving migration implementation into Phase 2).


## 2026-12-15 — G17-H05 status correction after exact-head CI #1424

This addendum supersedes the earlier G17-H05 HIGH/OPEN statements above **only for the direct Runtime/ordinary-application DML containment finding**. The current `docs/phase2/workspace/workspace_roles_setup_draft.sql` revokes INSERT/UPDATE/DELETE on `activities` and `assignments` from Runtime, Worker, Exporter and Function Owner while retaining Runtime SELECT. The exact current `docs/phase2/workspace/tests/workspace_role_privilege_tests.sql` checks the 11 protected source/lifecycle tables for table-level DML and every column's INSERT/UPDATE privilege across Runtime group/login, Worker group/login, Exporter group/login and Function Owner. Actions run #1424 completed SUCCESS on exact PR #15 head `85f0197e49245f6d3a4a0a3c1dd132e864834d68` (PostgreSQL draft workflow, 34/34 steps).

**Disposition:** G17-H05 is **CLOSED within the synthetic draft database-role containment scope only**. This does not prove a production Runtime path, trusted business actor, object-level authorization, or API/service mediation. It does not implement the Assignment/Activity immutable event ledger or authorized command path; **G17-H04 remains HIGH/OPEN**. It does not close **LIFECYCLE-ACTOR-01 (CRITICAL/OPEN/BLOCKING)**, **RF-01 (CRITICAL/OPEN/BLOCKING)**, or **RUNTIME-WRITE-01 (HIGH/OPEN)**. The effective-grant review still observes 18 Runtime table-level write surfaces and three column-level UPDATE fields requiring command/actor mapping. No production grants or writes changed; D-014 remains synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-17 — PROGRAM-PLAN-AUTHORITY-01

Independent review of the exact PR #15 draft found that ProgramTemplate/ProgramVersion/StudentPlan/StudentPlanVersion have basic schema structures and published-version mutation guards, but do not yet have a complete authority/provenance/test contract. Runtime retains broad table-level UPDATE on `program_templates` and `program_versions`; the StudentPlanVersion Runtime INSERT allowlist includes caller-supplied `created_by_membership_id` and `approved_by_membership_id` without demonstrated verified-principal binding. The Workspace test directory has no dedicated program/template/student-plan lifecycle or authority tests.

- **PROGRAM-PLAN-AUTHORITY-01: HIGH / OPEN**, tracked under RUNTIME-WRITE-01.
- Required: define template source ownership and StudentPlan responsible-counselor provenance; derive creator/approver from verified principal; narrow Runtime grants to approved commands; add wrong-counselor/student/Workspace, revoked-membership, forged-actor, publication concurrency/replay and direct-SQL negative tests.
- No ACL/schema change made. This is a draft evidence gap, not a production exploit finding.
- Actions #1433 passed on prior exact head `46e674a54067637e74f2bf6950cfbbd2b2dd072d`; it does not cover this finding's missing assertions. Exact-head CI is required for subsequent documentation commit(s).
- RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


### Scope clarification — PROGRAM-PLAN-AUTHORITY-01

D-012 / Q-013 already resolve that MVP ProgramTemplate/ProgramVersion records are tenant/Workspace-owned only and Platform/shared templates are outside MVP. This is not a new PO decision. Remediation must enforce/test Workspace-local isolation and authorized member writes. StudentPlan responsible-counselor and trusted creator/approver provenance remain open. No schema/ACL change.


## 2026-12-17 — AUDIT-ACTOR-ATTRIBUTION-01

Independent review found that Runtime has direct INSERT on `audit_events`, while `actor_membership_id` is caller-supplied and nullable. The append-only trigger prevents UPDATE/DELETE but does not bind the inserting actor to the verified principal. `audit_events` is not part of the reviewed student-scoped RLS generator, and no insert trigger or trusted command currently proves actor identity.

- **AUDIT-ACTOR-ATTRIBUTION-01: HIGH / OPEN**, security/provenance finding.
- Impact: durable audit records may be attributed to another membership or omit actor attribution, weakening accountability and incident response. This is a draft evidence gap; no production exposure is claimed.
- Required: revoke direct Runtime INSERT until a trusted audit command exists, or implement a narrowly scoped command that derives actor identity from the verified principal; validate target scope; add forged/NULL/revoked/wrong-Workspace actor and atomicity/concurrency tests.
- No ACL/schema change made. No new Product Owner choice is required; Platform Security approval of the trusted actor boundary remains necessary.
- D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.

## 2026-12-17 — G17-H04 Product Owner decisions supplement

The Product Owner confirmed four supplemental G17-H04 policy decisions; see `docs/phase2/G17_H04_PRODUCT_OWNER_DECISIONS_SUPPLEMENT_2026-12-17.md`:

- Controlled reason code is mandatory; explanatory note is optional.
- Student and currently responsible counselor are the permitted actor classes, always constrained by the already-approved exact transition matrix. This is not blanket permission for every transition.
- An erroneous state change is corrected by appending a new event; the original event is never edited or deleted. Correction authority remains open.
- A student's completion report is effective without prior counselor approval; the responsible counselor may review it later.

These decisions do not resolve the separate open questions in the original G17-H04 decision brief (including correction authority, Assignment `reviewed` semantics and due-date edit authority/history). No schema, SQL, API, runtime write path, grant, migration, production trust material, deployment or real data is authorized. G17-H04 remains HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-17 — G17-H04 final Product Owner policy decisions

The Product Owner explicitly approved the consolidated G17-H04 policy set. Together with the four decisions in the earlier supplement, the remaining Product Owner questions in the original G17-H04 decision brief are now resolved:

- **Correction authority (B):** the original event author or the currently responsible counselor may append a corrective event; mandatory controlled reason code and reference to the original event; current verified identity and scope must be rechecked. Original event remains immutable.
- **Assignment `reviewed` (B):** the currently responsible counselor has reviewed and confirmed that the reported activity was actually performed. This is not confirmation of quality, correctness, mastery or learning outcome.
- **Due-date change (B):** student may request a change; only the currently responsible counselor may approve and alter the official due date. Requests, rejection/approval decisions and approved changes must be auditable, including old/new due date, requester, decision-maker, timestamps and reason.
- **Reason-code governance (A):** official controlled codes are defined and managed only by Platform; Workspaces and counselors cannot add or change them. Applicable reason code is mandatory; explanatory text optional.

These decisions settle Product Owner policy only. The exact code catalogue/versioning/applicability remains an implementation specification. No SQL/schema, API/runtime command, grants, production trust, migration, deployment or real data is authorized. G17-H04 remains HIGH/OPEN pending the trusted command boundary, append-only implementation, atomicity, executable acceptance evidence and independent review. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-17 — G17-M01 final Product Owner decisions

All nine G17-M01 policy decisions were explicitly approved. Authoritative record: `docs/phase2/G17_M01_PRODUCT_OWNER_DECISIONS_SUPPLEMENT_2026-12-17.md`.

- StudySession A3: student performer and separate authenticated recorder.
- TestAttempt B1: authenticated student only may originate own attempt.
- ExamResult C4: no MVP actor attribution/application writes.
- Review D3: student completion acknowledgement and counselor review are separate typed actions.
- ClassSessionAttendance E2: student self-check-in plus separate verification by the currently responsible counselor only; instructors are out of MVP. Self-check-in alone is not verified attendance. Decision closed 2026-12-17; see G17_ATTENDANCE_CLAIM_VERIFICATION_CONTRACT_2026-12-17.md.
- Correction A: no correction path in MVP.
- Historical actor visibility A: protected audit attribution; former counselor identity hidden from destination counselor.
- Historical backfill A: never infer/backfill; unknown actor remains NULL.
- External/automated sources: prohibited in MVP; future integrations only via separately approved authenticated APIs with distinct integration principal, scoped authorization, source/evidence attribution and audit. No direct DB writes.

This resolves policy selection only. Trusted commands, provenance implementation, protected reads, API authorization, anti-abuse controls and tests remain open. The counselor-only verifier role is no longer an open Product Owner question. Application DML remains denied. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

 
## 2026-12-17 — G17-M01 StudySession A3 design contract

Added `docs/phase2/G17_STUDYSESSION_PERFORMER_RECORDER_CONTRACT_2026-12-17.md`. The current `study_sessions` schema stores the student performer but has no recorder provenance; current tests verify only fail-closed Runtime DML and NULL actor projection. The design separates performer, verified recorder and technical executor, and specifies student-self and current-responsible-counselor-on-behalf commands plus negative, replay, transfer-race and protected-read tests.

- StudySession A3 policy: DECIDED; design: PREPARED; implementation/evidence: OPEN.
- Student-account-to-student-record identity mapping and typed principal relation need Platform Security confirmation.
- No SQL/schema/API/DML/grants/migration or test implementation authorized or changed.
- PR #15 exact head before this documentation commit: `58cfcac9811b43dcabe18d34d91f940a417ad69a`; push CI run #1500 succeeded on that exact head (34 workflow steps per workflow summary to be rechecked if needed). This does not verify the subsequent documentation commit.
- RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

 
## 2026-12-17 — G17-M01 TestAttempt B1 design contract

Added `docs/phase2/G17_TESTATTEMPT_STUDENT_ORIGIN_CONTRACT_2026-12-17.md`. The current `test_attempts` schema lacks verified student/submitter provenance. The existing SECURITY INVOKER `submit_test_attempt` function does not authorize the caller against the attempt's student. Existing database triggers cover structural/scoring/immutability integrity, while Runtime direct DML is revoked; neither establishes B1 actor authorization.

- TestAttempt B1 policy: DECIDED; design: PREPARED; implementation/evidence: OPEN.
- Student principal-to-local-student mapping and trusted start/submit commands require Platform Security approval.
- Counselor analysis is separate from attempt creation/submission; `analyst_membership_id` alone is not verified identity.
- No SQL/API/DML/EXECUTE grant/migration or executable test changes authorized or made.
- RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

 
## 2026-12-17 — G17-M01 Review D3 design contract

Added `docs/phase2/G17_REVIEW_STUDENT_COMPLETION_COUNSELOR_ASSESSMENT_CONTRACT_2026-12-17.md`. Current Review schema has a single state/completion timestamp and no distinct student completion actor or counselor assessment event. Review Series executor metadata is not a human actor. Existing tests cover scheduling/state/integrity but not positive D3 actor workflows.

- Review D3 policy: DECIDED; dual-action design: PREPARED subject to explicit G-15 state-mapping validation; implementation/evidence: OPEN.
- Proposed mapping: student acknowledgement alone drives scheduled→completed; counselor assessment is a separate immutable event and never changes Review state or certifies mastery.
- Student principal mapping and counselor current-responsibility freshness require Platform Security approval.
- No SQL/API/DML/grants/migration or executable test changes authorized or made.
- RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

 
## 2026-12-17 — G17-M01 five-family consolidation and ExamResult C4

Added:
- `G17_EXAMRESULT_C4_MVP_FAIL_CLOSED_CONTRACT_2026-12-17.md`
- `G17_M01_FIVE_FAMILY_PROVENANCE_AUTHORIZATION_MATRIX_2026-12-17.md`

C4 inspection confirms: `exam_results` has no actor field; Workspace role setup revokes INSERT/UPDATE/DELETE from Runtime, Worker, Exporter and Function Owner; NOLOGIN synthetic domain writer is SELECT-only. Existing tests assert Runtime and Runtime-login DML denial, and include INSERT/UPDATE direct denial checks plus a combined privilege check covering DELETE. Synthetic assessment fixtures are owner/test setup and validate reconciliation, not product application writes. Indirect write-path absence and complete protected-read authorization remain unproven.

The matrix consolidates five decided policies and 93 proposed acceptance IDs: StudySession 19, TestAttempt 18, ExamResult 14, Review 19, Attendance 23. All are design inventory only; none of the new family-specific acceptance cases has been executed.

Latest verified CI run #1512 succeeded on exact prior HEAD `832ba45dd61a6c3818fc376627cbdc3ad2c13832`. The current documentation commits are newer and require their own exact-head CI verification. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

 
## 2026-12-17 — Review D3 / G-15 status authority reconciliation

Cross-checked the G15 PO decision and approval documents. Persisted state vocabulary remains `scheduled`, `completed`, `cancelled`; `missed` is derived read-only. Exact actor authority for execution-status transitions remains unresolved. G17-M01 D3's two typed actions do not authorize either action to mutate `reviews.state` or `completed_at`.

Updated `G17_REVIEW_STUDENT_COMPLETION_COUNSELOR_ASSESSMENT_CONTRACT_2026-12-17.md`: student acknowledgement and counselor assessment are separate immutable events and neither changes Review status under this contract. The status-transition actor/authority question remains OPEN and must be decided before implementing any transition.


## 2026-12-17 — LIFECYCLE-ACTOR-01 focused remediation contract

Added `docs/phase2/LIFECYCLE_ACTOR_BINDING_REMEDIATION_CONTRACT_2026-12-17.md`. Static review of current `workspace_archive_transactions.sql` confirms both SECURITY DEFINER lifecycle functions accept caller-supplied actor membership IDs. Archive checks/returns an idempotency record before Student-first locks and current actor authorization. Reactivation locks the Student first but checks/returns its idempotency record before current actor membership/authority validation. Existing principal assertion is synthetic-test-only and does not provide production trust or command-specific authorization. The new design contract specifies verified-principal actor derivation, current object/command authorization, Student-first serialization, authorization-before-replay, intent-bound idempotency, actor/executor separation and 26 proposed acceptance tests. **Design-only; tests not executed; no SQL, API, schema, grant, migration or runtime change.** Actor-role policy remains subject to the approved lifecycle authorization matrix and is not decided by this document. LIFECYCLE-ACTOR-01 remains CRITICAL/OPEN/BLOCKING; RF-01 remains CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-17 — Existing lifecycle test coverage gap review

Added `docs/phase2/LIFECYCLE_ACTOR_BINDING_EXISTING_TEST_GAP_REVIEW_2026-12-17.md`. Static inspection confirms `workspace_lifecycle_containment_tests.sql` LCP-01..LCP-11 is an EXECUTE/role/SECURITY DEFINER containment suite: it proves ordinary app roles are denied and the NOLOGIN synthetic identity can enter command bodies, but it does not prove authenticated actor equality, student/object authorization, current authority, authorization-before-replay, transfer race safety or business-actor audit attribution. The inspected `workspace_operations_tests.sql` does not supply those missing Archive/Reactivation acceptance tests. Existing LCP suite remains valuable and must not be relabeled as actor-authorization coverage. LA-01..LA-26 remain proposed, not executable, not run, not passed. No SQL/API/schema/grant/migration/runtime change. LIFECYCLE-ACTOR-01 remains CRITICAL/OPEN/BLOCKING; RF-01 remains CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. Exact-head CI for current documentation commits remains pending/NOT VERIFIED.


## 2026-12-17 — RF-01 Platform Security decision readiness

Added `RF01_PLATFORM_SECURITY_RESPONSE_TEMPLATE_2026-12-17.md` to operationalize the existing RF01-D01..D12 decision matrix. The Product Owner's Option A direction is already decided; no completed Platform Security technical approval for D01..D12 is evidenced in the reviewed repository. All twelve remain OPEN pending versioned decisions, named accountable approvers and evidence. D02 must explicitly prove read-release/cutover serialization; request-start authorization alone is insufficient if protected data may be released after cutover. The complete mediation inventory must include any external service repositories and every indirect release path. No individual Platform Security approver was found and none is inferred. Documentation-only; no implementation or runtime authority change. RF-01 remains CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-18 — Exact-head CI and RF-01 decision-register reconciliation

PR #15 current head `7487b436737442f1d0913f4535a9cc702f395f27` passed GitHub Actions run #1539 (ID `50126673030`): push event, PostgreSQL 16 `postgres-draft-tests`, 34 steps, zero failed steps. GitHub run metadata confirms the run's head and base correspond to PR #15. No pull_request-triggered run was returned for this SHA. This is scoped draft-suite evidence only; it does not execute every proposed acceptance contract or close security findings. This register edit is a subsequent documentation-only commit and requires a fresh exact-head CI result.

RF-01 Platform Security response register RF01-D01..D12 remains entirely OPEN. Product Owner Option A remains the approved invariant. Platform Security approval, named approver, complete read-path inventory, read-release/cutover serialization proof and executable integration/race evidence remain absent. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; WS-ISO-01 production principal trust remains CRITICAL/OPEN/BLOCKING. RUNTIME-WRITE-01 and G17-H04 remain HIGH/OPEN. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## 2026-12-23 — G-15 versioned Review Template ownership decision and design

The Product Owner selected **Option A — hybrid ownership**: Workspace-shared Review Templates are managed by the Workspace manager; counselors may create/manage private Templates owned by themselves; counselors may select shared Workspace Templates and their own private Templates only; another counselor's private Templates must remain invisible and inaccessible. Published Template versions are immutable; edits create a new version.

Added `docs/phase2/G15_VERSIONED_REVIEW_TEMPLATE_DESIGN_2026-12-23.md` as a supervisor design proposal. It specifies the candidate Template/TemplateVersion model, immutable Review Series linkage and cadence snapshot, visibility/authorization matrix, command boundary and proposed acceptance tests. It does not change SQL, API, grants, migrations or runtime authority.

Static review also found that the current `membership_roles.role_key` is free text and the inspected schema/bootstrap does not establish a canonical Workspace-manager role key or Template-management permission. The exact mapping must be reconciled with the approved authorization vocabulary before implementation; do not invent a new role or broad permission. Counselor-private Template access needs its own resource-level policy/command checks; the current student-scoped RLS generator alone is insufficient.

The current `start_review_series` still accepts caller-supplied cadence offsets and does not resolve/store a selected Template/version. The design proposal does not close this implementation gap. Proposed Template acceptance cases are not executable tests and have not been run. Exact-head CI for the new documentation head is pending/not yet returned. G-15 remains OPEN; RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.

## 2026-12-23 — G-15 shared Template manager-role mapping decision

The Product Owner selected **Option A**: map the conceptual Workspace manager for Workspace-shared Review Template management to the already-approved **Organization Manager** role, strictly scoped to that manager's own Workspace. No new role is created. The permission is limited to creating, publishing new versions of and archiving Workspace-shared Review Templates through authenticated/audited commands. It does not grant general Workspace write access, unrestricted student-record access, or access to counselor-private Templates. The existing Platform Admin appointment-only authority is not Template-management authority. Counselors remain limited to shared Templates and their own private Templates.

Updated docs/phase2/G15_VERSIONED_REVIEW_TEMPLATE_DESIGN_2026-12-23.md with this PO decision. The decision closes the role-label ambiguity at the policy level only. The schema's free-text membership_roles.role_key still needs binding to a canonical verified Organization Manager identity; caller-supplied role strings or membership UUIDs are not trusted proof. Template schema/version constraints, owner-scoped authorization/RLS, command implementation and executable negative IDOR/version-snapshot tests remain OPEN. No SQL/API/runtime/grant/migration/deployment/merge/main change was made. D-014 remains synthetic-only; RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-23 — G-15 Draft then Published lifecycle decision

The Product Owner selected **Option A — Draft then Published**. Template versions are created as Draft, may be edited by their authorized owner/manager before publication, and require a separate explicit publish action. Published versions are immutable; later changes require a new Draft version and separate publication. Only Published versions may be selected for a new Review Series. This closes the G-15 product-workflow decision only. Database transition guards, authorization, version allocation, Review Series linkage/snapshot, and executable acceptance tests remain OPEN. No SQL/runtime/API/grant/migration/deployment change or production write authority was authorized. D-014 remains synthetic-only; RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


---

<!-- supervisor exact-head reconciliation 2026-12-29 -->
## Supervisor exact-head reconciliation — 2026-12-29 (G15 Template/Occurrence)

- PR #15 remains OPEN / DRAFT / UNMERGED; current head at this reconciliation is `b0bcae78ab9ce68c7c645d9a504d4ae79b1ec8eb`; base remains `supervisor/phase2-independent-review-2026-12-03`, not `main`.
- GitHub Actions run #1628 (ID `52544367791`) completed SUCCESS on that exact head. All workflow steps succeeded, including G15 Versioned Review Template structural tests and normalized Review Occurrence UTC/DST structural tests.
- G15 Template structural SQL now exists: Template/Version/Event tables, scope and lifecycle/version constraints, one-active-Draft index, immutable Published/Discarded version protections, append-only event protection against UPDATE/DELETE/TRUNCATE, and fail-closed RLS/no application grants.
- G15 occurrence structural SQL now exists: normalized occurrence rows with local date/time, IANA timezone, offset, UTC instant, fold choice/evidence and resolver metadata; Series/Student linkage; immutability and UTC/local/offset consistency checks.
- This is structural implementation only. No trusted Template CRUD/publish/archive/restore commands or canonical manager/private-owner authorization mapping; no Template-backed atomic Series + all Reviews command; no full-intent idempotency; no cancellation/replacement/completion commands; no trusted DST resolver; no G15 Workspace-local transactional Outbox/central Inbox/Relay/Dispatcher or delivery-time authorization path.
- WS-REV-01 remains OPEN / BLOCKING. G15-OUTBOX-01 remains OPEN / BLOCKING. RF-01, LIFECYCLE-ACTOR-01 and WS-ISO-01 Production principal/verifier trust remain CRITICAL / OPEN / BLOCKING.
- G15 NOT ACCEPTED; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only. No production migration/deployment/write enablement/notification delivery, merge, main change or real student/customer data is authorized.
