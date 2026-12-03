#!/usr/bin/env bash
# Two concurrent activation commands for one enrollment must yield one activation/debit/capacity event.
# Usage: bash workspace_activation_race.sh <fresh-db-name>
set -u
DB="${1:?database name required}"
W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT

psql -X -v ON_ERROR_STOP=1 -q -d "$DB" <<'SQL'
INSERT INTO workspace_profile(singleton,workspace_id,workspace_type)
VALUES(true,'a9100000-0000-0000-0000-000000000001','organization');
INSERT INTO workspace_memberships(membership_id,platform_user_id,status)
VALUES('b9100000-0000-0000-0000-000000000001','c9100000-0000-0000-0000-000000000001','active');
INSERT INTO membership_roles(membership_id,role_key)
VALUES('b9100000-0000-0000-0000-000000000001','counselor');
INSERT INTO students(student_id,platform_student_id,display_name,grade_key,lifecycle_state)
VALUES('e9100000-0000-0000-0000-000000000001','f9100000-0000-0000-0000-000000000001','Race Student','grade_10','active');
INSERT INTO enrollments(enrollment_id,student_id,ownership_generation,state)
VALUES('a9200000-0000-0000-0000-000000000001','e9100000-0000-0000-0000-000000000001',1,'requested');
INSERT INTO counselor_assignments(assignment_id,enrollment_id,counselor_membership_id,is_responsible,state,accepted_at)
VALUES('b9200000-0000-0000-0000-000000000001','a9200000-0000-0000-0000-000000000001','b9100000-0000-0000-0000-000000000001',true,'active',now());
-- Second student/enrollment is reserved for explicit LE-1/LE-2/LE-3 lock-order probes.
INSERT INTO students(student_id,platform_student_id,display_name,grade_key,lifecycle_state)
VALUES('e9100000-0000-0000-0000-000000000002','f9100000-0000-0000-0000-000000000002','Lock Order Student','grade_10','active');
INSERT INTO enrollments(enrollment_id,student_id,ownership_generation,state)
VALUES('a9200000-0000-0000-0000-000000000002','e9100000-0000-0000-0000-000000000002',1,'requested');
INSERT INTO counselor_assignments(assignment_id,enrollment_id,counselor_membership_id,is_responsible,state,accepted_at)
VALUES('b9200000-0000-0000-0000-000000000002','a9200000-0000-0000-0000-000000000002','b9100000-0000-0000-0000-000000000001',true,'active',now());
CREATE TABLE lock_order_signal(name text PRIMARY KEY);
GRANT SELECT,INSERT ON lock_order_signal TO PUBLIC;
INSERT INTO credit_wallets(wallet_id,unit_code)
VALUES('c9200000-0000-0000-0000-000000000001','CRD');
INSERT INTO credit_transactions(transaction_id,wallet_id,transaction_kind,amount,idempotency_key,reason)
VALUES('d9200000-0000-0000-0000-000000000001','c9200000-0000-0000-0000-000000000001','grant',10,'race-opening-grant','synthetic race opening balance');
INSERT INTO workspace_capacity_counters(dimension_key,current_value,max_value)
VALUES('active_students',0,2);
SQL
if [ "$?" -ne 0 ]; then echo "FAIL WS-ACT-RACE fixture setup"; exit 2; fi

cat > "$W/a.sql" <<'SQL'
BEGIN;
SELECT activate_student_enrollment_synthetic(
  'race-activation-a','a9200000-0000-0000-0000-000000000001',
  'c9200000-0000-0000-0000-000000000001',1,8,
  'b9100000-0000-0000-0000-000000000001','2099-01-01 00:00:00+00'::timestamptz);
SELECT pg_sleep(2);
COMMIT;
SQL

cat > "$W/b.sql" <<'SQL'
SELECT pg_sleep(0.4);
BEGIN;
SELECT activate_student_enrollment_synthetic(
  'race-activation-b','a9200000-0000-0000-0000-000000000001',
  'c9200000-0000-0000-0000-000000000001',1,8,
  'b9100000-0000-0000-0000-000000000001','2099-01-01 00:00:00+00'::timestamptz);
COMMIT;
SQL

psql -X -v ON_ERROR_STOP=1 -q -d "$DB" -f "$W/a.sql" >"$W/a.log" 2>&1 & pa=$!
psql -X -v ON_ERROR_STOP=1 -q -d "$DB" -f "$W/b.sql" >"$W/b.log" 2>&1 & pb=$!
wait "$pa"; ea=$?
wait "$pb"; eb=$?

