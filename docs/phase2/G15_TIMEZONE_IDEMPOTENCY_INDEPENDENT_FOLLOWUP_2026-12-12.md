# G-15 Independent Source Review Follow-up — 2026-12-12

**Repository:** `nourihamed/persian-educational-counseling-os`  
**Branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**PR:** #15 (Open / Draft / Unmerged)  
**Review type:** Static SQL, schema and test-source review. No fresh PostgreSQL execution was performed.  
**Data policy:** D-014 synthetic-only.

## Scope

Reviewed:

- `docs/phase2/REVIEW_DOMAIN_G15_PROPOSAL.md`
- `docs/phase2/PO_DECISION_G15_REVIEW_SERIES_2026-12-03.md`
- `docs/phase2/workspace/workspace_review_progress_draft.sql`
- `docs/phase2/workspace/tests/workspace_review_progress_tests.sql`
- `docs/phase2/workspace/tests/workspace_review_generation_race.sh`
- Existing G-15 independent review and exact-head CI evidence.

## Existing evidence retained

- G15-M01 (Activity-scoped Series-start idempotency) remains CLOSED for the previously tested scenarios, based on the recorded Product Owner decision and exact-head PostgreSQL evidence.
- G15-M02 (concurrent generation) remains CLOSED for the tested same-key, alias-key, rollback-recovery and measured no-lock negative-control scenarios.
- Actions run #1182 (ID `48876811144`) succeeded on commit `ca0a0a50560d89148d7801cbf4c28b3899542bfd`; it ran the wired PostgreSQL 16 synthetic draft workflow. This run does not include the new regression described below unless the workflow source is subsequently changed.

## Finding

### G15-M03 — MEDIUM / OPEN: same-key Series replay fails after Workspace timezone change

**Affected function:** `start_review_series(p_review_series_id, p_original_activity_id, p_cadence_offsets, p_idempotency_key)` in `workspace_review_progress_draft.sql`.

The function currently:

1. Reads the current `workspace_profile.timezone_name` into `v_tz`.
2. Computes `v_fp` from original Activity ID, current student ID, current Workspace timezone and normalized cadence offsets.
3. Looks up an existing Series by `(original_activity_id, idempotency_key)`.
4. Compares the stored fingerprint to the newly computed fingerprint and raises `unique_violation` if they differ.

The same test suite explicitly changes the Workspace timezone from `Asia/Tehran` to `UTC`. The approved G-15 policy says a timezone change must not rewrite prior Series or Review history. After that timezone change, retrying the original request with the same Activity, idempotency key and cadence offsets recomputes the fingerprint with the new timezone. It therefore rejects the retry rather than returning the original Series identity.

This is a replay/idempotency defect: the timezone is server-derived snapshot data, not a caller-controlled change to the original request. The current G15-03 test retries before the timezone-change fixture and does not cover this case.

**Severity:** MEDIUM. It can cause legitimate retries after a Workspace timezone update to fail. It does not by itself grant unauthorized access or enable production writes; the writer remains synthetic-only.

## Required remediation

1. Separate the stable request identity from the server-derived Series snapshot.
2. For an existing `(original_activity_id, idempotency_key)`, compare stable inputs against the stored Series: original Activity/student and normalized cadence offsets. If they match, return the original `review_series_id` without comparing against the Workspace's *current* timezone.
3. Preserve the stored timezone, start instant and local start date unchanged.
4. For a genuinely new Series, capture the then-current Workspace timezone as the immutable snapshot.
5. Add sequential PostgreSQL regression cases:
   - Start a Series under timezone A.
   - Change the Workspace timezone to B.
   - Retry the original Activity/key/offset payload and assert the original Series UUID is returned.
   - Assert the stored timezone and local start date remain unchanged.
   - Assert changed offsets on the same Activity/key are rejected. Preserve the approved Activity-scoped namespace: the same opaque key on a different Activity remains independent and valid.
6. Retain all existing race tests and synthetic-only grants. Do not grant Runtime/Worker/Exporter write authority as part of this fix.

## Gate impact

- G15-M01: CLOSED for previously tested scenarios.
- G15-M02: CLOSED for previously tested scenarios.
- G15-M03: MEDIUM / OPEN pending code correction and exact-head PostgreSQL regression.
- G-15: OPEN / BLOCKING.
- Phase 2: NOT READY.
- Phase 3: NOT AUTHORIZED.
- D-014: synthetic-only.

This report is a static source finding, not a claim of a reproduced database failure. No production authorization, migration, deployment, merge or real-student data is approved.
