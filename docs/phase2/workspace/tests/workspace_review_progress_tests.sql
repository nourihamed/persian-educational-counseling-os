-- G-15/G-17 executable synthetic regression suite.
-- Run after workspace_plan_items_tests.sql in the same disposable PostgreSQL 16 database.
\set ON_ERROR_STOP on
SET app.workspace_key = :'workspace_key';
SELECT format('ws_%s_synth_domain_writer', :'workspace_key') AS domain_role \gset
SELECT format('ws_%s_runtime', :'workspace_key') AS runtime_role \gset

CREATE OR REPLACE FUNCTION g15_expect_error(label text, stmt text, want_state text, want_msg text DEFAULT '')
RETURNS void LANGUAGE plpgsql AS $test$
BEGIN
  BEGIN
    EXECUTE stmt;
  EXCEPTION WHEN OTHERS THEN
    IF SQLSTATE<>want_state THEN
      RAISE EXCEPTION 'FAIL %: got SQLSTATE % (%), expected %',label,SQLSTATE,SQLERRM,want_state;
    END IF;
    IF want_msg<>'' AND position(want_msg IN SQLERRM)=0 THEN
      RAISE EXCEPTION 'FAIL %: wrong error message %',label,SQLERRM;
    END IF;
    RAISE NOTICE 'PASS % (SQLSTATE %)',label,SQLSTATE;
    RETURN;
  END;
  RAISE EXCEPTION 'FAIL %: statement unexpectedly succeeded',label;
END; $test$;
CREATE OR REPLACE FUNCTION g15_assert(label text, condition boolean)
RETURNS void LANGUAGE plpgsql AS $test$
BEGIN
  IF condition IS DISTINCT FROM true THEN RAISE EXCEPTION 'FAIL %: assertion was not true',label; END IF;
  RAISE NOTICE 'PASS %',label;
END; $test$;
GRANT EXECUTE ON FUNCTION g15_expect_error(text,text,text,text),g15_assert(text,boolean) TO PUBLIC;

-- Configure the Workspace-local timezone explicitly; no developer default is supplied.
UPDATE workspace_profile SET timezone_name='Asia/Tehran' WHERE singleton=true;

-- G-15 stores an absolute start instant plus an immutable IANA zone/local DATE snapshot.
-- It does not accept or resolve local wall-clock timestamps; cadence offsets are calendar-day DATE
-- arithmetic and generated scheduled_at remains NULL. Therefore DST gap/fold resolution is not an
-- MVP ambiguity. These tests guard the UTC-instant -> local-date direction only.
SELECT g15_assert('G15-DST-01 spring-forward boundary maps both UTC instants to the valid local date',
  (timestamptz '2026-03-08 06:59:59+00' AT TIME ZONE 'America/New_York')::date=DATE '2026-03-08'
  AND (timestamptz '2026-03-08 07:00:00+00' AT TIME ZONE 'America/New_York')::date=DATE '2026-03-08');
SELECT g15_assert('G15-DST-02 fall-back repeated local wall time does not collapse distinct UTC instants',
  (timestamptz '2026-11-01 05:30:00+00' AT TIME ZONE 'America/New_York')::time
    = (timestamptz '2026-11-01 06:30:00+00' AT TIME ZONE 'America/New_York')::time
  AND timestamptz '2026-11-01 05:30:00+00' <> timestamptz '2026-11-01 06:30:00+00'
  AND (timestamptz '2026-11-01 05:30:00+00' AT TIME ZONE 'America/New_York')::date
    = (timestamptz '2026-11-01 06:30:00+00' AT TIME ZONE 'America/New_York')::date);
SELECT g15_assert('G15-DST-03 cadence remains calendar-day DATE arithmetic across spring-forward',
  DATE '2026-03-07' + 1 = DATE '2026-03-08'
  AND DATE '2026-03-08' + 1 = DATE '2026-03-09');

