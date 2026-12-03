#!/usr/bin/env bash
# WS-AUTHZ-RACE-01 — deterministic two-session races for assignment, membership-role and membership revocation.
# K1 Student -> K2 Assignment -> K3 Membership -> K4 MembershipRole. Synthetic only (D-014).
set -u
DB="$1"; KEY="$2"
if [ -z "$DB" ] || [ -z "$KEY" ]; then echo "usage: $0 <database> <workspace-key>"; exit 2; fi
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
WR="ws_"$KEY"_synth_plan_writer"
STU="e9300000-0000-0000-0000-000000000001"
MEM="b9300000-0000-0000-0000-000000000001"
ENR="a9300000-0000-0000-0000-000000000001"
ASN="c9300000-0000-0000-0000-000000000001"
ITEM1="d9300000-0000-0000-0000-000000000001"
ITEM2="d9300000-0000-0000-0000-000000000002"
ITEM3="d9300000-0000-0000-0000-000000000003"
ITEM4="d9300000-0000-0000-0000-000000000004"

psql -X -v ON_ERROR_STOP=1 -q -d "$DB" <<SQL || { echo "FAIL WS-AUTHZ-RACE fixture setup"; exit 2; }
SET app.workspace_key='$KEY';
INSERT INTO workspace_profile(singleton,workspace_id,workspace_type,timezone_name)
VALUES(true,'a9300000-0000-0000-0000-000000000099','organization','Asia/Tehran');
INSERT INTO workspace_memberships(membership_id,platform_user_id,status)
VALUES ('$MEM','b9300000-0000-0000-0000-000000000099','active');
INSERT INTO membership_roles(membership_id,role_key) VALUES ('$MEM','counselor');
INSERT INTO students(student_id,platform_student_id,display_name,grade_key,lifecycle_state)
VALUES ('$STU',gen_random_uuid(),'Authorization race student','grade_10','active');
INSERT INTO enrollments(enrollment_id,student_id,ownership_generation,state)
VALUES ('$ENR','$STU',1,'requested');
INSERT INTO counselor_assignments(assignment_id,enrollment_id,counselor_membership_id,is_responsible,state,accepted_at)
VALUES ('$ASN','$ENR','$MEM',true,'active',clock_timestamp());
INSERT INTO subjects(subject_id,subject_key,title,grade_key,source_kind,status)
VALUES ('e9300000-0000-0000-0000-000000000002','authz-race-subject','Authz race','grade_10','workspace_custom','active');
INSERT INTO chapters(chapter_id,subject_id,title,order_no)
VALUES ('f9300000-0000-0000-0000-000000000001','e9300000-0000-0000-0000-000000000002','Chapter',1);
INSERT INTO topics(topic_id,chapter_id,title,order_no)
VALUES ('a9310000-0000-0000-0000-000000000001','f9300000-0000-0000-0000-000000000001','Topic',1);
INSERT INTO student_plans(plan_id,student_id)
VALUES ('a9320000-0000-0000-0000-000000000001','$STU');
INSERT INTO student_plan_versions(plan_version_id,plan_id,version_no,input_snapshot,rule_version,plan_content,status,created_by_membership_id)
VALUES ('a9330000-0000-0000-0000-000000000001','a9320000-0000-0000-0000-000000000001',1,'{}','race-v1','{}','draft','$MEM');
CREATE TABLE pln_authz_signal(name text PRIMARY KEY);
GRANT SELECT,INSERT ON pln_authz_signal TO PUBLIC;
INSERT INTO plan_item_transition_rules(actor_kind,from_status,to_status)
VALUES ('membership','planned','cancelled');
SQL
psql -X -v ON_ERROR_STOP=1 -q -v workspace_key="$KEY" -d "$DB" -f "$(dirname "$0")/workspace_principal_test_harness.sql" >/dev/null || { echo "FAIL WS-AUTHZ-RACE principal harness"; exit 2; }

