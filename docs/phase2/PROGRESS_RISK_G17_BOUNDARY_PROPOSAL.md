# G-17 — Progress and Risk domain: approved Phase 2 boundary

**Status:** Product Owner boundary approved (Option A); partial synthetic-only typed Progress projection implemented; exact-head CI and independent review pending.  
**Last reconciled:** 2026-12-03  
**Authority:** [PO_DECISION_G17_PROGRESS_RISK_BOUNDARY_2026-12-03.md](PO_DECISION_G17_PROGRESS_RISK_BOUNDARY_2026-12-03.md).

## 1. Verified current gap and implemented slice

The legacy `progress_snapshots.metrics` JSONB table remains for historical compatibility, but its INSERT/UPDATE/DELETE paths are blocked by a database trigger and application-role DML is revoked. The `risk_assessments` table remains present, but all write operations are blocked; its existence does not authorize manual or automated Risk Assessment writes.

A read-only `progress_base_facts` view now exposes typed, source-linked facts from:
- completed/partial Study Sessions;
- submitted/analysed Test Attempts;
- Exam Results;
- completed Reviews; and
- recorded Class Session attendance.

The view carries student identity, fact kind, source IDs, effective/recorded timestamps, duration/assessment fields and subject/topic references where available. It is a read-only projection over authoritative source records, not a new independent ledger. It performs no aggregation, weighting, mastery calculation or risk inference. It uses `security_invoker=true` so source-table RLS is evaluated as the caller; regression tests prove an assigned counselor sees only the assigned student's fact.

Actor membership is left NULL unless the source record actually stores it. The Activity author is not inferred as the actor who performed a Study Session. Source actor attribution, assignment/completion facts and the complete typed fact inventory remain implementation gaps.

## 2. Approved phase boundary — Option A

### Phase 2: structured and auditable Progress facts

Phase 2 must persist structured, validatable, reportable and auditable Progress base data:
- student- and Workspace-bound identity and effective time;
- typed source/provenance references where the source domain already exists;
- explicit actor/system attribution and audit history;
- raw observations kept separate from derived/computed results;
- explicit schema/rule version reference only when a computed snapshot is stored under a separately approved rule.

The exact typed fact set must be traced to approved requirements and existing source entities. Do not invent a metric catalog, mastery scale or formula.

### Phase 16: derived intelligence

Phase 16 owns:
- composite indicators and progress aggregation;
- analysis formulas, weighting and thresholds;
- mastery calculation and calibration;
- risk dimensions, severity and the automated Risk Engine;
- automated recommendations and intervention rules.

Every formula/rule set must be deterministic, versioned, testable, explainable, replayable against retained evidence and explicitly approved before implementation.

## 3. Explicit exclusions and fail-closed behavior

- No formula, weighting, educational scale or threshold is finalized by G-17 Option A.
- Raw facts and computed results must remain separate.
- Mastery scale(s), allowed values/ranges and versioning remain open. Until approved, no numeric mastery interpretation or derived mastery calculation may be introduced.
- Whether risk assessments may be stored as manual counselor observations before Phase 16 remains open. Until the Product Owner decides, no manual or automated Risk Assessment write path may be enabled; the existing risk_assessments table must remain unused/read-only or fail-closed.
- No automated intervention or recommendation policy is authorized in Phase 2.

## 4. Required Phase 2 closure evidence

1. A typed Progress base-fact model mapped to approved requirements and existing source domains.
2. Relational Workspace/student ownership and typed source references; no unrestricted polymorphic source pointers.
3. Validation, indexes, constraints and auditability for the approved facts.
4. Raw/derived separation and explicit provenance for any persisted derived snapshot.
5. Tests for cross-Workspace/student rejection, source-reference integrity, invalid fact rejection, audit immutability and idempotent ingestion where applicable.
6. Negative tests proving no unapproved mastery formula or Risk Assessment write path is available.
7. No formulas, weights, thresholds, scales or risk policies added without separate PO approval.

## 5. Synthetic-only implementation and remaining closure evidence

- `progress_base_facts` is a typed, read-only view over the source domains listed above; source records remain authoritative.
- `progress_snapshots.metrics` legacy writes are rejected; runtime/worker/exporter DML is revoked.
- `risk_assessments` writes are rejected even for database-owner test calls; runtime/worker/exporter DML is revoked.
- The view is RLS-aware and has a test proving assigned-counselor scope.
- No mastery scale, formula, weighting, threshold, Risk Engine, manual Risk Assessment workflow or intervention is implemented.
- Actor/system attribution remains incomplete where the source tables do not retain the actual actor. The view deliberately does not infer actor identity from Activity authorship.
- Assignment/completion events and other typed Progress facts must still be traced to approved source domains.

CI run #767 verified G17-01..05 on an earlier implementation head as part of a run that later failed at the LE-1 lock-order probe. The latest exact-head CI run #771 is pending.

The Phase 2 / Phase 16 boundary decision is resolved, but G-17 implementation remains **OPEN/BLOCKING**. Keep Risk Assessment writes fail-closed until the separate manual-risk decision is made. This is not Phase 2 gate approval, Phase 3 authorization, production deployment approval or real-data authorization. D-014 synthetic-only remains mandatory.
