# X-07 Platform Security Design & Acceptance Checklist — G-16 Counselor-to-Counselor History Transfer

**Date:** 2026-12-11  
**Finding:** X-07 — HIGH / OPEN (Platform Security co-approval and implementation acceptance outstanding)  
**Product Owner policy:** Transfer the complete G-16 historical record to the destination counselor while concealing the former counselor's identity from that destination counselor.  
**Related:** `G16_TRANSFER_DATA_PRODUCT_OWNER_DECISION_2026-12-11.md`; `G16_UNRESOLVED_DECISIONS.md` §X-07; `CROSS_WORKSPACE_TRANSFER_SAGA_CONTRACT.md`; `TRANSFER_WORKFLOW_CONTRACT.md`; RF-01 checklist; Q-020.  
**Data boundary:** D-014 synthetic-only. This checklist authorizes no implementation.

## 1. Purpose and non-negotiable policy

Workspace A belongs to Counselor A; Workspace B belongs to Counselor B. The student transfers from one counselor to another.

Two distinct decisions/operations must remain separate:

1. **Ownership transfer:** the Control Plane changes the authoritative owner and ownership generation.
2. **History transfer:** an explicitly allowlisted G-16 historical dataset is staged, validated and made available to the destination after the authorized cutover.

After the authoritative ownership switch, Counselor A must lose protected access immediately under RF-01, irrespective of whether the history import is delayed, retried, failed or completed. No stale source Workspace read, export, notification or file route may be used as a fallback.

The destination counselor receives the G-16 history but must not learn the former counselor's identity from the imported records or any derived surface. Historical counselor actions must remain distinguishable from student actions and must never be falsely attributed to Counselor B.

This checklist is a Platform Security design/acceptance instrument. It does not choose a cryptographic protocol, pseudonymization algorithm, key custody model, database topology, grants, production verifier, retention period or deployment mechanism.

## 2. Required Platform Security design record

Platform Security must produce a versioned design and mark each item **APPROVED**, **REJECTED with rationale**, or **OPEN**. No implicit defaults.

### 2.1 Transfer scope and manifest

- [ ] Enumerate the complete G-16 transfer allowlist: DailyRoutine counter definitions, immutable counter versions, progress events, correction events and correction-chain references, plus required interpretation metadata.
- [ ] Explicitly classify every field as destination-visible, restricted-provenance-only, operational-only or excluded.
- [ ] Include immutable manifest schema/version, source/destination Workspace IDs, student reference, transfer case, source generation, counts and canonical checksums.
- [ ] Prohibit importing unrelated student domains by implication; this decision covers G-16 only.
- [ ] Exclude secrets, credentials, private counselor notes, confidential communications and non-allowlisted fields.
- [ ] Define schema compatibility, unknown-field rejection and version upgrade behavior.
- [ ] Define how timezone, local-date basis, `occurred_at`, `recorded_at`, unit and historical counter-version semantics are preserved without reinterpretation.

### 2.2 Destination identity concealment

- [ ] Define the destination-facing historical actor vocabulary. It must distinguish at least student-authored and counselor-authored events, without identifying the former counselor.
- [ ] Ensure destination records contain no former counselor name, email, phone, account ID, membership ID, Workspace ID, avatar, contact reference or reversible source identifier.
- [ ] Prevent indirect identity disclosure through stable UUIDs, predictable identifiers, URLs, filenames, audit text, free-text reason fields, timestamps or metadata.
- [ ] Define whether a neutral historical actor token is scoped per student/transfer or another approved privacy boundary. Do not reuse a globally linkable former-counselor pseudonym without explicit privacy review.
- [ ] Ensure the destination cannot resolve the neutral token to the former counselor through any API, join, lookup, support endpoint or export.
- [ ] Preserve event actor category and historical authorship; do not rewrite former-counselor events as Counselor B events or student events.
- [ ] Review whether reason/correction text can contain identifying information; define redaction/validation policy without altering immutable source evidence silently.

### 2.3 Restricted provenance and audit

- [ ] Define a separate Platform-controlled provenance record that can preserve original source actor attribution for integrity, dispute handling and security investigation.
- [ ] Keep the mapping outside ordinary destination Workspace tables/views or ensure it is cryptographically/authorization-isolated from all Workspace principals.
- [ ] Define dedicated least-privilege access, approval, purpose limitation, access audit and emergency access controls.
- [ ] Ensure Platform support, ordinary Platform operators and destination counselor roles do not receive implicit access.
- [ ] Define retention, legal hold, deletion, correction and subject-rights behavior with Q-020; do not invent retention periods.
- [ ] Ensure provenance access is itself audited and cannot be used to restore Counselor A's access to protected student records.
- [ ] Define incident response for accidental disclosure and compromised provenance access.

