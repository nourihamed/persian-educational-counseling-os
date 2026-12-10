#!/usr/bin/env bash
# G15-M02 — deterministic two-session Review generation race.
#
# Positive mode proves the per-Series FOR UPDATE serializes concurrent calls using the SAME
# idempotency key and payload. The driver releases session A only after it observes session B
# blocked inside generate_review_for_offset().
#
# Negative-control mode removes the Series row lock from the function in an isolated disposable
# database. The test must detect that the second call cannot complete the same-key replay.
#
# Usage: bash workspace_review_generation_race.sh <fresh-db> <positive|nolock> <workspace-key>
set -euo pipefail
DB="${1:?database name required}"
MODE="${2:?positive or nolock required}"
KEY="${3:?workspace key required}"
if [[ "$MODE" != "positive" && "$MODE" != "nolock" ]]; then
  echo "FAIL G15-RACE invalid mode: $MODE"; exit 2
fi
W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT
SERIES='d9100000-0000-0000-0000-000000000002'
OFFSET=3
RT="$(psql -X -tA -q -d "$DB" -c "SELECT format('ws_%s_synth_domain_writer','$KEY')")"

if [[ "$MODE" == "nolock" ]]; then
  psql -X -v ON_ERROR_STOP=1 -q -d "$DB" <<'SQL'
DO $negative_control$
DECLARE v_def text;
BEGIN
  SELECT pg_get_functiondef('public.generate_review_for_offset(uuid,integer,text)'::regprocedure)
    INTO v_def;
  IF position(' FOR UPDATE;' IN v_def)=0 THEN
    RAISE EXCEPTION 'negative control could not locate the Series row lock';
  END IF;
  v_def := replace(v_def,' FOR UPDATE;',';');
  EXECUTE v_def;
  SELECT pg_get_functiondef('public.generate_review_for_offset(uuid,integer,text)'::regprocedure)
    INTO v_def;
  IF position(' FOR UPDATE;' IN v_def)>0 THEN
    RAISE EXCEPTION 'negative control failed to remove the Series row lock';
  END IF;
END;
$negative_control$;
SQL
  echo "NEGATIVE CONTROL: removed Series FOR UPDATE in this isolated database"
fi

psql -X -v ON_ERROR_STOP=1 -q -d "$DB" <<SQL
CREATE TABLE g15_race_signal(name text PRIMARY KEY);
GRANT SELECT,INSERT ON g15_race_signal TO PUBLIC;
CREATE TABLE g15_race_results(session_name text PRIMARY KEY, review_id uuid NOT NULL);
GRANT INSERT,SELECT ON g15_race_results TO "$RT";
SQL

cat >"$W/a.sql" <<SQL
SET app.workspace_key='$KEY';
SET application_name='g15-review-race-a';
SET SESSION AUTHORIZATION $RT;
BEGIN;
SELECT generate_review_for_offset('$SERIES',$OFFSET,'g15-race-same-key') AS review_id \\gset
INSERT INTO public.g15_race_results(session_name,review_id) VALUES('A',:'review_id');
DO \$wait_a\$ BEGIN
  FOR i IN 1..1200 LOOP
    EXIT WHEN EXISTS (SELECT 1 FROM public.g15_race_signal WHERE name='release-a');
    PERFORM pg_sleep(0.05);
  END LOOP;
END \$wait_a\$;
COMMIT;
SQL
psql -X -v ON_ERROR_STOP=1 -q -d "$DB" -f "$W/a.sql" >"$W/a.log" 2>&1 &
pa=$!

held=0
for _ in $(seq 1 400); do
  n="$(psql -X -tA -q -d "$DB" -c "SELECT count(*) FROM pg_stat_activity WHERE datname=current_database() AND application_name='g15-review-race-a' AND state='active' AND query LIKE '%release-a%'")"
  if [[ "${n:-0}" -ge 1 ]]; then held=1; break; fi
  kill -0 "$pa" 2>/dev/null || break
  sleep 0.05
done
if [[ "$held" != "1" ]]; then
  echo "FAIL G15-RACE session A did not reach the deterministic hold"; cat "$W/a.log"; exit 2
fi

cat >"$W/b.sql" <<SQL
SET app.workspace_key='$KEY';
SET application_name='g15-review-race-b';
SET SESSION AUTHORIZATION $RT;
BEGIN;
SELECT generate_review_for_offset('$SERIES',$OFFSET,'g15-race-same-key') AS review_id \\gset
INSERT INTO public.g15_race_results(session_name,review_id) VALUES('B',:'review_id');
COMMIT;
SQL
psql -X -v ON_ERROR_STOP=1 -q -d "$DB" -f "$W/b.sql" >"$W/b.log" 2>&1 &
pb=$!

blocked=0
for _ in $(seq 1 300); do
  n="$(psql -X -tA -q -d "$DB" -c "SELECT count(*) FROM pg_stat_activity WHERE datname=current_database() AND application_name='g15-review-race-b' AND wait_event_type='Lock' AND query ILIKE '%generate_review_for_offset%'")"
  if [[ "${n:-0}" -ge 1 ]]; then blocked=1; break; fi
  kill -0 "$pb" 2>/dev/null || break
  sleep 0.05
done

psql -X -q -d "$DB" -c "INSERT INTO public.g15_race_signal(name) VALUES('release-a')" >/dev/null
set +e
wait "$pa"; ea=$?
wait "$pb"; eb=$?
set -e

rows="$(psql -X -tA -q -d "$DB" -c "SELECT count(*) FROM public.g15_race_results")"
distinct_ids="$(psql -X -tA -q -d "$DB" -c "SELECT count(DISTINCT review_id) FROM public.g15_race_results")"
review_rows="$(psql -X -tA -q -d "$DB" -c "SELECT count(*) FROM public.reviews WHERE review_series_id='$SERIES' AND cadence_offset_days=$OFFSET")"
command_rows="$(psql -X -tA -q -d "$DB" -c "SELECT count(*) FROM public.review_generation_commands WHERE review_series_id='$SERIES' AND cadence_offset_days=$OFFSET AND idempotency_key='g15-race-same-key'")"
echo "mode=$MODE; blocked=$blocked; A=$ea; B=$eb; results=$rows; distinct_review_ids=$distinct_ids; review_rows=$review_rows; command_rows=$command_rows"

if [[ "$MODE" == "positive" ]]; then
  if [[ "$blocked" == "1" && "$ea" == "0" && "$eb" == "0" && "$rows" == "2" && "$distinct_ids" == "1" && "$review_rows" == "1" && "$command_rows" == "1" ]]; then
    echo "PASS G15-RACE-01 concurrent same-key generation waits, replays one Review ID and persists one Review/command"
  else
    echo "FAIL G15-RACE-01 expected both callers to return the same Review after an observed lock wait"
    cat "$W/a.log" "$W/b.log"; exit 1
  fi
else
  if [[ "$ea" == "0" && ( "$blocked" == "0" || "$eb" != "0" ) && "$rows" == "1" && "$review_rows" == "1" && "$command_rows" == "1" ]]; then
    echo "PASS G15-RACE-NC-01 measured negative control detected missing Series lock (second same-key caller did not complete replay)"
  else
    echo "FAIL G15-RACE-NC-01 negative control did not expose the missing lock"
    cat "$W/a.log" "$W/b.log"; exit 1
  fi
fi
