# G15 Product Owner Decision — Review Time-of-Day Source

Date: 2026-12-28
PR: #15 (Open / Draft / Unmerged)
Status: **PRODUCT OWNER DECISION — IMPLEMENTATION AND SECURITY VERIFICATION OPEN**
Data boundary: D-014 synthetic-only

## Decision

The Product Owner selected **Option A**:

- The local time-of-day used by a Review Series is stored in the exact Published Review Template Version selected for that Series.
- Every Review occurrence generated from that Series uses that versioned local time-of-day.
- A later Draft or Published Template Version may define a different local time-of-day, but must never alter an existing Series or its occurrences.
- Manual Review time changes remain prohibited in MVP; a schedule change requires the approved cancel-and-replacement workflow.

## Timezone source and snapshot boundary

This decision selects the source of the **time-of-day**, not a new source for the timezone:

- The IANA timezone is captured from the validated Workspace timezone at Series creation.
- The captured timezone is immutable for that Series and all its occurrences.
- The exact Template Version supplies the local time-of-day; the Workspace snapshot supplies the IANA timezone.
- The combination (local date, Template-Version local time, captured IANA timezone) is resolved to a concrete UTC instant for each occurrence.
- Store the original local date, local time, IANA timezone, resolved UTC instant and concrete UTC offset for each occurrence. Preserve explicit disambiguation evidence when a DST fold requires it.
- Reject nonexistent local times in DST gaps. Reject ambiguous local times in DST folds unless explicit disambiguation identifies the intended concrete offset/instant.
- A later Workspace timezone change or timezone-database rule update must not rewrite persisted occurrence UTC instants or their original local/timezone evidence. New Series use the then-current validated Workspace timezone and rules.

## Architectural consequences

1. review_template_versions.scheduled_local_time is immutable Published-version content.
2. review_template_versions must not own the Workspace IANA timezone. review_series and each normalized occurrence snapshot the timezone selected at Series creation.
3. Prefer a normalized review_series_occurrences child table over parallel arrays so every Review has one durable occurrence row and its own UTC/DST evidence.
4. A Series creation command must resolve the exact Published Template Version, calculate and validate every occurrence, then insert Series + occurrences + Reviews + permanent idempotency outcome atomically in one Workspace transaction.
5. The canonical request hash must include the exact Template Version (therefore its immutable time-of-day), local start date, captured Workspace timezone and temporal-rule version, occurrence/cadence inputs, and replacement linkage/reason. Do not hash a mutable Template pointer in place of the exact version.
6. No arbitrary caller-supplied time-of-day may override the Published Version.

## Non-authorization

This decision does not implement schema or commands, authorize production Runtime/Worker writes, approve a principal/verifier, authorize migrations/deployment/merge, enable notification delivery, or permit real student/customer data. All implementation remains synthetic-only and fail-closed. RF-01, LIFECYCLE-ACTOR-01, WS-ISO-01 and Platform Security gates remain open.

G15 remains **NOT ACCEPTED** until implementation, exact-head tests and independent security review pass. Phase 2 remains **NOT READY**; Phase 3 remains **NOT AUTHORIZED**.