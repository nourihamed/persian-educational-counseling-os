# Product Owner Decision — G-17 Progress and Risk Phase Boundary

**Record date:** 2026-12-03  
**Decision authority:** Product Owner  
**Status:** Option A was explicitly approved in the prior project conversation on 2026-11-22. This file records that approval; it does not claim a new decision on the record date.

## 1. Approved decision — Option A

**Phase 2 persists structured, validatable, reportable and auditable Progress base data. Phase 16 owns composite indicators, analysis formulas, thresholds and the Risk Engine.**

The approved boundary is:

### Phase 2
- Persist durable Progress base facts with explicit types, validation and reportable provenance.
- Bind records to the correct Workspace and student.
- Preserve source references, effective time, actor/system attribution and audit history where the source domain exists.
- Keep raw observations distinct from any computed/derived result.
- Do not use opaque JSONB as an undocumented authoritative contract for core Progress facts.

### Phase 16
- Composite indicators and progress aggregation.
- Analysis formulas, weighting and thresholds.
- Mastery calculation/calibration.
- Risk dimensions, severity and the automated Risk Engine.
- Automated recommendations and interventions.

## 2. Explicit exclusions

No formula, weighting, educational scale or threshold is finalized by this decision. Any such rule requires a separate explicit Product Owner approval.

Raw data and computed results must remain distinct, versioned and auditable. Phase 2 must not silently implement a formula or turn a derived indicator into an authoritative source fact.

## 3. Still open — no inference permitted

1. Mastery scale(s), allowed values/ranges, versioning and whether mastery values are required in MVP remain undecided.
2. Whether risk assessments may be stored as manual counselor observations before Phase 16, or whether risk records must remain absent/read-only until Phase 16, remains undecided.
3. The precise typed Progress fact set and source-specific constraints must be mapped from approved requirements and existing source domains; no arbitrary metric catalog is authorized.

Until decision 2 is made, no manual or automated Risk Assessment write path may be enabled. Existing risk_assessments storage must not be treated as permission to create risk records.

## 4. Approval boundary

This decision resolves the Phase 2 / Phase 16 boundary only. It does not approve any Progress/Risk formula, mastery scale, manual risk observation workflow, automated intervention, Phase 3, production deployment or real student data.

D-014 synthetic-only remains in force. Phase 2 gate approval remains a separate Supervisor decision.
