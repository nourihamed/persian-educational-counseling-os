-- G15 normalized occurrence structural regression suite.
-- Run after workspace_schema_draft.sql, workspace_roles_setup_draft.sql,
-- workspace_review_progress_draft.sql, Template draft SQL and occurrence draft SQL.
\set ON_ERROR_STOP on
SET app.workspace_key = :'workspace_key';
SELECT format('ws_%s_synth_domain_writer', :'workspace_key') AS domain_role \gset

CREATE OR REPLACE FUNCTION g15_occ_assert(label text, ok boolean) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  IF ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'G15 occurrence assertion failed: %',label; END IF;
  RAISE NOTICE 'PASS: %',label;
END $$;
CREATE OR REPLACE FUNCTION g15_occ_expect_error(label text, statement text, expected_state text) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE actual_state text;
BEGIN
  BEGIN
    EXECUTE statement;
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS actual_state=RETURNED_SQLSTATE;
    IF actual_state=expected_state THEN RAISE NOTICE 'PASS: %',label; RETURN; END IF;
    RAISE EXCEPTION 'G15 occurrence test % expected %, got %',label,expected_state,actual_state;
  END;
  RAISE EXCEPTION 'G15 occurrence test % expected SQLSTATE %, statement succeeded',label,expected_state;
END $$;

INSERT INTO workspace_profile(singleton,workspace_id,workspace_type,timezone_name)
VALUES(true,'a2500000-0000-0000-0000-000000000001','organization','America/New_York');
INSERT INTO workspace_memberships(membership_id,platform_user_id,status)
VALUES('b2500000-0000-0000-0000-000000000001','c2500000-0000-0000-0000-000000000001','active');
INSERT INTO students(student_id,platform_student_id,display_name,grade_key,lifecycle_state)
VALUES('e2500000-0000-0000-0000-000000000001','f2500000-0000-0000-0000-000000000001',
       'G15 Occurrence Student','grade_10','active');
INSERT INTO activities(activity_id,student_id,activity_kind,title,state)
VALUES('a2500000-0000-0000-0000-000000000001','e2500000-0000-0000-0000-000000000001',
       'custom','G15 occurrence source','planned');

INSERT INTO review_templates(
 template_id,workspace_id,scope_key,display_name,created_by_membership_id
) VALUES (
 'd2500000-0000-0000-0000-000000000001',
 (SELECT workspace_id FROM workspace_profile WHERE singleton=true),
 'workspace_shared','G15 occurrence fixture','b2500000-0000-0000-0000-000000000001'
);

INSERT INTO review_template_versions(
 template_version_id,template_id,workspace_id,version_number,display_title,cadence_offsets,
 scheduled_local_time,temporal_rules,created_by_membership_id
) VALUES (
 'e2500000-0000-0000-0000-000000000001','d2500000-0000-0000-0000-000000000001',
 (SELECT workspace_id FROM workspace_profile WHERE singleton=true),
 1,'DST gap fixture',ARRAY[DATE '2027-03-14' - (clock_timestamp() AT TIME ZONE 'America/New_York')::date],'02:30','{"schema_version":1}'::jsonb,
 'b2500000-0000-0000-0000-000000000001'
);
UPDATE review_template_versions SET version_state='published',revision=2
 WHERE template_version_id='e2500000-0000-0000-0000-000000000001';

INSERT INTO review_template_versions(
 template_version_id,template_id,workspace_id,version_number,display_title,cadence_offsets,
 scheduled_local_time,temporal_rules,created_by_membership_id
) VALUES (
 'e2500000-0000-0000-0000-000000000002','d2500000-0000-0000-0000-000000000001',
 (SELECT workspace_id FROM workspace_profile WHERE singleton=true),
 2,'DST fold fixture',ARRAY[DATE '2027-11-07' - (clock_timestamp() AT TIME ZONE 'America/New_York')::date],'01:30','{"schema_version":1}'::jsonb,
 'b2500000-0000-0000-0000-000000000001'
);
UPDATE review_template_versions SET version_state='published',revision=2
 WHERE template_version_id='e2500000-0000-0000-0000-000000000002';

-- Existing legacy Series remain date-only and cannot receive normalized occurrence rows.
SET SESSION AUTHORIZATION :"domain_role";
SELECT start_review_series('f2500000-0000-0000-0000-000000000099',
  'a2500000-0000-0000-0000-000000000001',ARRAY[1],'g15-occ-legacy','scheduled_review');
RESET SESSION AUTHORIZATION;

