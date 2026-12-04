# G-16 — DailyRoutine Counters: Acceptance and Regression Test Plan

**Status:** PLAN ONLY — no test is written, run or passing. READY FOR ANOTHER INDEPENDENT SUPERVISOR REVIEW — **NOT APPROVED**
**Revision:** 4 — adds the groups required by the Supervisor's decisions on revision 3: **DRC-AZR** (the six-path authorization-race family), **DRC-LEK** (lock-order defects LE-1..LE-3, deadlock handling), **DRC-PVL** (privilege catalog), **DRC-RDF** (Read Fencing), **DRC-TLM** (transfer lifecycle), and DRC-OWN-27..32. Every new row states its **prerequisites** and a **status**; a ledger (3.33) keeps planned, written, executed, passed, failed and blocked counts separate. Revision 3 added DRC-OWN and LCK-07/08; revision 2 added DRC-PRD, DRC-RAUTH, DRC-LCK.
**Base (revision 4):** branch `design/g16-daily-routine-counters-2026-11-24` @ `909b76c209b007eadcefa82d221e426befefe265`
**Base (revision 3):** branch `design/g16-daily-routine-counters-2026-11-24` @ `fb192b339ff9b53a85bc7df2202d8c923882d6f4`
**Base (revision 1):** branch `design/g16-daily-routine-counters-2026-11-24` @ `49c5b48207c34d77ccd7d221eb270e7ccb6b997c`, parent `64fc9b19d97dd460b9a10a7ef964c5568bc8a226`
**Companions:** `G16_TECHNICAL_DESIGN.md`, `G16_UNRESOLVED_DECISIONS.md`
**Constraint:** D-014 synthetic data only. No production key. No real student data.

Tags: **[APPROVED]** rule IDs `A-xx`/`N-xx` from the PO decision record. **[PROPOSED]** = derived from the proposed design. **[BLOCKED: id]** = expected value depends on an unresolved decision; the plan states the expectation per option and the test must not be written against a guessed option.

---

## 1. Evidence rules (project conventions applied)

1. A test is evidence only when it **fails against the unguarded code**. Every guard has a **measured negative control** (neutralize the guard, re-run, record the failing assertion). A control that still passes is invalid and must be redesigned (the Batch 4 `COALESCE` and Batch 1 barrier-race lessons).
2. Concurrency tests use **deterministic coordination**: the first session waits on an explicit go-signal that is sent only after the driver has *observed* the second session blocked in `pg_stat_activity`; the first is then told to commit or roll back. "The second session appeared blocked" is **never** the evidence — the outcome assertions are (Batch 3 trap).
3. **Each race runs in its own fresh database**, so one race's rolled-back state cannot be mistaken for a missing lock (Batch 7 trap).
4. Boundary equality is tested through the **pure rule functions** with explicit timestamps (no clock faking); command-level tests use generous margins and assert the command delegates to the pure functions (no second copy of the rule — CRD-38 pattern).
5. Repository checks (secret scan, register check) run **after `git add`**, on the tree that will be committed.
6. Evidence kinds are never merged: local run ≠ GitHub Actions ≠ design-only contract. CI evidence is tied to an **exact commit SHA**; documentation commits after that SHA are not covered.
7. Fixtures are synthetic and marked. No plaintext contact numbers, credentials or real names. The synthetic principal key is test-only and derived from a public string.
8. Absence of a run is not success. A planned ID with no executed assertion is **NOT RUN**, never "pass".
9. Authority races (DRC-RAUTH) use the **existing command as the revoker wherever one exists** (governance suspend / end / role revoke, archive, freeze, activation, reactivation). Where none exists in the repository (ending or changing a single assignment, changing responsibility) a fixture performs the row `UPDATE`; such a test measures the **lock**, not a command, and its row says so.
10. Known-gap characterization lines (DRC-OWN-GAP-01..03 and the characterization part of LCK-07) follow the repository's ISO-GAP convention: they assert the residual as an **OPEN** line, never a PASS line, and **fail the suite if the measurement changes**, so the record cannot go stale silently.

## 2. Environment

* Disposable PostgreSQL 16 cluster per run (cleared roles/databases; zero leftovers asserted); CI uses the `postgres:16` image and prints its exact version.
* Per-Workspace database with the existing role inventory; two Workspace databases for cross-Workspace tests (same counter ids in both).
* Synthetic principal assertions via the test-only HMAC mode; verification mode `disabled` for the fail-closed tests.
* Platform projection rows are inserted by a **test-only projector identity**; no production projector exists.
* Fixtures that must bypass guards (e.g. a prior event with a future `recorded_at`) use a superuser fixture session with `session_replication_role = replica`, documented as fixture-only.
* DST/timezone fixtures: at least one zone that observes DST and Asia/Tehran; verify against the tzdata shipped in the test image before fixing expected values (Iranian rules changed in recent years).


### 2.1 Prerequisite codes used by the revision 4 groups

Unless a row names different prerequisites, a test in §3.1 to §3.24 has the prerequisites **Q0** plus the decision tags in its row.

| Code | Prerequisite |
|---|---|
| **Q0** | a disposable PostgreSQL 16 cluster, a fresh database per race test, synthetic fixtures only (D-014), the test-only principal harness (§2) |
| **Q1** | the plan-item drafts loaded in the order of the CI workflow, the synthetic writer identity, and a **test-only transition edge seeded in the disposable database** (the shipped transition table is empty) |
| **Q2** | the command drafts and the roles bootstrap loaded in workflow order; each command invoked **as the role that holds EXECUTE** (`runtime`, `synth_exec`, `governance_owner`, `transfer_ctl`) through the harness |
| **Q3** | the **remediation of the named path implemented** — **not present today**; the test can run only after it exists |
| **Q4** | the two-session harness with explicit go-signals, one fresh database per ID, and lock-trace capture; the run count is the parameter **T-12**, recorded with the result |
| **Q5** | a negative-control variant of the code (the pre-remediation statement, or one lock removed) |
| **Q6** | a test-only ownership-proof stub — its interface exists only after **X-06**; **not available** |
| **Q7** | a catalog session (superuser harness) able to read `pg_proc`, `pg_roles`, `pg_auth_members`, `aclexplode` |
| **Q8** | two Workspace databases (source and destination) seeded with the same synthetic student |
| **Q9** | a read-surface implementation (service layer, cache, export, file access, job runner or notification worker) — **none exists** |

**Status tokens.** `RUNNABLE-NOW` — specified against the existing drafts, not written; `SPECIFIED` — needs the remediation or implementation named in the prerequisites; `OPEN-LINE` — asserts a known residual as the current behavior, **never a pass**, and fails the suite if the measurement changes; `MEASUREMENT` — reported, no pass or fail; `BLOCKED: <id>` — depends on an unresolved decision or parameter and has **no pass criterion** until it is resolved.

## 3. Catalog by group

Columns: **ID · Scenario · Expected · Source/Decision**. "Control" means a measured negative control is required.

### 3.1 DRC-SCH — schema and ownership (14)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| SCH-01 | one routine owns ≥2 counters with distinct keys | both persist | A-01 |
| SCH-02 | duplicate `(routine_id, counter_key)` | rejected | A-01, U-10 |
| SCH-03 | counter whose `student_id` ≠ routine's student | rejected (composite FK) | N-01 |
| SCH-04 | `UPDATE daily_routines SET student_id` for a routine with counters | rejected (FK restrict) | N-01 |
| SCH-05 | event referencing counter with mismatched `routine_id`/`student_id` | rejected | N-01 |
| SCH-06 | correction referencing event of another counter | rejected declaratively, no trigger involved | N-05 |
| SCH-07 | correction referencing a **correction** event | rejected (target kind must be progress) | N-05, U-04 |
| SCH-08 | correction whose bucket ≠ original's bucket | rejected | N-05 |
| SCH-09 | `corrects_event_id = event_id` | rejected | N-05 |
| SCH-10 | progress with `corrects_event_id`/`correction_reason`; correction without either | rejected | A-07 |
| SCH-11 | actor columns: both set, none set, student actor ≠ `student_id` | rejected | A-05 |
| SCH-12 | catalog: no `ON DELETE`/`ON UPDATE` action on any new FK; every new table has a PK | pass | CUR-09/SEC pattern |
| SCH-13 | counter `counter_key`, `unit_id`, `routine_id`, `student_id` immutable | UPDATE rejected | N-02 |
| SCH-14 | `daily_routines` additive UNIQUE does not disturb existing rows | existing suite unchanged | regression |

### 3.2 DRC-UNT — unit vocabulary (8)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| UNT-01 | counter with a `unit_id` absent from the projection | rejected (FK) | A-02 |
| UNT-02 | free-text unit column does not exist (catalog) | pass | A-02 |
| UNT-03 | counter creation with a `deprecated` unit | rejected | U-06 |
| UNT-04 | existing counter whose unit becomes `deprecated` still accepts events | accepted | U-06 |
| UNT-05 | unit meaning columns immutable; only `status` moves forward; no backward move | rejected | N-02 |
| UNT-06 | relabel (new label row) leaves stored values and fingerprints unchanged | unchanged | N-02 |
| UNT-07 | unit `status='retired'` insert | rejected unless U-06 approves | **[BLOCKED: U-06]** |
| UNT-08 | unit row lacking `scale` or bounds | rejected at projection insert | U-01 |