-- A second Activity for the same student proves that Series-start idempotency is Activity-scoped.
INSERT INTO activities(activity_id,student_id,activity_kind,title,state)
VALUES ('a4400000-0000-0000-0000-000000000002','e4000000-0000-0000-0000-000000000001',
        'custom','G15 idempotency-scope fixture','planned');

-- Legacy Review fixtures prove "missed" is derived from the stored due instant and never persisted.
INSERT INTO reviews(review_id,student_id,topic_id,scheduled_at,state)
VALUES
 ('a4420000-0000-0000-0000-000000000002','e4000000-0000-0000-0000-000000000001',
  'a4320000-0000-0000-0000-000000000001',statement_timestamp()-interval '1 minute','scheduled'),
 ('a4420000-0000-0000-0000-000000000003','e4000000-0000-0000-0000-000000000001',
  'a4320000-0000-0000-0000-000000000001',statement_timestamp()+interval '1 day','scheduled');
SELECT g15_assert('G15-19 overdue legacy Review is projected as missed without changing persisted state',
  (SELECT persisted_state='scheduled' AND effective_state='missed'
     FROM review_effective_status WHERE review_id='a4420000-0000-0000-0000-000000000002')
  AND (SELECT state='scheduled' FROM reviews WHERE review_id='a4420000-0000-0000-0000-000000000002'));
SELECT g15_assert('G15-20 future legacy Review remains scheduled in the read model',
  (SELECT persisted_state='scheduled' AND effective_state='scheduled'
     FROM review_effective_status WHERE review_id='a4420000-0000-0000-0000-000000000003'));
SELECT g15_expect_error('G15-21 missed is not a persistable Review state',
  $q$INSERT INTO reviews(review_id,student_id,topic_id,scheduled_at,state)
     VALUES(gen_random_uuid(),'e4000000-0000-0000-0000-000000000001',
       'a4320000-0000-0000-0000-000000000001',statement_timestamp(),'missed')$q$,
  '23514');

-- G-15: multiple independently-started series for one original Activity; offsets are captured per series.
SET SESSION AUTHORIZATION :"domain_role";
SELECT start_review_series('d9100000-0000-0000-0000-000000000001',
  'a4400000-0000-0000-0000-000000000001',ARRAY[7,1,3],'g15-series-key-1','scheduled_review') AS series_one \gset
SELECT g15_assert('G15-01 series creation returns an identity',
  :'series_one'::uuid='d9100000-0000-0000-0000-000000000001'::uuid);
SELECT start_review_series('d9100000-0000-0000-0000-000000000003',
  'a4400000-0000-0000-0000-000000000002',ARRAY[1,3,7],'g15-series-key-1','scheduled_review') AS series_other_activity \gset
SELECT g15_assert('G15-02 same idempotency key is reusable for a different Activity in the same Workspace',
  :'series_other_activity'::uuid='d9100000-0000-0000-0000-000000000003'::uuid
  AND (SELECT count(*)=2 FROM review_series WHERE idempotency_key='g15-series-key-1')
  AND (SELECT count(DISTINCT original_activity_id)=2 FROM review_series WHERE idempotency_key='g15-series-key-1'));
SELECT g15_assert('G15-03 same-key/same-payload retry on the same Activity returns original identity',
  start_review_series('d9100000-0000-0000-0000-000000000099',
    'a4400000-0000-0000-0000-000000000001',ARRAY[1,3,7],'g15-series-key-1','scheduled_review')=:'series_one'::uuid);
SELECT g15_expect_error('G15-04 same Activity key with changed offsets is refused',
  $q$SELECT start_review_series('d9100000-0000-0000-0000-000000000099',
    'a4400000-0000-0000-0000-000000000001',ARRAY[1,3],'g15-series-key-1','scheduled_review')$q$,'23505','different payload');
SELECT g15_expect_error('G15-24 same Activity/key with changed reason code is refused',
  $q$SELECT start_review_series('d9100000-0000-0000-0000-000000000099',
    'a4400000-0000-0000-0000-000000000001',ARRAY[1,3,7],'g15-series-key-1','after_test')$q$,
  '23505','different payload');
