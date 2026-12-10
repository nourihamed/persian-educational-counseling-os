#!/usr/bin/env bash
# G15-M02 — deterministic two-session Review generation races.
# Each invocation runs against a separate fresh PostgreSQL database.
# Modes:
#   positive = same idempotency key, same payload; both calls must replay one Review.
#   alias    = different keys, same Series/offset; both calls must return one Review.
#   rollback = A creates then rolls back; waiting B must create the one durable Review.
#   nolock   = measured negative control; remove FOR UPDATE and prove same-key replay breaks.
# Usage: bash workspace_review_generation_race.sh <fresh-db> <mode> <workspace-key>
set -euo pipefail
DB="${1:?database name required}"
MODE="${2:?mode required}"
KEY="${3:?workspace key required}"
case "$MODE" in positive|alias|rollback|nolock) ;; *) echo "FAIL G15-RACE invalid mode: $MODE"; exit 2 ;; esac
W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT
SERIES='d9100000-0000-0000-0000-000000000002'
OFFSET=3
RT="$(psql -X -tA -q -d "$DB" -c "SELECT format('ws_%s_synth_domain_writer','$KEY')")"
if [[ "$MODE" == "alias" ]]; then
  KEY_A='g15-race-key-a'; KEY_B='g15-race-key-b'
else
  KEY_A='g15-race-same-key'; KEY_B='g15-race-same-key'
fi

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

if [[ "$MODE" == "rollback" ]]; then A_END='ROLLBACK;'; else A_END='COMMIT;'; fi
cat >"$W/a.sql" <<SQL
SET app.workspace_key='$KEY';
SET application_name='g15-review-race-a';
SET SESSION AUTHORIZATION $RT;
BEGIN;
SELECT generate_review_for_offset('$SERIES',$OFFSET,'$KEY_A') AS review_id \\gset
INSERT INTO public.g15_race_results(session_name,review_id) VALUES('A',:'review_id');
DO \\$wait_a\\$ BEGIN
  FOR i IN 1..1200 LOOP
    EXIT WHEN EXISTS (SELECT 1 FROM public.g15_race_signal WHERE name='release-a');
    PERFORM pg_sleep(0.05);
  END LOOP;
END \\$wait_a\\$;
$A_END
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
SELECT generate_review_for_offset('$SERIES',$OFFSET,'$KEY_B') AS review_id \\gset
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
command_rows="$(psql -X -tA -q -d "$DB" -c "SELECT count(*) FROM public.review_generation_commands WHERE review_series_id='$SERIES' AND cadence_offset_days=$OFFSET AND idempotency_key IN ('$KEY_A','$KEY_B')")"
echo "mode=$MODE; blocked=$blocked; A=$ea; B=$eb; results=$rows; distinct_review_ids=$distinct_ids; review_rows=$review_rows; command_rows=$command_rows"

case "$MODE" in
  positive)
    if [[ "$blocked" == "1" && "$ea" == "0" && "$eb" == "0" && "$rows" == "2" && "$distinct_ids" == "1" && "$review_rows" == "1" && "$command_rows" == "1" ]]; then
      echo "PASS G15-RACE-01 same-key concurrent generation waits, replays one Review ID and persists one Review/command"
    else
      echo "FAIL G15-RACE-01 expected both callers to return the same Review after an observed lock wait"
      cat "$W/a.log" "$W/b.log"; exit 1
    fi ;;
  alias)
    if [[ "$blocked" == "1" && "$ea" == "0" && "$eb" == "0" && "$rows" == "2" && "$distinct_ids" == "1" && "$review_rows" == "1" && "$command_rows" == "2" ]]; then
      echo "PASS G15-RACE-02 concurrent alias keys return one Review and preserve two command outcomes"
    else
      echo "FAIL G15-RACE-02 expected two successful command outcomes pointing to one Review"
      cat "$W/a.log" "$W/b.log"; exit 1
    fi ;;
  rollback)
    if [[ "$blocked" == "1" && "$ea" == "0" && "$eb" == "0" && "$rows" == "1" && "$distinct_ids" == "1" && "$review_rows" == "1" && "$command_rows" == "1" ]]; then
      echo "PASS G15-RACE-03 waiting caller safely creates one Review after the first transaction rolls back"
    else
      echo "FAIL G15-RACE-03 expected rollback recovery by the waiting caller"
      cat "$W/a.log" "$W/b.log"; exit 1
    fi ;;
  nolock)
    if [[ "$ea" == "0" && ( "$blocked" == "0" || "$eb" != "0" ) && "$rows" == "1" && "$review_rows" == "1" && "$command_rows" == "1" ]]; then
      echo "PASS G15-RACE-NC-01 measured negative control detected missing Series lock (second same-key caller did not complete replay)"
    else
      echo "FAIL G15-RACE-NC-01 negative control did not expose the missing lock"
      cat "$W/a.log" "$W/b.log"; exit 1
    fi ;;
esac
