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


## Additional Product Owner decisions — 2026-12-17 (final confirmation)

**Authority:** The Product Owner explicitly approved the consolidated four-item decision set after sequential review. These decisions resolve the remaining G17-H04 Product Owner policy questions listed in the original decision brief; they do not authorize implementation or override Platform Security controls.

5. **Correction authority — Option B:** A corrective event may be issued by the original event author or the student's currently responsible counselor. The corrective event must include a mandatory controlled reason code and an explicit reference to the original event. The actor's current verified identity, current student/Workspace scope, and applicable authority must be rechecked at command time. The original event remains immutable. This is not blanket authority for every actor or transition.
6. **Assignment `reviewed` semantics — Option B:** `reviewed` means the currently responsible counselor has reviewed and confirmed that the reported activity was actually performed. It does not certify learning quality, correctness, mastery, or educational outcome.
7. **Due-date change authority — Option B:** The student may submit a due-date-change request; the request does not change the authoritative due date. Only the currently responsible counselor may approve it and thereby change the official due date. Requests, decisions (including rejection), and approved changes must be retained in auditable history, including prior/new due date, requester, decision-maker, timestamps and reason. Existing approved overdue/as-of semantics remain unchanged.
8. **Reason-code governance — Option A:** The controlled reason-code vocabulary is Platform-defined and Platform-managed only. Workspaces and counselors cannot create or modify official codes. A mandatory applicable code is required; explanatory text remains optional.

### Consolidated status and boundaries

- The four earlier supplemental decisions and the four decisions above are **PRODUCT POLICY DECIDED**.
- The original G17-H04 Product Owner questions concerning correction authority, `reviewed` meaning, due-date edit authority/history, and reason-code governance are resolved.
- Any additional code catalogue details (stable identifiers, labels, deprecation/versioning, applicability by command, and validation rules) remain an implementation specification subject to Supervisor review; the Product Owner has not approved a specific code list.
- No SQL/schema, API, runtime command, grant, production verifier/key, migration, deployment, or real-data use is authorized.
- Verified-principal command execution, atomic event/projection writes, append-only enforcement, exhaustive acceptance tests and independent review remain mandatory. RF-01 and LIFECYCLE-ACTOR-01 remain blocking. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.
