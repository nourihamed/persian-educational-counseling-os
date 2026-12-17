# NOTIFICATION-RECIPIENT-READ-01 — Recipient-level notification and preference read isolation

**Date:** 2026-12-17  
**Reviewed PR head:** `bc72ed7ba2fb2283f8cb05938ac4c33a995ce1ec`  
**Severity:** HIGH / OPEN  
**Parent security gate:** RF-01 — CRITICAL / OPEN / BLOCKING  
**Data boundary:** D-014 synthetic-only

## Summary

The current counselor RLS draft scopes `in_app_notifications` by the student the notification is about, but does not additionally scope the row to its intended `recipient_platform_user_id`. As a result, a counselor who is authorized for a student may be able to read notifications about that student that were addressed to a different person (for example, a guardian or another authorized recipient). The current RLS test verifies that a counselor cannot see another counselor's student's notification, but does not test recipient separation for two recipients of the same student.

Separately, `notification_preferences` contains per-Platform-User settings but is not in the student-scoped RLS catalog and has no self-recipient policy in the reviewed RLS draft. Runtime has SELECT on this table. The reviewed SQL does not prove that one principal can read only its own preferences.

This is a draft SQL authorization gap. There is no backend or production notification service in the repository; no current production exposure is claimed.

## Evidence

1. `workspace_schema_draft.sql` defines `in_app_notifications.recipient_platform_user_id` separately from `student_id`, explicitly noting that the student the notification is about is not necessarily the recipient.
2. `workspace_counselor_rls_draft.sql` generates the same generic `iso_counselor_scope` policy for every row in `student_scoped_tables`: it checks whether the verified counselor may reach the student resolved from the row. The file adds special author policies for private counselor notes and plan versions, but no recipient-specific policy for notifications.
3. `workspace_counselor_scope_draft.sql` and `workspace_operations_draft.sql` validate recipient authority on INSERT. This prevents writing to an unauthorized recipient, but does not constrain later SELECT visibility to that recipient.
4. `workspace_principal_assertion_tests.sql` ISO-RLS-04a checks that counselor A cannot see counselor B's file, notification, plan version and student. It does not create two notification rows about the same student with different recipients and assert that counselor A sees only the row addressed to A.
5. `notification_preferences` is not a student-scoped table and is not included in the generic student RLS generator. `workspace_roles_setup_draft.sql` grants Runtime SELECT on it. The draft explicitly defers self-scoped writes, but the reviewed package does not provide a self-only read policy/test either.

## Impact

- A counselor may learn notification content, notification type, timing and recipient identity for another person associated with a student they counsel.
- Depending on payload, this can disclose guardian/student communications, sensitive educational events or private workflow details.
- A principal may inspect other Workspace members' notification preference settings through the shared Runtime read role if the API does not independently filter them. No executable API exists to demonstrate such filtering.
- This is distinct from insert-time recipient validation and from cross-counselor student isolation. Both can pass while recipient confidentiality still fails.

## Required remediation

1. Add an explicit restrictive SELECT policy for `in_app_notifications` requiring BOTH:
   - the verified principal is authorized for the subject student (where `student_id` is non-NULL); and
   - `recipient_platform_user_id` equals the Platform User bound to the verified principal.
2. Define separate, explicit behavior for `student_id IS NULL` Workspace-level notifications. Do not make them visible to every counselor merely because they share a Workspace.
3. Do not infer guardian or student recipient authority from counselor assignment. Until verified guardian/student principal types and their scopes are approved, those principals remain denied by the current fail-closed policy.
4. Add a self-only SELECT policy for `notification_preferences` using the Platform User ID bound to the verified principal, or revoke Runtime SELECT until that policy exists.
5. Add negative PostgreSQL tests with synthetic principals:
   - same student, notification addressed to counselor A: A can read;
   - same student, notification addressed to guardian B or counselor C: A cannot read;
   - notification about another counselor's student: A cannot read;
   - Workspace-level notification: denied unless an explicit recipient-bound policy permits it;
   - preferences: A can read only A's rows, not B's;
   - no principal, revoked membership, wrong Workspace and stale ownership generation: denied.
6. Ensure notification delivery separately revalidates the recipient, current consent/permission, assignment, Workspace and ownership generation at delivery time (`OPS-NOTIF-DELIVERY`).
7. Re-run exact-head PostgreSQL CI and independent Supervisor review. Keep Worker delivery disabled until trusted job identity and delivery-time authorization are approved.

## Supervisor recommendation (not a Product Owner decision)

Preserve fail-closed behavior. Add recipient-bound restrictive RLS and tests before allowing any counselor/student/guardian notification read. If a safe recipient identity cannot be bound in the current phase, revoke Runtime SELECT on notification rows and preferences until the verified-principal adapter is ready. Do not rely solely on API filtering while the backend is absent.

## Status

- NOTIFICATION-RECIPIENT-READ-01: **HIGH / OPEN**.
- RF-01: **CRITICAL / OPEN / BLOCKING**.
- OPS-NOTIF-DELIVERY: **OPEN**.
- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**.
- D-014: **synthetic-only**.