SELECT g15_occ_expect_error('legacy Series cannot receive a versioned occurrence',
  $q$INSERT INTO review_series_occurrences(
       occurrence_id,review_series_id,student_id,sequence_number,cadence_offset_days,
       scheduled_local_date,scheduled_local_time,timezone_name,utc_offset_seconds,scheduled_at,
       resolution_evidence_ref,resolver_version,tzdb_release)
     VALUES(gen_random_uuid(),'f2500000-0000-0000-0000-000000000099',
       'e2500000-0000-0000-0000-000000000001',1,1,current_date+1,'01:30','America/New_York',
       -14400,timestamptz '2027-03-14 05:30:00+00','fixture','resolver-v1','2026b')$q$,
  '23514');

SET SESSION AUTHORIZATION :"domain_role";
DO $occurrence_fixtures$
DECLARE
  v_student uuid := 'e2500000-0000-0000-0000-000000000001';
  v_activity uuid := 'a2500000-0000-0000-0000-000000000001';
  v_tz text := 'America/New_York';
  v_start date := (clock_timestamp() AT TIME ZONE 'America/New_York')::date;
  v_gap_offset integer := DATE '2027-03-14' - (clock_timestamp() AT TIME ZONE 'America/New_York')::date;
  v_fold_offset integer := DATE '2027-11-07' - (clock_timestamp() AT TIME ZONE 'America/New_York')::date;
  v_fp bytea;
  v_gap_series uuid := 'f2500000-0000-0000-0000-000000000001';
  v_fold_early_series uuid := 'f2500000-0000-0000-0000-000000000002';
  v_fold_late_series uuid := 'f2500000-0000-0000-0000-000000000003';
BEGIN
  IF v_gap_offset<=0 OR v_fold_offset<=0 THEN
    RAISE EXCEPTION 'DST test dates must be future relative to test runtime';
  END IF;

  v_fp := sha256(convert_to(concat_ws('|',v_activity::text,v_student::text,v_tz,
    'scheduled_review',v_gap_offset::text),'UTF8'));
  INSERT INTO review_series(review_series_id,student_id,original_activity_id,start_local_date,
    timezone_name,start_reason_code,cadence_offsets,idempotency_key,payload_fingerprint,
    created_by_db_role,scheduling_model,template_id,template_version_id,scheduled_local_time,
    temporal_rules_snapshot,temporal_policy_version)
  VALUES(v_gap_series,v_student,v_activity,v_start,v_tz,'scheduled_review',ARRAY[v_gap_offset],
    'g15-occ-gap',v_fp,current_user,'template_versioned',
    'd2500000-0000-0000-0000-000000000001','e2500000-0000-0000-0000-000000000001',
    '02:30','{"schema_version":1}'::jsonb,'g15-temporal-v1');

  v_fp := sha256(convert_to(concat_ws('|',v_activity::text,v_student::text,v_tz,
    'scheduled_review',v_fold_offset::text),'UTF8'));
  INSERT INTO review_series(review_series_id,student_id,original_activity_id,start_local_date,
    timezone_name,start_reason_code,cadence_offsets,idempotency_key,payload_fingerprint,
    created_by_db_role,scheduling_model,template_id,template_version_id,scheduled_local_time,
    temporal_rules_snapshot,temporal_policy_version)
  VALUES(v_fold_early_series,v_student,v_activity,v_start,v_tz,'scheduled_review',ARRAY[v_fold_offset],
    'g15-occ-fold-earlier',v_fp,current_user,'template_versioned',
    'd2500000-0000-0000-0000-000000000001','e2500000-0000-0000-0000-000000000002',
    '01:30','{"schema_version":1}'::jsonb,'g15-temporal-v1');
  INSERT INTO review_series(review_series_id,student_id,original_activity_id,start_local_date,
    timezone_name,start_reason_code,cadence_offsets,idempotency_key,payload_fingerprint,
    created_by_db_role,scheduling_model,template_id,template_version_id,scheduled_local_time,
    temporal_rules_snapshot,temporal_policy_version)
  VALUES(v_fold_late_series,v_student,v_activity,v_start,v_tz,'scheduled_review',ARRAY[v_fold_offset],
    'g15-occ-fold-later',v_fp,current_user,'template_versioned',
    'd2500000-0000-0000-0000-000000000001','e2500000-0000-0000-0000-000000000002',
    '01:30','{"schema_version":1}'::jsonb,'g15-temporal-v1');
END $occurrence_fixtures$;
RESET SESSION AUTHORIZATION;

