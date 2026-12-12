# G-17 Supervisor Finding — Direct Runtime Lifecycle Writes Bypass the Event-Ledger Contract

**Date:** 2026-12-12  
**Finding:** G17-H05 — HIGH / OPEN  
**Related blockers:** LIFECYCLE-ACTOR-01 (CRITICAL), G17-H04 (HIGH), RF-01 (CRITICAL)  
**Review base:** PR #15 head `bef484b3b4ab2876921cae25bc5429d4809d592f`  
**Data boundary:** D-014 synthetic-only. This is a static review of draft SQL, not evidence of a deployed production exploit.

## 1. Finding

The Workspace role setup grants the general `runtime` role broad table-level `SELECT, INSERT, UPDATE` on both `activities` and `assignments`:

- `docs/phase2/workspace/workspace_roles_setup_draft.sql`, lines 139–143.
- The grant is table-level, not column-scoped.

Both tables contain lifecycle state columns:

- `activities.state`: `planned | in_progress | completed | cancelled`, in `workspace_schema_draft.sql` lines 447–460.
- `assignments.state`: `assigned | in_progress | submitted | reviewed | cancelled`, in `workspace_schema_draft.sql` lines 812–822.

The inspected schema has no Assignment/Activity lifecycle event tables or command guards. The only Activity immutability trigger shown in the reviewed draft prevents changing `student_id` and `activity_kind`; it does not protect `state`. No corresponding Assignment state guard was found in the reviewed schema draft.

Consequently, a database session operating as the general Runtime role can, subject to the applicable row-level tenant/student policies, issue a direct UPDATE to either lifecycle state without:
- proving that the business actor is the authenticated student or responsible counselor;
- enforcing the Product Owner-approved G-17 actor/from/to matrix;
- requiring a reason on the approved counselor cancellation/reopen edges;
- appending an immutable lifecycle event;
- using the trusted command and serialization boundary described by G17-H04.

This is a **database authorization and auditability gap in the current draft role model**. It is not proof that an exposed HTTP endpoint currently permits the action: application/API code was not part of this static verification, and no production deployment is authorized.

## 2. Why row-level tenant isolation is not enough

RLS and counselor/student scope can restrict *which row* Runtime may reach. They do not, by themselves, restrict *which columns or state transitions* an authorized row writer may change.

The general Runtime grant is therefore materially broader than the approved G-17 command contract. An API-layer check alone is not an adequate defense against a compromised, misrouted, or future alternate DB write path when the shared Runtime database identity itself retains unrestricted table UPDATE.

## 3. Comparison with the existing PlanItem control

The PlanItem pattern is materially safer for lifecycle writes:

- Runtime is explicitly revoked from writing `plan_items` and `plan_item_status_events`; Runtime receives SELECT only.
- The status event table is append-only, sequence-checked, actor-checked, and guarded.
- Only a dedicated NOLOGIN synthetic identity can write PlanItem history in the D-014 draft.

Evidence: `workspace_roles_setup_draft.sql` lines 621–650 and `workspace_plan_items_draft.sql` lines 518–678.

This is a useful control comparison, not approval to copy PlanItem policy into Assignment/Activity.

## 4. Required remediation before any lifecycle write enablement

1. Remove table-level Runtime UPDATE from `activities` and `assignments` for lifecycle-bearing columns. Prefer explicit column-scoped grants for non-lifecycle mutable fields, after enumerating legitimate application operations.
2. Ensure no alternate role, SECURITY DEFINER function, trigger owner, Worker, scheduler, or migration path can mutate lifecycle state outside the approved command boundary.
3. Add a dedicated, Platform-Security-approved command boundary that derives the business actor from verified principal context and revalidates current student/responsible-counselor scope at the serialization point.
4. Implement immutable, typed Assignment and Activity lifecycle events and enforce the approved actor/from/to matrix. Append the event and update any state projection atomically.
5. Add negative database tests proving Runtime cannot directly UPDATE `activities.state` or `assignments.state`, even when it can access the row.
6. Add positive/negative transition matrix, cross-student, wrong-counselor, parent, Worker, replay-after-revocation, concurrency, rollback, append-only, RLS, and transfer-freeze tests. Include SQLSTATE and no-partial-write assertions.
7. Verify the complete effective privilege set after all role setup scripts execute; do not infer safety from a single REVOKE if a later broad GRANT restores UPDATE.

Do not apply these changes by guesswork: column ownership and non-lifecycle update needs must be mapped first. Production principal binding, executor topology and grants require Platform Security approval.

## 5. Status and gate

- G17-H05: **HIGH / OPEN**.
- LIFECYCLE-ACTOR-01: **CRITICAL / OPEN / BLOCKING**.
- G17-H04: **HIGH / OPEN**.
- RF-01: **CRITICAL / OPEN / BLOCKING**.
- No lifecycle SQL/API write enablement, production grants, migrations, deployment or real data.
- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**.
- PR #15 remains Open / Draft / Unmerged.