SELECT g15_expect_error('G15-23 Review Series start rejects an empty reason code',
  $q$SELECT start_review_series(gen_random_uuid(),'a4400000-0000-0000-0000-000000000001',ARRAY[1,3,7],'g15-empty-reason','')$q$,
  '23514');

SELECT generate_review_for_offset(:'series_one'::uuid,1,'g15-review-key-1') AS review_one \gset
SELECT generate_review_for_offset(:'series_one'::uuid,3,'g15-review-key-3') AS review_three \gset
SELECT generate_review_for_offset(:'series_one'::uuid,7,'g15-review-key-7') AS review_seven \gset
SELECT g15_assert('G15-05 same-key Review generation retry returns original Review',
  generate_review_for_offset(:'series_one'::uuid,1,'g15-review-key-1')=:'review_one'::uuid);
SELECT g15_assert('G15-22 future Series Review remains scheduled in the read-only effective-status view',
  (SELECT persisted_state='scheduled' AND effective_state='scheduled'
     FROM review_effective_status WHERE review_id=:'review_one'::uuid)
  AND (SELECT state='scheduled' FROM reviews WHERE review_id=:'review_one'::uuid));
SELECT g15_assert('G15-06 a second idempotency key for the same cadence point returns the same Review',
  generate_review_for_offset(:'series_one'::uuid,1,'g15-review-key-1-alias')=:'review_one'::uuid);
SELECT g15_expect_error('G15-07 a Review generation key reused for another offset is refused',
  $q$SELECT generate_review_for_offset('d9100000-0000-0000-0000-000000000001',3,'g15-review-key-1')$q$,
  '23505','different payload');
SELECT g15_expect_error('G15-08 an offset not configured on the Series is refused',
  $q$SELECT generate_review_for_offset('d9100000-0000-0000-0000-000000000001',2,'g15-review-key-2')$q$,
  '23514','not configured');

-- G-15: timezone changes apply to new series only; previously generated local-date history is retained.
RESET SESSION AUTHORIZATION;
UPDATE workspace_profile SET timezone_name='UTC' WHERE singleton=true;
SET SESSION AUTHORIZATION :"domain_role";
SELECT start_review_series('d9100000-0000-0000-0000-000000000002',
  'a4400000-0000-0000-0000-000000000001',ARRAY[1,3],'g15-series-key-2','scheduled_review') AS series_two \gset
SELECT generate_review_for_offset(:'series_two'::uuid,1,'g15-review-key-2-1') AS review_two_one \gset
SELECT g15_assert('G15-09 multiple independent Series may reference the same Activity',
  (SELECT count(*)=2 FROM review_series WHERE original_activity_id='a4400000-0000-0000-0000-000000000001'));
SELECT g15_assert('G15-10 first Series retains its original timezone after Workspace timezone change',
  (SELECT timezone_name='Asia/Tehran' FROM review_series WHERE review_series_id=:'series_one'::uuid));
SELECT g15_assert('G15-11 new Series uses the then-current Workspace timezone',
  (SELECT timezone_name='UTC' FROM review_series WHERE review_series_id=:'series_two'::uuid));
SELECT g15_assert('G15-12 calendar-day offsets are anchored to each Series local start date',
  (SELECT count(*)=3 FROM reviews r JOIN review_series s USING(review_series_id)
    WHERE r.review_series_id=:'series_one'::uuid
      AND r.scheduled_local_date=s.start_local_date+r.cadence_offset_days
      AND r.scheduled_at IS NULL AND r.timezone_name='Asia/Tehran'));
SELECT g15_assert('G15-17 same-key Series retry after Workspace timezone change returns original identity and preserves snapshot',
  start_review_series('d9100000-0000-0000-0000-000000000099',
    'a4400000-0000-0000-0000-000000000001',ARRAY[7,1,3],'g15-series-key-1','scheduled_review')=:'series_one'::uuid
  AND (SELECT timezone_name='Asia/Tehran' FROM review_series WHERE review_series_id=:'series_one'::uuid)
  AND (SELECT count(*)=3 FROM reviews WHERE review_series_id=:'series_one'::uuid
       AND timezone_name='Asia/Tehran'));
