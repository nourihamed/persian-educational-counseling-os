# G17-H05 — Runtime Lifecycle Write Hardening and Acceptance Test Matrix

**Date:** 2026-12-12  
**Status:** IMPLEMENTED AND VERIFIED — SYNTHETIC DRAFT DB ROLE BOUNDARY ONLY  
**Related findings:** G17-H05 direct Runtime lifecycle DML gap CLOSED within synthetic draft DB role boundary; LIFECYCLE-ACTOR-01 CRITICAL/OPEN/BLOCKING; G17-H04 HIGH/OPEN  
**Reviewed PR head:** `17e2a1c7a4c9565365286e64473d2908286bcbcf`  
**Data boundary:** D-014 synthetic-only.

## 1. Verified privilege and RLS boundary

The current draft first revokes all table privileges from the Workspace Runtime role, then re-grants table-level `SELECT,INSERT,UPDATE` across a broad list that includes `activities` and `assignments` (`workspace_roles_setup_draft.sql` lines 125–143). No later table- or column-level REVOKE for these two tables was found in the complete reviewed role-setup file. The later G-15/G-17 domain-writer block grants the separate NOLOGIN synthetic domain writer SELECT on these tables, not lifecycle UPDATE (lines 650–656).

The transfer-freeze catalog `student_scoped_tables` dynamically includes ordinary public tables carrying `student_id` or `enrollment_id`, excluding only named exceptions, so both `activities` and `assignments` are in the student-scoped RLS/transfer-barrier population (transfer-freeze SQL lines 258–295). This matters: an authorized Runtime principal can pass the row-level student scope check for a row it is entitled to access. RLS does not constrain the UPDATE to a particular column or approved lifecycle edge.

The reviewed schema defines the state columns but no Assignment/Activity lifecycle event tables or state-transition guard. The Activity trigger protects `student_id` and `activity_kind`, not `state`. No Assignment lifecycle trigger was found. Therefore the concrete defect is not cross-tenant row reachability; it is excessive state-changing authority **within an otherwise authorized row**.

## 2. Least-privilege target (design recommendation; no grants changed)

1. General Runtime must not hold table-level UPDATE on either lifecycle-bearing table.
2. Replace broad UPDATE with explicit column grants only for non-lifecycle fields whose legitimate write use-cases and actor authority are documented and approved. Do not pre-authorize `due_at` changes: G-17 due-date edit authority/effective-time policy remains unresolved.
3. General Runtime must not insert/update/delete lifecycle event rows directly. The eventual command boundary owns event append and projection mutation atomically.
4. The command boundary must derive the business actor from verified principal context, lock/revalidate current student and responsible-counselor scope at the serialization point, enforce the exact PO-approved edge, and append the event in the same transaction as the state projection.
5. The separate synthetic domain writer remains test-only and must not become a production actor or general-purpose lifecycle writer.
6. Enumerate effective privileges after the entire bootstrap, including inherited role membership, PUBLIC, SECURITY DEFINER ownership, default privileges and later GRANT statements. A local REVOKE is not proof if another grant path restores authority.
7. Keep tenant RLS and transfer freeze as independent mandatory boundaries. Neither substitutes for lifecycle transition authorization.

## 3. Acceptance tests required before any lifecycle write enablement

These are proposed IDs, not currently executable or counted as implemented tests.

| Test ID | Setup / operation | Required result |
|---|---|---|
| G17-H05-DB-01 | Inspect effective Runtime privilege on `activities.state` after full bootstrap | No UPDATE privilege |
| G17-H05-DB-02 | Inspect effective Runtime privilege on `assignments.state` after full bootstrap | No UPDATE privilege |
| G17-H05-DB-03 | Authorized Runtime principal directly UPDATEs its own student's Activity state | Denied at DB privilege boundary; no row change |
| G17-H05-DB-04 | Authorized Runtime principal directly UPDATEs its own student's Assignment state | Denied at DB privilege boundary; no row change |
| G17-H05-DB-05 | Runtime attempts state update through every exposed view/function path | Denied unless the exact path is the reviewed lifecycle command |
| G17-H05-DB-06 | Runtime attempts direct INSERT/UPDATE/DELETE on lifecycle event tables | Denied; command boundary only |
| G17-H05-DB-07 | Runtime has approved access to an unrelated non-lifecycle field | Only explicitly granted and approved column operations succeed; no assumption is made for unresolved fields |
| G17-H05-DB-08 | Runtime attempts a lifecycle update against another student's row | Denied by both privilege and RLS boundaries; no data disclosure |
| G17-H05-DB-09 | Parent, Worker, Exporter and unknown DB roles attempt lifecycle writes | Denied |
| G17-H05-DB-10 | Synthetic domain writer attempts direct Assignment/Activity lifecycle update | Denied; test identity is not a production command path |
| G17-H05-DB-11 | Runtime executes every later role setup/bootstrap block, then effective privilege audit runs | No later/inherited grant restores lifecycle UPDATE |
| G17-H05-DB-12 | SECURITY DEFINER owner/function inventory | No unreviewed alternate lifecycle mutation path |
| G17-H05-DB-13 | Approved student/counselor command edge | Exactly the PO-approved actor/from/to tuple succeeds |
| G17-H05-DB-14 | Unlisted edge, wrong actor category, wrong responsible counselor, or cross-student actor | Denied; state and event history unchanged |
| G17-H05-DB-15 | Counselor cancellation/reopen edge without required reason | Denied; no partial write |
| G17-H05-DB-16 | Same idempotency key and same command payload | Original result returned only after current caller and target authorization |
| G17-H05-DB-17 | Same idempotency key with different payload | Conflict; no second event or projection mutation |
| G17-H05-DB-18 | Caller loses assignment/authority before replay | Replay disclosure denied after fresh authorization |
| G17-H05-DB-19 | Two concurrent transitions from the same prior state | Exactly one accepted; no forked event sequence |
| G17-H05-DB-20 | Event UPDATE/DELETE/TRUNCATE attempt by application roles | Rejected; append-only history retained |
| G17-H05-DB-21 | Event append succeeds but projection update fails (and inverse) | Entire transaction rolls back; no event/projection divergence |
| G17-H05-DB-22 | Transfer freeze begins while a lifecycle command races | Lock/order contract produces one deterministic outcome; no post-freeze source mutation |
| G17-H05-DB-23 | Source ownership generation changes before command commit | Command fails closed; no source state/event mutation |
| G17-H05-DB-24 | Actor attribution inspection | Business actor is verified principal; technical executor is separately identified and cannot impersonate |