SELECT g15_occ_expect_error('nonexistent spring-forward local time is rejected by UTC/local consistency',
  $q$INSERT INTO review_series_occurrences(
       occurrence_id,review_series_id,student_id,sequence_number,cadence_offset_days,
       scheduled_local_date,scheduled_local_time,timezone_name,utc_offset_seconds,scheduled_at,
       resolution_evidence_ref,resolver_version,tzdb_release)
     VALUES('f2600000-0000-0000-0000-000000000001','f2500000-0000-0000-0000-000000000001',
       'e2500000-0000-0000-0000-000000000001',1,
       (SELECT cadence_offsets[1] FROM review_series WHERE review_series_id='f2500000-0000-0000-0000-000000000001'),
       DATE '2027-03-14','02:30','America/New_York',-14400,
       timestamptz '2027-03-14 07:30:00+00','resolver-gap-reject','resolver-v1','2026b')$q$,
  '23514');

INSERT INTO review_series_occurrences(
 occurrence_id,review_series_id,student_id,sequence_number,cadence_offset_days,
 scheduled_local_date,scheduled_local_time,timezone_name,utc_offset_seconds,scheduled_at,
 dst_disambiguation,resolution_evidence_ref,resolver_version,tzdb_release
)
SELECT 'f2600000-0000-0000-0000-000000000002',review_series_id,student_id,1,
       cadence_offsets[1],DATE '2027-11-07','01:30','America/New_York',-14400,
       timestamptz '2027-11-07 05:30:00+00','earlier','resolver-fold-earlier','resolver-v1','2026b'
  FROM review_series WHERE review_series_id='f2500000-0000-0000-0000-000000000002';

INSERT INTO review_series_occurrences(
 occurrence_id,review_series_id,student_id,sequence_number,cadence_offset_days,
 scheduled_local_date,scheduled_local_time,timezone_name,utc_offset_seconds,scheduled_at,
 dst_disambiguation,resolution_evidence_ref,resolver_version,tzdb_release
)
SELECT 'f2600000-0000-0000-0000-000000000003',review_series_id,student_id,1,
       cadence_offsets[1],DATE '2027-11-07','01:30','America/New_York',-18000,
       timestamptz '2027-11-07 06:30:00+00','later','resolver-fold-later','resolver-v1','2026b'
  FROM review_series WHERE review_series_id='f2500000-0000-0000-0000-000000000003';

SELECT g15_occ_assert('both explicit DST-fold choices retain distinct UTC instants and offsets',
  (SELECT count(DISTINCT scheduled_at)=2 AND count(DISTINCT utc_offset_seconds)=2
     FROM review_series_occurrences
    WHERE scheduled_local_date=DATE '2027-11-07'
      AND scheduled_local_time='01:30'
      AND timezone_name='America/New_York'));

SELECT g15_occ_expect_error('occurrence rows cannot be updated',
  $q$UPDATE review_series_occurrences SET scheduled_at=scheduled_at+interval '1 hour'
     WHERE occurrence_id='f2600000-0000-0000-0000-000000000002'$q$,
  '23514');

SELECT g15_occ_expect_error('occurrence rows cannot be deleted',
  $q$DELETE FROM review_series_occurrences
     WHERE occurrence_id='f2600000-0000-0000-0000-000000000002'$q$,
  '23514');

-- PostgreSQL rejects truncating a referenced table before a user TRUNCATE trigger
-- can provide its custom check_violation. The FK is itself a fail-closed barrier.
SELECT g15_occ_expect_error('occurrence table cannot be truncated while Reviews reference it',
  $q$TRUNCATE review_series_occurrences$q$,
  '0A000');
-- CASCADE passes the FK pre-check but must still be rejected by the immutable-table trigger.
SELECT g15_occ_expect_error('occurrence immutability trigger rejects TRUNCATE CASCADE',
  $q$TRUNCATE review_series_occurrences CASCADE$q$,
  '23514');

SELECT g15_occ_assert('occurrence table is FORCE RLS and has no permissive policy',
  (SELECT relrowsecurity AND relforcerowsecurity
     FROM pg_class WHERE oid='review_series_occurrences'::regclass)
  AND NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='review_series_occurrences'));

SELECT g15_occ_assert('legacy Series rows retain legacy scheduling model',
  (SELECT scheduling_model='legacy_date_only'
     FROM review_series WHERE review_series_id='f2500000-0000-0000-0000-000000000099'));

-- Structural suite intentionally does not claim that a production command resolves DST or creates all Reviews.