SELECT g15_expect_error('G15-18 same Activity/key with changed offsets remains rejected after timezone change',
  $q$SELECT start_review_series('d9100000-0000-0000-0000-000000000099',
    'a4400000-0000-0000-0000-000000000001',ARRAY[1,3],'g15-series-key-1','scheduled_review')$q$,
  '23505','different payload');
SELECT g15_assert('G15-13 same Activity may have distinct independent Review identities across Series',
  (:'review_one'::uuid IS DISTINCT FROM :'review_two_one'::uuid));
SELECT g15_assert('G15-14 duplicate generation created one Review per series offset',
  (SELECT count(*)=3 FROM reviews WHERE review_series_id=:'series_one'::uuid)
  AND (SELECT count(*)=4 FROM review_generation_commands WHERE review_series_id=:'series_one'::uuid));
-- Run immutability-trigger assertions as the database owner; the NOLOGIN writer intentionally lacks UPDATE.
RESET SESSION AUTHORIZATION;
SELECT g15_expect_error('G15-15 generated Review history cannot be rewritten while correction semantics are open',
  format('UPDATE reviews SET result=''mastered'' WHERE review_id=%L', :'review_one'::uuid),
  '23514','immutable');
SELECT g15_expect_error('G15-16 Review Series history cannot be edited',
  $q$UPDATE review_series SET cadence_offsets=ARRAY[1,2,3] WHERE review_series_id='d9100000-0000-0000-0000-000000000001'$q$,
  '23514','append-only');
UPDATE workspace_profile SET timezone_name='Asia/Tehran' WHERE singleton=true;

-- G-17: typed Progress projection uses authoritative source rows, not opaque metrics JSON.
INSERT INTO study_sessions(study_session_id,student_id,activity_id,started_at,ended_at,planned_minutes,actual_minutes,outcome)
VALUES
 ('d9200000-0000-0000-0000-000000000001','e4000000-0000-0000-0000-000000000001',
  'a4400000-0000-0000-0000-000000000001',clock_timestamp()-interval '30 minutes',clock_timestamp(),30,27,'completed'),
 ('d9200000-0000-0000-0000-000000000002','e4000000-0000-0000-0000-000000000002',
  NULL,clock_timestamp()-interval '20 minutes',clock_timestamp(),20,18,'partial');

SET SESSION AUTHORIZATION :"runtime_role";
BEGIN;
SELECT test_establish('counselor','b4000000-0000-0000-0000-00000000000a');
SELECT g15_assert('G17-01a verified principal is the expected counselor',
  current_principal_membership()='b4000000-0000-0000-0000-00000000000a'::uuid);
SELECT g15_assert('G17-01b counselor principal is assigned to the source student',
  counselor_may_access_student('b4000000-0000-0000-0000-00000000000a','e4000000-0000-0000-0000-000000000001'));
SELECT g15_assert('G17-01c source-table RLS hides the unassigned student session',
  (SELECT count(*)=1 FROM study_sessions WHERE study_session_id IN
    ('d9200000-0000-0000-0000-000000000001','d9200000-0000-0000-0000-000000000002')));
SELECT g15_assert('G17-01d Progress view returns the assigned student source fact only',
  (SELECT count(*)=1 FROM progress_base_facts
    WHERE study_session_id IN ('d9200000-0000-0000-0000-000000000001','d9200000-0000-0000-0000-000000000002'))
  AND EXISTS (SELECT 1 FROM progress_base_facts
    WHERE study_session_id='d9200000-0000-0000-0000-000000000001' AND duration_minutes=27
      AND execution_status='completed'));