### 2.4 Ownership cutover and source revocation

- [ ] Treat the Control Plane owner/generation switch as the sole authoritative cutover.
- [ ] Require RF-01 authoritative online read fencing for every protected source read; local freeze or delayed inbox is not sufficient.
- [ ] Prove source read denial immediately after cutover, before source inbox processing.
- [ ] Prove source write, job, file, export and notification revocation independently.
- [ ] Ensure history staging/import does not grant Counselor A or Counselor B authority before the proper ownership and activation checks.
- [ ] Ensure destination reads remain denied until destination ownership generation and local projection are authoritatively validated.
- [ ] Ensure a destination history import cannot weaken ordinary object-level authorization or student self-scope.
- [ ] Treat transfer and import retries as idempotent and case-bound; no rollback to source after switch.

### 2.5 Import integrity, idempotency and recovery

- [ ] Import only into isolated staging inaccessible to normal users, reports, exports, search, files and notifications.
- [ ] Never use the live G-16 append command to reconstruct historical events.
- [ ] Preserve immutable event payload, ordering, correction links and timestamps; distinguish imported historical events from new destination events.
- [ ] Define a new destination import identity/namespace. Source idempotency keys must not be accepted as destination command credentials or replay authorization.
- [ ] Detect duplicate same-payload import, same-key/different-payload collision, partial retries, interrupted staging and manifest re-drive.
- [ ] Validate counts, checksums, references, counter version continuity and correction-chain integrity before activation.
- [ ] Quarantine mismatches; no partial destination visibility.
- [ ] Define safe cleanup/retention of abandoned staging and transfer artifacts.
- [ ] Prove the ownership switch and history-import status cannot disagree in a way that permits source access or premature destination disclosure.

### 2.6 Complete destination disclosure inventory

Provide a path inventory with: **path / data classes / caller / enforcement point / field projection / negative test ID / owner**.

- [ ] Direct G-16 row and guessed-ID reads.
- [ ] Joins to memberships, users, counselor profiles, Workspace profiles and transfer records.
- [ ] List, search, count, sorting, pagination, filters and API response serializers.
- [ ] DailyRoutine dashboards, charts, progress reports and analytics.
- [ ] CSV/PDF/print exports and bulk downloads.
- [ ] File metadata, object storage keys, filenames, download routes and signed URLs.
- [ ] Notifications, recipient resolution, queued payloads and delivery-time revalidation.
- [ ] Worker, scheduler, retries, reconciliation, internal service and support tooling.
- [ ] Audit views, admin views, observability, traces and structured logs.
- [ ] Cache, search index, materialized view, replicas and precomputed projections.
- [ ] Error messages, validation responses and timing/existence side channels.

## 3. Mandatory acceptance test plan

The following IDs are requirements, not executed tests. They must be implemented as deterministic PostgreSQL and service/API integration tests as appropriate and mapped to the Phase 2 test register.