### 3.3 DRC-PLT — Platform-only mutation and write-disabled projections (11)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| PLT-01 | runtime/worker/exporter/synthetic-writer INSERT/UPDATE/DELETE/TRUNCATE on each `platform_*` table | denied | A-03 |
| PLT-02 | catalog audit: only the projector identity holds DML on projections (table, column, PUBLIC, indirect membership) | pass | A-03 |
| PLT-03 | Workspace role flips a counter's negative policy | denied | A-10 |
| PLT-04 | Workspace role creates a local unit | denied | A-03 |
| PLT-05 | projection insert with `effective_from < projected_at` | rejected | U-07 |
| PLT-06 | config with threshold > window, non-positive window, negative skew | rejected | U-07 |
| PLT-07 | projection tables contain no student data (no `student_id` column) | pass | design §17 |
| PLT-08 | maker-checker on unit publish and negative-enable | enforced | **[BLOCKED: X-02]** |
| PLT-09 | `platform_projection_config.mode = 'disabled'` (default): INSERT/UPDATE/DELETE/TRUNCATE on every projection table, by every role including owner functions and the test projector | refused | X-03; design §12.6 |
| PLT-10 | mode `synthetic_test` with a `source_ref` that does not match `^synthetic-test-` | refused by CHECK — a non-test row cannot be stored | X-03; design §12.6 |
| PLT-11 | catalog: no production projector role exists; no application role holds DML on any projection; changing the mode requires a superuser | pass | X-03; design §12.6 |

### 3.4 DRC-AUT — actor authorization (26)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| AUT-01 | student appends to own counter | accepted, actor = student | A-04 |
| AUT-02 | student appends to another student's counter | uniform not-found | A-04 |
| AUT-03 | responsible counselor appends for assigned student | accepted, actor = counselor | A-04 |
| AUT-04 | assigned but **non-responsible** counselor | denied | A-04, N-03 |
| AUT-05 | counselor of another student / another counselor's student | uniform not-found | WS-ISO-01 |
| AUT-06 | assignment ended or not accepted | denied | N-03 |
| AUT-07 | membership suspended or ended | denied | N-03 |
| AUT-08 | student `archived` | principal not establishable; denied | N-03 |
| AUT-09 | parent/guardian, teacher, Platform Admin principals | denied | A-04 |
| AUT-10 | catalog: no command parameter named `actor*`, `role*`, `responsible*`, `membership*` | pass | N-03 |
| AUT-11 | forged GUC/claim attempting to set actor | ignored/denied | N-03 |
| AUT-12 | no established principal in the transaction | denied | A-05 |
| AUT-13 | principal established in a previous transaction | denied | A-05 |
| AUT-14 | replayed assertion nonce; expired; wrong Workspace; bad signature | denied | WS-ISO-01 |
| AUT-15 | verification mode `disabled` | every command refused (fail-closed) | PS-1..PS-4 |
| AUT-16 | event row's `authn_event_ref` equals the verified principal's, never caller text | pass | A-05 |
| AUT-17 | correction by the original author student | accepted | A-06 |
| AUT-18 | correction by the responsible counselor of a student's event | accepted | A-06 |
| AUT-19 | correction by a different student / non-responsible counselor | `forbidden` | A-06 |
| AUT-20 | student corrects a counselor-authored event | `forbidden` | A-06, I-1 |
| AUT-21 | former author counselor (no longer responsible) corrects own old event | denied (live authority) | I-1 |
| AUT-22 | direct INSERT on the ledger by runtime/worker/exporter | denied | N-03 |
| AUT-23 | EXECUTE on command functions held only by the synthetic writer identity; none by PUBLIC or runtime | pass | design §8 |
| AUT-24 | counter creation/revision/archive by student | denied | **[BLOCKED: U-10]** (expected per P-A) |
| AUT-25 | assigned-but-**non-responsible** counselor: may read the counter (WS-ISO-01 read predicate) but **append progress** is denied | read allowed, write denied | A-04; design §8.5 |
| AUT-26 | assigned-but-**non-responsible** counselor: **append correction** denied for any event of the student, including an event authored by a counselor who was responsible at the time | denied | A-06, I-1; design §8.5 |

### 3.5 DRC-LED — immutable ledger (12)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| LED-01 | UPDATE on an event, any column, any application role | rejected | A-08 |
| LED-02 | DELETE on an event | rejected | A-08 |
| LED-03 | TRUNCATE (plain and CASCADE) on ledger, versions | rejected; only owner holds the privilege | N-04 |
| LED-04 | privileged INSERT supplying `recorded_at`, `event_seq`, derived dates, fingerprint | values overwritten/verified | N-11 |
| LED-05 | `event_seq` per counter gapless and unique | pass | N-08 |
| LED-06 | failed command leaves no row and no `event_seq` gap | pass | N-09 |
| LED-07 | owner can disable triggers — documented residual asserted | pass (limitation recorded) | SEC-08 |
| LED-08 | versions table: UPDATE/DELETE/TRUNCATE rejected | rejected | design §4.2 |
| LED-09 | correction does not modify its original | original row byte-identical | N-04 |
| LED-10 | no generic note column exists on the ledger | catalog pass | A-16 |
| LED-11 | catalog: every new immutable table has a statement-level TRUNCATE guard | pass, zero holes | OPS-60 pattern |
| LED-12 | row-lock (`FOR UPDATE`) on a ledger row does not alter data or system columns observed by the app | no change | design §7 |

### 3.6 DRC-IDM — idempotency (14)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| IDM-01 | same key + same payload twice | one row; second returns `replayed` with the original event | A-09 |
| IDM-02 | same key + different `delta` | `idempotency_key_reuse` | N-06 |
| IDM-03 | same key + different `occurred_at` / `late_reason` / counter | rejected | N-06 |
| IDM-04 | same key by a different actor | independent (two events) | N-06 |
| IDM-05 | same key reused across progress and correction | rejected | N-06 |
| IDM-06 | `5` vs `5.0` at scale 0 | same fingerprint if scale permits, otherwise scale error | design §9.2 |
| IDM-07 | no function accepts a caller-supplied fingerprint (catalog) | pass | design §9.2 |
| IDM-08 | rejected command stores nothing; retry with same key after the cause is fixed | accepted | design §9.1 |
| IDM-09 | key format validation (UUID form), empty, oversized | rejected | **[BLOCKED: U-05, T-01]** |
| IDM-10 | replay after the counter is archived | original event returned | design §9.4 |
| IDM-11 | replay after the actor lost read authority | uniform not-found | **[BLOCKED: U-05/I-2]** |
| IDM-12 | no deletion path for keys; no TTL job | catalog pass | U-05 |
| IDM-13 | fingerprint version stored; a different version never equals | pass | design §9.2 |
| IDM-14 | 2 concurrent same-key same-payload requests | exactly one event (see RACE-08) | N-06, N-08 |

### 3.7 DRC-NUM — numeric rules (12)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| NUM-01 | `delta = 0` | rejected | design §4.3 |
| NUM-02 | `NaN`, `Infinity`, `-Infinity` | rejected | R-11 |
| NUM-03 | more fractional digits than unit scale | rejected, not rounded | U-01 |
| NUM-04 | `abs(delta)` equal to / above `max_abs_event_delta` | accepted / rejected | **[BLOCKED: U-01]** |
| NUM-05 | bucket total would exceed `max_abs_bucket_value` | rejected atomically | **[BLOCKED: U-01]** |
| NUM-06 | text forms `1e3`, `+5`, ` 5`, `5.`, `.5`, `0x10` | rejected | design §18 |
| NUM-07 | Persian/Arabic-Indic digits in input | rejected (client converts) | design §18 |
| NUM-08 | JSON-number (float) transport form | rejected at the contract boundary | API phase |
| NUM-09 | scale-0 unit: integer-only behavior identical to option A | pass | U-01 |
| NUM-10 | target outside unit bounds / negative with negatives prohibited | rejected | U-02 |
| NUM-11 | no floating-point type used (catalog: no `float4/float8/real/double`) | pass | U-01 |
| NUM-12 | sum of many deltas equals exact decimal sum | exact | N-07 |

### 3.8 DRC-TIM — time (14)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| TIM-01 | both timestamps stored | pass | A-13 |
| TIM-02 | client cannot set `recorded_at` | ignored | N-11 |
| TIM-03 | `drc_classify_delay` just inside the window | accepted | A-14 |
| TIM-04 | exactly equal to the window | accepted | A-14 (boundary defined §11.3) |
| TIM-05 | one microsecond beyond the window | rejected | A-14 |
| TIM-06 | delay exactly equal to threshold | no reason required | A-15 |
| TIM-07 | one microsecond beyond threshold, no reason | `late_reason_required` | A-15 |
| TIM-08 | one microsecond beyond threshold, with reason | accepted, reason stored | A-15 |
| TIM-09 | reason supplied when not required | rejected | A-16, I-7 |
| TIM-10 | blank/whitespace-only reason when required | rejected | A-15 |
| TIM-11 | `occurred_at` in the future within / beyond skew | accepted / rejected | **[BLOCKED: U-08]** |
| TIM-12 | timestamp with > 6 fractional digits | rejected | **[BLOCKED: U-08]** |
| TIM-13 | prior event with future `recorded_at` (clock-regression fixture) | refused and alerted | **[BLOCKED: U-08, Ops]** |
| TIM-14 | window/threshold use elapsed seconds across a DST change | identical | I-6 |