SELECT g15_expect_error('G17-02 application runtime cannot create a Review Series',
  $q$SELECT start_review_series(gen_random_uuid(),'a4400000-0000-0000-0000-000000000001',ARRAY[1,3,7],'runtime-series','scheduled_review')$q$,
  '42501');
SELECT g15_expect_error('G17-03 runtime cannot write legacy opaque Progress snapshots',
  $q$INSERT INTO progress_snapshots(progress_snapshot_id,student_id,snapshot_date,metrics)
     VALUES(gen_random_uuid(),'e4000000-0000-0000-0000-000000000001',current_date,'{"opaque":true}'::jsonb)$q$,
  '42501');
SELECT g15_expect_error('G17-04 runtime cannot write Risk Assessments before the policy decision',
  $q$INSERT INTO risk_assessments(risk_assessment_id,student_id,risk_level,engine_version,input_snapshot,explanation)
     VALUES(gen_random_uuid(),'e4000000-0000-0000-0000-000000000001','high','unapproved','{}','not allowed')$q$,
  '42501');

-- G-17 approved lifecycle matrix: application identities may read scoped source records but may not
-- bypass the command boundary with direct INSERT/UPDATE against Activity or Assignment tables.
SELECT g15_assert('G17-06 Runtime retains read access but has no direct Activity/Assignment DML',
  has_table_privilege(:'runtime_role','public.activities','SELECT')
  AND has_table_privilege(:'runtime_role','public.assignments','SELECT')
  AND NOT has_table_privilege(:'runtime_role','public.activities','INSERT')
  AND NOT has_table_privilege(:'runtime_role','public.activities','UPDATE')
  AND NOT has_table_privilege(:'runtime_role','public.assignments','INSERT')
  AND NOT has_table_privilege(:'runtime_role','public.assignments','UPDATE'));
SELECT g15_assert('G17-07 Runtime login inherits no direct Activity/Assignment DML',
  NOT has_table_privilege(format('ws_%s_runtime_login', :'workspace_key'),'public.activities','INSERT')
  AND NOT has_table_privilege(format('ws_%s_runtime_login', :'workspace_key'),'public.activities','UPDATE')
  AND NOT has_table_privilege(format('ws_%s_runtime_login', :'workspace_key'),'public.assignments','INSERT')
  AND NOT has_table_privilege(format('ws_%s_runtime_login', :'workspace_key'),'public.assignments','UPDATE'));
SELECT g15_expect_error('G17-08 Runtime cannot directly insert an Activity',
  $q$INSERT INTO activities(activity_id,student_id,activity_kind,title,state)
     VALUES(gen_random_uuid(),'e4000000-0000-0000-0000-000000000001','custom','runtime direct write','planned')$q$,
  '42501');
SELECT g15_expect_error('G17-09 Runtime cannot directly update Activity lifecycle state',
  $q$UPDATE activities SET state='completed' WHERE activity_id='a4400000-0000-0000-0000-000000000001'$q$,
  '42501');
SELECT g15_expect_error('G17-10 Runtime cannot directly insert an Assignment',
  $q$INSERT INTO assignments(assignment_id,student_id,title,state)
     VALUES(gen_random_uuid(),'e4000000-0000-0000-0000-000000000001','runtime direct write','assigned')$q$,
  '42501');
SELECT g15_expect_error('G17-11 Runtime cannot directly update Assignment lifecycle state',
  $q$UPDATE assignments SET state='cancelled' WHERE assignment_id=gen_random_uuid()$q$,
  '42501');

