\set ON_ERROR_STOP on
SET app.workspace_key = :'workspace_key';

CREATE OR REPLACE FUNCTION g15_template_assert(label text, ok boolean) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  IF ok IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'G15 template assertion failed: %',label;
  END IF;
  RAISE NOTICE 'PASS: %',label;
END $$;

CREATE OR REPLACE FUNCTION g15_template_expect_error(label text, statement text, expected_state text) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE actual_state text;
BEGIN
  BEGIN
    EXECUTE statement;
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS actual_state = RETURNED_SQLSTATE;
    IF actual_state=expected_state THEN
      RAISE NOTICE 'PASS: %',label;
      RETURN;
    END IF;
    RAISE EXCEPTION 'G15 template test %: expected SQLSTATE %, got %',label,expected_state,actual_state;
  END;
  RAISE EXCEPTION 'G15 template test %: expected SQLSTATE %, but statement succeeded',label,expected_state;
END $$;

INSERT INTO workspace_profile(singleton,workspace_id,workspace_type,timezone_name)
VALUES(true,'a1500000-0000-0000-0000-000000000001','organization','Asia/Tehran');

INSERT INTO workspace_memberships(membership_id,platform_user_id,status) VALUES
 ('b1500000-0000-0000-0000-000000000001','c1500000-0000-0000-0000-000000000001','active'),
 ('b1500000-0000-0000-0000-000000000002','c1500000-0000-0000-0000-000000000002','active'),
 ('b1500000-0000-0000-0000-000000000003','c1500000-0000-0000-0000-000000000003','active'),
 ('b1500000-0000-0000-0000-000000000004','c1500000-0000-0000-0000-000000000004','suspended');

INSERT INTO review_templates(
 template_id,workspace_id,scope_key,owner_membership_id,display_name,created_by_membership_id
) VALUES
 ('d1500000-0000-0000-0000-000000000001','a1500000-0000-0000-0000-000000000001',
  'workspace_shared',NULL,'Workspace Shared','b1500000-0000-0000-0000-000000000001'),
 ('d1500000-0000-0000-0000-000000000002','a1500000-0000-0000-0000-000000000001',
  'counselor_private','b1500000-0000-0000-0000-000000000002','Counselor Private','b1500000-0000-0000-0000-000000000002');

SELECT g15_template_assert('shared/private scope and owner constraints persist',
  (SELECT count(*)=2 FROM review_templates));

UPDATE review_templates SET display_name='Workspace Shared v2',row_revision=2
 WHERE template_id='d1500000-0000-0000-0000-000000000001';

SELECT g15_template_expect_error('Template scope and owner identity cannot be rewritten',
  $q$UPDATE review_templates SET owner_membership_id='b1500000-0000-0000-0000-000000000002',row_revision=3
     WHERE template_id='d1500000-0000-0000-0000-000000000001'$q$,
  '23514');

SELECT g15_template_expect_error('Template cannot be physically deleted',
  $q$DELETE FROM review_templates WHERE template_id='d1500000-0000-0000-0000-000000000001'$q$,
  '23514');

UPDATE review_templates SET lifecycle_state='archived',row_revision=3
 WHERE template_id='d1500000-0000-0000-0000-000000000001';

SELECT g15_template_assert('Archive transition stamps time and preserves Template identity',
  (SELECT lifecycle_state='archived' AND archived_at IS NOT NULL AND row_revision=3
   FROM review_templates WHERE template_id='d1500000-0000-0000-0000-000000000001'));

UPDATE review_templates SET lifecycle_state='active',row_revision=4
 WHERE template_id='d1500000-0000-0000-0000-000000000001';

SELECT g15_template_assert('Restore is explicit and clears only archive timestamp',
  (SELECT lifecycle_state='active' AND archived_at IS NULL AND row_revision=4
   FROM review_templates WHERE template_id='d1500000-0000-0000-0000-000000000001'));

SELECT g15_template_expect_error('shared template cannot have an owner',
  $q$INSERT INTO review_templates(template_id,workspace_id,scope_key,owner_membership_id,display_name,created_by_membership_id)
     VALUES(gen_random_uuid(),'a1500000-0000-0000-0000-000000000001','workspace_shared',
            'b1500000-0000-0000-0000-000000000002','invalid','b1500000-0000-0000-0000-000000000001')$q$,
  '23514');

SELECT g15_template_expect_error('private template requires an owner',
  $q$INSERT INTO review_templates(template_id,workspace_id,scope_key,owner_membership_id,display_name,created_by_membership_id)
     VALUES(gen_random_uuid(),'a1500000-0000-0000-0000-000000000001','counselor_private',
            NULL,'invalid','b1500000-0000-0000-0000-000000000001')$q$,
  '23514');