psql -X -v ON_ERROR_STOP=1 -q -v workspace_key="$KEY" -d "$DB" <<SQL || { echo "FAIL WS-AUTHZ-RACE PlanItem fixture"; exit 2; }
SET app.workspace_key='$KEY';
SET SESSION AUTHORIZATION $WR;
BEGIN;
SELECT test_establish('counselor','$MEM');
INSERT INTO plan_items(plan_item_id,plan_version_id,plan_id,student_id,item_no,topic_id,planned_local_date,timezone_name,created_by_membership_id)
VALUES
 ('$ITEM1','a9330000-0000-0000-0000-000000000001','a9320000-0000-0000-0000-000000000001','$STU',1,'a9310000-0000-0000-0000-000000000001',current_date,'Asia/Tehran','$MEM'),
 ('$ITEM2','a9330000-0000-0000-0000-000000000001','a9320000-0000-0000-0000-000000000001','$STU',2,'a9310000-0000-0000-0000-000000000001',current_date,'Asia/Tehran','$MEM'),
 ('$ITEM3','a9330000-0000-0000-0000-000000000001','a9320000-0000-0000-0000-000000000001','$STU',3,'a9310000-0000-0000-0000-000000000001',current_date,'Asia/Tehran','$MEM'),
 ('$ITEM4','a9330000-0000-0000-0000-000000000001','a9320000-0000-0000-0000-000000000001','$STU',4,'a9310000-0000-0000-0000-000000000001',current_date,'Asia/Tehran','$MEM');
COMMIT;
RESET SESSION AUTHORIZATION;
SET app.workspace_key='$KEY';
UPDATE student_plan_versions SET status='published',published_at=clock_timestamp()
 WHERE plan_version_id='a9330000-0000-0000-0000-000000000001';
SQL

wait_for_query() {
  local sql="$1" label="$2"
  for _ in $(seq 1 400); do
    n="$(psql -X -tA -q -d "$DB" -c "$sql")"
    if [ -n "$n" ] && [ "$n" -ge 1 ]; then return 0; fi
    sleep 0.05
  done
  echo "FAIL WS-AUTHZ-RACE timed out waiting for $label"
  return 1
}
write_event() {
  local item="$1" app="$2" hold_signal="$3"
  cat <<SQL
SET app.workspace_key='$KEY';
SET application_name='$app';
SET SESSION AUTHORIZATION $WR;
BEGIN;
SELECT test_establish('counselor','$MEM');
INSERT INTO plan_item_status_events(event_id,plan_item_id,student_id,seq_no,from_status,to_status,reason_note,actor_kind,actor_membership_id)
VALUES (gen_random_uuid(),'$item','$STU',1,'planned','cancelled','synthetic authorization race','membership','$MEM');
DO \$\$ BEGIN
  FOR i IN 1..1200 LOOP
    EXIT WHEN EXISTS (SELECT 1 FROM public.pln_authz_signal WHERE name='$hold_signal');
    PERFORM pg_sleep(0.05);
  END LOOP;
END \$\$;
COMMIT;
SQL
}

# Scenario 1 — append-first: a valid event holds K1/K2/K3/K4; assignment revocation must wait.
write_event "$ITEM1" "authz-append-a" "append-go" >"$W/append-a.sql"
psql -X -v ON_ERROR_STOP=1 -q -d "$DB" -f "$W/append-a.sql" >"$W/append-a.log" 2>&1 & pa=$!
wait_for_query "SELECT count(*) FROM pg_stat_activity WHERE datname=current_database() AND application_name='authz-append-a' AND state='active' AND query LIKE '%append-go%'" "append-first authorization locks" || { cat "$W/append-a.log"; exit 2; }
psql -X -v ON_ERROR_STOP=1 -q -d "$DB" -c "SET application_name='authz-append-b'; UPDATE counselor_assignments SET state='ended',ended_at=clock_timestamp() WHERE assignment_id='$ASN'" >"$W/append-b.log" 2>&1 & pb=$!
wait_for_query "SELECT count(*) FROM pg_stat_activity WHERE datname=current_database() AND application_name='authz-append-b' AND wait_event_type='Lock' AND query ILIKE '%UPDATE counselor_assignments%'" "assignment revocation blocked behind append" || { cat "$W/append-b.log"; exit 2; }
psql -X -q -d "$DB" -c "INSERT INTO pln_authz_signal(name) VALUES('append-go')" >/dev/null
wait "$pa"; ea=$?; wait "$pb"; eb=$?
rows="$(psql -X -tA -q -d "$DB" -c "SELECT count(*) FROM plan_item_status_events WHERE plan_item_id='$ITEM1'")"
state="$(psql -X -tA -q -d "$DB" -c "SELECT state FROM counselor_assignments WHERE assignment_id='$ASN'")"
if [ "$ea" -eq 0 ] && [ "$eb" -eq 0 ] && [ "$rows" = "1" ] && [ "$state" = "ended" ]; then
  echo "PASS WS-AUTHZ-RACE-01 append-first: event committed before revocation; revoker waited"