| ID | Scenario | Required assertion |
|---|---|---|
| X07-OWN-01 | Owner switch A→B | Control Plane changes owner/generation exactly once; source authorization is denied. |
| X07-OWN-02 | Delayed source inbox | Withhold source inbox after cutover; every protected source read still denies. |
| X07-OWN-03 | Source stale API | Counselor A cannot read direct object, guessed ID, child rows, list, search, count or page after cutover. |
| X07-OWN-04 | Source indirect paths | Reports, exports, files, notifications and worker/internal reads cannot disclose post-cutover data. |
| X07-OWN-05 | Destination pre-activation | Counselor B cannot read staging or imported records before validated destination activation. |
| X07-DST-01 | Destination after activation | Counselor B sees the authorized G-16 history and correct historical actor categories. |
| X07-PRIV-01 | Direct identity fields | Former counselor name, account, contact, membership and Workspace IDs are absent from destination payloads. |
| X07-PRIV-02 | Join/re-identification | Joins and lookup endpoints cannot resolve the neutral historical actor to Counselor A. |
| X07-PRIV-03 | Derived surfaces | Dashboard, search, counts, reports, CSV/PDF/print and notifications reveal no former-counselor identity. |
| X07-PRIV-04 | Metadata leakage | Filenames, object keys, URLs, logs, traces and error messages contain no source identity. |
| X07-PRIV-05 | Cross-student linkability | Neutral actor token does not enable unauthorized cross-student or cross-transfer correlation. |
| X07-AUD-01 | Restricted provenance | Only approved Platform security role can resolve original attribution; every access is audited. |
| X07-AUD-02 | Destination privilege denial | Counselor B, Counselor A, student, parent, Worker and Exporter cannot read restricted provenance. |
| X07-HIS-01 | Event fidelity | Counts, immutable payloads, timestamps, timezone/local-date basis and correction links remain faithful. |
| X07-HIS-02 | Actor fidelity | Historical counselor actions remain counselor-authored but are not attributed to Counselor B. |
| X07-IDEM-01 | Same manifest retry | Same case + same manifest is idempotent and yields one imported effect. |
| X07-IDEM-02 | Conflicting replay | Same import identity with changed content is rejected and quarantined. |
| X07-IDEM-03 | Source key isolation | Source idempotency key cannot replay or authorize a live destination append command. |
| X07-REC-01 | Partial staging failure | Retry resumes safely; no partial rows become visible. |
| X07-REC-02 | Hash/count/correction mismatch | Activation is denied; source remains revoked after cutover; case is quarantined for forward recovery. |
| X07-SEC-01 | Cross-tenant probing | Counselor B cannot access unrelated student or other counselor data through imported references. |
| X07-SEC-02 | Principal spoofing | Caller-supplied actor, Workspace, student, generation or provenance token cannot alter import attribution or scope. |
| X07-SEC-03 | Control Plane outage | Ownership ambiguity/outage denies protected reads; no local projection fallback. |
| X07-RACE-01 | Cutover/import/read race | Deterministic two-session/service test proves source denial and destination non-disclosure at every ordering. |
| X07-Q020-01 | Retention/legal hold | Source and restricted provenance obey the approved retention/legal-hold/deletion policy without restoring counselor access. |

Acceptance evidence must include:
1. Approved threat model and versioned Platform Security design.
2. Destination-visible field allowlist and restricted-provenance schema/access model.
3. Complete API/data-surface inventory with traceable enforcement and test mapping.
4. Deterministic PostgreSQL 16 plus service/API/file/notification/worker integration tests.
5. Concurrency and failure-injection evidence for cutover, import and retries.
6. Exact-head GitHub Actions evidence for the implementation commit.
7. Independent Supervisor inspection of RLS, grants, views, SECURITY DEFINER functions, serializers, exports and negative tests.
8. Privacy review of re-identification and cross-student linkability risks.
9. Q-020 retention/legal-hold approval and operational recovery evidence.

## 4. Explicit non-approvals

This checklist does not authorize:
- a selected pseudonymization algorithm or production provenance store;
- production keys, certificates, verifier, signing, mTLS or grants;
- new Runtime/Worker/Exporter read or write privileges;
- G-16 schema, SQL commands, API, importer, migration or deployment;
- real student/customer data or production traffic;
- transfer of any non-G-16 educational domain;
- weakening or replacing RF-01 authoritative read fencing.

Until Platform Security approves the design and the implementation evidence passes independent review, G-16 history transfer remains unavailable/fail-closed. RF-01 remains an independent CRITICAL/BLOCKING gate.

## 5. Current evidence snapshot

- Product Owner selected the G-16 history-transfer policy direction on 2026-12-11.
- The current transfer saga contract is DRAFT / NOT APPROVED and its durable orchestration/importer is not implemented.
- Existing Workspace inbox application has a production-intended entry point that fails closed pending approved transport identity; synthetic path is not production evidence.
- Existing transfer freeze is a write barrier; it is not proof of authoritative read fencing.
- GitHub Actions run #1162 (ID `48859629276`) succeeded on exact head `3b50aec60c701b3edf00cd59c97133d9ec9bc924`. It runs the existing wired Phase 2 draft workflow; it does not execute X07-OWN, X07-PRIV, X07-HIS or X07-IDEM tests in this checklist.
- X-07 remains OPEN pending Platform Security design/co-approval, implementation and executable acceptance tests.
- RF-01 remains CRITICAL / OPEN / BLOCKING. G-16 remains OPEN / BLOCKING. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