### 3.9 DRC-CFG — Platform configuration (8)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| CFG-01 | no configuration version | event commands refused (fail-closed) | N-13 |
| CFG-02 | no seeded numeric default exists (catalog + data) | pass | N-13 |
| CFG-03 | version published; events before its `effective_from` use the previous one | pass | U-07 |
| CFG-04 | event exactly at `effective_from` | uses the new version | U-07 |
| CFG-05 | event stores `backdating_config_version_id` | pass | N-12 |
| CFG-06 | new version does not alter any stored event | rows unchanged | N-12 |
| CFG-07 | configuration missing for one Workspace only | only that Workspace fails closed | X-03 |
| CFG-08 | alternative missing-config behavior (same-day entries allowed) | **[BLOCKED: U-07 F-C]** | U-07 |

### 3.10 DRC-TZ — timezone (12)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| TZ-01 | event stores tz name, version, offsets, local dates | pass | N-12 |
| TZ-02 | tz change: later events use the new zone | pass | A-18 |
| TZ-03 | tz change: all earlier rows byte-identical | pass | A-18 |
| TZ-04 | bucket totals of earlier events unchanged after a tz change | pass | A-18 |
| TZ-05 | no timezone version | `timezone_unavailable` | design §11.5 |
| TZ-06 | invalid zone name | rejected | design §4.4 |
| TZ-07 | session `TimeZone` set to varied values | stored dates identical | R-10 |
| TZ-08 | `23:59:59.999999` vs `00:00:00` local | previous day / new day | **[BLOCKED: U-09 M7]** |
| TZ-09 | DST spring-forward and fall-back days: local dates, 23/25-hour days | correct | **[BLOCKED: U-09]** |
| TZ-10 | event recorded after a tz change but occurring before it | zone at `recorded_at` | **[BLOCKED: U-09 M5]** |
| TZ-11 | tzdata change after the fact: stored offsets/dates unchanged | pass | U-09 M6 |
| TZ-12 | `daily_routines.timezone_name` is not consulted | changing it alters nothing | **[BLOCKED: X-04]** |

### 3.11 DRC-NEG — negative-value policy (10)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| NEG-01 | no policy row | negatives prohibited | A-10 |
| NEG-02 | negative progress delta on a default counter | rejected | **[BLOCKED: U-03 S2]** |
| NEG-03 | correction pushing bucket below zero on a default counter | rejected atomically (no row, no seq, no key) | N-09 |
| NEG-04 | policy version enabling negatives for counter A | A accepts, counter B still refuses | A-10 |
| NEG-05 | negative bucket allowed on enabled counter | accepted | A-10 |
| NEG-06 | event records `negative_policy_version_id` used | pass | design §13 |
| NEG-07 | policy change not retroactive; earlier events unchanged | pass | N-12 |
| NEG-08 | prohibiting policy while a bucket is negative | refused (T1) | **[BLOCKED: X-02]** |
| NEG-09 | positive repairing event on a negative bucket under an enabled policy | accepted | A-10 |
| NEG-10 | Workspace role cannot change policy (see PLT-03) | denied | A-10 |

### 3.12 DRC-COR — correction rules (14)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| COR-01 | correction without reason | rejected | A-07 |
| COR-02 | correction without original reference | rejected | A-07 |
| COR-03 | reason of whitespace only | rejected | A-07 |
| COR-04 | correction references an unknown id | uniform error, no key echo | R-07 |
| COR-05 | partial correction within bound | accepted | **[BLOCKED: U-04]** |
| COR-06 | multiple corrections, cumulative within bound | accepted | **[BLOCKED: U-04]** |
| COR-07 | cumulative corrections exceed original | `correction_bound_exceeded` | **[BLOCKED: U-04]** |
| COR-08 | correction with the same sign as original | rejected | **[BLOCKED: U-04]** |
| COR-09 | correction inherits original's bucket; `occurred_at = recorded_at` | pass | **[BLOCKED: U-04, X-01]** |
| COR-10 | correction after the original's backdating window has passed | accepted; no age limit | **[BLOCKED: U-04]** |
| COR-11 | correction of an event on an archived counter | rejected | N-10 |
| COR-12 | correction chain readable in `event_seq` order; every link intact | pass | A-07 |
| COR-13 | correction idempotency (same key / different payload) | per IDM | A-09 |
| COR-14 | correction-of-correction | rejected (flat chain) | **[BLOCKED: U-04/I-3]** |

### 3.13 DRC-ARC — archive (10)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| ARC-01 | archive preserves all events and versions | row counts and checksums equal | A-11 |
| ARC-02 | progress and correction on archived counter | rejected | A-11 |
| ARC-03 | reads and totals still work after archive | pass | N-10 |
| ARC-04 | `archived → active` by any application role, owner functions | impossible | A-11 |
| ARC-05 | catalog: no function body/route sets `lifecycle_state='active'` | pass | A-11 |
| ARC-06 | archive by an unauthorized actor | denied | **[BLOCKED: U-10]** |
| ARC-07 | archive twice | state-idempotent, no new row | design §14 |
| ARC-08 | revision of an archived counter | rejected | I-5 |
| ARC-09 | archived key cannot be reused for a new counter | rejected | **[BLOCKED: U-10 K1]** |
| ARC-10 | counter deletion path | does not exist | A-11 |

### 3.14 DRC-AGG — derived values (10)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| AGG-01 | bucket total equals sum of ledger deltas | pass | N-07 |
| AGG-02 | totals per bucket are independent | pass | **[BLOCKED: X-01]** |
| AGG-03 | correction changes only the original's bucket | pass | **[BLOCKED: X-01, U-04]** |
| AGG-04 | views are `security_invoker`; another student's totals invisible through the view | pass | R-15 |
| AGG-05 | no percentage/ratio/"met"/mastery/risk columns or functions (catalog scan) | pass | N-15 |
| AGG-06 | target for a bucket date resolved by version rule | pass | **[BLOCKED: U-02]** |
| AGG-07 | rebuilding totals from the ledger reproduces the view | pass | N-07 |
| AGG-08 | reader sees whole events only, never partial | pass | N-08 |
| AGG-09 | stored totals table (if adopted) reconciles under random workloads | pass | **[BLOCKED: U-11 B]** |
| AGG-10 | query shape uses the intended indexes (plan shape, not timing) | pass | design §16 |

### 3.15 DRC-RACE — concurrency (14) — each in a fresh database, both lock orders, commit and rollback where relevant

| ID | Scenario | Expected | Control |
|---|---|---|---|
| RACE-01 | two distinct valid progress events on one counter | both retained; gapless seq; correct total | remove counter lock → fails |
| RACE-02 | archive vs append, both orders, commit and rollback variants (4 cases) | append-first: retained, archive waits; archive-first: append refused | remove lock → fails |
| RACE-03 | negative-policy publish vs append | deterministic; event records the policy version it saw | remove lock → fails |
| RACE-04 | config publish vs append (gate) | deterministic outcome by commit order | remove gate → fails |
| RACE-05 | two concurrent corrections of one original | total bounded; second sees first | remove bound re-check → fails |
| RACE-06 | corrections of different originals | both succeed | — |
| RACE-07 | correction vs progress on the same counter | both retained | — |
| RACE-08 | same key, same payload, two sessions | exactly one event | remove advisory lock → duplicate/error observed |
| RACE-09 | same key, different payload / counter, two sessions | one wins, other rejected, deterministic | — |
| RACE-10 | revision (target) vs append | serialized | remove lock → fails |
| RACE-11 | assignment end vs append (smoke only; the full matrix is DRC-RAUTH-04/05) | event valid iff it serialized first | remove `FOR SHARE` → fails |
| RACE-12 | transfer freeze vs append, **both** FK and non-FK-path modes (superseded in detail by DRC-OWN-14..17) | no event after the barrier watermark | remove barrier lock → `nofk` mode fails |
| RACE-13 | two sessions racing one principal nonce | one succeeds | existing |
| RACE-14 | randomized interleavings of RACE-01..11 pairs | no `deadlock_detected`; lock order holds | lock-order inversion fixture → deadlock observed |

### 3.16 DRC-ISO — tenant, counselor and student-read isolation (15)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| ISO-01 | Workspace A role/credential connecting to Workspace B database | denied | G-04 |
| ISO-02 | identical counter ids in two Workspaces never cross | pass | N-01 |
| ISO-03 | student A reads B's counters/events/versions (direct, via view, via correction link) | none | WS-ISO-01 |
| ISO-04 | counselor A reads counselor B's student's counters | none | WS-ISO-01 |
| ISO-05 | catalog: RLS ENABLE+FORCE and restrictive principal fence on all three tables | pass | ISO-RLS pattern |
| ISO-06 | unknown/unclassified role | fails closed | H-01 |
| ISO-07 | no PUBLIC table or column privilege | pass | ISO-RLS-C16 |
| ISO-08 | `pg_read_all_data`/`pg_write_all_data` remain RLS-bound | pass | H-01 |
| ISO-09 | command error text never contains key values (FK `DETAIL`) | pass | R-07 |
| ISO-10 | notification/report/background-job paths for counters | none exist (asserted) | G-19, G-28 |
| ISO-11 | a **student principal** reads no row of the three G-16 tables (direct, through the views, through correction links); every read returns the uniform not-found | no rows — **fail-closed until WS-ISO-01 closes student read scope** | WS-ISO-01; design §8.6 |
| ISO-12 | existing ISO suites unchanged | pass | regression |
| ISO-13 | catalog: G-16 adds **no** student SELECT policy; the generator's restrictive fence is the only policy on the three tables | pass | design §17.3 |
| ISO-14 | a student's append response contains only `outcome` and `event_id` — no counter state, totals, definitions or other events | pass | design §8.6, §18.0 |
| ISO-15 | the new NOLOGIN owner roles are registered in `iso_rls_bypass_roles`; ISO-RLS-C3 classification passes; an unregistered owner fails it **by name** | pass / named failure | design §17.1 |