### Test assertions

Every negative test must assert:
- the expected SQLSTATE / stable error class;
- zero changed state rows;
- zero appended events;
- no leaked event payload or idempotency result;
- no side effects in audit/notification/outbox except a deliberately designed denied-attempt security audit.

Every concurrency test must use independent database sessions and deterministic barriers, not sleeps alone. Every role test must run against the final role graph produced by the complete bootstrap sequence.

## 4. Explicit non-goals / unresolved policy

This test contract does not decide:
- correction/reversal policy;
- review outcomes;
- reschedule/defer/carry-forward/pause;
- Assignment/Activity due-date edit authority or effective time;
- historical event backfill;
- trusted principal broker/verifier topology;
- Platform Security approval of crypto, keys, mTLS, database command API or deployment.

These remain blocked/fail-closed. No new Product Owner decision is inferred.

## 5. Gate

G17-H05 remains HIGH/OPEN until the direct Runtime state-write path is removed and the negative DB tests pass on the final integrated bootstrap. LIFECYCLE-ACTOR-01 remains CRITICAL/OPEN/BLOCKING until trusted actor binding and authorization are approved and proven. G17-H04 remains HIGH/OPEN until the event/projection command design is implemented and tested.

No SQL, schema, API, grants, keys, migration, deployment or production data were changed or authorized. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged.
## 2026-12-12 — Implementation and verification update

The direct Runtime lifecycle DML gap identified by G17-H05 has been closed within the synthetic draft database role boundary:
- Role bootstrap revokes INSERT/UPDATE/DELETE for Runtime, Worker, Exporter and Function Owner on Activities and Assignments.
- Effective privilege assertions cover Runtime and Runtime login.
- G17 direct INSERT/UPDATE denial tests pass in the PostgreSQL 16 workflow.
- Workspace transfer-freeze tests and both in-flight transaction barrier race modes pass after isolating their required temporary grants to disposable test databases.

**Status:** G17-H05 direct Runtime lifecycle DML gap = **CLOSED (draft DB role boundary only)**, verified by Actions run #1271 on code commit `bf7bc128cad4f1a08ab66d898ecb72b1106fa658`.

This closure does not provide an approved lifecycle command path. G17-H04 remains HIGH/OPEN until the immutable event ledger and atomic verified-principal command path are implemented and reviewed. LIFECYCLE-ACTOR-01 remains CRITICAL/OPEN/BLOCKING. No production write authorization is implied.



## 6. Exact-head status reconciliation — 2026-12-12

The original sections above describe the design-time finding and acceptance contract. The later implementation update in this document supersedes the original header status for the narrow database privilege boundary.

- Workspace bootstrap revokes INSERT/UPDATE/DELETE on Activities and Assignments from Runtime, Worker, Exporter and Function Owner.
- The effective privilege CI audit now covers Runtime, Runtime login, Worker, Worker login, Exporter, Exporter login and Function Owner, including table-level DML and per-column INSERT/UPDATE checks.
- CI asserts that all 11 protected source/lifecycle tables are non-writable by those seven identities and reports table-level plus column-only effective write privileges.
- GitHub Actions run #1280 completed SUCCESS on commit `c0d76f9179b63850e01c71d5913f472a06509669`; the PostgreSQL 16 job completed all 34 steps without failure.

**Current finding disposition:** G17-H05 direct Runtime Activity/Assignment DML gap = CLOSED within the synthetic draft database role boundary only. The broader G17 lifecycle command architecture remains blocked: G17-H04 HIGH/OPEN and LIFECYCLE-ACTOR-01 CRITICAL/OPEN/BLOCKING. The 24-test matrix above remains a mixture of implemented privilege checks and proposed command/event acceptance tests; it must not be represented as 24 implemented tests.

No production actor binding, event ledger, lifecycle command, grant expansion, migration, deployment or real data is authorized. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## 2026-12-12 — Column-level fail-closed assertion added

A second-pass QA review identified that table-level privilege assertions alone would not fail on a surviving column-only INSERT/UPDATE grant. The PostgreSQL 16 privilege test now explicitly checks every column on each of the 11 protected tables for all seven application identities, in addition to table-level INSERT/UPDATE/DELETE. The check is fail-closed and reports the exact protected table/column/identity on failure.

This is a test-strengthening change only; no database grants were changed. Actions run #1280 passed the preceding table-level/all-identity diagnostic version. The new column-level assertion passed exact-code-head CI run #1286 on commit `872f747d05907cdad9880f025d25cd4b214a7b84` (34/34 workflow steps, no failures). Exact-head CI is still required for the later documentation-only reconciliation. RUNTIME-WRITE-01 remains HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.
