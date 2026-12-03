# G-17 — Progress and Risk domain: approved Phase 2 boundary

**Status:** Product Owner boundary approved (Option A); implementation OPEN.  
**Last reconciled:** 2026-12-03  
**Authority:** [PO_DECISION_G17_PROGRESS_RISK_BOUNDARY_2026-12-03.md](PO_DECISION_G17_PROGRESS_RISK_BOUNDARY_2026-12-03.md).

## 1. Verified current gap

The current schema stores progress_snapshots.metrics as opaque JSONB and has risk_assessments. That is not sufficient evidence that the approved Progress base-fact contract is implemented. An opaque JSONB object must not become an undocumented authoritative contract for core Progress facts. The existence of a risk_assessments table does not authorize risk writes or establish the semantics of a risk assessment.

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

## 5. Gate

The Phase 2 / Phase 16 boundary decision is resolved, but G-17 implementation remains OPEN. The current opaque JSONB Progress storage is not sufficient closure evidence. Keep risk writes fail-closed until the separate manual-risk decision is made. This is not Phase 2 gate approval, Phase 3 authorization, production deployment approval or real-data authorization. D-014 synthetic-only remains mandatory.