### 3.17 DRC-FRZ — transfer fence (6)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| FRZ-G16-01 | FRZ-01/01b catalog audit lists all three tables with a barrier, no hole | pass | R-17 |
| FRZ-G16-02 | frozen student: append, correction refused | refused | FRZ |
| FRZ-G16-03 | frozen student: counter create/revise/archive refused | refused | FRZ |
| FRZ-G16-04 | after ownership switch observed: permanent fence | refused | FRZ |
| FRZ-G16-05 | unfreeze before switch restores writes | accepted | FRZ |
| FRZ-G16-06 | existing FRZ suite counts unchanged except the new tables | pass | regression |

### 3.18 DRC-PRV — privilege, clock and function hygiene (10)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| PRV-01 | CLK-01 catalog scan: no `now()`/`CURRENT_TIMESTAMP`/`transaction_timestamp()` in new functions or views | pass | CLK |
| PRV-02 | clock read once after locks; stored timestamps equal decision time | pass | CLK-02 |
| PRV-03 | every definer function: owner NOLOGIN non-superuser; pinned `search_path` | pass | SEC-01..03 |
| PRV-04 | no PUBLIC EXECUTE except the documented allowlist | pass | SEC-07 |
| PRV-05 | no table owned by an application role | pass | SEC |
| PRV-06 | owner roles have no transitive reach from any application role | pass | F05-17..23 |
| PRV-07 | no application role holds INSERT/UPDATE/DELETE on any new table | pass | design §17 |
| PRV-08 | lock-only grants are column-level and the guard triggers still refuse real change | pass | design §17 |
| PRV-09 | `search_path` shadowing attempt against command functions | no effect | SEC-02 |
| PRV-10 | no `public` CREATE for PUBLIC/application roles | pass | SEC-02b |

### 3.19 DRC-RET — retention (4)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| RET-01 | new tables registered in `retention_entity_types` with uuid keys | pass | OPS |
| RET-02 | legal hold can be placed on an event / counter | pass | OPS |
| RET-03 | destructive disposition gate refuses (no approved policy) | refused | Q-020 |
| RET-04 | no code path deletes or rewrites ledger rows | pass | R-14 |

### 3.20 DRC-REG — regression and gates (10)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| REG-01 | all existing suites (ISO, FRZ, CLK, SEC, OPS, CRD, PLN, GOV, RC) pass unchanged; counts change only by the new objects | pass | regression |
| REG-02 | no completion %, mastery, risk, recommendation anywhere in G-16 objects | pass | N-15 |
| REG-03 | repository secret/key scan after `git add`, incl. history | pass | G-29 |
| REG-04 | register consistency check with the new U-xx/X-xx items | pass | G-30 |
| REG-05 | clean-install migration chain for all new objects | succeeds | G-26 |
| REG-06 | upgrade migration from the current draft schema (additive UNIQUE on `daily_routines`) | succeeds, data intact | G-26 |
| REG-07 | interruption/recovery of the migration | defined and tested | G-26 |
| REG-08 | exact-head GitHub Actions on the commit under review | success, run id recorded | evidence rule 6 |
| REG-09 | every **[BLOCKED]** test has an executed expectation for the PO-chosen option (none left as placeholder) | pass | gate |
| REG-10 | negative controls recorded for every guard (table of control → failing assertion) | complete | evidence rule 1 |

### 3.21 DRC-PRD — the responsible-counselor predicate, conjunct by conjunct (14)

Each row is evaluated with every **other** conjunct satisfied, so a failure isolates one condition. `m` = counselor membership, `s` = student.

| ID | Scenario | Expected | Source |
|---|---|---|---|
| PRD-01 | active member + `counselor` role + active, accepted, responsible assignment of an `active` enrollment + `active` student | authorized (progress and correction) | A-04, A-06; design §8.2 |
| PRD-02 | membership status `invited`, `suspended`, `ended` (each separately) | denied | design §8.2 P-RC(1) |
| PRD-03 | no `(m,'counselor')` role row | denied | P-RC(2) |
| PRD-04 | only a different role key (a manager role); no counselor role | denied — no manager path | P-RC(2); counselor-scope draft |
| PRD-05 | assignment `state = 'ended'` | denied | P-RC(3) |
| PRD-06 | assignment `accepted_at IS NULL` | denied | P-RC(3) |
| PRD-07 | assignment `is_responsible = false`: `counselor_may_access_student` is true, the write is denied, the read is allowed | write denied | A-04; P-RC(3) |
| PRD-08 | the responsible assignment's enrollment belongs to **another** student | denied | P-RC(3) |
| PRD-09 | responsible for student A, acting on student B's counter | denied (uniform not-found) | N-01 |
| PRD-10 | two assignment rows for the same counselor and student: an older `ended` one and a current `active` responsible one | authorized through the active row only; the ended row alone is denied | design §8.3 step 3 |
| PRD-11 | enrollment `state` in `requested`, `awaiting_consent`, `suspended`, `ended`, `archived` | per the chosen option; fallback E-B: **denied** | **[BLOCKED: X-05]** |
| PRD-12 | student `lifecycle_state = 'archived'` (counselor actor) | denied under the fallback | **[BLOCKED: X-05]** |
| PRD-13 | catalog: the G-16 commands call `counselor_is_responsible_for` and contain no second copy of the predicate; the function body still carries the `is_responsible` clause (CRD-47-style tripwire) | pass | design §8.0 |
| PRD-14 | student actor: principal student = counter's student and active → authorized; any other student principal → uniform not-found | pass | P-STU |

### 3.22 DRC-RAUTH — authority racing with append (14)

**Harness.** Two sessions, a fresh database per ID. Session **A** establishes a principal and calls the command; because the command function returns before `COMMIT`, session A can hold its transaction open with its locks. Session **R** performs the authority-removing operation. The driver sends explicit go-signals and **observes** the second session blocked in `pg_stat_activity` as a *diagnostic only*; the evidence is the outcome assertions (event present or absent, `event_seq`, idempotency key stored or not, revoker applied or not).

**Four commit orders per execution:**

| Order | Sequence | Expected |
|---|---|---|
| **A-commit** | A runs the command and holds; R starts and blocks; A commits; R proceeds | event retained, attributed to the actor; the revoker applied **after** |
| **A-rollback** | A runs and holds; R blocks; A rolls back; R proceeds | no event, no `event_seq`, no key; revoker applied |
| **R-commit** | R performs the change and holds; A runs the command and blocks; R commits; A resumes | A **denied** (uniform not-found); no event, no `event_seq`, no key |
| **R-rollback** | R holds; A blocks; R rolls back; A resumes | event created; authority unchanged |

**Each ID below runs for both `AppendProgressEvent` and `AppendCorrectionEvent` and for all four orders: 8 executions per ID.**