-- Five-family provenance baseline: source facts are read-only to Runtime until each actor/authority
-- matrix and the trusted principal command boundary are approved. RLS-scoped SELECT remains available.
SELECT g15_assert('G17-12 Runtime has SELECT but no direct DML on the five Progress source families',
  has_table_privilege(:'runtime_role','public.study_sessions','SELECT')
  AND has_table_privilege(:'runtime_role','public.test_attempts','SELECT')
  AND has_table_privilege(:'runtime_role','public.test_responses','SELECT')
  AND has_table_privilege(:'runtime_role','public.exam_results','SELECT')
  AND has_table_privilege(:'runtime_role','public.reviews','SELECT')
  AND has_table_privilege(:'runtime_role','public.class_session_participants','SELECT')
  AND NOT has_table_privilege(:'runtime_role','public.study_sessions','INSERT,UPDATE,DELETE')
  AND NOT has_table_privilege(:'runtime_role','public.test_attempts','INSERT,UPDATE,DELETE')
  AND NOT has_table_privilege(:'runtime_role','public.test_responses','INSERT,UPDATE,DELETE')
  AND NOT has_table_privilege(:'runtime_role','public.exam_results','INSERT,UPDATE,DELETE')
  AND NOT has_table_privilege(:'runtime_role','public.reviews','INSERT,UPDATE,DELETE')
  AND NOT has_table_privilege(:'runtime_role','public.class_session_participants','INSERT,UPDATE,DELETE'));
SELECT g15_assert('G17-13 Runtime login inherits no source-fact DML',
  NOT has_table_privilege(format('ws_%s_runtime_login', :'workspace_key'),'public.study_sessions','INSERT,UPDATE,DELETE')
  AND NOT has_table_privilege(format('ws_%s_runtime_login', :'workspace_key'),'public.test_attempts','INSERT,UPDATE,DELETE')
  AND NOT has_table_privilege(format('ws_%s_runtime_login', :'workspace_key'),'public.test_responses','INSERT,UPDATE,DELETE')
  AND NOT has_table_privilege(format('ws_%s_runtime_login', :'workspace_key'),'public.exam_results','INSERT,UPDATE,DELETE')
  AND NOT has_table_privilege(format('ws_%s_runtime_login', :'workspace_key'),'public.reviews','INSERT,UPDATE,DELETE')
  AND NOT has_table_privilege(format('ws_%s_runtime_login', :'workspace_key'),'public.class_session_participants','INSERT,UPDATE,DELETE'));
SELECT g15_expect_error('G17-14 Runtime cannot insert StudySession source facts',
  $q$INSERT INTO study_sessions DEFAULT VALUES$q$,'42501');
SELECT g15_expect_error('G17-15 Runtime cannot insert TestAttempt source facts',
  $q$INSERT INTO test_attempts DEFAULT VALUES$q$,'42501');
SELECT g15_expect_error('G17-16 Runtime cannot insert TestResponse source facts',
  $q$INSERT INTO test_responses DEFAULT VALUES$q$,'42501');
SELECT g15_expect_error('G17-17 Runtime cannot insert ExamResult source facts',
  $q$INSERT INTO exam_results DEFAULT VALUES$q$,'42501');
SELECT g15_expect_error('G17-18 Runtime cannot insert ClassSessionAttendance source facts',
  $q$INSERT INTO class_session_participants DEFAULT VALUES$q$,'42501');
SELECT g15_expect_error('G17-19 Runtime cannot update StudySession source facts',
  $q$UPDATE study_sessions SET actual_minutes=actual_minutes WHERE false$q$,'42501');
SELECT g15_expect_error('G17-20 Runtime cannot update TestAttempt source facts',
  $q$UPDATE test_attempts SET state=state WHERE false$q$,'42501');
SELECT g15_expect_error('G17-21 Runtime cannot update ExamResult source facts',
  $q$UPDATE exam_results SET score=score WHERE false$q$,'42501');
SELECT g15_expect_error('G17-22 Runtime cannot update ClassSessionAttendance source facts',
  $q$UPDATE class_session_participants SET attendance=attendance WHERE false$q$,'42501');
COMMIT;
RESET SESSION AUTHORIZATION;

-- The synthetic domain identity can test the projection but has no application login path.
SET SESSION AUTHORIZATION :"domain_role";
SELECT g15_assert('G17-05 typed Progress view exposes structured source fields, not metrics JSON',
  EXISTS (SELECT 1 FROM progress_base_facts
    WHERE study_session_id='d9200000-0000-0000-0000-000000000001'
      AND duration_minutes=27 AND effective_at IS NOT NULL AND recorded_at IS NOT NULL
      AND source_actor_membership_id IS NULL));