state="$(psql -X -tA -d "$DB" -c "SELECT state FROM enrollments WHERE enrollment_id='a9200000-0000-0000-0000-000000000001'")"
balance="$(psql -X -tA -d "$DB" -c "SELECT COALESCE(sum(amount),0) FROM credit_transactions WHERE wallet_id='c9200000-0000-0000-0000-000000000001'")"
debits="$(psql -X -tA -d "$DB" -c "SELECT count(*) FROM credit_transactions WHERE wallet_id='c9200000-0000-0000-0000-000000000001' AND transaction_kind='activation_debit'")"
capacity="$(psql -X -tA -d "$DB" -c "SELECT current_value FROM workspace_capacity_counters WHERE dimension_key='active_students'")"
commands="$(psql -X -tA -d "$DB" -c "SELECT count(*) FROM activation_command_log")"
audits="$(psql -X -tA -d "$DB" -c "SELECT count(*) FROM audit_events WHERE event_type='student.activation'")"

echo "exit A=$ea B=$eb; enrollment=$state; balance=$balance; debits=$debits; capacity=$capacity; commands=$commands; audit events=$audits"
echo "B error: $(grep -m1 'ERROR:' "$W/b.log" | sed 's/.*ERROR:  //')"
if [ "$ea" -eq 0 ] && [ "$eb" -eq 3 ] && [ "$state" = "active" ] \
   && [ "$balance" = "2" ] && [ "$debits" = "1" ] \
   && [ "$capacity" = "1" ] && [ "$commands" = "1" ] && [ "$audits" = "1" ] \
   && grep -q 'cannot be activated' "$W/b.log"; then
  echo "PASS WS-ACT-RACE-01 exactly one activation/debit/capacity reservation"
else
  echo "FAIL WS-ACT-RACE-01"
  echo "--- session A ---"; cat "$W/a.log"
  echo "--- session B ---"; cat "$W/b.log"
  exit 1
fi

wait_for_query() {
  local sql="$1" label="$2"
  for _ in $(seq 1 400); do
    n="$(psql -X -tA -q -d "$DB" -c "$sql")"
    if [ -n "$n" ] && [ "$n" -ge 1 ]; then return 0; fi
    sleep 0.05
  done
  echo "FAIL WS-LIFECYCLE-LOCK timed out waiting for $label"
  return 1
}
hold_student() {
  local app="$1" student="$2" signal="$3"
  cat <<SQL
SET application_name='$app';
BEGIN;
SELECT student_id FROM students WHERE student_id='$student' FOR UPDATE;
DO \$\$ BEGIN
  FOR i IN 1..1200 LOOP
    EXIT WHEN EXISTS (SELECT 1 FROM lock_order_signal WHERE name='$signal');
    PERFORM pg_sleep(0.05);
  END LOOP;
END \$\$;
COMMIT;
SQL
}

# LE-2: activation must wait on Student before it can acquire Enrollment.
hold_student "le2-student-holder" "e9100000-0000-0000-0000-000000000002" "le2-go" >"$W/le2-a.sql"
psql -X -q -d "$DB" -f "$W/le2-a.sql" >"$W/le2-a.log" 2>&1 & pa=$!
wait_for_query "SELECT count(*) FROM pg_stat_activity WHERE application_name='le2-student-holder' AND query LIKE '%le2-go%'" "LE-2 student lock" || exit 2
cat >"$W/le2-b.sql" <<'SQL'
SET application_name='le2-activation';
BEGIN;
SELECT activate_student_enrollment_synthetic('le2-lock-order','a9200000-0000-0000-0000-000000000002',
  'c9200000-0000-0000-0000-000000000001',1,1,'b9100000-0000-0000-0000-000000000001',
  '2099-01-01 00:00:00+00'::timestamptz);
COMMIT;
SQL
psql -X -q -d "$DB" -f "$W/le2-b.sql" >"$W/le2-b.log" 2>&1 & pb=$!
wait_for_query "SELECT count(*) FROM pg_stat_activity WHERE application_name='le2-activation' AND wait_event_type='Lock' AND query ILIKE '%activate_student_enrollment_synthetic%'" "LE-2 activation blocked on Student" || exit 2
probe="$(psql -X -v ON_ERROR_STOP=1 -q -d "$DB" -c "BEGIN; SELECT enrollment_id FROM enrollments WHERE enrollment_id='a9200000-0000-0000-0000-000000000002' FOR NO KEY UPDATE NOWAIT; COMMIT;" >"$W/le2-probe.log" 2>&1)"
probe_exit=$?
psql -X -q -d "$DB" -c "INSERT INTO lock_order_signal(name) VALUES('le2-go')" >/dev/null
wait "$pa"; ea=$?; wait "$pb"; eb=$?
if [ "$probe_exit" -eq 0 ] && [ "$ea" -eq 0 ] && [ "$eb" -eq 0 ]    && [ "$(psql -X -tA -q -d "$DB" -c "SELECT state FROM enrollments WHERE enrollment_id='a9200000-0000-0000-0000-000000000002'")" = "active" ]; then
  echo "PASS LE-2 activation acquires Student before Enrollment"
