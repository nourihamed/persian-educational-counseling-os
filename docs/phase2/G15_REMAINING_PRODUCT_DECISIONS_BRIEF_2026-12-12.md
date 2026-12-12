# G-15 Remaining Product Decisions — Consolidated Decision Brief

**Date:** 2026-12-12  
**Status:** APPROVED by Product Owner on 2026-12-12. The recommended options are accepted; see `PRODUCT_OWNER_APPROVAL_G15_G17_2026-12-12.md` for exact approved boundaries and conditions.  
**Scope:** Review Series authority, execution status, correction/history, local-time/DST, cadence configuration and mastery representation.

## 1. Decisions already approved (do not reopen)

- Multiple Review Series per original Activity; independent stable identities.
- Series start anchors cadence.
- Offsets are Workspace-local calendar-day offsets.
- Execution status and learning result are separate dimensions.
- Result vocabulary: `mastered`, `needs_review`, `not_mastered`; absence is distinct from a negative result.
- `mastery_before` and `mastery_after` are independent nullable values.
- Same Activity + same idempotency key identifies a start; same key can be reused for a different Activity.
- A valid replay after Workspace timezone change returns the original Series and original timezone snapshot; changed normalized intent remains rejected.
- G15-M01/M02/M03 are closed only within their tested scopes.

## 2. Approved decisions (Product Owner approval recorded 2026-12-12)

### G15-PO-01 — Who may start a Review Series?

**APPROVED Option A:** responsible counselor only; require a non-empty reason code; student may view but not initiate in MVP. The draft Series stores a normalized non-empty reason token (lowercase slug, max 64 characters) and includes it in the idempotency fingerprint. This is not a controlled vocabulary and does not authenticate the actor. Production initiation remains blocked until trusted-principal binding is approved.

**Option B:** responsible counselor or the assigned student may initiate; counselor initiation requires reason, student initiation uses a separate reason vocabulary.

**Option C:** any authorized counselor in the owning Workspace may initiate, subject to student-level authorization.

**Recommendation:** A. It provides clear accountability and avoids turning review generation into an unbounded student- or workspace-wide operation. This is a product authority decision, not a technical default.

### G15-PO-02 — Execution status vocabulary and authority

**Option A (recommended):** `scheduled → completed | missed | cancelled`; student may mark completed only for self; responsible counselor may mark completed/missed/cancelled; cancellation requires reason; no transition from terminal state without an explicit correction event.

**Option B:** `scheduled → in_progress → completed | missed | cancelled`; student may set in_progress/completed for self; responsible counselor may set all listed outcomes.

**APPROVED Option C:** persisted status is limited to `scheduled | completed | cancelled`; missed is a derived read-only condition. The draft read model marks Series rows missed after their immutable local due date has ended in the Series timezone; legacy rows use their stored absolute `scheduled_at` instant. No `missed` event/state is persisted.

**Recommendation:** C for MVP, provided missed remains a derived read-only view and is never confused with a recorded execution outcome. If an explicit missed event is operationally needed, choose A. Do not silently mix elapsed-time inference with a human-recorded status.

### G15-PO-03 — Corrections, cancellation and rescheduling

**Option A (recommended):** append-only correction events; original Review row and result remain immutable; only responsible counselor may correct with mandatory reason and reference; cancellation is a distinct event; rescheduling creates a new schedule revision while preserving prior due-date history.

**Option B:** mutable current row with audit log snapshots; simpler but increases dependence on audit completeness and risks silent history loss.

**Option C:** prohibit corrections/rescheduling in MVP; allow cancellation only before execution, by responsible counselor with reason.

**Recommendation:** A if event infrastructure and trusted actor boundary are available. Until then, C is the safe implementation boundary; do not implement mutable correction writes before the event ledger and principal boundary exist.

### G15-PO-04 — Workspace local-time and DST

**APPROVED Option A:** persist a UTC instant plus immutable IANA timezone identifier and local calendar-date snapshot; calendar-day offsets are computed from the Series start local date; existing generated dates never change after timezone edits. The current G-15 MVP accepts no local wall-clock time and performs no local-time-to-instant conversion, so DST gap/fold resolution is not applicable to this date-only model. Any future timed scheduling requires a separate explicit PO/Platform Security decision.

**Option B:** persist only UTC instants and recalculate display/local date from the current Workspace timezone. Not recommended because history shifts when timezone changes.

**Option C:** store local timestamp without timezone/offset. Rejected: ambiguous during DST folds and insufficient for audit.

**Implementation interpretation:** the current date-only model needs no gap/fold resolution rule. Future time-of-day scheduling remains blocked until its ambiguous/nonexistent local-time policy is explicitly approved.

### G15-PO-05 — Default offsets and versioning

**Option A (recommended):** no universal hard-coded default. The counselor selects offsets when starting a Series from a validated, versioned Workspace/counselor template; the selected offset set is snapshotted immutably on the Series.

**Option B:** platform default [1, 3, 7] days, overridable at Series start, with immutable snapshot.

**Option C:** platform default [1, 3, 7] days, not overridable.

**Recommendation:** A to avoid assuming a pedagogical default not yet approved. If the Product Owner wants a standard default, explicitly choose B or C.

### G15-PO-06 — Mastery scale

**Option A (recommended):** store a versioned categorical scale only: `not_assessed | low | developing | secure | mastered`; preserve NULL as not assessed and do not infer from result vocabulary.

**Option B:** numeric 0–100 with explicit scale version and validated range; no implicit conversion from categorical values.

**Option C:** keep mastery values opaque/uninterpreted until Phase 16 defines the scale.

**Recommendation:** C for Phase 2 unless an immediate reporting requirement needs a scale. The existing learning-result vocabulary is not itself a mastery scale.

## 3. Cross-cutting constraints

- No inference from elapsed time to a human execution status.
- No overwriting historical Review results or generated schedule snapshots.
- No actor UUID supplied by a caller as proof of identity.
- No production write path until Platform Security approves the trusted command boundary.
- No default offset, future time-of-day DST rule, mastery range or correction authority may be silently inferred.
- Existing approved G15 decisions remain unchanged.

## 4. Gate

The Product Owner policy decisions in this brief are APPROVED. G-15 is not thereby implementation-complete: responsible-counselor trusted actor binding, correction/event infrastructure, security review and exact-head CI remain required. Current date-only DST semantics are defined in `G15_TIMEZONE_DST_SEMANTICS_DECISION_2026-12-12.md`. This brief authorizes no production writes.
