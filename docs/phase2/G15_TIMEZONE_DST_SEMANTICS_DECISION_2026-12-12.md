# G-15 Timezone and DST Semantics — Historical Decision Record

> **SUPERSEDED FOR THE CURRENT G15 SCHEDULING CONTRACT (2026-12-28).** This document is retained as historical evidence of the earlier date-only interpretation. Its statements that G15 is calendar-date-only, that DST gap/fold is not applicable, and that local wall-clock scheduling requires a future separate decision are no longer normative. The Product Owner subsequently approved Template-Version local time-of-day plus a captured Workspace IANA timezone and per-occurrence UTC/DST snapshots. See `G15_TIME_OF_DAY_SOURCE_DECISION_2026-12-28.md` and the current Template/Series design. Do not implement or test against the superseded date-only policy.

**Date:** 2026-12-12  
**Branch:** implementation/phase2-supervisor-remediation-2026-12-04  
**PR:** #15 (Open / Draft / Unmerged)  
**Status:** SUPERSEDED HISTORICAL INTERPRETATION — NOT NORMATIVE AFTER 2026-12-28  
**Data boundary:** D-014 synthetic-only

## 1. Decision boundary

The Product Owner approved UTC instants plus immutable IANA timezone and local-date snapshots. The current G-15 MVP is **calendar-date-only**: it does not accept a user-supplied local wall-clock time and does not convert a local wall-clock time into an instant.

Therefore, a DST gap/fold resolution policy is **not applicable to the current G-15 model**. This closes the apparent DST ambiguity for the current scope; it does not define future timed appointments, reminders, classes or notification delivery.

## 2. Normative G-15 contract

1. started_at is an absolute PostgreSQL timestamptz instant captured once by the database when a genuinely new Review Series is created.
2. timezone_name is the Workspace's validated IANA timezone name captured with that Series. It is immutable for that Series.
3. start_local_date is derived in the forward direction only: (started_at AT TIME ZONE timezone_name)::date.
4. Cadence offsets are unique positive integer **calendar-day** offsets. Generated local due dates are start_local_date + cadence_offset_days.
5. Generated Review rows preserve the Series timezone and local-date snapshot. They do not derive a scheduled_at instant; scheduled_at remains NULL for generated cadence rows in this MVP.
6. A later Workspace timezone change applies only to newly created Series. Existing Series, local dates and generated history do not move.
7. Same-key replay is resolved against stable request inputs and returns the original Series before reading the current Workspace timezone. It never rewrites the original snapshot.

## 3. DST consequences

- Spring-forward gaps do not arise because the system does not accept a local time such as 02:30 and attempt to convert it to an instant.
- Fall-back folds do not arise as an input ambiguity. Two distinct UTC instants may map to the same local wall-clock time, but the persisted absolute instant remains distinct and the Series stores only the resulting local calendar date.
- Calendar-day arithmetic is DATE arithmetic, not addition of fixed 24-hour durations to a timestamp.
- The timezone conversion used here is instant-to-local-date, which is deterministic for a given instant and IANA timezone.

The PostgreSQL regression suite adds synthetic boundary checks for the New York 2026 spring-forward and fall-back transitions, plus date arithmetic. These checks do not claim a general timed-scheduling policy.

## 4. Explicit future requirement

Any future feature that accepts or generates a local wall-clock time must obtain a separate Product Owner and Platform Security/architecture decision before implementation. At minimum it must specify:
- nonexistent local time in a DST gap (reject, shift, or another explicit rule);
- ambiguous local time in a DST fold (earlier offset, later offset, or explicit user selection);
- timezone database version/update policy and how historical snapshots are retained;
- idempotency and rescheduling behavior when timezone rules change.

No implicit gap/fold default is approved by this document.

## 5. Evidence and limits

The current G-15 SQL sets started_at from clock_timestamp(), validates the IANA timezone, derives start_local_date from the captured instant, uses DATE offsets, and leaves generated scheduled_at NULL. The same-key replay after Workspace timezone change is covered by G15-17 in workspace_review_progress_tests.sql.

The new G15-DST-01..03 cases are wired into the existing PostgreSQL 16 G-15/G-17 synthetic workflow. Their pass/fail status must be taken only from CI on the exact commit containing this change.

## 6. Non-authorization

This document does not authorize local-time-of-day scheduling, Runtime lifecycle writes, production keys, migrations, deployment, real student/customer data or Phase 3. D-014 remains synthetic-only. RF-01, trusted principal binding and Platform Security blockers remain open.


## 7. Supersession notice — 2026-12-28

The Product Owner selected Option A for time-of-day source: the exact Published Template Version stores the local time-of-day. The Workspace's validated IANA timezone is captured separately at Series creation. Every occurrence must preserve local date/time, timezone, concrete offset and UTC instant; nonexistent DST local times are rejected and ambiguous ones require explicit offset/instant disambiguation. Existing UTC instants are not recalculated after timezone-rule changes. The prior date-only implementation is now a known implementation gap, not the approved policy.