else
  echo "FAIL LE-2 lock order (probe=$probe_exit A=$ea B=$eb)"
  cat "$W/le2-a.log" "$W/le2-b.log" "$W/le2-probe.log"; exit 1
fi

# LE-1: archive must also wait on Student before acquiring Enrollment.
hold_student "le1-student-holder" "e9100000-0000-0000-0000-000000000002" "le1-go" >"$W/le1-a.sql"
psql -X -q -d "$DB" -f "$W/le1-a.sql" >"$W/le1-a.log" 2>&1 & pa=$!
wait_for_query "SELECT count(*) FROM pg_stat_activity WHERE application_name='le1-student-holder' AND query LIKE '%le1-go%'" "LE-1 student lock" || exit 2
cat >"$W/le1-b.sql" <<'SQL'
SET application_name='le1-archive';
SELECT public.archive_student_enrollment('le1-lock-order'::text,
  'a9200000-0000-0000-0000-000000000002'::uuid,1::bigint,
  'b9100000-0000-0000-0000-000000000001'::uuid,'lock-order-test'::text);
SQL
psql -X -q -d "$DB" -f "$W/le1-b.sql" >"$W/le1-b.log" 2>&1 & pb=$!
wait_for_query "SELECT count(*) FROM pg_stat_activity WHERE application_name='le1-archive' AND wait_event_type='Lock' AND query ILIKE '%archive_student_enrollment%'" "LE-1 archive blocked on Student" || exit 2
probe_exit=0
psql -X -v ON_ERROR_STOP=1 -q -d "$DB" -c "BEGIN; SELECT enrollment_id FROM enrollments WHERE enrollment_id='a9200000-0000-0000-0000-000000000002' FOR NO KEY UPDATE NOWAIT; COMMIT;" >"$W/le1-probe.log" 2>&1 || probe_exit=$?
psql -X -q -d "$DB" -c "INSERT INTO lock_order_signal(name) VALUES('le1-go')" >/dev/null
wait "$pa"; ea=$?; wait "$pb"; eb=$?
if [ "$probe_exit" -eq 0 ] && [ "$ea" -eq 0 ] && [ "$eb" -eq 0 ]    && [ "$(psql -X -tA -q -d "$DB" -c "SELECT state FROM enrollments WHERE enrollment_id='a9200000-0000-0000-0000-000000000002'")" = "archived" ]; then
  echo "PASS LE-1 archive acquires Student before Enrollment"
else
  echo "FAIL LE-1 lock order (probe=$probe_exit A=$ea B=$eb)"
  cat "$W/le1-a.log" "$W/le1-b.log" "$W/le1-probe.log"; exit 1
fi

# LE-3: the production wrapper must not lock Enrollment before the unresolved entitlement resolver.
cat >"$W/le3-a.sql" <<'SQL'
SET application_name='le3-enrollment-holder';
BEGIN;
SELECT enrollment_id FROM enrollments WHERE enrollment_id='a9200000-0000-0000-0000-000000000002' FOR UPDATE;
DO $le3$ BEGIN
  FOR i IN 1..1200 LOOP
    EXIT WHEN EXISTS (SELECT 1 FROM lock_order_signal WHERE name='le3-go');
    PERFORM pg_sleep(0.05);
  END LOOP;
END $le3$;
COMMIT;
SQL
psql -X -v ON_ERROR_STOP=1 -q -d "$DB" -f "$W/le3-a.sql" >"$W/le3-a.log" 2>&1 & pa=$!
wait_for_query "SELECT count(*) FROM pg_stat_activity WHERE application_name='le3-enrollment-holder' AND query LIKE '%le3-go%'" "LE-3 enrollment lock" || exit 2
set +e
timeout 5s psql -X -v ON_ERROR_STOP=1 -q -d "$DB" -c "SELECT public.activate_student_enrollment('le3-wrapper'::text,'a9200000-0000-0000-0000-000000000002'::uuid,'c9200000-0000-0000-0000-000000000001'::uuid,1::bigint,1::bigint,'b9100000-0000-0000-0000-000000000001'::uuid)" >"$W/le3-b.log" 2>&1
wrapper_exit=$?
set -u
psql -X -q -d "$DB" -c "INSERT INTO lock_order_signal(name) VALUES('le3-go')" >/dev/null
wait "$pa"; ea=$?
if [ "$wrapper_exit" -eq 1 ] && [ "$ea" -eq 0 ] && grep -q 'no approved entitlement period source exists' "$W/le3-b.log"; then
  echo "PASS LE-3 wrapper reaches fail-closed resolver without pre-locking Enrollment"
else
  echo "FAIL LE-3 wrapper pre-lock (wrapper=$wrapper_exit A=$ea)"
  cat "$W/le3-a.log" "$W/le3-b.log"; exit 1
fi
echo "WORKSPACE LIFECYCLE LOCK-ORDER TESTS COMPLETED"
exit 0
