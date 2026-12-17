# G17-M01 — Five-Family Provenance Product Decision Matrix (2026-12-17)

**Status:** Product Owner policy decisions FINAL / APPROVED on 2026-12-17; implementation and security acceptance remain OPEN. The original options below are retained as a decision audit trail; approved selections are recorded in `G17_M01_PRODUCT_OWNER_DECISIONS_SUPPLEMENT_2026-12-17.md`.
**Existing decisions preserved:** G17-PO-01 Option A (event-specific provenance roles) and G17-PO-04 safe baseline are already APPROVED. G17-PO-02 Option C and G17-PO-03 Option A remain unchanged.
**Scope:** StudySession, TestAttempt, ExamResult, Review and ClassSessionAttendance. Does not authorize writes, migrations, production keys or real data. D-014 synthetic-only.

## 1. Decisions already binding

- Use event-specific provenance roles where needed (performer/submitter, recorder, reviewer/verifier, correcting actor); do not collapse distinct actions into one generic actor.
- Populate only roles actually evidenced by a trusted source command.
- Keep technical executor distinct from business actor.
- Historical actor remains NULL where trustworthy evidence is absent. No inference or backfill from creator, current counselor, database role, timestamp or executor.
- Parent/guardian and Worker/system have no G-17 state-changing authority in MVP.
- Application DML remains denied on the five source families until approved authority contracts and trusted principal commands exist.

## 2. Per-family Product Owner choices

For each family, select an originator policy. Where the source fact can involve more than one human action, the approved event-specific provenance design permits multiple typed actor fields/events; it does not require that every role be populated.

### A. StudySession — what does a session record represent?

- **A1. Student-performed session:** performer is the student principal; counselor may only record a separate recorder role when entering on the student's behalf.
- **A2. Counselor-recorded observation:** recorder is the responsible counselor; do not claim the counselor performed the study.
- **A3. Both are separate required roles:** performer must be the student; recorder must be the authenticated person entering the record.
- **A4. No actor attribution in MVP:** keep actor roles NULL and defer write authority.

**Supervisor recommendation:** A3 if the product must distinguish actual study from data entry; otherwise A4 until trusted student and counselor commands exist.

### B. TestAttempt — who may submit an attempt?

- **B1. Student only:** submitter is the authenticated student; counselor may view/analyze but cannot originate the attempt.
- **B2. Student or counselor on behalf:** record submitter and recorder separately; counselor delegation must be explicit and auditable.
- **B3. Student attempt plus separate counselor verification:** submission and verification are separate actions and actor roles.
- **B4. No actor attribution/write authority in MVP:** preserve unknown provenance and keep application writes denied.

**Supervisor recommendation:** B1 for online student attempts; treat offline/counselor-entered results as a distinct future command, not as student submission.

### C. ExamResult — entry and verification

- **C1. Counselor records, no separate verification step.**
- **C2. Counselor records and a separately authorized person verifies; both actors are recorded.**
- **C3. Student self-reports; counselor may separately verify.**
- **C4. No actor attribution/write authority in MVP.**

**Supervisor recommendation:** C2 where results are consequential; C4 if the verification workflow and authorized role vocabulary are not yet part of MVP.

### D. Review — completion actor and learning outcome

- **D1. Student marks completion; counselor separately reviews outcome.**
- **D2. Responsible counselor records completion and outcome.**
- **D3. Student completion and counselor review are separate typed actions; neither overwrites the other.**
- **D4. No actor attribution/write authority in MVP.**

**Supervisor recommendation:** D3, consistent with G17-PO-01 event-specific provenance and the separation between workflow acknowledgement and educational assessment. Must remain consistent with G-15's approved Review status contract; no new state is implied here.

### E. ClassSessionAttendance — attendance recorder

- **E1. Responsible counselor/instructor records attendance; student cannot self-mark.**
- **E2. Student self-check-in is allowed, but counselor/instructor verification is a separate actor/event.**
- **E3. Student self-check-in only; no verification requirement.**
- **E4. No actor attribution/write authority in MVP.**

**Supervisor recommendation:** E1 for reliable MVP attendance unless a verified instructor role and self-check-in abuse controls are explicitly in scope.

## 3. Cross-family decisions (apply separately from originator selection)

1. **Correction policy:** A) no corrections in MVP; B) append-only correction by original actor or responsible counselor with reason/reference; C) separately authorized supervisor correction. Recommendation: A until trusted actor binding and correction semantics are proven.
2. **Historical actor visibility after counselor transfer/revocation:** A) preserve attribution in a separately protected audit view, hide former counselor identity from destination counselor; B) expose historical identity to destination counselor; C) erase attribution on transfer. Recommendation: A, consistent with the previously approved transfer confidentiality direction where applicable, but requires explicit domain/privacy approval before extending it to these five families.
3. **Historical backfill:** A) never backfill; B) backfill only from source-backed evidence plus case-by-case approval. Recommendation: A as the safe default; no current inferred backfill.
4. **External/automated sources:** A) no external or Worker-originated writes in MVP; B) separately approved integration principal with typed source and evidence. Recommendation: A.

## 4. Security invariants — not selectable

- Actor identity is derived from a Platform Security-approved verified principal, never from a caller-supplied membership UUID.
- Authorization binds the principal to the student, Workspace and exact command at serialization time.
- Authorization precedes idempotency replay disclosure.
- Business actor and technical executor are stored separately.
- Same-student and same-Workspace relational constraints apply to provenance references.
- Direct and indirect reads remain behind RF-01 protected-read controls.
- No application write path until LIFECYCLE-ACTOR-01 / trusted-principal boundary and per-family authority contract pass review.

## 5. Current gate

G17-M01 remains **MEDIUM / OPEN**. This matrix is a decision aid, not an implementation approval. If any row remains undecided, retain NULL actor provenance and deny application DML for that family. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL / OPEN / BLOCKING. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.

---

## Final Product Owner decision disposition — 2026-12-17

All nine selections were explicitly approved. See `G17_M01_PRODUCT_OWNER_DECISIONS_SUPPLEMENT_2026-12-17.md` for the authoritative detailed record.

| Decision area | Approved selection | Binding summary |
|---|---|---|
| StudySession | A3 | Student performer and authenticated recorder are distinct. |
| TestAttempt | B1 | Authenticated student only may originate own attempt. |
| ExamResult | C4 | No MVP application writes or actor attribution. |
| Review | D3 | Student completion and counselor review are separate typed actions. |
| ClassSessionAttendance | E2 | Student self-check-in plus separate authorized verification. |
| Correction policy | A | No correction path in MVP. |
| Historical actor visibility | A | Protected audit attribution; former counselor identity hidden from destination counselor. |
| Historical backfill | A | Never infer/backfill; unknown actor remains NULL. |
| External/automated sources | Clarified A | Prohibited in MVP; later versions only via separately approved authenticated APIs, never direct DB writes. |

Policy selection does not authorize implementation. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