RESET SESSION AUTHORIZATION;


-- G-17 provenance fail-closed contract across every source family.
-- These catalog-level checks complement row fixtures: no source actor may be inferred
-- until the corresponding event stores a verified business principal.
SELECT g15_assert('G17-23 Progress projection contains exactly five typed source branches',
  (SELECT count(*)=5
     FROM regexp_split_to_table(
       pg_get_viewdef('public.progress_base_facts'::regclass,true),
       'UNION ALL') AS branch(sql)));
SELECT g15_assert('G17-24 all five Progress source branches end with an explicitly NULL actor projection',
  (SELECT count(*)=5
     FROM regexp_split_to_table(
       pg_get_viewdef('public.progress_base_facts'::regclass,true),
       'UNION ALL') AS branch(sql)
    WHERE regexp_replace(branch.sql, '[[:space:]]+', ' ', 'g')
      ~ ', NULL::uuid( AS source_actor_membership_id)? FROM'));
SELECT g15_assert('G17-25 the five Progress branches each bind to a distinct approved source table',
  (SELECT count(DISTINCT (regexp_match(branch.sql,
       'FROM[[:space:]]+(public[.])?(study_sessions|test_attempts|exam_results|reviews|class_session_participants)([[:space:]]|$)', 'i'))[2])=5
     FROM regexp_split_to_table(
       pg_get_viewdef('public.progress_base_facts'::regclass,true),
       'UNION ALL') AS branch(sql)
    WHERE branch.sql ~* 'FROM[[:space:]]+(public[.])?(study_sessions|test_attempts|exam_results|reviews|class_session_participants)([[:space:]]|$)'));

-- G17-26 binds the positional final projection checked by G17-24 to the named actor column.
-- This prevents a NULL in some unrelated final UUID output from being mistaken for actor provenance.
SELECT g15_assert('G17-26 Progress actor provenance output is the final UUID column by catalog metadata',
  EXISTS (
    SELECT 1
      FROM pg_attribute a
      JOIN pg_type t ON t.oid=a.atttypid
     WHERE a.attrelid='public.progress_base_facts'::regclass
       AND a.attnum>0 AND NOT a.attisdropped
       AND a.attname='source_actor_membership_id'
       AND t.typname='uuid'
       AND a.attnum=(
         SELECT max(a2.attnum)
           FROM pg_attribute a2
          WHERE a2.attrelid='public.progress_base_facts'::regclass
            AND a2.attnum>0 AND NOT a2.attisdropped
       )
  ));


-- G17-27 ensures every Progress source family is inside the student-scoped inventory
-- and receives the mandatory forced restrictive counselor/principal RLS policy.
SELECT g15_assert('G17-27 all five Progress source families are registered and forced behind counselor RLS',
  (SELECT count(*)=5
     FROM (VALUES
       ('study_sessions'::text),
       ('test_attempts'::text),
       ('exam_results'::text),
       ('reviews'::text),
       ('class_session_participants'::text)
     ) AS expected(table_name)
     JOIN public.student_scoped_tables scoped USING (table_name)
     JOIN pg_class c ON c.oid=('public.'||expected.table_name)::regclass
     JOIN pg_namespace n ON n.oid=c.relnamespace AND n.nspname='public'
    WHERE c.relrowsecurity
      AND c.relforcerowsecurity
      AND EXISTS (
        SELECT 1 FROM pg_policy p
         WHERE p.polrelid=c.oid
           AND p.polname='iso_counselor_scope'
           AND NOT p.polpermissive
           AND p.polcmd='*'
      )
  ));

DO $done$ BEGIN RAISE NOTICE '=== G-15 / G-17 DOMAIN TESTS COMPLETED (synthetic only) ==='; END $done$;