SELECT g15_template_expect_error('private Template owner must be active at creation',
  $q$INSERT INTO review_templates(template_id,workspace_id,scope_key,owner_membership_id,display_name,created_by_membership_id)
     VALUES(gen_random_uuid(),'a1500000-0000-0000-0000-000000000001','counselor_private',
            'b1500000-0000-0000-0000-000000000004','inactive owner','b1500000-0000-0000-0000-000000000001')$q$,
  '23514');

UPDATE review_templates SET lifecycle_state='owner_locked',row_revision=2
 WHERE template_id='d1500000-0000-0000-0000-000000000002';

SELECT g15_template_expect_error('owner-locked private Template cannot be restored without explicit revalidation',
  $q$UPDATE review_templates SET lifecycle_state='active',row_revision=3
     WHERE template_id='d1500000-0000-0000-0000-000000000002'$q$,
  '23514');

UPDATE review_templates
   SET lifecycle_state='active',row_revision=3,
       ownership_revalidated_at=clock_timestamp(),
       ownership_revalidated_by_membership_id='b1500000-0000-0000-0000-000000000002'
 WHERE template_id='d1500000-0000-0000-0000-000000000002';

SELECT g15_template_assert('private Template restore requires and stores explicit active revalidation',
  (SELECT lifecycle_state='active' AND ownership_revalidated_at IS NOT NULL
          AND ownership_revalidated_by_membership_id='b1500000-0000-0000-0000-000000000002'
   FROM review_templates WHERE template_id='d1500000-0000-0000-0000-000000000002'));

SELECT g15_template_expect_error('cross-Workspace template identity is rejected',
  $q$INSERT INTO review_templates(template_id,workspace_id,scope_key,display_name,created_by_membership_id)
     VALUES(gen_random_uuid(),'a1500000-0000-0000-0000-000000000099','workspace_shared',
            'wrong workspace','b1500000-0000-0000-0000-000000000001')$q$,
  '23503');

INSERT INTO review_template_versions(
 template_version_id,template_id,workspace_id,version_number,display_title,cadence_offsets,
 scheduled_local_time,temporal_rules,created_by_membership_id
) VALUES (
 'e1500000-0000-0000-0000-000000000001','d1500000-0000-0000-0000-000000000001',
 'a1500000-0000-0000-0000-000000000001',1,'Initial Review',ARRAY[1,3,7],
 '16:30','{"schema_version":1}'::jsonb,'b1500000-0000-0000-0000-000000000001'
);

SELECT g15_template_expect_error('only one active Draft per Template',
  $q$INSERT INTO review_template_versions(
       template_version_id,template_id,workspace_id,version_number,display_title,cadence_offsets,
       scheduled_local_time,temporal_rules,created_by_membership_id)
     VALUES(gen_random_uuid(),'d1500000-0000-0000-0000-000000000001',
       'a1500000-0000-0000-0000-000000000001',2,'Second Draft',ARRAY[1,3],
       '17:00','{"schema_version":1}'::jsonb,'b1500000-0000-0000-0000-000000000001')$q$,
  '23505');

SELECT g15_template_expect_error('cadence offsets must be canonically sorted',
  $q$INSERT INTO review_template_versions(
       template_version_id,template_id,workspace_id,version_number,display_title,cadence_offsets,
       scheduled_local_time,temporal_rules,created_by_membership_id)
     VALUES(gen_random_uuid(),'d1500000-0000-0000-0000-000000000002',
       'a1500000-0000-0000-0000-000000000001',1,'Unsorted',ARRAY[3,1],
       '17:00','{"schema_version":1}'::jsonb,'b1500000-0000-0000-0000-000000000002')$q$,
  '23514');

SELECT g15_template_expect_error('cadence offsets cannot contain duplicates',
  $q$INSERT INTO review_template_versions(
       template_version_id,template_id,workspace_id,version_number,display_title,cadence_offsets,
       scheduled_local_time,temporal_rules,created_by_membership_id)
     VALUES(gen_random_uuid(),'d1500000-0000-0000-0000-000000000002',
       'a1500000-0000-0000-0000-000000000001',1,'Duplicate',ARRAY[1,1],
       '17:00','{"schema_version":1}'::jsonb,'b1500000-0000-0000-0000-000000000002')$q$,
  '23514');

UPDATE review_template_versions
   SET display_title='Edited Draft',scheduled_local_time='17:00',revision=2
 WHERE template_version_id='e1500000-0000-0000-0000-000000000001';

