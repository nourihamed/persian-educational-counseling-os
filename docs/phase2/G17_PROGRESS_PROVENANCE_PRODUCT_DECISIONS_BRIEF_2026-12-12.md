# G-17 Progress Provenance and Remaining Product Policy — Decision Brief

**Date:** 2026-12-12  
**Status:** APPROVED by Product Owner on 2026-12-12 for the recommended policy package; see `PRODUCT_OWNER_APPROVAL_G15_G17_2026-12-12.md` for exact boundaries.  
**Scope:** Five Progress source families, source actor meaning, mastery semantics and manual Risk Assessment boundary.

## 1. Fixed decisions and constraints

- Product Owner selected G-17 Option A: persist structured, validatable, reportable and auditable Progress base facts; composite indicators, formulas, weighting, thresholds and Risk Engine belong to Phase 16.
- Raw facts and computed results remain separate.
- Assignment/Activity transition matrix is approved; it does not automatically define actor semantics for the other five source families.
- Parent/guardian and Worker/system have no G-17 state-changing authority in MVP.
- Do not infer a human actor from Activity creator, Test Definition creator, current counselor, `created_by_db_role`, `current_user`, `session_user` or `recorded_at`.
- Existing five-family Progress projection leaves `source_actor_membership_id` NULL where evidence is absent. This is the correct fail-closed behavior.
- Technical executor and business actor must remain distinct.
- No source-history backfill absent explicit source-backed evidence and approval.

## 2. Five source families — explicit product questions

For each family, the Product Owner must specify which human action is represented. A single generic actor field is insufficient if submission, recording, review and correction are separate actions.

| Family | Question requiring decision | Safe current behavior |
|---|---|---|
| StudySession | Is actor the student who performed the session, the counselor who recorded it, or both as separate events? | Preserve unknown actor as NULL; no inference from Activity creator |
| TestAttempt | Is actor the student submitter? Who may create/verify attempts on behalf of a student? | Do not attribute Test Definition creator or technical executor |
| ExamResult | Who may enter and who may verify an Exam Result? Are these separate actors? | Keep actor NULL until role semantics are approved |
| Review | Who may complete a Review and who may record its learning result? | Follow G-15 decision; do not infer from Series starter |
| Class Attendance | Who may record/verify/correct attendance (teacher, counselor, student or another role)? | Keep actor NULL until role vocabulary and correction rules are approved |

## 3. G17-PO-01 — APPROVED: Option A (event-specific provenance roles)

**Option A (recommended):** event-specific provenance roles, not one generic actor:
- performer/submitter;
- recorder;
- reviewer/verifier;
- correcting actor.
Only populate the role actually evidenced by the source command. A role may be absent/NULL. Preserve technical executor separately.

**Option B:** one `source_actor_membership_id` for the primary actor, with a separate actor-kind enum. This is simpler but loses distinctions when one fact has multiple human stages.

**Option C:** no actor attribution in the Progress projection; retain source event provenance only in source-domain tables and join it through a typed view.

**Recommendation:** A for domains that truly have multiple actor stages; C is acceptable if the projection is strictly read-only and actor detail is not an MVP requirement. Do not select B merely for schema convenience.

## 4. G17-PO-02 — APPROVED: Option C (defer interpretation to Phase 16)

**Option A:** categorical, versioned scale defined by the Product Owner and curriculum policy.
**Option B:** numeric 0–100 with explicit scale version and validation.
**Option C (recommended for Phase 2):** no interpreted mastery scale in G-17; preserve raw assessment/learning facts and leave mastery interpretation to Phase 16. Keep existing nullable mastery fields uninterpreted until the owning domain contract approves their semantics.

**Recommendation:** C, consistent with the separation between auditable base facts and Phase 16 composite indicators. Do not convert test scores or Review outcomes into mastery without an approved mapping.

## 5. G17-PO-03 — APPROVED: Option A (prohibit manual Risk Assessment writes before Phase 16)

**Option A:** prohibit manual Risk Assessment writes until Phase 16; Phase 2 stores only source facts and no risk decisions.
**Option B:** allow manual counselor assessments as a distinct, typed human judgment, with reason, author, timestamp, immutable history and explicit status; computed Risk Engine results remain separate.

**Recommendation:** A for MVP. It avoids mixing subjective counselor judgments with the future deterministic Risk Engine and avoids an unapproved write surface. If manual intervention is a required business workflow, choose B and define its full authority, audit, visibility and correction policy first.

## 6. G17-PO-04 — APPROVED SAFE BASELINE; per-family matrix remains unresolved

For each source family, decide separately:
1. who may originate the fact;
2. whether the actor is performer, submitter, recorder, verifier or correcting actor;
3. whether multiple actor stages are retained;
4. correction/reversal authority and event representation;
5. actor visibility after membership revocation or counselor transfer;
6. whether historical source evidence is sufficient for backfill.

Recommended safe baseline: no actor inference, no backfill, and no new write authority until each row has an approved authority matrix and trusted principal verification.

## 7. Gate

The Product Owner approved the recommended safe policy baseline on 2026-12-12. G17-M01 remains MEDIUM/OPEN because source-family actor evidence and the per-family authority matrix remain incomplete. G17-H04/H05 and LIFECYCLE-ACTOR-01 remain separate blockers. This brief does not authorize schema changes, event writes, grants, production keys, migrations or deployment. D-014 synthetic-only remains in force.
