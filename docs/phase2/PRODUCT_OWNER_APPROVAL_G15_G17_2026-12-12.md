# Product Owner Approval Record — G-15 and G-17

**Date:** 2026-12-12  
**Decision authority:** Product Owner  
**Status:** APPROVED — recommended policy package accepted  
**Branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**PR:** #15 (must remain Open / Draft / Unmerged)

## Decision

The Product Owner explicitly approved the recommended options in both:
- `G15_REMAINING_PRODUCT_DECISIONS_BRIEF_2026-12-12.md`
- `G17_PROGRESS_PROVENANCE_PRODUCT_DECISIONS_BRIEF_2026-12-12.md`

This record supersedes the earlier “Decision required — recommendations are not approvals” status in those briefs. It does not silently resolve technical or security dependencies identified below.

## G-15 approved policy

| Item | Approved direction | Conditions / boundary |
|---|---|---|
| G15-PO-01 Review Series start | Option A — responsible counselor only; mandatory non-empty reason code; student view-only in MVP | Draft schema now stores a normalized non-empty reason token (lowercase slug); the token is part of the idempotency fingerprint. This is not a controlled vocabulary and does not identify/authorize a human actor. Production start remains blocked pending trusted-principal binding. |
| G15-PO-02 execution status | Option C — `scheduled`, `completed`, `cancelled`; missed is derived read-only | Persisted `reviews.state` excludes `missed`. Series rows become missed after their immutable local due date has ended; legacy rows use their stored absolute `scheduled_at` instant. A derived missed condition is never a human-recorded execution event. |
| G15-PO-03 corrections | Option A as the target model — append-only correction events; immutable original; responsible counselor correction with mandatory reason/reference; cancellation event; rescheduling revision preserving history | Until event infrastructure and trusted actor boundary are approved and available, retain Option C as the implementation safety boundary: no correction/rescheduling writes; cancellation only before execution by responsible counselor with reason. |
| G15-PO-04 local time/DST | Option A — UTC instant plus immutable IANA timezone and local-date snapshot; cadence based on Series start local date; generated history does not shift after timezone edits | For the current date-only G-15 model, DST gap/fold resolution is not applicable: no local wall-clock input is converted to an instant. Any future time-of-day feature requires a separate PO/Platform Security decision. |
| G15-PO-05 offsets/versioning | Option A — no universal hard-coded default; counselor selects from validated, versioned template; immutable Series snapshot | No implicit [1,3,7] default. |
| G15-PO-06 mastery | Option C — defer interpreted mastery scale to Phase 16 | Existing result vocabulary is not converted into mastery. |

All previously approved G-15 decisions remain unchanged, including multiple independent Series per Activity, Workspace-local calendar-day offsets, separate execution/result dimensions, nullable mastery-before/after, Activity-scoped idempotency and the tested G15-M01/M02/M03 closure boundaries.

## G-17 approved policy

| Item | Approved direction | Conditions / boundary |
|---|---|---|
| G17-PO-01 provenance | Option A — event-specific provenance roles (performer/submitter, recorder, reviewer/verifier, correcting actor); populate only roles evidenced by source commands | For a strictly read-only projection where actor details are not required, Option C (retain source provenance in source-domain records and join through typed view) is acceptable. Never collapse distinct stages into a guessed generic actor. |
| G17-PO-02 mastery | Option C — no interpreted mastery scale in G-17; defer to Phase 16 | Preserve raw assessment/learning facts; no score-to-mastery conversion without an approved mapping. |
| G17-PO-03 manual Risk Assessment | Option A — prohibit manual Risk Assessment writes until Phase 16 | Phase 2 stores source facts only; no manual risk decision write surface. |
| G17-PO-04 fact-family authority | Approve the recommended fail-closed baseline | No actor inference, no historical backfill without source-backed evidence and approval, and no new write authority until each source family's authority/correction/visibility matrix and trusted principal verification are approved. |

The five-family authority matrix is **not** fully specified by this approval. Per-family originator, actor semantics, correction/reversal, transfer visibility and historical evidence requirements remain blocked until separately documented and reviewed. Unknown actor remains NULL; business actor remains distinct from technical executor.

## Scope and non-authorization

This is Product Owner policy approval only. It does **not**:
- approve Platform Security protocols, trust topology, cryptographic/key lifecycle, mTLS/CA/verifier, DB APIs or grants;
- resolve RF-01, WS-ISO-01, LIFECYCLE-ACTOR-01, G17-H04/H05, RUNTIME-WRITE-01 or other independent security/architecture blockers;
- authorize schema/SQL/API/runtime lifecycle writes, migrations, deployment, production keys/certificates or production enablement;
- authorize real student/customer data (D-014 synthetic-only remains);
- approve Phase 2 or authorize Phase 3;
- authorize merging, retargeting, rebasing or updating `main`.

## Required follow-through

1. Reconcile both decision briefs, `PROJECT_STATE.md` and `UNRESOLVED_ITEM_REGISTER.md` to show these PO decisions as approved, while preserving technical/security blockers.
2. Convert approved policy into explicit contracts and executable draft tests only where safe and sufficiently specified.
3. Keep all unapproved per-family authority, future time-of-day DST gap/fold policy and trusted-principal/security work fail-closed pending the relevant approvals.
4. Independently review exact-head CI before claiming test evidence.

**Gate remains:** Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.
