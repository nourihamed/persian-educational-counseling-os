\set ON_ERROR_STOP on
\if :{?workspace_key}
\else
  \echo 'ERROR: pass -v workspace_key=<workspace-key>'
  \quit 3
\endif
\if :{?other_workspace_key}
\else
  \echo 'ERROR: pass -v other_workspace_key=<other-workspace-key>'
  \quit 3
\endif
\if :{?other_database}
\else
  \echo 'ERROR: pass -v other_database=<other-database-name>'
  \quit 3
\endif

SET app.workspace_key = :'workspace_key';
SET app.other_workspace_key = :'other_workspace_key';
SET app.other_database = :'other_database';

DO $role_test$
DECLARE
  k text := current_setting('app.workspace_key');
  other_k text := current_setting('app.other_workspace_key');
  other_db text := current_setting('app.other_database');
  table_owner text := 'ws_'||k||'_table_owner';
  function_owner text := 'ws_'||k||'_function_owner';
  governance_owner text := 'ws_'||k||'_governance_owner';
  runtime_role text := 'ws_'||k||'_runtime';
  worker_role text := 'ws_'||k||'_worker';
  exporter_role text := 'ws_'||k||'_exporter';
  runtime_login text := 'ws_'||k||'_runtime_login';
  worker_login text := 'ws_'||k||'_worker_login';
  exporter_login text := 'ws_'||k||'_exporter_login';
  other_runtime_login text := 'ws_'||other_k||'_runtime_login';
  n integer;
  bad text;
  plan_column text;
  mastery_column text;
  notification_column text;
  preference_column text;
  file_column text;