else
  echo "FAIL WS-AUTHZ-RACE-01 append-first (A=$ea B=$eb rows=$rows state=$state)"
  cat "$W/append-a.log" "$W/append-b.log"; exit 1
fi

# Helper for revocation-first: revoker holds one K2/K3/K4 row, event append blocks, then must be denied.
run_revocation_first() {
  local label="$1" lock_sql="$2" revoke_sql="$3" item="$4"
  cat >"$W/$label-b.sql" <<SQL
SET application_name='$label-b';
BEGIN;
$lock_sql
DO \$\$ BEGIN
  FOR i IN 1..1200 LOOP
    EXIT WHEN EXISTS (SELECT 1 FROM public.pln_authz_signal WHERE name='$label-go');
    PERFORM pg_sleep(0.05);
  END LOOP;
END \$\$;
$revoke_sql
COMMIT;
SQL
  psql -X -v ON_ERROR_STOP=1 -q -d "$DB" -f "$W/$label-b.sql" >"$W/$label-b.log" 2>&1 & local pb=$!
  wait_for_query "SELECT count(*) FROM pg_stat_activity WHERE datname=current_database() AND application_name='$label-b' AND state='active' AND query LIKE '%$label-go%'" "$label revoker lock" || { cat "$W/$label-b.log"; return 2; }
  write_event "$item" "$label-a" "$label-unused-go" >"$W/$label-a.sql"
  psql -X -v ON_ERROR_STOP=1 -q -d "$DB" -f "$W/$label-a.sql" >"$W/$label-a.log" 2>&1 & local pa=$!
  wait_for_query "SELECT count(*) FROM pg_stat_activity WHERE datname=current_database() AND application_name='$label-a' AND wait_event_type='Lock' AND query ILIKE '%INSERT INTO plan_item_status_events%'" "$label event blocked behind revoker" || { cat "$W/$label-a.log"; return 2; }
  psql -X -q -d "$DB" -c "INSERT INTO pln_authz_signal(name) VALUES('$label-go')" >/dev/null
  wait "$pb"; local eb=$?; wait "$pa"; local ea=$?
  local rows
  rows="$(psql -X -tA -q -d "$DB" -c "SELECT count(*) FROM plan_item_status_events WHERE plan_item_id='$item'")"
  if [ "$eb" -eq 0 ] && [ "$ea" -ne 0 ] && [ "$rows" = "0" ] && grep -q "not the responsible counselor" "$W/$label-a.log"; then
    echo "PASS WS-AUTHZ-RACE $label: revocation committed first; event append was denied"
  else
    echo "FAIL WS-AUTHZ-RACE $label (A=$ea B=$eb rows=$rows)"
    cat "$W/$label-a.log" "$W/$label-b.log"; return 1
  fi
}

# Assignment state revocation blocks at K2.
psql -X -q -d "$DB" -c "UPDATE counselor_assignments SET state='active',ended_at=NULL WHERE assignment_id='$ASN'"
run_revocation_first "assignment" \
  "SELECT assignment_id FROM counselor_assignments WHERE assignment_id='$ASN' FOR UPDATE;" \
  "UPDATE counselor_assignments SET state='ended',ended_at=clock_timestamp() WHERE assignment_id='$ASN';" "$ITEM2" || exit 1
psql -X -q -d "$DB" -c "UPDATE counselor_assignments SET state='active',ended_at=NULL WHERE assignment_id='$ASN'"

# Role revocation blocks at K4.
run_revocation_first "role" \
  "SELECT membership_id FROM membership_roles WHERE membership_id='$MEM' AND role_key='counselor' FOR UPDATE;" \
  "DELETE FROM membership_roles WHERE membership_id='$MEM' AND role_key='counselor';" "$ITEM3" || exit 1
psql -X -q -d "$DB" -c "INSERT INTO membership_roles(membership_id,role_key) VALUES('$MEM','counselor')"

# Membership suspension blocks at K3.
run_revocation_first "membership" \
  "SELECT membership_id FROM workspace_memberships WHERE membership_id='$MEM' FOR UPDATE;" \
  "UPDATE workspace_memberships SET status='suspended' WHERE membership_id='$MEM';" "$ITEM4" || exit 1
psql -X -q -d "$DB" -c "UPDATE workspace_memberships SET status='active' WHERE membership_id='$MEM'"

echo "WORKSPACE PLAN AUTHORIZATION REVOCATION RACES COMPLETED"