| ID | Authority-removing change (revoker) | Revoker is | Lock under test | Control |
|---|---|---|---|---|
| RAUTH-01 | membership **suspended** | existing `append_workspace_governance_event`, `membership_suspended` | K3, K4 | remove K3 → R-commit order accepts a stale event |
| RAUTH-02 | membership **terminated** | existing governance, `membership_ended` | K3, K4 | remove K3 → fails |
| RAUTH-03 | counselor **role revoked** | existing governance, `role_revoked` | K4 (K3 via the aggregate) | remove K4 → fails |
| RAUTH-04 | a **single assignment ended** | **fixture** `UPDATE` — no command exists | K2 | remove K2 → fails |
| RAUTH-05 | **responsibility** demoted and promoted to another counselor | **fixture** two `UPDATE`s — no command exists | K2 | remove K2 → fails |
| RAUTH-06 | **student archived** (ends all assignments, archives the student) | existing `archive_student_enrollment` | K1 (and K2 through archive's ordering) | remove K1 → fails |
| RAUTH-07 | **transfer freeze**, and separately the permanent fence (ownership-specific expectations: DRC-OWN) | existing `freeze_student_for_transfer` / fence | K1 | remove K1 → `nofk` mode fails |
| RAUTH-08 | revocation commits **after** `establish_principal` but **before** the command, inside session A's one transaction | existing governance | all of K1–K4 plus the post-lock evaluation | evaluate **before** locking → fails |
| RAUTH-09 | two counselors: responsibility moves A → B while both append | fixture `UPDATE`s | K2 | remove K2 → both or neither accepted |
| RAUTH-10 | enrollment lifecycle command vs append (activation, archive, reactivation) | existing commands | K1 anchor (R-ORD-1a) | **[BLOCKED: X-05]** expectation per chosen option |
| RAUTH-11 | the command invoked under `REPEATABLE READ` and `SERIALIZABLE` | n/a | isolation guard | `READ COMMITTED` accepted; others **refused** |
| RAUTH-12 | **negative controls** for RAUTH-01..09: remove each of K1, K2, K3, K4 in turn, and swap "evaluate" before "lock" | n/a | all | the named test(s) above must fail; a control that still passes is invalid |
| RAUTH-13 | a revoker holds a conflicting lock indefinitely | any | `lock_timeout` | A fails **retryably** after the configured timeout and leaves no row, `event_seq` or key — **value: T-09, not chosen here** |
| RAUTH-14 | randomized interleavings of the RAUTH-01..09 operations with appends, including freeze, archive, the activation wrapper and governance | existing commands | whole order K0–K7 | **no `deadlock_detected` involving a G-16 transaction**; pre-existing interleavings between existing commands (OBS-1) are run separately as **measurements**, reported, and not asserted |

### 3.23 DRC-LCK — lock-order conformance (8)

| ID | Scenario | Expected | Source |
|---|---|---|---|
| LCK-01 | every locking statement in each G-16 function carries a `-- LOCK Kn` marker; markers are non-decreasing within each function body | pass | design §10.4 |
| LCK-02 | R-ORD-3: no function requests K1 or K2 after K3 or K4; and the non-G-16 function that holds K3/K4 (governance) requests none of K1, K2, K5–K7 (static check over its body) | pass | design §10.4 |
| LCK-03 | R-ORD-4: no G-16 function requests K1–K5 after K6 or K7 | pass | design §10.4 |
| LCK-04 | the isolation-level guard is the first statement of every command; in event commands the K0 advisory lock precedes every row lock, and the authority-evaluation statement follows the last authority lock (K4) | pass | design §8.3, §10.2 |
| LCK-05 | the ledger and definition guard triggers take **no** lock and refuse any insert lacking the transaction-scoped command marker (§10.7) | pass | design §10.7 |
| LCK-06 | **drift tripwire:** a pinned fingerprint of the observed lock sequences of `freeze_student_for_transfer`, `archive_student_enrollment`, `activate_student_enrollment` (wrapper) and `activate_student_enrollment_synthetic`, `reactivate_student_enrollment`, `apply_inbox_event_synthetic` and `append_workspace_governance_event`; a change in any of them fails the test and requires a recorded re-review of design §10.3 and §10.4 | pass | design §10.3 |
| LCK-07 | **activation-wrapper characterization:** `activate_student_enrollment()` takes `enrollments … FOR UPDATE` before any `students` lock, and `resolve_student_entitlement_period()` raises. The test also catalogs the EXECUTE set on the wrapper, which the roles bootstrap grants to `runtime` (pinned by WS-ROLE-11). It **fails** if the resolver stops raising while the wrapper still violates R-ORD-1b, or if the EXECUTE set changes without a recorded decision | **OPEN** line (characterization) plus a pass on the grant catalog | design §10.4.4, §30.3 (LE-3), §31 |
| LCK-08 | **OBS-1 measurement — reported, not asserted:** paired interleavings freeze × archive, freeze × `activate_student_enrollment_synthetic`, and archive × G-16 append; the number of `deadlock_detected` outcomes per pairing is recorded and reported to the Supervisor | measurement (no pass or fail) | design §10.4.3 (LE-1, LE-2), §10.5 |

### 3.24 DRC-OWN — ownership generation and transfer fencing (29)

Scenario labels S1..S5 are those of design §26.4. **Whenever current ownership cannot be proven the expected result is refuse, with no event row, no `event_seq` and no idempotency key.** Source and destination are two databases where the row says so. "Existing" means the behavior comes from the existing freeze or inbox drafts and is exercised here *through* a G-16 command.

| ID | Scenario | Expected | Source |
|---|---|---|---|
| OWN-01 | **S1** source student `frozen` at N: append progress by an otherwise authorized actor | refused | OG-A.4 |
| OWN-02 | **S1** source frozen: append correction | refused | OG-A.4 |
| OWN-03 | **S1** source **fenced** (the synthetic inbox applied N+1; the enrollment is `ended`): append progress and correction | refused | OG-A.3, OG-A.4 |
| OWN-04 | **S1** source fenced: counter create, revise, archive | refused | OG-A.4 |
| OWN-05 | **S1** production-like state: the freeze stays `frozen` after the Control Plane switch (simulated by the test) because the inbox gate refuses to apply events: append | refused, and the test records that the state is still `frozen`, **not** `fenced` | GAP-OG-3 |
| OWN-06 | **S2** delayed command: principal established and parameters prepared **before** the freeze commits; the freeze commits; the command then executes | refused — judged at execution time | OG-A |
| OWN-07 | **S2** delayed command arrives after cutover at a source that was **never frozen** and has not applied the switch event | expectation: refuse. The Workspace **cannot** produce that refusal today | **[BLOCKED: X-06]**; GAP-OG-1/2; no pass line |
| OWN-08 | **S3** destination: the student is not projected in this Workspace | refused (no counter can exist; creation is refused) | OG-A.2 |
| OWN-09 | **S3** destination: student projected, enrollment `requested` or `awaiting_consent` | refused under the X-05 fallback. **Must not be cited as the ownership proof** | **[BLOCKED: X-05]**; GAP-OG-5 |
| OWN-10 | **S3** destination: the inbox applied N+1 (projection advanced) but the enrollment is not yet `active` | refused under the fallback | **[BLOCKED: X-05]**; GAP-OG-5 |
| OWN-11 | **S3** destination: an inbox event at a generation above local + 1 | quarantined; G-16 writes remain refused; no projection advance | existing |
| OWN-12 | **S3** destination: an inbox event addressed to another Workspace | `rejected_not_addressed`; G-16 state unchanged | existing |
| OWN-13 | **S3** no enrollment in a non-terminal state (all `ended` or `archived`) | refused | OG-A.3 |
| OWN-14 | **S4** freeze vs append, `nofk` mode (the sensitive one), both orders | append-first: retained, and every event of the student has `recorded_at ≤ barrier_completed_at`; freeze-first: the writer is refused. Control: remove the barrier lock → fails | OG-A.4; existing race harness |
| OWN-15 | **S4** the same in `fk` mode (not evidence on its own: the foreign-key lock also blocks) | as OWN-14 | existing race harness |
| OWN-16 | **S4** freeze vs append **correction**, both orders | as OWN-14 | OG-A.4 |
| OWN-17 | **S4** freeze vs counter create / revise / archive, both orders | as OWN-14 | OG-A.4 |
| OWN-18 | **S4** a pre-switch **unfreeze**: G-16 writes are accepted again and a replay is returned | accepted | existing |
| OWN-19 | **S5** replay (same key, same payload) under `frozen` | refused; returns nothing | design §9.4 |
| OWN-20 | **S5** replay under `fenced` | refused; returns nothing | design §9.4 |
| OWN-21 | **S5** replay after a pre-switch unfreeze | returns the original event | design §9.4 |
| OWN-22 | **S5** a consumed principal-assertion nonce replayed through a G-16 command | refused | existing |
| OWN-23 | **S5** an assertion issued for Workspace A presented to Workspace B's database (two databases) | refused; no row written in B | existing |
| OWN-24 | **S5** the same idempotency key presented at the destination after an import | **no cross-Workspace replay detection is claimed**; no pass line | **[BLOCKED: X-07]**; GAP-OG-6 |
| OWN-25 | **S5** an inbox event replayed from an earlier generation | `ignored_stale`; G-16 state unchanged | existing |
| OWN-26 | **S5** `unfreeze_student_after_abort` **after** the switch has been observed locally (a fence recorded, or an applied higher-generation inbox event) | refused; G-16 writes remain refused | existing |
| OWN-GAP-01 | **OPEN line:** `unfreeze_student_after_abort` **succeeds** when the switch has not been observed locally (the production-like configuration) — asserted as the **current** behavior | OPEN, not PASS; the suite fails if this changes | GAP-OG-3(a) |
| OWN-GAP-02 | **OPEN line:** no function, view or policy consults `student_transfer_freezes` for **reads** (row-level security ignores freeze and fence state) | OPEN | GAP-OG-3(b) |
| OWN-GAP-03 | **OPEN line:** no write command in any draft compares a caller-supplied generation in the barrier; the bodies of `assert_student_not_frozen` and `student_write_barrier` contain no reference to `ownership_generation`; no G-16 command has a generation parameter | OPEN | GAP-OG-1 |

**Planned IDs:** SCH 14 · UNT 8 · PLT 11 · AUT 26 · LED 12 · IDM 14 · NUM 12 · TIM 14 · CFG 8 · TZ 12 · NEG 10 · COR 14 · ARC 10 · AGG 10 · RACE 14 · ISO 15 · FRZ 6 · PRV 10 · RET 4 · REG 10 · PRD 14 · RAUTH 14 · LCK 8 · OWN 32 · OWN-GAP 3 · AZR 28 · LEK 17 · PVL 13 · RDF 20 · TLM 14 = **397** unique IDs (revision 1: 226; revision 2: 268; revision 3: 299; revision 4 adds 98). RAUTH-01..09 and the DRC-AZR race rows each run several executions (commands × the four commit orders), so the executed assertion count will exceed the ID count. These are planning IDs; **none is written, executed, passed or failed** (ledger 3.33).

## 3.25 Relationship to WS-AUTHZ-RACE-01

By Supervisor decision the finding **WS-AUTHZ-RACE-01** now covers six paths (design §29). Its regression tests are specified in **DRC-AZR** and **are counted** in this plan; the ledger (3.33) shows them as a separate line so that they can be read apart from the G-16 tests. G-16 does not change or fix any of the six paths, and passing DRC-AZR would close nothing by itself: the finding stays open until closure evidence exists in the register.

### 3.26 DRC-AZR — authorization-race family WS-AUTHZ-RACE-01 (28)

Revokers: membership suspension, membership termination, counselor-role revocation (existing governance events), assignment end and responsibility change (**fixtures**: no command exists), student archive. The four orders are those of §3.22. Paths AZ-1..AZ-6 are those of design §29. "Characterization" rows assert the **current** defect as an OPEN line; they must flip to refusals after the remediation.

| ID | Prerequisites | Scenario | Expected | Status |
|---|---|---|---|---|
| AZR-01 | Q0 Q1 Q4 | **AZ-1** `guard_plan_item_status_event`, characterization: a membership suspension (the existing governance event) commits between the guard's authority read and the writer's `COMMIT` | today the status event **commits**, attributed to the suspended counselor — asserted as the **current behavior** (demonstrates the finding) | OPEN-LINE |
| AZR-02 | Q0 Q1 Q3 Q4 | AZ-1 after remediation: each revoker (suspension, termination, role revocation, assignment end by fixture, responsibility change by fixture, student archive) × both actor kinds × the four orders (A-commit, A-rollback, R-commit, R-rollback) | the event is retained only if the append serialized first; R-commit: refused, no row, no sequence number | SPECIFIED |
| AZR-03 | Q3 Q4 Q5 | AZ-1 negative controls: remove each of K1..K4 in turn; evaluate before locking | the AZR-02 test named for that lock fails every time; a control that still passes is invalid | SPECIFIED |
| AZR-04 | Q3 Q4 | AZ-1 lock order: annotated order K1 < K2 < K3 < K4 and randomized interleavings against publication, freeze, archive, governance and G-16 | no `deadlock_detected` involving the guard in the declared runs (T-12); the order trace is recorded; zero is evidence for those runs only | SPECIFIED |
| AZR-05 | Q0 Q1 Q4 | **AZ-2** `guard_plan_item`, characterization: a membership suspension commits between the read and the writer's `COMMIT` | today the item **commits** under a suspended author — asserted as the current behavior | OPEN-LINE |
| AZR-06 | Q0 Q1 Q3 Q4 | AZ-2 after remediation: each revoker × the four orders, **plus** a plan-version publication racing the item insert | retained only if serialized first; publication outcomes unchanged from the existing publish-race tests | SPECIFIED |
| AZR-07 | Q3 Q4 Q5 | AZ-2 negative controls | as AZR-03 | SPECIFIED |
| AZR-08 | Q3 Q4 | AZ-2 lock order P < K1 < K2 < K3 < K4 and interleavings against publication | no `deadlock_detected` involving the guard; order trace recorded | SPECIFIED |
| AZR-09 | Q0 Q2 Q4 | **AZ-3** `reactivate_student_enrollment`, characterization: the proposed counselor's `counselor` role is revoked between the check and the commit | today the reactivation **creates a responsible assignment** for the member who lost the role — asserted as the current behavior | OPEN-LINE |
| AZR-10 | Q0 Q2 Q3 Q4 | AZ-3 after remediation: revokers (actor suspension, actor termination, counselor suspension, counselor termination, counselor role revocation) × four orders | commits only if it serialized first; otherwise refused with no log row, no enrollment and no assignment | SPECIFIED |
| AZR-11 | Q3 Q4 Q5 | AZ-3 negative controls: remove the actor lock, the counselor lock, the role lock; evaluate before locking | the named AZR-10 test fails each time | SPECIFIED |
| AZR-12 | Q3 Q4 | AZ-3 lock order S, then memberships in ascending id, then role, then entitlement; the two membership rows taken in id order including the equal-id case | no deadlock against governance, archive, freeze in the declared runs | SPECIFIED |
| AZR-13 | Q0 Q2 Q4 | **AZ-4** `archive_student_enrollment`, characterization: the actor is suspended after the check | today the archive **commits** audited under a suspended actor — asserted as the current behavior | OPEN-LINE |
| AZR-14 | Q0 Q2 Q3 Q4 | AZ-4 after remediation: revokers (actor suspension, actor termination) × four orders | commits only if serialized first; otherwise refused with no log row, no ledger or capacity change | SPECIFIED |
| AZR-15 | Q3 Q4 Q5 | AZ-4 negative controls | the named AZR-14 test fails | SPECIFIED |
| AZR-16 | Q3 Q4 | AZ-4 lock order S, E, actor membership, entitlement, wallet, capacity | no deadlock in the declared runs; order trace shows the student before the enrollment (also DRC-LEK-07) | SPECIFIED |
| AZR-17 | Q0 Q2 Q4 | **AZ-5** `activate_student_enrollment_synthetic`, characterization: the responsible assignment is ended (fixture) after the count | today the activation **commits**, consumes credit and activates an enrollment with no responsible counselor — asserted as the current behavior | OPEN-LINE |
| AZR-18 | Q0 Q2 Q3 Q4 | AZ-5 after remediation: revokers (actor suspension, actor termination, assignment end, responsibility change) × four orders | commits only if serialized first; otherwise refused with no credit, entitlement or capacity change | SPECIFIED |
| AZR-19 | Q3 Q4 Q5 | AZ-5 negative controls | the named AZR-18 test fails | SPECIFIED |
| AZR-20 | Q3 Q4 | AZ-5 lock order S, E, assignments ascending, actor membership, wallet, capacity | no deadlock in the declared runs; archive and activation of one enrollment serialize first | SPECIFIED |
| AZR-21 | Q0 Q2 Q4 | **AZ-6** `append_workspace_governance_event`, characterization: another governance event suspends the **actor** between the check and the commit | today the event is **recorded under a non-active actor** — asserted as the current behavior | OPEN-LINE |
| AZR-22 | Q0 Q2 Q3 Q4 | AZ-6 after remediation: actor suspension and termination × four orders | the event exists only if it serialized first; otherwise refused, no event row | SPECIFIED |
| AZR-23 | Q3 Q4 Q5 | AZ-6 negative controls | the named AZR-22 test fails | SPECIFIED |
| AZR-24 | Q0 Q2 Q3 Q4 Q5 | AZ-6 **crossed pair**: event A (actor X, target Y) against event B (actor Y, target X); also the actor-equals-target case | with ascending-id locking: no deadlock; with naive actor-then-target locking the test **must demonstrate** the deadlock (sensitivity control); the equal-id case takes one exclusive lock | SPECIFIED |
| AZR-25 | Q0 Q1 Q3 Q4 | the shared helper in both plan guards: item-first and publisher-first publication races (the existing harness) | no deadlock; outcomes identical to the existing publish-race tests | SPECIFIED |
| AZR-26 | Q0 Q3 Q4 | **membership suspension** across every applicable path (AZ-1..AZ-6 and G-16) × four orders | every path retains the write only if it serialized first; none commits after the suspension | SPECIFIED |
| AZR-27 | Q0 Q3 Q4 | **role revocation** across AZ-1, AZ-2, AZ-3 and G-16 × four orders | as AZR-26 | SPECIFIED |
| AZR-28 | Q0 Q3 Q4 | **assignment termination** (by fixture and by the archive command) across AZ-1, AZ-2, AZ-5 and G-16 × four orders | as AZR-26 | SPECIFIED |

### 3.27 DRC-LEK — lock-order defects LE-1..LE-3, deadlock handling (17)

| ID | Prerequisites | Scenario | Expected | Status |
|---|---|---|---|---|
| LEK-01 | Q0 Q7 | **LE-1** characterization: `archive_student_enrollment` locks `enrollments` and `students` with one `FOR UPDATE OF e, s` statement | asserted as the current text of the function; fails if the statement changes without updating design §30.1 | OPEN-LINE |
| LEK-02 | Q0 Q7 | **LE-2** characterization: `activate_student_enrollment_synthetic` uses the same single statement | as LEK-01 for design §30.2 | OPEN-LINE |
| LEK-03 | Q0 Q2 Q4 | freeze × archive, both start orders: record the number of `deadlock_detected` outcomes, the run count, the seed, the PostgreSQL version and the lock trace | reported to the Supervisor; no pass or fail; the run count is T-12 | MEASUREMENT |
| LEK-04 | Q0 Q2 Q4 | freeze × synthetic activation, both start orders | as LEK-03 | MEASUREMENT |
| LEK-05 | Q0 Q3 Q4 | archive × a G-16 append for the same student (needs the G-16 synthetic commands) | no cycle; the append waits, then validates | SPECIFIED |
| LEK-06 | Q0 Q1 Q4 | archive × a plan-item status event for the same student | as LEK-03 | MEASUREMENT |
| LEK-07 | Q3 Q4 Q5 | **LE-1 after correction:** `students` is locked before `enrollments` in two separate statements; the replay lookup is repeated after the locks | the recorded lock trace shows the student before the enrollment in **every** run; with the pre-remediation statement restored the paired test **demonstrates the inversion at least once**, otherwise the harness is void | SPECIFIED |
| LEK-08 | Q3 Q4 Q5 | **LE-2 after correction:** the same | as LEK-07 | SPECIFIED |
| LEK-09 | Q0 Q2 Q4 | a forced `40P01` during archive and during synthetic activation (the existing code and a freeze provide the forcing fixture) | no ledger, entitlement, capacity, log or audit row remains; state unchanged | RUNNABLE-NOW |
| LEK-10 | Q0 Q2 Q3 Q4 | bounded retry: the caller restarts the **whole transaction** with the same key, re-establishes the principal, and stops at the cap | no retry beyond the cap; no success reported after exhaustion | BLOCKED: T-10 and T-11 are unset and no service layer exists |
| LEK-11 | Q0 Q2 Q4 | idempotency after a deadlock abort: the same key retried | exactly one reversal, one capacity delta and one audit row | RUNNABLE-NOW |
| LEK-12 | Q0 Q2 Q3 Q4 | two concurrent identical requests (same key) for archive, and for synthetic activation | after correction the second returns the first's result; **today** the second raises "only active" — characterized | SPECIFIED |
| LEK-13 | Q0 Q2 | **LE-3** characterization: the wrapper takes `enrollments … FOR UPDATE` before any `students` lock and the resolver raises | asserted as the current behavior | OPEN-LINE |
| LEK-14 | Q0 Q7 | **LE-3** privilege characterization: `runtime` and `runtime_login` hold EXECUTE on the wrapper (pinned by WS-ROLE-11) and no other role does | asserted as the current privilege set; stays open until `WS-PRIV-CONTAIN-01` is decided | OPEN-LINE |
| LEK-15 | Q3 Q4 Q5 and a test-only resolver stub in the disposable database | **LE-3 after correction:** with the resolver stubbed to return, the wrapper takes the student before the enrollment, or no enrollment lock before the inner function | fails if an enrollment lock precedes a student lock in the trace | SPECIFIED |
| LEK-16 | Q0 Q2 | the wrapper called as `runtime` with arbitrary enrollment ids, including another student's | no lock survives the call; a concurrent freeze is delayed only for the duration of the call; no persistent change | RUNNABLE-NOW |
| LEK-17 | Q0 Q2 and the resolver stub | the wrapper's call to the synthetic function, which the bootstrap revokes from `function_owner` | characterizes whether the call is refused for lack of privilege; confirms or refutes PRIV-F4 | OPEN-LINE |

### 3.28 DRC-PVL — privilege catalog and negative privilege tests (13)

| ID | Prerequisites | Scenario | Expected | Status |
|---|---|---|---|---|
| PVL-01 | Q0 Q7 | the EXECUTE set of the eleven functions in design §31.2 (via `aclexplode`, including PUBLIC, grantors and grant options) | equals the documented matrix exactly | RUNNABLE-NOW |
| PVL-02 | Q0 Q7 | inheritance: `runtime_login` is a member of `runtime` with INHERIT; `worker_login` of `worker`; `has_function_privilege` for each login role | the inherited EXECUTE on the wrapper, archive and reactivation (runtime) and on `apply_inbox_event` (worker) is exactly as documented | RUNNABLE-NOW |
| PVL-03 | Q0 Q7 | the transitive membership closure (`pg_has_role` and `pg_auth_members`) reaching archive, reactivation and the wrapper | only the runtime family and superusers | RUNNABLE-NOW |
| PVL-04 | Q0 Q7 | PUBLIC EXECUTE on archive, reactivation, wrapper, synthetic activation, governance, freeze, inbox and every G-16 function | none | RUNNABLE-NOW |
| PVL-05 | Q0 Q7 | the NOLOGIN privileged roles (`synth_exec`, `transfer_ctl`, `governance_owner`, `freeze_owner`, `inbox_owner`, `synth_inbox`, `synth_plan_writer`, `plan_migrator`) | no members, no login path, not reachable from any application role | RUNNABLE-NOW |
| PVL-06 | Q0 Q7 | the owner of each definer function and `function_owner`'s table and column privileges | equal the documented matrix; no application role owns an object | RUNNABLE-NOW |
| PVL-07 | Q0 Q2 | negative: `runtime_login` attempts governance, freeze, unfreeze, synthetic activation, synthetic inbox, the resolver | each refused with SQLSTATE `42501` | RUNNABLE-NOW |
| PVL-08 | Q0 Q2 | negative: `worker_login` attempts archive, reactivation, the wrapper; and calls `apply_inbox_event` | the first three refused (`42501`); the last raises `feature_not_supported` (documented) | RUNNABLE-NOW |
| PVL-09 | Q0 Q2 | `runtime` calls archive and reactivation with an arbitrary `active` membership id, including a non-counselor member | accepted at the database boundary — asserted as the **current behavior**; evidence for `WS-PRIV-CONTAIN-01` | OPEN-LINE |
| PVL-10 | Q0 Q7 | the login roles' credentials (`rolpassword`) and the absence of any `pg_hba.conf` in the repository | `rolpassword` is NULL; production reachability stays **UNVERIFIED**; documented, no pass line | OPEN-LINE |
| PVL-11 | Q0 Q7 | default privileges: a new function in `public` is not executable by PUBLIC | holds (SEC-07 extension) | RUNNABLE-NOW |
| PVL-12 | Q0 Q7 | the proposed G-16 objects | no application role holds EXECUTE or DML; the synthetic writer only (cross-reference DRC-PRV, DRC-OWN-31) | SPECIFIED |
| PVL-13 | Q0 Q7 | the existing WS-ROLE and SEC tests on the loaded drafts | unchanged and green | RUNNABLE-NOW |

### 3.29 DRC-RDF — Read Fencing (20)

Surfaces RF-01..RF-16 are those of design §33. Most rows are **BLOCKED**: no read-surface implementation exists and the contract (X-08) and the mechanism (X-06) are open. **No blocked row has a pass criterion.**

| ID | Prerequisites | Scenario | Expected | Status |
|---|---|---|---|---|
| RDF-01 | Q0 Q2 | **RF-01** a counselor and the `runtime` role read a **fenced** student's enrollment and plan rows under RLS | the read **succeeds** today — asserted as the current behavior (the same measurement as DRC-OWN-GAP-02) | OPEN-LINE |
| RDF-02 | Q6 Q8 Q9 | **RF-01** direct reads: source after cutover; destination before activation | denied in both | BLOCKED: X-08, X-06 |
| RDF-03 | Q6 Q9 | **RF-02** plans and DailyRoutine history, including G-16 counters, events, versions and totals | denied as RDF-02 | BLOCKED: X-08, X-06 |
| RDF-04 | Q6 Q9 | **RF-03** dashboards and reports: generation for a fenced student; re-service of a report generated before the switch | refused; no re-service from the stale source | BLOCKED: X-08 |
| RDF-05 | Q6 Q9 | **RF-04** search and filtering: counts, facets and existence for fenced or non-owned students | no disclosure | BLOCKED: X-08 |
| RDF-06 | Q6 Q9 | **RF-05** exports: request and file generation for a fenced student; during a freeze | refused after the switch; the during-freeze behavior is **undecided** | BLOCKED: X-08 |
| RDF-07 | Q6 Q9 | **RF-06** private files: metadata and object access for a fenced student | denied after the switch | BLOCKED: X-08 |
| RDF-08 | Q6 Q9 | **RF-07** signed URLs: minting without proof; the behavior of an already-issued URL | no URL minted at a stale source; an issued URL is **not assumed revocable** and is limited only by its TTL; the provider's semantics are unverified | BLOCKED: X-08, T-14 |
| RDF-09 | Q6 Q9 | **RF-08** caches: a cached entry for a fenced or non-owned student | not served; the freshness bound is respected | BLOCKED: X-08, X-06, T-13 |
| RDF-10 | Q6 Q9 | **RF-09** materialized projections and stored totals: a snapshot older than the freeze | not served after the switch; a refresh requires proof | BLOCKED: X-08 |
| RDF-11 | Q6 Q9 | **RF-10** background jobs: a job for a frozen or fenced student; an in-flight job at its next batch | does not start; stops at the next batch | BLOCKED: X-08 |
| RDF-12 | Q6 Q9 | **RF-11** notification delivery: a notification queued before the freeze or the switch | not delivered after it (re-check at delivery, PS-8) | BLOCKED: X-08, PS-8 |
| RDF-13 | Q0 Q2 | **RF-12** inbox and replay responses: the outcome of a stale, duplicate or future event | carries identifiers only, no student data (cross-reference DRC-OWN-19, -20) | RUNNABLE-NOW |
| RDF-14 | Q6 Q9 | **RF-13** historical and archived records after a transfer | per the approved rule | BLOCKED: X-08 (Product Owner) |
| RDF-15 | Q6 Q8 | **RF-14** source Workspace reads after cutover with the destination projection delayed | denied; no fallback | BLOCKED: X-08, X-06 |
| RDF-16 | Q8 Q9 | **RF-15** destination reads before activation; staging access by users, counselors, parents, exports, notifications | denied; staging inaccessible (staging is not implemented) | BLOCKED: X-08 |
| RDF-17 | Q6 | **RF-16** the Control Plane unavailable or inconsistent | reads denied; no fallback to the local projection or the source | BLOCKED: X-06 |
| RDF-18 | Q6 | **RF-16** a stale or delayed projection beyond the freshness bound | reads denied | BLOCKED: X-06, T-13 |
| RDF-19 | Q6 Q9 | audit of protected reads, allowed and denied | an entry with identifiers, the decision and the proof reference, and **no payload data** | BLOCKED: X-08 |
| RDF-20 | Q0 Q7 | inventory of every `SECURITY DEFINER` function and view that reads student data, and of every role with `SELECT` on student-scoped tables | recorded as the list of read paths that need a fence; no pass line; RLS is shown not to bind definer reads | RUNNABLE-NOW |

### 3.30 DRC-TLM — transfer lifecycle and unfreeze proof (14)

States are those of design §34. X-07 stays open; G-16 transfer behavior is fail-closed and unimplemented.

| ID | Prerequisites | Scenario | Expected | Status |
|---|---|---|---|---|
| TLM-01 | Q0 Q2 | freeze is idempotent for the same case and token; a different token is rejected | as stated | RUNNABLE-NOW |
| TLM-02 | Q0 Q2 | freeze with a caller-supplied generation different from the local maximum | rejected | RUNNABLE-NOW |
| TLM-03 | Q0 Q2 | unfreeze with a wrong token or case | refused | RUNNABLE-NOW |
| TLM-04 | Q0 Q2 Q6 | **unfreeze without a valid abort proof:** no authenticated abort command for the same case and token, **or** no Control Plane confirmation that the case is still pre-switch | refused; **today** the Workspace draft accepts it without the confirmation (DRC-OWN-GAP-01) | BLOCKED: X-06 and the transfer owner's decision |
| TLM-05 | Q0 Q7 | no command exists that cancels, rolls back or reverses a fence after the switch | catalog shows none | RUNNABLE-NOW |
| TLM-06 | Q0 Q2 | the inbox accepts exactly N+1, ignores a stale event, quarantines a future one | as stated | RUNNABLE-NOW |
| TLM-07 | Q0 Q2 | a duplicate event, by event id and generation | deduplicated | RUNNABLE-NOW |
| TLM-08 | Q0 Q2 Q8 | a delayed inbox event arriving after the destination activation | ignored as stale; no state change | RUNNABLE-NOW |
| TLM-09 | Q0 Q2 | an impossible future generation | quarantined **and an alert raised** | BLOCKED: alerting contract and thresholds not defined (recovery §9) |
| TLM-10 | Q8 | the states requested, approvals pending, approved, preflight ok | source normal, destination none | BLOCKED: the workflow engine is not implemented |
| TLM-11 | Q0 | contract ambiguity CA-1: the contracts state both freeze-before-staging and staging-before-freeze | recorded as an open documentation finding; no pass | OPEN-LINE |
| TLM-12 | Q8 | the crash-matrix rows: before freeze, during freeze, before the switch, during the switch, after the switch before outbox delivery, after activation with the source writable | per the workflow contract | BLOCKED: dispatcher and recovery are not implemented |
| TLM-13 | Q8 | manual intervention keeps the owner: the source pre-switch, the destination post-switch | as stated | BLOCKED: Control Plane and operations not implemented |
| TLM-14 | Q0 Q2 | source cleanup: the destructive disposition gate | refuses (no approved retention policy, Q-020) | RUNNABLE-NOW |

### 3.31 DRC-OWN additions (6)

| ID | Prerequisites | Scenario | Expected | Status |
|---|---|---|---|---|
| OWN-27 | Q6 | an ownership proof that is unavailable (the stub returns UNAVAILABLE) | refuse; no event, `event_seq` or key | BLOCKED: X-06 |
| OWN-28 | Q6 | a proof older than the freshness bound | refuse | BLOCKED: X-06, T-13 |
| OWN-29 | Q6 | a proof that names another owner or another generation | refuse | BLOCKED: X-06 |
| OWN-30 | Q0 Q2 | `reactivate_student_enrollment` inserts an enrollment at a **caller-supplied** generation without comparing it to an existing one (GAP-OG-8) | accepted today — asserted as the current behavior | OPEN-LINE |
| OWN-31 | Q0 Q7 | gate policy P-D: outside the synthetic harness no role can execute a G-16 command; the default is fail-closed | catalog shows only the synthetic writer | SPECIFIED |
| OWN-32 | Q6 | gate policy P-D: a production-mode bootstrap refuses to enable G-16 runtime without an approved and implemented P-A or P-B | refuses | BLOCKED: X-06 |

### 3.33 Test status ledger (kept separate on purpose)

| Count | Value | Meaning |
|---|---|---|
| **Planned** (unique IDs in this plan) | **397** | specified in this document |
| of which added in revision 4 | 98 | DRC-AZR 28, DRC-LEK 17, DRC-PVL 13, DRC-RDF 20, DRC-TLM 14, DRC-OWN-27..32 6 |
| of which the WS-AUTHZ-RACE-01 family (DRC-AZR) | 28 | listed apart so they can be read separately from the G-16 tests |
| **Written** (a test script exists) | **0** | no test has been written |
| **Executed** | **0** | nothing has been run |
| **Passed** | **0** | no pass is claimed |
| **Failed** | **0** | no failure is claimed |
| **Blocked** (an unresolved decision, parameter or missing implementation named in the row) | **65** | no pass criterion exists for these |
| of which blocked among the revision 4 additions | 27 | |
| Status tokens among the revision 4 additions | BLOCKED 27, MEASUREMENT 3, OPEN-LINE 16, RUNNABLE-NOW 23, SPECIFIED 29 | `OPEN-LINE` rows are never passes |

A planned ID is not a test result. Existing CI evidence for the drafts is **not** counted here, and no CI run for the final commit is claimed (design §35).

## 4. API-phase contract tests (not Phase 2)

When an API exists (G-27): schema validation; decimals only as strings; RFC 3339 with offset; idempotency-key header semantics; uniform 404 for missing/foreign/unauthorized objects; no raw database error text; rate limiting on event commands; no identity in any request body. These are **not** counted above and carry no evidence now.

## 5. Coverage matrix — approved rules

| Rule | Groups |
|---|---|
| A-01 | SCH |
| A-02, A-03, N-02 | UNT, PLT |
| A-04, A-05, N-03 | AUT |
| A-06, A-07, N-04, N-05 | COR, LED, SCH |
| A-08, N-07 | LED, AGG |
| A-09, N-06 | IDM, RACE |
| A-10, N-09 | NEG |
| A-11, N-10 | ARC |
| A-12, N-08 | RACE |
| A-13, A-14, A-15, A-16, A-19, A-20, N-11, N-13, N-14 | TIM, CFG |
| A-17, A-18, N-12 | TZ |
| N-01 | SCH, ISO |
| N-15 | AGG, REG |
| Saga contract invariants 3, 5, 9, 10 (not PO rules) | OWN |
| R-ORD-1a/1b, LE-1..LE-3 | LCK, LEK |
| Supervisor decisions, revision 4: six-path family | AZR |
| privilege containment | PVL |
| Read Fencing | RDF |
| transfer lifecycle | TLM, OWN-27..32 |

## 6. Decision-dependent tests

Every **[BLOCKED]** row must be resolved before implementation review. For each, the expected result under every candidate option is given in `G16_UNRESOLVED_DECISIONS.md`; the test is written against the **PO-chosen** option only, and REG-09 verifies none remains a placeholder. No test is allowed to encode a guessed option.

Revision 2 adds two blocked groups of expectations that depend on **X-05**: PRD-11, PRD-12 and RAUTH-10. Their fallback expectation (E-B: deny) is stated, but a test is not to be written against it as if approved.

Revision 3 adds blocked expectations for **X-06** (OWN-07), **X-05** (OWN-09, OWN-10) and **X-07** (OWN-24). OWN-07 and OWN-24 can carry **no pass line** until those decisions exist.

Revision 4 adds blocked expectations for **X-08** (most of DRC-RDF), **X-06** (OWN-27..29, OWN-32, RDF-17, RDF-18, TLM-04), unset parameters (**T-10, T-11, T-13, T-14**) and unimplemented components (alerting, workflow engine, dispatcher, Control Plane operations). **None has an invented pass criterion.**

## 7. Acceptance criteria for G-16 (all required)

1. Every non-blocked test passes locally and in GitHub Actions at the **exact reviewed head**, run id recorded.
2. Every guard has a recorded negative control (REG-10).
3. All **[BLOCKED]** tests resolved against PO decisions (REG-09).
4. Tenant, actor, constraint, idempotency, concurrency, timezone/configuration and lifecycle suites pass.
5. Independent Supervisor review recorded; PO gate decision recorded.

## 8. What this plan does not claim

No test exists or has run. This plan does not approve G-16, Phase 2, Phase 3, a production write path, a production key or real-data use. D-014 remains in force.

**Final status: READY FOR ANOTHER INDEPENDENT SUPERVISOR REVIEW — NOT APPROVED.** No test has been written or run, and no CI run is claimed. Revision 4 is documentation only.