BEGIN
  IF k !~ '^[0-9a-f]{32}$' OR other_k !~ '^[0-9a-f]{32}$' OR other_k=k THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-00 invalid or non-distinct workspace role keys';
  END IF;

  SELECT count(*) INTO n FROM pg_roles
   WHERE rolname IN (table_owner,function_owner,governance_owner,runtime_role,worker_role,exporter_role,
                     runtime_login,worker_login,exporter_login);
  IF n<>9 THEN RAISE EXCEPTION 'FAIL WS-ROLE-01 expected nine per-Workspace roles, found %',n; END IF;

  SELECT count(*) INTO n FROM pg_roles
   WHERE rolname IN (table_owner,function_owner,governance_owner,runtime_role,worker_role,exporter_role)
     AND (rolcanlogin OR rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls);
  IF n<>0 THEN RAISE EXCEPTION 'FAIL WS-ROLE-02 group/owner role has login or elevated attributes'; END IF;

  SELECT count(*) INTO n FROM pg_roles
   WHERE rolname IN (runtime_login,worker_login,exporter_login)
     AND (NOT rolcanlogin OR rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls);
  IF n<>0 THEN RAISE EXCEPTION 'FAIL WS-ROLE-03 service login has forbidden attributes'; END IF;

  IF NOT pg_has_role(runtime_login,runtime_role,'MEMBER')
     OR NOT pg_has_role(worker_login,worker_role,'MEMBER')
     OR NOT pg_has_role(exporter_login,exporter_role,'MEMBER') THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-04 service login/group-role membership missing';
  END IF;

  SELECT count(*) INTO n
    FROM pg_auth_members m
    JOIN pg_roles member_role ON member_role.oid=m.member
    JOIN pg_roles granted_role ON granted_role.oid=m.roleid
   WHERE member_role.rolname IN (runtime_login,worker_login,exporter_login)
     AND granted_role.rolname IN (table_owner,function_owner,governance_owner);
  IF n<>0 THEN RAISE EXCEPTION 'FAIL WS-ROLE-05 service login can assume owner/function-owner role'; END IF;

  SELECT string_agg(c.relname,',') INTO bad
    FROM pg_class c JOIN pg_namespace ns ON ns.oid=c.relnamespace
   WHERE ns.nspname='public' AND c.relkind IN ('r','p','S')
     AND pg_get_userbyid(c.relowner)<>table_owner;
  IF bad IS NOT NULL THEN RAISE EXCEPTION 'FAIL WS-ROLE-06 objects not owned by Workspace table owner: %',bad; END IF;

  SELECT count(*) INTO n
    FROM pg_proc p JOIN pg_namespace ns ON ns.oid=p.pronamespace
   WHERE ns.nspname='public'
     AND p.oid<>'public.append_workspace_governance_event(uuid,text,uuid,text,uuid,text,text,text,text,bytea,jsonb,timestamptz)'::regprocedure
     AND pg_get_userbyid(p.proowner)<>function_owner;
  IF n<>0 THEN RAISE EXCEPTION 'FAIL WS-ROLE-07 functions not owned by non-login function owner: %',n; END IF;

  IF (SELECT pg_get_userbyid(proowner) FROM pg_proc
      WHERE oid='public.append_workspace_governance_event(uuid,text,uuid,text,uuid,text,text,text,text,bytea,jsonb,timestamptz)'::regprocedure)<>governance_owner THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-07B governance materializer is not owned by dedicated governance owner';
  END IF;

  IF has_schema_privilege(runtime_role,'public','CREATE')
     OR has_schema_privilege(worker_role,'public','CREATE')
     OR has_schema_privilege(exporter_role,'public','CREATE')
     OR has_schema_privilege(governance_owner,'public','CREATE') THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-08 runtime/worker/exporter can CREATE in public schema';
  END IF;

  IF NOT has_table_privilege(runtime_role,'public.activities','SELECT')
     OR NOT has_table_privilege(runtime_role,'public.assignments','SELECT')
     OR has_table_privilege(runtime_role,'public.activities','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_login,'public.activities','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_role,'public.assignments','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_login,'public.assignments','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_role,'public.study_sessions','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_login,'public.study_sessions','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_role,'public.test_attempts','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_login,'public.test_attempts','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_role,'public.test_responses','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_login,'public.test_responses','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_role,'public.exam_results','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_login,'public.exam_results','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_role,'public.class_session_participants','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_login,'public.class_session_participants','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_role,'public.reviews','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_login,'public.reviews','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_role,'public.daily_routines','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_login,'public.daily_routines','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_role,'public.progress_snapshots','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_login,'public.progress_snapshots','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_role,'public.risk_assessments','INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_login,'public.risk_assessments','INSERT,UPDATE,DELETE') THEN
    RAISE EXCEPTION 'FAIL G16/G17 Runtime or Runtime login retains unapproved domain DML';
  END IF;

  IF NOT has_table_privilege(runtime_role,'public.students','SELECT')
     OR NOT has_table_privilege(runtime_role,'public.workspace_memberships','SELECT')
     OR NOT has_table_privilege(runtime_role,'public.membership_roles','SELECT')
     OR NOT has_table_privilege(runtime_role,'public.membership_permissions','SELECT')
     OR NOT has_table_privilege(runtime_role,'public.counselor_assignments','SELECT')
     OR NOT has_table_privilege(runtime_role,'public.student_guardian_links','SELECT')
     OR NOT has_table_privilege(runtime_role,'public.guardian_permissions','SELECT')
     OR has_table_privilege(runtime_role,'public.workspace_memberships','INSERT')
     OR has_table_privilege(runtime_role,'public.workspace_memberships','UPDATE')
     OR has_table_privilege(runtime_role,'public.membership_roles','INSERT')
     OR has_table_privilege(runtime_role,'public.membership_roles','UPDATE')
     OR has_table_privilege(runtime_role,'public.membership_roles','DELETE')
     OR has_table_privilege(runtime_role,'public.membership_permissions','INSERT')
     OR has_table_privilege(runtime_role,'public.membership_permissions','UPDATE')
     OR has_table_privilege(runtime_role,'public.membership_permissions','DELETE')
     OR has_table_privilege(runtime_role,'public.branches','INSERT')
     OR has_table_privilege(runtime_role,'public.branches','UPDATE')
     OR has_table_privilege(runtime_role,'public.counselor_assignments','INSERT')
     OR has_table_privilege(runtime_role,'public.counselor_assignments','UPDATE')
     OR has_table_privilege(runtime_role,'public.student_guardian_links','INSERT')
     OR has_table_privilege(runtime_role,'public.student_guardian_links','UPDATE')
     OR has_table_privilege(runtime_role,'public.guardian_permissions','INSERT')
     OR has_table_privilege(runtime_role,'public.guardian_permissions','UPDATE')
     OR has_table_privilege(runtime_role,'public.workspace_memberships','DELETE')
     OR has_table_privilege(runtime_role,'public.branches','DELETE')
     OR has_table_privilege(runtime_role,'public.counselor_assignments','DELETE')
     OR has_table_privilege(runtime_role,'public.student_guardian_links','DELETE')
     OR has_table_privilege(runtime_role,'public.guardian_permissions','DELETE')
     OR has_table_privilege(function_owner,'public.workspace_memberships','INSERT')
     OR has_table_privilege(function_owner,'public.workspace_memberships','UPDATE')
     OR has_table_privilege(function_owner,'public.membership_roles','INSERT')
     OR has_table_privilege(function_owner,'public.membership_roles','UPDATE')
     OR has_table_privilege(function_owner,'public.membership_permissions','INSERT')
     OR has_table_privilege(function_owner,'public.membership_permissions','UPDATE')
     OR has_table_privilege(function_owner,'public.counselor_assignments','UPDATE')
     OR has_table_privilege(function_owner,'public.student_guardian_links','UPDATE')
     OR has_table_privilege(function_owner,'public.guardian_permissions','UPDATE')
     OR NOT has_column_privilege(function_owner,'public.students','student_id','UPDATE')
     OR has_column_privilege(function_owner,'public.students','display_name','UPDATE')
     OR has_column_privilege(function_owner,'public.students','lifecycle_state','UPDATE')
     OR NOT has_column_privilege(function_owner,'public.enrollments','state','UPDATE')
     OR NOT has_column_privilege(function_owner,'public.enrollments','started_at','UPDATE')
     OR NOT has_column_privilege(function_owner,'public.workspace_capacity_counters','current_value','UPDATE')
     OR NOT has_column_privilege(function_owner,'public.credit_wallets','wallet_id','UPDATE')
     OR NOT has_column_privilege(function_owner,'public.credit_transactions','transaction_id','UPDATE')
     OR NOT has_column_privilege(function_owner,'public.activation_command_log','idempotency_key','UPDATE')
     OR has_table_privilege(runtime_role,'public.enrollments','UPDATE')
     OR has_table_privilege(runtime_role,'public.enrollments','DELETE')
     OR has_table_privilege(runtime_role,'public.students','DELETE')
     OR has_column_privilege(runtime_role,'public.students','lifecycle_state','UPDATE')
     OR NOT has_column_privilege(runtime_role,'public.students','display_name','UPDATE')
     OR has_table_privilege(runtime_role,'public.credit_transactions','INSERT')
     OR has_table_privilege(runtime_role,'public.capacity_events','INSERT')
     OR has_table_privilege(runtime_role,'public.activation_command_log','INSERT')
     OR has_table_privilege(runtime_role,'public.workspace_governance_events','SELECT')
     OR has_table_privilege(runtime_role,'public.workspace_governance_events','INSERT')
     OR has_table_privilege(function_owner,'public.workspace_governance_events','INSERT')
     OR has_table_privilege(function_owner,'public.workspace_governance_events','SELECT')
     OR has_table_privilege(function_owner,'public.membership_roles','DELETE')
     OR has_table_privilege(function_owner,'public.membership_permissions','DELETE')
     OR NOT has_table_privilege(governance_owner,'public.workspace_governance_events','SELECT')
     OR NOT has_table_privilege(governance_owner,'public.workspace_governance_events','INSERT')
     OR NOT has_table_privilege(governance_owner,'public.membership_roles','INSERT')
     OR NOT has_table_privilege(governance_owner,'public.membership_roles','DELETE')
     OR NOT has_table_privilege(governance_owner,'public.membership_permissions','UPDATE')
     OR NOT has_column_privilege(governance_owner,'public.workspace_memberships','status','UPDATE')
     OR has_table_privilege(governance_owner,'public.student_guardian_links','UPDATE')
     OR has_table_privilege(governance_owner,'public.guardian_permissions','UPDATE')
     OR has_function_privilege(runtime_role,'public.append_workspace_governance_event(uuid,text,uuid,text,uuid,text,text,text,text,bytea,jsonb,timestamptz)','EXECUTE')
     OR has_function_privilege(worker_role,'public.append_workspace_governance_event(uuid,text,uuid,text,uuid,text,text,text,text,bytea,jsonb,timestamptz)','EXECUTE')
     OR has_function_privilege(exporter_role,'public.append_workspace_governance_event(uuid,text,uuid,text,uuid,text,text,text,text,bytea,jsonb,timestamptz)','EXECUTE')
     OR NOT has_function_privilege(governance_owner,'public.append_workspace_governance_event(uuid,text,uuid,text,uuid,text,text,text,text,bytea,jsonb,timestamptz)','EXECUTE')
     OR has_table_privilege(runtime_role,'public.students','TRUNCATE')
     OR NOT has_table_privilege(function_owner,'public.audit_events','INSERT')
     OR has_table_privilege(function_owner,'public.audit_events','UPDATE') THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-09 runtime table privileges are too broad or incomplete';
  END IF;

  IF NOT has_table_privilege(worker_role,'public.in_app_notifications','SELECT')
     OR has_table_privilege(worker_role,'public.in_app_notifications','INSERT')
     OR has_table_privilege(worker_role,'public.in_app_notifications','UPDATE')
     OR has_table_privilege(worker_role,'public.in_app_notifications','DELETE')
     OR has_table_privilege(worker_role,'public.students','SELECT')
     OR has_table_privilege(exporter_role,'public.students','SELECT') THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-10 worker/exporter privileges exceed their scopes';
  END IF;

  -- WS-PRIV-CONTAIN-01 (Supervisor decision, G-16 revision 4). This REVERSES the previous H-02 assertion that the
  -- Runtime MUST hold EXECUTE on the production-intended activation wrapper. No application role - runtime, worker,
  -- exporter, or any of their INHERIT login roles - may execute it; only the dedicated NOLOGIN synthetic identity
  -- holds it. The capacity-function assertions are unchanged. Effective-privilege proof: workspace_lifecycle_containment_tests.sql.
  IF has_function_privilege(runtime_role, 'public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)', 'EXECUTE')
     OR has_function_privilege(replace(runtime_role,'_runtime','_worker'), 'public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)', 'EXECUTE')
     OR has_function_privilege(replace(runtime_role,'_runtime','_exporter'), 'public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)', 'EXECUTE')
     OR has_function_privilege(runtime_role||'_login', 'public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)', 'EXECUTE')
     OR has_function_privilege(replace(runtime_role,'_runtime','_worker')||'_login', 'public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)', 'EXECUTE')
     OR has_function_privilege(replace(runtime_role,'_runtime','_exporter')||'_login', 'public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)', 'EXECUTE')
     OR NOT has_function_privilege(replace(runtime_role,'_runtime','_synth_exec'), 'public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)', 'EXECUTE')
     OR has_function_privilege(runtime_role, 'public.adjust_workspace_capacity(text,integer,text,uuid,uuid,text)', 'EXECUTE')
     OR NOT has_function_privilege(function_owner, 'public.adjust_workspace_capacity(text,integer,text,uuid,uuid,text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-11 lifecycle containment: an application role can execute the activation wrapper, the synthetic identity cannot, or the capacity function grants are incorrect';
  END IF;

  IF NOT has_database_privilege(runtime_login,current_database(),'CONNECT')
     OR has_database_privilege(runtime_login,other_db,'CONNECT')
     OR has_database_privilege(other_runtime_login,current_database(),'CONNECT') THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-12 per-Workspace database CONNECT boundary is incorrect';
  END IF;

  SELECT count(*) INTO n
    FROM pg_proc p
    CROSS JOIN LATERAL aclexplode(COALESCE(p.proacl,acldefault('f',p.proowner))) acl
   WHERE p.oid IN (
     'public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)'::regprocedure,
     'public.adjust_workspace_capacity(text,integer,text,uuid,uuid,text)'::regprocedure
   )
     AND acl.grantee=0 AND acl.privilege_type='EXECUTE';
  IF n<>0 THEN RAISE EXCEPTION 'FAIL WS-ROLE-13 PUBLIC retains EXECUTE on privileged Workspace functions'; END IF;

  -- WS-DOM-01 / WS-DOM-03: guardian history tables are fail-closed for every runtime identity (no grant at all);
  -- the assessment version table is writable by the runtime like the other educational tables.
  IF has_table_privilege(runtime_role,'public.guardian_link_events','SELECT,INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_role,'public.guardian_permission_events','SELECT,INSERT,UPDATE,DELETE')
     OR has_table_privilege(runtime_role,'public.guardian_permissions_effective','INSERT,UPDATE,DELETE') THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-14 runtime holds a privilege on guardian history';
  END IF;
  IF NOT has_table_privilege(runtime_role,'public.test_definition_versions','SELECT')
     OR NOT has_table_privilege(runtime_role,'public.test_definition_versions','INSERT')
     OR has_table_privilege(runtime_role,'public.test_definition_versions','DELETE')
     OR has_table_privilege(runtime_role,'public.test_attempts','DELETE')
     OR has_table_privilege(runtime_role,'public.test_responses','DELETE') THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-15 unexpected runtime privilege on assessment tables';
  END IF;

  -- RUNTIME-WRITE-01: Runtime may publish a PlanVersion, but may not rewrite its content or ownership.
  IF NOT has_column_privilege(runtime_role,'public.student_plan_versions','status','UPDATE')
     OR NOT has_column_privilege(runtime_role,'public.student_plan_versions','published_at','UPDATE')
     OR NOT has_column_privilege(runtime_login,'public.student_plan_versions','status','UPDATE')
     OR NOT has_column_privilege(runtime_login,'public.student_plan_versions','published_at','UPDATE') THEN
    RAISE EXCEPTION 'FAIL RUNTIME-WRITE-01 Runtime PlanVersion UPDATE must be limited to status and published_at columns';
  END IF;
  FOR plan_column IN
    SELECT a.attname FROM pg_attribute a
     WHERE a.attrelid='public.student_plan_versions'::regclass
       AND a.attnum>0 AND NOT a.attisdropped
       AND a.attname NOT IN ('status','published_at')
  LOOP
    IF has_column_privilege(runtime_role,'public.student_plan_versions',plan_column,'UPDATE')
       OR has_column_privilege(runtime_login,'public.student_plan_versions',plan_column,'UPDATE') THEN
      RAISE EXCEPTION 'FAIL RUNTIME-WRITE-01 Runtime may UPDATE forbidden PlanVersion column %',plan_column;
    END IF;
  END LOOP;

  -- PHASE16-MASTERY-WRITE-01: mastery is a derived interpretation and is read-only in Phase 2.
  IF NOT has_table_privilege(runtime_role,'public.student_topic_mastery','SELECT')
     OR NOT has_table_privilege(runtime_login,'public.student_topic_mastery','SELECT')
     OR has_table_privilege(runtime_role,'public.student_topic_mastery','INSERT')
     OR has_table_privilege(runtime_role,'public.student_topic_mastery','UPDATE')
     OR has_table_privilege(runtime_role,'public.student_topic_mastery','DELETE')
     OR has_table_privilege(runtime_login,'public.student_topic_mastery','INSERT')
     OR has_table_privilege(runtime_login,'public.student_topic_mastery','UPDATE')
     OR has_table_privilege(runtime_login,'public.student_topic_mastery','DELETE') THEN
    RAISE EXCEPTION 'FAIL PHASE16-MASTERY-WRITE-01 Runtime must SELECT mastery but cannot perform table DML';
  END IF;
  FOR mastery_column IN
    SELECT a.attname FROM pg_attribute a
     WHERE a.attrelid='public.student_topic_mastery'::regclass
       AND a.attnum>0 AND NOT a.attisdropped
  LOOP
    IF has_column_privilege(runtime_role,'public.student_topic_mastery',mastery_column,'INSERT')
       OR has_column_privilege(runtime_role,'public.student_topic_mastery',mastery_column,'UPDATE')
       OR has_column_privilege(runtime_login,'public.student_topic_mastery',mastery_column,'INSERT')
       OR has_column_privilege(runtime_login,'public.student_topic_mastery',mastery_column,'UPDATE') THEN
      RAISE EXCEPTION 'FAIL PHASE16-MASTERY-WRITE-01 Runtime retains column DML on student_topic_mastery.%',mastery_column;
    END IF;
  END LOOP;

  -- NOTIFICATION-WRITE-01: no typed recipient/delivery command exists; notifications are read-only to app identities.
  IF NOT has_table_privilege(runtime_role,'public.in_app_notifications','SELECT')
     OR NOT has_table_privilege(runtime_login,'public.in_app_notifications','SELECT')
     OR NOT has_table_privilege(worker_role,'public.in_app_notifications','SELECT')
     OR NOT has_table_privilege(worker_login,'public.in_app_notifications','SELECT')
     OR has_table_privilege(runtime_role,'public.in_app_notifications','INSERT')
     OR has_table_privilege(runtime_role,'public.in_app_notifications','UPDATE')
     OR has_table_privilege(runtime_role,'public.in_app_notifications','DELETE')
     OR has_table_privilege(runtime_login,'public.in_app_notifications','INSERT')
     OR has_table_privilege(runtime_login,'public.in_app_notifications','UPDATE')
     OR has_table_privilege(runtime_login,'public.in_app_notifications','DELETE')
     OR has_table_privilege(worker_role,'public.in_app_notifications','INSERT')
     OR has_table_privilege(worker_role,'public.in_app_notifications','UPDATE')
     OR has_table_privilege(worker_role,'public.in_app_notifications','DELETE')
     OR has_table_privilege(worker_login,'public.in_app_notifications','INSERT')
     OR has_table_privilege(worker_login,'public.in_app_notifications','UPDATE')
     OR has_table_privilege(worker_login,'public.in_app_notifications','DELETE')
     OR has_table_privilege(exporter_role,'public.in_app_notifications','INSERT')
     OR has_table_privilege(exporter_role,'public.in_app_notifications','UPDATE')
     OR has_table_privilege(exporter_role,'public.in_app_notifications','DELETE')
     OR has_table_privilege(function_owner,'public.in_app_notifications','INSERT')
     OR has_table_privilege(function_owner,'public.in_app_notifications','UPDATE')
     OR has_table_privilege(function_owner,'public.in_app_notifications','DELETE') THEN
    RAISE EXCEPTION 'FAIL NOTIFICATION-WRITE-01 in_app_notifications must remain SELECT-only to Runtime/Worker and deny all app DML';
  END IF;
  FOR notification_column IN
    SELECT a.attname FROM pg_attribute a
     WHERE a.attrelid='public.in_app_notifications'::regclass
       AND a.attnum>0 AND NOT a.attisdropped
  LOOP
    IF has_column_privilege(runtime_role,'public.in_app_notifications',notification_column,'INSERT')
       OR has_column_privilege(runtime_role,'public.in_app_notifications',notification_column,'UPDATE')
       OR has_column_privilege(runtime_login,'public.in_app_notifications',notification_column,'INSERT')
       OR has_column_privilege(runtime_login,'public.in_app_notifications',notification_column,'UPDATE')
       OR has_column_privilege(worker_role,'public.in_app_notifications',notification_column,'INSERT')
       OR has_column_privilege(worker_role,'public.in_app_notifications',notification_column,'UPDATE')
       OR has_column_privilege(worker_login,'public.in_app_notifications',notification_column,'INSERT')
       OR has_column_privilege(worker_login,'public.in_app_notifications',notification_column,'UPDATE') THEN
      RAISE EXCEPTION 'FAIL NOTIFICATION-WRITE-01 application identity retains column DML on in_app_notifications.%',notification_column;
    END IF;
  END LOOP;

  -- NOTIFICATION-PREFERENCES-WRITE-01: no verified platform-user self-service command exists.
  IF NOT has_table_privilege(runtime_role,'public.notification_preferences','SELECT')
     OR NOT has_table_privilege(runtime_login,'public.notification_preferences','SELECT')
     OR NOT has_table_privilege(worker_role,'public.notification_preferences','SELECT')
     OR has_table_privilege(runtime_role,'public.notification_preferences','INSERT')
     OR has_table_privilege(runtime_role,'public.notification_preferences','UPDATE')
     OR has_table_privilege(runtime_role,'public.notification_preferences','DELETE')
     OR has_table_privilege(runtime_login,'public.notification_preferences','INSERT')
     OR has_table_privilege(runtime_login,'public.notification_preferences','UPDATE')
     OR has_table_privilege(runtime_login,'public.notification_preferences','DELETE')
     OR has_table_privilege(worker_role,'public.notification_preferences','INSERT')
     OR has_table_privilege(worker_role,'public.notification_preferences','UPDATE')
     OR has_table_privilege(worker_role,'public.notification_preferences','DELETE')
     OR has_table_privilege(worker_login,'public.notification_preferences','INSERT')
     OR has_table_privilege(worker_login,'public.notification_preferences','UPDATE')
     OR has_table_privilege(worker_login,'public.notification_preferences','DELETE')
     OR has_table_privilege(exporter_role,'public.notification_preferences','INSERT')
     OR has_table_privilege(exporter_role,'public.notification_preferences','UPDATE')
     OR has_table_privilege(exporter_role,'public.notification_preferences','DELETE')
     OR has_table_privilege(function_owner,'public.notification_preferences','INSERT')
     OR has_table_privilege(function_owner,'public.notification_preferences','UPDATE')
     OR has_table_privilege(function_owner,'public.notification_preferences','DELETE') THEN
    RAISE EXCEPTION 'FAIL NOTIFICATION-PREFERENCES-WRITE-01 preferences must be readable but app DML denied pending verified self principal';
  END IF;
  FOR preference_column IN
    SELECT a.attname FROM pg_attribute a
     WHERE a.attrelid='public.notification_preferences'::regclass
       AND a.attnum>0 AND NOT a.attisdropped
  LOOP
    IF has_column_privilege(runtime_role,'public.notification_preferences',preference_column,'INSERT')
       OR has_column_privilege(runtime_role,'public.notification_preferences',preference_column,'UPDATE')
       OR has_column_privilege(runtime_login,'public.notification_preferences',preference_column,'INSERT')
       OR has_column_privilege(runtime_login,'public.notification_preferences',preference_column,'UPDATE')
       OR has_column_privilege(worker_role,'public.notification_preferences',preference_column,'INSERT')
       OR has_column_privilege(worker_role,'public.notification_preferences',preference_column,'UPDATE')
       OR has_column_privilege(worker_login,'public.notification_preferences',preference_column,'INSERT')
       OR has_column_privilege(worker_login,'public.notification_preferences',preference_column,'UPDATE') THEN
      RAISE EXCEPTION 'FAIL NOTIFICATION-PREFERENCES-WRITE-01 app identity retains column DML on notification_preferences.%',preference_column;
    END IF;
  END LOOP;

  -- FILE-OBJECT-WRITE-01: no approved ingestion/scanning/key-management writer exists.
  IF NOT has_table_privilege(runtime_role,'public.private_file_objects','SELECT')
     OR NOT has_table_privilege(runtime_login,'public.private_file_objects','SELECT')
     OR has_table_privilege(runtime_role,'public.private_file_objects','INSERT')
     OR has_table_privilege(runtime_role,'public.private_file_objects','UPDATE')
     OR has_table_privilege(runtime_role,'public.private_file_objects','DELETE')
     OR has_table_privilege(runtime_login,'public.private_file_objects','INSERT')
     OR has_table_privilege(runtime_login,'public.private_file_objects','UPDATE')
     OR has_table_privilege(runtime_login,'public.private_file_objects','DELETE')
     OR has_table_privilege(worker_role,'public.private_file_objects','INSERT')
     OR has_table_privilege(worker_role,'public.private_file_objects','UPDATE')
     OR has_table_privilege(worker_role,'public.private_file_objects','DELETE')
     OR has_table_privilege(exporter_role,'public.private_file_objects','INSERT')
     OR has_table_privilege(exporter_role,'public.private_file_objects','UPDATE')
     OR has_table_privilege(exporter_role,'public.private_file_objects','DELETE')
     OR has_table_privilege(function_owner,'public.private_file_objects','INSERT')
     OR has_table_privilege(function_owner,'public.private_file_objects','UPDATE')
     OR has_table_privilege(function_owner,'public.private_file_objects','DELETE') THEN
    RAISE EXCEPTION 'FAIL FILE-OBJECT-WRITE-01 private_file_objects must be read-only to application identities';
  END IF;
  FOR file_column IN
    SELECT a.attname FROM pg_attribute a
     WHERE a.attrelid='public.private_file_objects'::regclass
       AND a.attnum>0 AND NOT a.attisdropped
  LOOP
    IF has_column_privilege(runtime_role,'public.private_file_objects',file_column,'INSERT')
       OR has_column_privilege(runtime_role,'public.private_file_objects',file_column,'UPDATE')
       OR has_column_privilege(runtime_login,'public.private_file_objects',file_column,'INSERT')
       OR has_column_privilege(runtime_login,'public.private_file_objects',file_column,'UPDATE') THEN
      RAISE EXCEPTION 'FAIL FILE-OBJECT-WRITE-01 Runtime retains column DML on private_file_objects.%',file_column;
    END IF;
  END LOOP;

  -- H-02: the Runtime holds only the fail-closed production path, never the synthetic one.
  IF has_function_privilege(runtime_role,
       'public.activate_student_enrollment_synthetic(text,uuid,uuid,bigint,bigint,uuid,timestamptz)','EXECUTE')
     OR has_function_privilege(runtime_role,'public.resolve_student_entitlement_period(uuid,bigint,timestamptz)','EXECUTE') THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-18 runtime holds the synthetic activation path';
  END IF;
  IF NOT has_function_privilege('ws_'||current_setting('app.workspace_key')||'_synth_exec',
       'public.activate_student_enrollment_synthetic(text,uuid,uuid,bigint,bigint,uuid,timestamptz)','EXECUTE') THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-19 the synthetic activation identity lost its own grant';
  END IF;
  IF NOT has_table_privilege(runtime_role,'public.test_definition_version_questions','INSERT')
     OR has_table_privilege(runtime_role,'public.test_definition_version_questions','DELETE') THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-16 unexpected runtime privilege on version question membership';
  END IF;

  RAISE NOTICE 'PASS WS-ROLE-01..16,18,19 per-Workspace ownership, role, grant and database isolation assertions (WS-ROLE-17 is reported separately below)';
END $role_test$;

-- WS-ROLE-17: the runtime role HOLDS INSERT/UPDATE on question membership, and is still refused by the
-- trigger once the version is published. Privilege is not the boundary; the guard is.
DO $pub$
DECLARE runtime_role text := 'ws_'||current_setting('app.workspace_key')||'_runtime'; v uuid; q uuid; ok boolean := false;
BEGIN
  SELECT q2.version_id, q2.version_question_id INTO v, q
    FROM public.test_definition_version_questions q2
    JOIN public.test_definition_versions dv ON dv.version_id=q2.version_id AND dv.status='published' LIMIT 1;
  IF v IS NULL THEN
    RAISE NOTICE 'SKIP WS-ROLE-17 no published version in this database (this mirror run is NOT counted as a pass; WS-ROLE-17 executes in the other database of this step)';
    RETURN;
  END IF;
  BEGIN
    EXECUTE format('SET LOCAL ROLE %I', runtime_role);
    BEGIN
      EXECUTE format('UPDATE public.test_definition_version_questions SET item_ref=%L WHERE version_question_id=%L','role-forged',q);
    EXCEPTION WHEN check_violation THEN ok := true;
    END;
    RESET ROLE;
  EXCEPTION WHEN OTHERS THEN RESET ROLE; RAISE;
  END;
  IF NOT ok THEN RAISE EXCEPTION 'FAIL WS-ROLE-17 runtime role changed published question membership'; END IF;
  RAISE NOTICE 'PASS WS-ROLE-17 runtime role holds the grant but cannot change published question membership';
END $pub$;


-- RUNTIME-WRITE-01 effective privilege diagnostic.
-- Reports table-level and column-only write surfaces for every application identity,
-- including inherited LOGIN identities. This is visibility only, never an allowlist.
DO $runtime_write_matrix$
DECLARE
  runtime_role text := 'ws_'||current_setting('app.workspace_key')||'_runtime';
  runtime_login text := 'ws_'||current_setting('app.workspace_key')||'_runtime_login';
  worker_role text := 'ws_'||current_setting('app.workspace_key')||'_worker';
  worker_login text := 'ws_'||current_setting('app.workspace_key')||'_worker_login';
  exporter_role text := 'ws_'||current_setting('app.workspace_key')||'_exporter';
  exporter_login text := 'ws_'||current_setting('app.workspace_key')||'_exporter_login';
  function_owner text := 'ws_'||current_setting('app.workspace_key')||'_function_owner';
  principal record;
  identity_name text;
  protected_table text;
  protected_column text;
  t record;
  c record;
BEGIN
  -- PUBLIC must never retain table-level or column-level write grants on Workspace data.
  -- REVOKE ALL ON TABLE does not make an explicit column-ACL audit redundant.
  IF EXISTS (
    SELECT 1
      FROM pg_class cl
      JOIN pg_namespace ns ON ns.oid=cl.relnamespace
      CROSS JOIN LATERAL aclexplode(COALESCE(cl.relacl,acldefault('r',cl.relowner))) acl
     WHERE ns.nspname='public' AND cl.relkind IN ('r','p')
       AND acl.grantee=0
       AND acl.privilege_type IN ('INSERT','UPDATE','DELETE','TRUNCATE')
  ) THEN
    RAISE EXCEPTION 'FAIL RUNTIME-WRITE-01 PUBLIC retains table-level write privilege on a public table';
  END IF;
  IF EXISTS (
    SELECT 1
      FROM pg_attribute a
      JOIN pg_class cl ON cl.oid=a.attrelid
      JOIN pg_namespace ns ON ns.oid=cl.relnamespace
      CROSS JOIN LATERAL aclexplode(a.attacl) acl
     WHERE ns.nspname='public' AND cl.relkind IN ('r','p')
       AND a.attnum>0 AND NOT a.attisdropped
       AND acl.grantee=0 AND acl.privilege_type IN ('INSERT','UPDATE')
  ) THEN
    RAISE EXCEPTION 'FAIL RUNTIME-WRITE-01 PUBLIC retains column-level INSERT/UPDATE privilege on a public table';
  END IF;

  -- Sequence ACLs are a separate write surface (USAGE/UPDATE can permit nextval/setval).
  IF EXISTS (
    SELECT 1
      FROM pg_class seq
      JOIN pg_namespace ns ON ns.oid=seq.relnamespace
      CROSS JOIN LATERAL aclexplode(COALESCE(seq.relacl,acldefault('S',seq.relowner))) acl
     WHERE ns.nspname='public' AND seq.relkind='S'
       AND acl.grantee=0
       AND acl.privilege_type IN ('USAGE','UPDATE')
  ) THEN
    RAISE EXCEPTION 'FAIL RUNTIME-WRITE-01 PUBLIC retains USAGE/UPDATE privilege on a public sequence';
  END IF;

  -- Assert that the eleven policy-protected source/lifecycle tables remain non-writable
  -- by all ordinary application roles, not just the Runtime group role.
  FOREACH identity_name IN ARRAY ARRAY[
    runtime_role,runtime_login,worker_role,worker_login,
    exporter_role,exporter_login,function_owner
  ] LOOP
    FOREACH protected_table IN ARRAY ARRAY[
      'activities','assignments','study_sessions','test_attempts','test_responses',
      'exam_results','class_session_participants','reviews','daily_routines',
      'progress_snapshots','risk_assessments'
    ] LOOP
      IF has_table_privilege(identity_name,format('public.%I',protected_table),'INSERT')
         OR has_table_privilege(identity_name,format('public.%I',protected_table),'UPDATE')
         OR has_table_privilege(identity_name,format('public.%I',protected_table),'DELETE') THEN
        RAISE EXCEPTION
          'FAIL RUNTIME-WRITE-01 protected table % retains table-level DML for effective identity %',
          protected_table,identity_name;
      END IF;

      -- Column grants can survive a table-level REVOKE; fail closed on those too.
      FOR protected_column IN
        SELECT a.attname
          FROM pg_attribute a
         WHERE a.attrelid=format('public.%I',protected_table)::regclass
           AND a.attnum>0 AND NOT a.attisdropped
      LOOP
        IF has_column_privilege(identity_name,format('public.%I',protected_table),
                                protected_column,'INSERT')
           OR has_column_privilege(identity_name,format('public.%I',protected_table),
                                   protected_column,'UPDATE') THEN
          RAISE EXCEPTION
            'FAIL RUNTIME-WRITE-01 protected table %.% retains column DML for effective identity %',
            protected_table,protected_column,identity_name;
        END IF;
      END LOOP;
    END LOOP;
  END LOOP;

  -- Emit effective grants separately for group roles and their LOGIN members so direct,
  -- inherited, PUBLIC and column-level privilege paths are visible in CI.
  FOR principal IN
    SELECT * FROM (VALUES
      (runtime_role,'runtime_group'),
      (runtime_login,'runtime_login'),
      (worker_role,'worker_group'),
      (worker_login,'worker_login'),
      (exporter_role,'exporter_group'),
      (exporter_login,'exporter_login'),
      (function_owner,'function_owner')
    ) AS identities(role_name,identity_label)
  LOOP
    FOR t IN
      SELECT cl.oid,ns.nspname,cl.relname
        FROM pg_class cl JOIN pg_namespace ns ON ns.oid=cl.relnamespace
       WHERE ns.nspname='public' AND cl.relkind IN ('r','p')
       ORDER BY cl.relname
    LOOP
      IF has_table_privilege(principal.role_name,t.oid,'INSERT')
         OR has_table_privilege(principal.role_name,t.oid,'UPDATE')
         OR has_table_privilege(principal.role_name,t.oid,'DELETE')
         OR has_table_privilege(principal.role_name,t.oid,'TRUNCATE')
         OR has_table_privilege(principal.role_name,t.oid,'REFERENCES')
         OR has_table_privilege(principal.role_name,t.oid,'TRIGGER') THEN
        RAISE NOTICE
          'APP_WRITE_TABLE_MATRIX identity=% role=% table=%.% INSERT=% UPDATE=% DELETE=% TRUNCATE=% REFERENCES=% TRIGGER=%',
          principal.identity_label,principal.role_name,t.nspname,t.relname,
          has_table_privilege(principal.role_name,t.oid,'INSERT'),
          has_table_privilege(principal.role_name,t.oid,'UPDATE'),
          has_table_privilege(principal.role_name,t.oid,'DELETE'),
          has_table_privilege(principal.role_name,t.oid,'TRUNCATE'),
          has_table_privilege(principal.role_name,t.oid,'REFERENCES'),
          has_table_privilege(principal.role_name,t.oid,'TRIGGER');
      END IF;
    END LOOP;

    FOR c IN
      SELECT ns.nspname,cl.relname,a.attname,cl.oid
        FROM pg_attribute a
        JOIN pg_class cl ON cl.oid=a.attrelid
        JOIN pg_namespace ns ON ns.oid=cl.relnamespace
       WHERE ns.nspname='public' AND cl.relkind IN ('r','p')
         AND a.attnum>0 AND NOT a.attisdropped
         AND (
           (NOT has_table_privilege(principal.role_name,cl.oid,'INSERT')
             AND has_column_privilege(principal.role_name,cl.oid,a.attname,'INSERT'))
           OR
           (NOT has_table_privilege(principal.role_name,cl.oid,'UPDATE')
             AND has_column_privilege(principal.role_name,cl.oid,a.attname,'UPDATE'))
         )
       ORDER BY cl.relname,a.attnum
    LOOP
      RAISE NOTICE
        'APP_WRITE_COLUMN_MATRIX identity=% role=% table=%.% column=% INSERT=% UPDATE=%',
        principal.identity_label,principal.role_name,c.nspname,c.relname,c.attname,
        has_column_privilege(principal.role_name,c.oid,c.attname,'INSERT'),
        has_column_privilege(principal.role_name,c.oid,c.attname,'UPDATE');
    END LOOP;
  END LOOP;
END $runtime_write_matrix$;

-- RUNTIME-WRITE-01 extended privilege-surface diagnostic.
-- Visibility only: enumerate Workspace role graph, schema/database privileges, sequence
-- privileges and SECURITY DEFINER EXECUTE reachability. This is deliberately not an
-- allowlist until each command/identity has an approved authority contract.
DO $runtime_privilege_surface$
DECLARE
  prefix text := 'ws_'||current_setting('app.workspace_key')||'_%';
  r record;
  s record;
  p record;
  v_effective text;
BEGIN
  RAISE NOTICE 'WS_PUBLIC_SCHEMA_DATABASE public_create=% database_connect=% database_create=% database_temporary=%',
    has_schema_privilege('public','public','CREATE'),
    has_database_privilege('public',current_database(),'CONNECT'),
    has_database_privilege('public',current_database(),'CREATE'),
    has_database_privilege('public',current_database(),'TEMPORARY');

  FOR r IN
    SELECT oid,rolname,rolcanlogin,rolinherit,rolsuper,rolcreatedb,rolcreaterole,
           rolreplication,rolbypassrls,
           has_schema_privilege(oid,'public','USAGE') AS schema_usage,
           has_schema_privilege(oid,'public','CREATE') AS schema_create,
           has_database_privilege(oid,current_database(),'CONNECT') AS db_connect,
           has_database_privilege(oid,current_database(),'CREATE') AS db_create,
           has_database_privilege(oid,current_database(),'TEMPORARY') AS db_temporary
      FROM pg_roles
     WHERE rolname LIKE prefix
     ORDER BY rolname
  LOOP
    RAISE NOTICE
      'WS_ROLE_PRIVILEGE_SURFACE role=% login=% inherit=% super=% createdb=% createrole=% replication=% bypassrls=% schema_usage=% schema_create=% db_connect=% db_create=% db_temporary=%',
      r.rolname,r.rolcanlogin,r.rolinherit,r.rolsuper,r.rolcreatedb,r.rolcreaterole,
      r.rolreplication,r.rolbypassrls,r.schema_usage,r.schema_create,
      r.db_connect,r.db_create,r.db_temporary;
  END LOOP;

  FOR r IN
    SELECT member_role.rolname AS member_name,granted_role.rolname AS granted_name,m.admin_option
      FROM pg_auth_members m
      JOIN pg_roles member_role ON member_role.oid=m.member
      JOIN pg_roles granted_role ON granted_role.oid=m.roleid
     WHERE member_role.rolname LIKE prefix OR granted_role.rolname LIKE prefix
     ORDER BY member_role.rolname,granted_role.rolname
  LOOP
    RAISE NOTICE 'WS_ROLE_MEMBERSHIP member=% granted_role=% admin_option=%',
      r.member_name,r.granted_name,r.admin_option;
  END LOOP;

  FOR s IN
    SELECT seq.oid,ns.nspname,seq.relname
      FROM pg_class seq
      JOIN pg_namespace ns ON ns.oid=seq.relnamespace
     WHERE ns.nspname='public' AND seq.relkind='S'
     ORDER BY seq.relname
  LOOP
    SELECT string_agg(
             format('%s[USAGE=%s,SELECT=%s,UPDATE=%s]',
               pr.rolname,
               has_sequence_privilege(pr.oid,s.oid,'USAGE'),
               has_sequence_privilege(pr.oid,s.oid,'SELECT'),
               has_sequence_privilege(pr.oid,s.oid,'UPDATE')),
             '; ' ORDER BY pr.rolname)
      INTO v_effective
      FROM pg_roles pr
     WHERE pr.rolname LIKE prefix
       AND (has_sequence_privilege(pr.oid,s.oid,'USAGE')
         OR has_sequence_privilege(pr.oid,s.oid,'SELECT')
         OR has_sequence_privilege(pr.oid,s.oid,'UPDATE'));
    IF v_effective IS NOT NULL THEN
      RAISE NOTICE 'WS_SEQUENCE_PRIVILEGE sequence=public.% effective_roles=%',s.relname,v_effective;
    END IF;
  END LOOP;

  FOR p IN
    SELECT f.oid,
           f.oid::regprocedure::text AS signature,
           pg_get_userbyid(f.proowner) AS owner_name,
           COALESCE(array_to_string(f.proconfig,','),'(default)') AS pinned_config,
           COALESCE(string_agg(
             CASE WHEN acl.grantee=0 THEN 'PUBLIC' ELSE acl.grantee::regrole::text END
               ||':'||acl.privilege_type,
             ', ' ORDER BY acl.grantee,acl.privilege_type),'none') AS direct_execute_acl
      FROM pg_proc f
      JOIN pg_namespace ns ON ns.oid=f.pronamespace
      LEFT JOIN LATERAL aclexplode(COALESCE(f.proacl,acldefault('f',f.proowner))) acl ON true
     WHERE ns.nspname='public' AND f.prosecdef AND f.prokind IN ('f','p')
     GROUP BY f.oid,f.proowner,f.proconfig
     ORDER BY f.oid::regprocedure::text
  LOOP
    SELECT string_agg(pr.rolname,', ' ORDER BY pr.rolname)
      INTO v_effective
      FROM pg_roles pr
     WHERE pr.rolname LIKE prefix
       AND has_function_privilege(pr.oid,p.oid,'EXECUTE');
    RAISE NOTICE
      'WS_SECURITY_DEFINER_EXECUTE function=% owner=% config=% direct_acl=% public_execute=% effective_workspace_roles=%',
      p.signature,p.owner_name,p.pinned_config,p.direct_execute_acl,
      has_function_privilege('public',p.oid,'EXECUTE'),COALESCE(v_effective,'none');
  END LOOP;
END $runtime_privilege_surface$;


-- RUNTIME-WRITE-01 non-public schema inventory.
-- The preceding diagnostic is intentionally scoped to public. This second read-only pass
-- reports effective Workspace-role access in every other non-system schema in this database,
-- including extension schemas. It is visibility evidence, not an authority allowlist.
DO $runtime_nonpublic_surface$
DECLARE
  prefix text := 'ws_'||current_setting('app.workspace_key')||'_%';
  r record;
  p record;
  v_effective text;
BEGIN
  FOR r IN
    SELECT ns.nspname,pr.rolname,
           has_schema_privilege(pr.oid,ns.oid,'USAGE') AS schema_usage,
           has_schema_privilege(pr.oid,ns.oid,'CREATE') AS schema_create
      FROM pg_namespace ns CROSS JOIN pg_roles pr
     WHERE ns.nspname NOT IN ('public','pg_catalog','information_schema')
       AND ns.nspname NOT LIKE 'pg_%'
       AND pr.rolname LIKE prefix
       AND (has_schema_privilege(pr.oid,ns.oid,'USAGE')
         OR has_schema_privilege(pr.oid,ns.oid,'CREATE'))
     ORDER BY ns.nspname,pr.rolname
  LOOP
    RAISE NOTICE 'WS_NONPUBLIC_SCHEMA_PRIVILEGE schema=% role=% usage=% create=%',
      r.nspname,r.rolname,r.schema_usage,r.schema_create;
  END LOOP;

  FOR r IN
    SELECT ns.nspname,c.relname,pr.rolname,
           has_table_privilege(pr.oid,c.oid,'SELECT') AS can_select,
           has_table_privilege(pr.oid,c.oid,'INSERT') AS can_insert,
           has_table_privilege(pr.oid,c.oid,'UPDATE') AS can_update,
           has_table_privilege(pr.oid,c.oid,'DELETE') AS can_delete,
           has_table_privilege(pr.oid,c.oid,'TRUNCATE') AS can_truncate,
           has_table_privilege(pr.oid,c.oid,'REFERENCES') AS can_reference,
           has_table_privilege(pr.oid,c.oid,'TRIGGER') AS can_trigger
      FROM pg_class c
      JOIN pg_namespace ns ON ns.oid=c.relnamespace
      CROSS JOIN pg_roles pr
     WHERE ns.nspname NOT IN ('public','pg_catalog','information_schema')
       AND ns.nspname NOT LIKE 'pg_%'
       AND c.relkind IN ('r','p','v','m','f')
       AND pr.rolname LIKE prefix
       AND (has_table_privilege(pr.oid,c.oid,'SELECT')
         OR has_table_privilege(pr.oid,c.oid,'INSERT')
         OR has_table_privilege(pr.oid,c.oid,'UPDATE')
         OR has_table_privilege(pr.oid,c.oid,'DELETE')
         OR has_table_privilege(pr.oid,c.oid,'TRUNCATE')
         OR has_table_privilege(pr.oid,c.oid,'REFERENCES')
         OR has_table_privilege(pr.oid,c.oid,'TRIGGER'))
     ORDER BY ns.nspname,c.relname,pr.rolname
  LOOP
    RAISE NOTICE
      'WS_NONPUBLIC_RELATION_PRIVILEGE relation=%.% role=% select=% insert=% update=% delete=% truncate=% references=% trigger=%',
      r.nspname,r.relname,r.rolname,r.can_select,r.can_insert,r.can_update,
      r.can_delete,r.can_truncate,r.can_reference,r.can_trigger;
  END LOOP;

  FOR r IN
    SELECT ns.nspname,seq.relname,pr.rolname,
           has_sequence_privilege(pr.oid,seq.oid,'USAGE') AS can_use,
           has_sequence_privilege(pr.oid,seq.oid,'SELECT') AS can_select,
           has_sequence_privilege(pr.oid,seq.oid,'UPDATE') AS can_update
      FROM pg_class seq
      JOIN pg_namespace ns ON ns.oid=seq.relnamespace
      CROSS JOIN pg_roles pr
     WHERE ns.nspname NOT IN ('public','pg_catalog','information_schema')
       AND ns.nspname NOT LIKE 'pg_%'
       AND seq.relkind='S'
       AND pr.rolname LIKE prefix
       AND (has_sequence_privilege(pr.oid,seq.oid,'USAGE')
         OR has_sequence_privilege(pr.oid,seq.oid,'SELECT')
         OR has_sequence_privilege(pr.oid,seq.oid,'UPDATE'))
     ORDER BY ns.nspname,seq.relname,pr.rolname
  LOOP
    RAISE NOTICE 'WS_NONPUBLIC_SEQUENCE_PRIVILEGE sequence=%.% role=% usage=% select=% update=%',
      r.nspname,r.relname,r.rolname,r.can_use,r.can_select,r.can_update;
  END LOOP;

  FOR p IN
    SELECT f.oid,f.oid::regprocedure::text AS signature,
           ns.nspname,pg_get_userbyid(f.proowner) AS owner_name,
           COALESCE(array_to_string(f.proconfig,','),'(default)') AS pinned_config,
           COALESCE(string_agg(
             CASE WHEN acl.grantee=0 THEN 'PUBLIC' ELSE acl.grantee::regrole::text END
               ||':'||acl.privilege_type,
             ', ' ORDER BY acl.grantee,acl.privilege_type),'none') AS direct_execute_acl
      FROM pg_proc f
      JOIN pg_namespace ns ON ns.oid=f.pronamespace
      LEFT JOIN LATERAL aclexplode(COALESCE(f.proacl,acldefault('f',f.proowner))) acl ON true
     WHERE ns.nspname NOT IN ('public','pg_catalog','information_schema')
       AND ns.nspname NOT LIKE 'pg_%'
       AND f.prosecdef AND f.prokind IN ('f','p')
     GROUP BY f.oid,f.proowner,f.proconfig,ns.nspname
     ORDER BY ns.nspname,f.oid::regprocedure::text
  LOOP
    SELECT string_agg(pr.rolname,', ' ORDER BY pr.rolname)
      INTO v_effective
      FROM pg_roles pr
     WHERE pr.rolname LIKE prefix
       AND has_function_privilege(pr.oid,p.oid,'EXECUTE');
    RAISE NOTICE
      'WS_NONPUBLIC_SECURITY_DEFINER schema=% function=% owner=% config=% direct_acl=% public_execute=% effective_workspace_roles=%',
      p.nspname,p.signature,p.owner_name,p.pinned_config,p.direct_execute_acl,
      has_function_privilege('public',p.oid,'EXECUTE'),COALESCE(v_effective,'none');
  END LOOP;
END $runtime_nonpublic_surface$;


-- Transfer write-barrier internals are callable only by the dedicated NOLOGIN freeze owner.
-- This prevents Runtime from using the SECURITY DEFINER predicate as a cross-counselor status oracle.
DO $transfer_barrier_acl$
DECLARE
  k text := current_setting('app.workspace_key');
  fo text := 'ws_'||current_setting('app.workspace_key')||'_freeze_owner';
  fn text := 'ws_'||current_setting('app.workspace_key')||'_function_owner';
  app_roles text[] := ARRAY[
    'ws_'||current_setting('app.workspace_key')||'_runtime',
    'ws_'||current_setting('app.workspace_key')||'_worker',
    'ws_'||current_setting('app.workspace_key')||'_exporter',
    'ws_'||current_setting('app.workspace_key')||'_runtime_login',
    'ws_'||current_setting('app.workspace_key')||'_worker_login',
    'ws_'||current_setting('app.workspace_key')||'_exporter_login'
  ];
  r text;
  barrier_oid oid := to_regprocedure('public.student_write_barrier()');
  assert_oid oid := to_regprocedure('public.assert_student_not_frozen(uuid)');
  resolve_oid oid := to_regprocedure('public.resolve_student_for_barrier(text,uuid)');
  cfg text[];
BEGIN
  IF barrier_oid IS NULL OR assert_oid IS NULL OR resolve_oid IS NULL THEN
    RAISE NOTICE 'SKIP WS-ROLE-TRANSFER-BARRIER: transfer freeze draft not loaded in this fixture';
    RETURN;
  END IF;

  SELECT proconfig INTO cfg FROM pg_proc WHERE oid=barrier_oid;
  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p
     WHERE p.oid=barrier_oid AND p.prosecdef
       AND p.proowner=fo::regrole
       AND p.proconfig @> ARRAY['search_path=pg_catalog, pg_temp']
  ) THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-TRANSFER-BARRIER trigger must be SECURITY DEFINER, pinned, and owned by freeze owner';
  END IF;

  IF has_function_privilege('public',assert_oid,'EXECUTE')
     OR has_function_privilege('public',resolve_oid,'EXECUTE')
     OR NOT has_function_privilege(fo,assert_oid,'EXECUTE')
     OR NOT has_function_privilege(fo,resolve_oid,'EXECUTE')
     OR NOT has_function_privilege(fn,resolve_oid,'EXECUTE') THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-TRANSFER-BARRIER internal helpers must be private to freeze owner';
  END IF;

  FOREACH r IN ARRAY app_roles LOOP
    IF has_function_privilege(r,assert_oid,'EXECUTE')
       OR has_function_privilege(r,resolve_oid,'EXECUTE')
       OR pg_has_role(r,fo,'MEMBER')
       OR pg_has_role(r,fo,'USAGE') THEN
      RAISE EXCEPTION 'FAIL WS-ROLE-TRANSFER-BARRIER application role % can invoke or assume freeze internals',r;
    END IF;
  END LOOP;
  RAISE NOTICE 'PASS WS-ROLE-TRANSFER-BARRIER internal predicate/resolver are private; trigger executes as pinned freeze owner';
END $transfer_barrier_acl$;


-- The Phase 2 destructive-disposition gate is not an application query endpoint.
-- Until a separately approved command exists, only its NOLOGIN Function Owner may execute it.
DO $retention_gate_acl$
DECLARE
  k text := current_setting('app.workspace_key');
  fn text := 'ws_'||current_setting('app.workspace_key')||'_function_owner';
  app_roles text[] := ARRAY[
    'ws_'||current_setting('app.workspace_key')||'_runtime',
    'ws_'||current_setting('app.workspace_key')||'_worker',
    'ws_'||current_setting('app.workspace_key')||'_exporter',
    'ws_'||current_setting('app.workspace_key')||'_runtime_login',
    'ws_'||current_setting('app.workspace_key')||'_worker_login',
    'ws_'||current_setting('app.workspace_key')||'_exporter_login'
  ];
  r text;
  gate_oid oid := to_regprocedure('public.assert_destructive_disposition_allowed(text,uuid,text)');
BEGIN
  IF gate_oid IS NULL THEN
    RAISE NOTICE 'SKIP WS-ROLE-RETENTION-GATE: operations draft not loaded in this fixture';
    RETURN;
  END IF;
  IF has_function_privilege('public',gate_oid,'EXECUTE')
     OR NOT has_function_privilege(fn,gate_oid,'EXECUTE')
     OR (SELECT proowner FROM pg_proc WHERE oid=gate_oid)<>fn::regrole THEN
    RAISE EXCEPTION 'FAIL WS-ROLE-RETENTION-GATE destructive disposition gate must be private to Function Owner';
  END IF;
  FOREACH r IN ARRAY app_roles LOOP
    IF has_function_privilege(r,gate_oid,'EXECUTE') THEN
      RAISE EXCEPTION 'FAIL WS-ROLE-RETENTION-GATE application role % can query protected retention/legal-hold state',r;
    END IF;
  END LOOP;
  RAISE NOTICE 'PASS WS-ROLE-RETENTION-GATE destructive disposition gate is not publicly or application-executable';
END $retention_gate_acl$;