UPDATE review_template_versions
   SET version_state='published',revision=3
 WHERE template_version_id='e1500000-0000-0000-0000-000000000001';

SELECT g15_template_assert('Publish stamps immutable publication time',
  (SELECT version_state='published' AND published_at IS NOT NULL AND discarded_at IS NULL
     AND scheduled_local_time='17:00'
   FROM review_template_versions
   WHERE template_version_id='e1500000-0000-0000-0000-000000000001'));

SELECT g15_template_expect_error('Published Version content cannot be edited',
  $q$UPDATE review_template_versions SET display_title='Tampered',revision=4
     WHERE template_version_id='e1500000-0000-0000-0000-000000000001'$q$,
  '23514');

SELECT g15_template_expect_error('Published Version cannot be deleted',
  $q$DELETE FROM review_template_versions
     WHERE template_version_id='e1500000-0000-0000-0000-000000000001'$q$,
  '23514');

INSERT INTO review_template_versions(
 template_version_id,template_id,workspace_id,version_number,display_title,cadence_offsets,
 scheduled_local_time,temporal_rules,created_by_membership_id,copied_from_version_id
) VALUES (
 'e1500000-0000-0000-0000-000000000002','d1500000-0000-0000-0000-000000000001',
 'a1500000-0000-0000-0000-000000000001',2,'Next Draft',ARRAY[1,3,7],
 '18:00','{"schema_version":1}'::jsonb,'b1500000-0000-0000-0000-000000000001',
 'e1500000-0000-0000-0000-000000000001'
);

UPDATE review_template_versions SET version_state='discarded',revision=2
 WHERE template_version_id='e1500000-0000-0000-0000-000000000002';

SELECT g15_template_expect_error('Discarded Version is terminal',
  $q$UPDATE review_template_versions SET version_state='draft',revision=3
     WHERE template_version_id='e1500000-0000-0000-0000-000000000002'$q$,
  '23514');

INSERT INTO review_template_events(
 template_event_id,template_id,workspace_id,template_version_id,event_code,
 actor_membership_id,actor_assertion_ref,authentication_event_ref,command_version
) VALUES (
 'f1500000-0000-0000-0000-000000000001','d1500000-0000-0000-0000-000000000001',
 'a1500000-0000-0000-0000-000000000001','e1500000-0000-0000-0000-000000000001',
 'published','b1500000-0000-0000-0000-000000000001','test-assertion-ref',
 'test-auth-event-ref','g15-template-v0-test'
);

SELECT g15_template_expect_error('Template event ledger is append-only',
  $q$UPDATE review_template_events SET reason_code='tampered'
     WHERE template_event_id='f1500000-0000-0000-0000-000000000001'$q$,
  '23514');

SELECT g15_template_expect_error('Template event ledger cannot be truncated',
  $q$TRUNCATE review_template_events$q$,
  '23514');

SELECT g15_template_assert('Template tables have ENABLE and FORCE RLS with no permissive policy',
  (SELECT bool_and(c.relrowsecurity AND c.relforcerowsecurity)
     FROM pg_class c
     WHERE c.oid IN ('public.review_templates'::regclass,
                     'public.review_template_versions'::regclass,
                     'public.review_template_events'::regclass))
  AND NOT EXISTS (
    SELECT 1 FROM pg_policy p
    WHERE p.polrelid IN ('public.review_templates'::regclass,
                         'public.review_template_versions'::regclass,
                         'public.review_template_events'::regclass)));

SELECT g15_template_assert('Runtime, Worker, Exporter and Function Owner have no direct Template table privileges',
  NOT has_table_privilege('ws_'||current_setting('app.workspace_key')||'_runtime','public.review_templates','SELECT')
  AND NOT has_table_privilege('ws_'||current_setting('app.workspace_key')||'_worker','public.review_templates','SELECT')
  AND NOT has_table_privilege('ws_'||current_setting('app.workspace_key')||'_exporter','public.review_templates','SELECT')
  AND NOT has_table_privilege('ws_'||current_setting('app.workspace_key')||'_function_owner','public.review_templates','SELECT')
  AND NOT has_table_privilege('ws_'||current_setting('app.workspace_key')||'_runtime_login','public.review_template_versions','SELECT'));

SELECT g15_template_assert('Published Template Version local time is persisted independently of Workspace timezone',
  (SELECT scheduled_local_time='17:00' AND version_state='published'
   FROM review_template_versions
   WHERE template_version_id='e1500000-0000-0000-0000-000000000001')
  AND (SELECT timezone_name='Asia/Tehran' FROM workspace_profile WHERE singleton=true));

SELECT 'G15 Review Template structural tests completed — no actor authorization or command acceptance implied.' AS result;
