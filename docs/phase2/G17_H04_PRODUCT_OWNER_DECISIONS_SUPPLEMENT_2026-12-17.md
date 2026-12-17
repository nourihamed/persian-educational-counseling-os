# G17-H04 — Product Owner Decisions Supplement (2026-12-17)

**Authority:** Explicit final Product Owner confirmation (Option A) in the 2026-12-17 conversation, following four sequential questions. This supplement records only those four decisions. It does not replace or silently resolve the separate questions in `G17_H04_PRODUCT_OWNER_DECISION_BRIEF_2026-12-17.md`.

## Confirmed decisions

1. **Reason representation — Option B:** Every applicable state change requires a controlled reason code; explanatory free text is optional. The controlled vocabulary, bounds, and access controls still require specification.
2. **State-changing actors — Option B:** The student and the currently responsible counselor are the permitted actor classes. This is constrained by the already-approved per-transition actor matrix; it does not grant either actor every transition, and it does not grant authority to other Workspace counselors, parents/guardians, or Worker/system identities.
3. **Correction mechanism — Option A:** An erroneous state change is corrected by appending a new corrective event. The original event is never edited, deleted, or overwritten. Who may issue a correction, required references/reasons, and terminal-state/transfer behavior remain unresolved unless separately approved.
4. **Completion acknowledgement — Option B:** A student's completion report is effective without prior counselor approval. The responsible counselor may review it later. This does not create an unapproved review outcome or override the approved transition matrix.

## Interpretation and boundaries

- These decisions supplement, and do not reopen, the Product Owner-approved G-17 transition/actor matrix and immutable event-history policy.
- "Student and responsible counselor" is a set of actor classes, not blanket permission for every transition. The exact approved transition graph remains authoritative.
- The append-only correction decision does not itself settle correction authority.
- A student's completion report is not evidence that a counselor has independently verified educational quality.
- The pre-existing decision brief's separate questions remain open: correction authority, the exact meaning of Assignment `reviewed`, and due-date change authority/history, as well as detailed reason-code vocabulary.
- No SQL/schema/API/runtime write path, grant, migration, production trust key, deployment, or real-data use is authorized by this supplement.

## Mandatory technical constraints

- Actor identity must come from the Platform Security-approved verified principal, never a caller-supplied actor UUID.
- Recheck current student, Workspace, and responsible-counselor scope at the command serialization point.
- Authorization must precede idempotency replay resolution.
- Event append and current-state projection must be atomic; event history is append-only.
- Unlisted transitions and unauthorized correction commands fail closed.
- RF-01 and LIFECYCLE-ACTOR-01 remain blocking prerequisites; D-014 synthetic-only remains mandatory.

## Status

Product policy for the four items above: **DECIDED**. G17-H04 implementation and security acceptance: **OPEN / HIGH**. Phase 2 remains **NOT READY**; Phase 3 remains **NOT AUTHORIZED**. PR #15 remains Open / Draft / Unmerged.
