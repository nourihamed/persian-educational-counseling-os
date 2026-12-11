# G-16 Lock-Order Remediation Follow-up — 2026-12-11

**Review type:** Independent Supervisor follow-up against current PR #15 branch source and exact-head CI evidence.  
**Reviewed branch:** `implementation/phase2-supervisor-remediation-2026-12-04`  
**Exact tested head:** `67db835b7f3279196264bbb317bcc5c6e300de5b`  
**CI:** GitHub Actions run #1126, run ID `48729867486`, PostgreSQL 16; job `postgres-draft-tests` ID `149796295090`, SUCCESS.  
**Scope:** LE-1, LE-2 and LE-3 only. This is not G-16 approval and does not change the Phase 2 gate.

## 1. Finding correction

The 2026-12-10 G-16 independent review and older status addenda described LE-1/LE-2 as unresolved and LE-3 as requiring remediation. That description is stale for the current PR #15 source. The current SQL has since been changed, and the current exact-head workflow contains explicit lock-order probes.

## 2. Source inspection

| Finding | Current source behavior | Source |
|---|---|---|
| LE-1 — archive | Reads immutable `enrollments.student_id` without a lock, then takes `students FOR UPDATE` in its own statement, then the target `enrollments FOR UPDATE` in a later statement. | `docs/phase2/workspace/workspace_archive_transactions.sql` |
| LE-2 — synthetic activation | Reads immutable `enrollments.student_id` without a lock, then takes Student `FOR UPDATE`, then Enrollment `FOR UPDATE` in separate statements. | `docs/phase2/workspace/workspace_activation_transactions.sql` |
| LE-3 — activation wrapper | Performs an unlocked identity read; it does not pre-lock Enrollment. It then calls the entitlement resolver, which still raises because OQ-CRD-3 has no approved source. If that resolver is later enabled, the inner activation command takes Student then Enrollment as in LE-2. | `docs/phase2/workspace/workspace_activation_transactions.sql` |

The immutable `enrollments.student_id` premise is enforced by the existing forward-only ownership-key/write-barrier contract. This follow-up does not independently re-review every possible writer of that key.

## 3. Exact-head test evidence

The workflow step **“Test concurrent activation, archive and lifecycle lock ordering”** ran `docs/phase2/workspace/tests/workspace_activation_race.sh` and completed SUCCESS in run #1126.

The exact job log records:

- `PASS WS-ACT-RACE-01 exactly one activation/debit/capacity reservation`
- `PASS LE-2 activation acquires Student before Enrollment`
- `PASS LE-1 archive acquires Student before Enrollment`
- `PASS LE-3 wrapper reaches fail-closed resolver without pre-locking Enrollment`

The LE-1/LE-2 probes hold the Student row in one session, wait until the command is blocked on a lock, then attempt `FOR NO KEY UPDATE NOWAIT` on Enrollment from a probe session. The probe succeeds while the command is waiting, demonstrating that the command has not acquired Enrollment before Student. After releasing Student, each command completes and the expected state is observed.

The LE-3 probe holds Enrollment and calls the wrapper. The wrapper reaches the fail-closed entitlement resolver without waiting for the Enrollment lock; it does not take the forbidden pre-lock. This proves the current wrapper behavior while the resolver is intentionally disabled, not a production entitlement activation.

## 4. Privilege containment evidence

The current `workspace_roles_setup_draft.sql` grants Archive and Activation wrapper EXECUTE only to the per-Workspace NOLOGIN `*_synth_exec` identity and revokes it from Runtime, Worker, Exporter, PUBLIC and the function owner as specified in the draft.

The exact-head workflow also completed lifecycle containment and role privilege tests successfully. The role tests report the expected lifecycle containment assertions; the lock-order race itself runs as the CI database test identity, so the two kinds of evidence must not be conflated.

## 5. Disposition

| Finding | Disposition | Boundary |
|---|---|---|
| LE-1 | **CLOSED — current draft SQL + exact-head synthetic lock-order test** | Does not authorize Runtime or production execution. |
| LE-2 | **CLOSED — current draft SQL + exact-head synthetic lock-order test** | Does not authorize Runtime or production execution. |
| LE-3 | **CLOSED — wrapper pre-lock remediation + exact-head fail-closed probe** | Resolver remains fail-closed under OQ-CRD-3; no successful entitlement activation is accepted. |
| G16-M02 | **CLOSED for LE-1..LE-3 only** | Does not certify every R-ORD-1..4 obligation or all other Workspace commands. |

The old text identifying LE-1/LE-2 as unresolved and LE-3 as unremediated is superseded for the current PR #15 head. Historical review records remain unchanged as historical evidence.

## 6. What remains blocking

This correction does not change any of the following:

1. **G16-H01:** X-06 ownership-generation currency proof and independent post-switch Read Fencing remain unproven; X-07 transfer treatment remains undecided. A local enrollment generation or freeze flag is not a trusted Control Plane currency proof.
2. **G16-H02:** X-03 and PS-1..PS-8 production principal verification and signed/versioned Platform projection trust channel remain absent.
3. **G16-H03:** G-16 remains design-only: 299 planned acceptance IDs, zero executable G-16 acceptance tests, and no G-16 SQL/schema/API/migration/runtime implementation.
4. **G16-M01:** unresolved product/technical semantics remain open where not explicitly approved in `PO_DECISION_G16_DAILY_ROUTINE_COUNTERS_2026-11-23.md` and later PO decisions. No numeric defaults or recommendations are inferred.
5. **WS-AUTHZ-RACE-01:** separate PlanItem authorization race finding remains tracked independently.
6. **Lifecycle trusted command boundary:** caller-supplied actor identity and production verified-principal/object-scope authority remain unresolved. Synthetic-only EXECUTE containment is not production authorization.

## 7. Gate

- G-16: **OPEN / BLOCKING**; design-only, no production/runtime approval.
- Phase 2: **NOT READY**.
- Phase 3: **NOT AUTHORIZED**.
- D-014: **synthetic-only**.
- PR #15: remains Draft and unmerged.

No schema, SQL, migration, API, UI, role/grant, production key, deployment or real-data change is made by this follow-up.
