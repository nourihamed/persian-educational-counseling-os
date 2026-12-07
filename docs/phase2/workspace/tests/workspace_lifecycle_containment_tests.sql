-- WS-PRIV-CONTAIN-01 — effective privilege containment of the lifecycle commands. Synthetic only (D-014).
--
-- Supervisor decision (G-16 revision 4): NO application role may execute a lifecycle command until
-- authenticated-principal binding (WS-ISO-01) and object-level authorization are implemented and independently
-- reviewed. The commands are:
--   activate_student_enrollment            (the production-intended wrapper; fails closed while OQ-CRD-3 is open)
--   activate_student_enrollment_synthetic
--   archive_student_enrollment
--   reactivate_student_enrollment
--
-- Run on a database loaded in this order, then:
--   workspace_schema_draft.sql, workspace_activation_transactions.sql, workspace_governance_events_draft.sql,
--   workspace_archive_transactions.sql, workspace_roles_setup_draft.sql  (-v workspace_key)
--   psql -v ON_ERROR_STOP=1 -v workspace_key=<key> -d <db> -f workspace_lifecycle_containment_tests.sql
--
-- WHAT THIS PROVES, AND WHAT IT DOES NOT
--   * It reads the EFFECTIVE privileges from the catalog (aclexplode, has_function_privilege through the login
--     roles' INHERIT membership, pg_has_role, pg_auth_members), and it ATTEMPTS the calls as each application
--     identity. It does not rely on the grants that were issued.
--   * NOLOGIN is not treated as proof that nothing can assume the synthetic identity. The tests check that the
--     identity has no member and no membership, that no other non-superuser role can become it, that no role-level
--     or database-level setting makes a session assume it, and that it owns no object (so no SECURITY DEFINER
--     function of its own could lend it out).
--   * A superuser can always become any role. That is outside what a database privilege test can prove and is an
--     operational control (who holds superuser), stated here and not claimed.
--   * The SYNTHETIC identity is tested separately (LCP-09): it must be able to reach each command body.
--   * Which actor predicate an authorized caller must satisfy is NOT decided here (WS-ISO-01, WS-PRIV-CONTAIN-01).
\set ON_ERROR_STOP on
SET app.workspace_key = :'workspace_key';

-- Run one statement as one role, in a subtransaction that is ALWAYS rolled back (a call that unexpectedly succeeds
-- leaves nothing behind). Returns 'SQLSTATE|message'; a call that succeeded returns 'P0001|lcp-sentinel-succeeded'.
CREATE OR REPLACE FUNCTION lcp_try_as(p_role text, p_stmt text) RETURNS text LANGUAGE plpgsql AS $t$
DECLARE v text;
BEGIN
  BEGIN
    EXECUTE format('SET LOCAL ROLE %I', p_role);
    EXECUTE p_stmt;
    RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'lcp-sentinel-succeeded';
  EXCEPTION WHEN OTHERS THEN
    v := SQLSTATE || '|' || SQLERRM;
  END;
  RESET ROLE;
  RETURN v;
END; $t$;

-- ============================ LCP-01 inventory: the four commands exist in this database ============================
DO $t$
DECLARE s text;
BEGIN
  FOREACH s IN ARRAY ARRAY[
    'public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)',
    'public.activate_student_enrollment_synthetic(text,uuid,uuid,bigint,bigint,uuid,timestamptz)',
    'public.archive_student_enrollment(text,uuid,bigint,uuid,text)',
    'public.reactivate_student_enrollment(text,uuid,uuid,bigint,uuid,uuid)'] LOOP
    IF to_regprocedure(s) IS NULL THEN
      RAISE EXCEPTION 'FAIL LCP-01: % is missing from this database, so it cannot be shown to be contained', s;
    END IF;
  END LOOP;
  RAISE NOTICE 'PASS LCP-01 all four lifecycle commands are present in this database (none skipped)';
END $t$;

-- ============================ LCP-02 the EXECUTE grantee set is exactly the synthetic identity ============================
DO $t$
DECLARE
  k text := current_setting('app.workspace_key');
  syn text := 'ws_'||k||'_synth_exec';
  s text; grantees text; grantable integer;
BEGIN
  FOREACH s IN ARRAY ARRAY[
    'public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)',
    'public.activate_student_enrollment_synthetic(text,uuid,uuid,bigint,bigint,uuid,timestamptz)',
    'public.archive_student_enrollment(text,uuid,bigint,uuid,text)',
    'public.reactivate_student_enrollment(text,uuid,uuid,bigint,uuid,uuid)'] LOOP
    SELECT string_agg(CASE WHEN x.grantee = 0 THEN 'PUBLIC' ELSE x.grantee::regrole::text END, ',' ORDER BY x.grantee),
           count(*) FILTER (WHERE x.is_grantable)
      INTO grantees, grantable
      FROM pg_proc p, LATERAL aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) x
     WHERE p.oid = to_regprocedure(s) AND x.privilege_type = 'EXECUTE';
    IF grantees IS DISTINCT FROM syn THEN
      RAISE EXCEPTION 'FAIL LCP-02: % has EXECUTE grantees [%], expected exactly [%] (PUBLIC would show as PUBLIC)', s, coalesce(grantees,'none'), syn;
    END IF;
    IF grantable <> 0 THEN
      RAISE EXCEPTION 'FAIL LCP-02: % carries a grant option, so the synthetic identity could pass EXECUTE on', s;
    END IF;
  END LOOP;
  RAISE NOTICE 'PASS LCP-02 each lifecycle command has exactly one EXECUTE grantee, the synthetic identity, without grant option and without PUBLIC';
END $t$;

-- ============================ LCP-03 effective privilege, including inheritance through the login roles ============================
DO $t$
DECLARE
  k text := current_setting('app.workspace_key');
  syn text := 'ws_'||k||'_synth_exec';
  s text; r record; n integer := 0;
BEGIN
  FOREACH s IN ARRAY ARRAY[
    'public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)',
    'public.activate_student_enrollment_synthetic(text,uuid,uuid,bigint,bigint,uuid,timestamptz)',
    'public.archive_student_enrollment(text,uuid,bigint,uuid,text)',
    'public.reactivate_student_enrollment(text,uuid,uuid,bigint,uuid,uuid)'] LOOP
    -- every role that belongs to this Workspace, other than the synthetic identity, in whatever state it is in
    FOR r IN SELECT rolname FROM pg_roles WHERE rolname LIKE 'ws\_'||k||'\_%' ESCAPE '\' AND rolname <> syn AND NOT rolsuper LOOP
      n := n + 1;
      IF has_function_privilege(r.rolname, s, 'EXECUTE') THEN
        RAISE EXCEPTION 'FAIL LCP-03: % can execute % (directly or by inheritance)', r.rolname, s;
      END IF;
    END LOOP;
    IF NOT has_function_privilege(syn, s, 'EXECUTE') THEN
      RAISE EXCEPTION 'FAIL LCP-03: the synthetic identity % cannot execute %', syn, s;
    END IF;
  END LOOP;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname IN ('ws_'||k||'_runtime_login','ws_'||k||'_worker_login','ws_'||k||'_exporter_login') AND rolcanlogin AND rolinherit) THEN
    RAISE EXCEPTION 'FAIL LCP-03: no INHERIT login role was found, so inheritance was not actually exercised';
  END IF;
  RAISE NOTICE 'PASS LCP-03 no other role of this Workspace, including the INHERIT login roles, can execute any lifecycle command (% role/function checks)', n;
END $t$;

-- ============================ LCP-04 nothing can become the synthetic identity ============================
DO $t$
DECLARE
  k text := current_setting('app.workspace_key');
  syn text := 'ws_'||k||'_synth_exec';
  r record;
BEGIN
  IF EXISTS (SELECT 1 FROM pg_auth_members m WHERE m.roleid = syn::regrole) THEN
    RAISE EXCEPTION 'FAIL LCP-04: the synthetic identity has a member';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_auth_members m WHERE m.member = syn::regrole) THEN
    RAISE EXCEPTION 'FAIL LCP-04: the synthetic identity is a member of another role';
  END IF;
  -- Every non-superuser role in the whole cluster: none may be able to SET ROLE to it or inherit from it.
  FOR r IN SELECT rolname FROM pg_roles WHERE rolname <> syn AND NOT rolsuper LOOP
    IF pg_has_role(r.rolname, syn, 'MEMBER') OR pg_has_role(r.rolname, syn, 'USAGE') THEN
      RAISE EXCEPTION 'FAIL LCP-04: role % can assume the synthetic identity', r.rolname;
    END IF;
  END LOOP;
  RAISE NOTICE 'PASS LCP-04 no non-superuser role in the cluster is a member of, or can assume, the synthetic identity';
END $t$;

-- ============================ LCP-05 the identity is a plain NOLOGIN role and owns nothing ============================
DO $t$
DECLARE
  k text := current_setting('app.workspace_key');
  syn text := 'ws_'||k||'_synth_exec';
  a pg_roles%ROWTYPE; n bigint;
BEGIN
  SELECT * INTO a FROM pg_roles WHERE rolname = syn;
  IF a.rolcanlogin OR a.rolinherit OR a.rolsuper OR a.rolcreatedb OR a.rolcreaterole OR a.rolreplication OR a.rolbypassrls THEN
    RAISE EXCEPTION 'FAIL LCP-05: the synthetic identity has an unexpected attribute';
  END IF;
  SELECT (SELECT count(*) FROM pg_proc WHERE proowner = a.oid)
       + (SELECT count(*) FROM pg_class WHERE relowner = a.oid)
       + (SELECT count(*) FROM pg_namespace WHERE nspowner = a.oid)
       + (SELECT count(*) FROM pg_type WHERE typowner = a.oid) INTO n;
  IF n <> 0 THEN
    RAISE EXCEPTION 'FAIL LCP-05: the synthetic identity owns % object(s); a SECURITY DEFINER function it owned could lend it out', n;
  END IF;
  RAISE NOTICE 'PASS LCP-05 the synthetic identity is NOLOGIN, NOINHERIT, without privileged attributes, and owns no function, relation, schema or type';
END $t$;

-- ============================ LCP-06 no setting makes a session assume a lifecycle identity ============================
DO $t$
DECLARE
  k text := current_setting('app.workspace_key');
  n integer;
BEGIN
  SELECT count(*) INTO n
    FROM pg_db_role_setting s, LATERAL unnest(s.setconfig) c
   WHERE (s.setdatabase = 0 OR s.setdatabase = (SELECT oid FROM pg_database WHERE datname = current_database()))
     AND (s.setrole = 0 OR s.setrole IN (SELECT oid FROM pg_roles WHERE rolname LIKE 'ws\_'||k||'\_%' ESCAPE '\'))
     AND (c LIKE 'role=%' OR c LIKE 'session\_authorization=%' ESCAPE '\');
  IF n <> 0 THEN
    RAISE EXCEPTION 'FAIL LCP-06: % role/database setting(s) assume another role at session start', n;
  END IF;
  RAISE NOTICE 'PASS LCP-06 no ALTER ROLE / ALTER DATABASE setting assigns role or session_authorization for this Workspace''s roles';
END $t$;

-- ============================ LCP-07 SECURITY DEFINER ownership and search_path ============================
DO $t$
DECLARE
  k text := current_setting('app.workspace_key');
  fo text := 'ws_'||k||'_function_owner';
  s text; p pg_proc%ROWTYPE; o pg_roles%ROWTYPE;
BEGIN
  FOREACH s IN ARRAY ARRAY[
    'public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)',
    'public.activate_student_enrollment_synthetic(text,uuid,uuid,bigint,bigint,uuid,timestamptz)',
    'public.archive_student_enrollment(text,uuid,bigint,uuid,text)',
    'public.reactivate_student_enrollment(text,uuid,uuid,bigint,uuid,uuid)'] LOOP
    SELECT * INTO p FROM pg_proc WHERE oid = to_regprocedure(s);
    SELECT * INTO o FROM pg_roles WHERE oid = p.proowner;
    IF NOT p.prosecdef THEN RAISE EXCEPTION 'FAIL LCP-07: % is not SECURITY DEFINER', s; END IF;
    IF o.rolname <> fo OR o.rolcanlogin OR o.rolsuper THEN
      RAISE EXCEPTION 'FAIL LCP-07: % is owned by %, expected the NOLOGIN non-superuser function owner %', s, o.rolname, fo;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM unnest(coalesce(p.proconfig, ARRAY[]::text[])) c WHERE c LIKE 'search\_path=%' ESCAPE '\') THEN
      RAISE EXCEPTION 'FAIL LCP-07: % does not pin search_path', s;
    END IF;
  END LOOP;
  RAISE NOTICE 'PASS LCP-07 each lifecycle command is SECURITY DEFINER, owned by the NOLOGIN function owner, with a pinned search_path';
END $t$;

-- ============================ LCP-08 negative: every application identity is refused ============================
-- Six identities x four commands. The refusal must be the PRIVILEGE check ("permission denied for function"),
-- not a refusal from inside the command body (several bodies raise 42501 of their own).
DO $t$
DECLARE
  k text := current_setting('app.workspace_key');
  ids text[] := ARRAY['ws_'||k||'_runtime','ws_'||k||'_worker','ws_'||k||'_exporter',
                      'ws_'||k||'_runtime_login','ws_'||k||'_worker_login','ws_'||k||'_exporter_login'];
  stmts text[] := ARRAY[
    $q$SELECT public.activate_student_enrollment('lcp-k'::text, gen_random_uuid(), gen_random_uuid(), 1::bigint, 1::bigint, gen_random_uuid())$q$,
    $q$SELECT public.activate_student_enrollment_synthetic('lcp-k'::text, gen_random_uuid(), gen_random_uuid(), 1::bigint, 1::bigint, gen_random_uuid(), now())$q$,
    $q$SELECT public.archive_student_enrollment('lcp-k'::text, gen_random_uuid(), 1::bigint, gen_random_uuid(), 'lcp'::text)$q$,
    $q$SELECT public.reactivate_student_enrollment('lcp-k'::text, gen_random_uuid(), gen_random_uuid(), 1::bigint, gen_random_uuid(), gen_random_uuid())$q$];
  i text; q text; v text; n integer := 0; nf integer := 0; ns integer := 0;
BEGIN
  FOREACH i IN ARRAY ids LOOP
    FOREACH q IN ARRAY stmts LOOP
      v := lcp_try_as(i, q);
      -- a refusal at the function ACL, or earlier at the schema, is a privilege refusal; anything else
      -- (including a refusal raised from inside a command body, or success) is a failure
      IF split_part(v, '|', 1) = '42501' AND v LIKE '%permission denied for function %' THEN
        nf := nf + 1;
      ELSIF split_part(v, '|', 1) = '42501' AND v LIKE '%permission denied for schema %' THEN
        ns := ns + 1;
      ELSE
        RAISE EXCEPTION 'FAIL LCP-08: % was not refused at the privilege check for [%]: %', i, left(q, 60), v;
      END IF;
      n := n + 1;
    END LOOP;
  END LOOP;
  RAISE NOTICE 'PASS LCP-08 all % attempts (runtime, worker, exporter and their three login roles x four commands) were refused before any command body ran (% at the function ACL, % at the schema)', n, nf, ns;
END $t$;

-- ============================ LCP-09 the synthetic identity is tested separately: it reaches each command body ============================
-- The arguments name nothing that exists, so each body is expected to raise its own error. The assertion is only
-- that the failure is NOT a privilege refusal: the identity passed the EXECUTE check and entered the function.
DO $t$
DECLARE
  k text := current_setting('app.workspace_key');
  syn text := 'ws_'||k||'_synth_exec';
  stmts text[] := ARRAY[
    $q$SELECT public.activate_student_enrollment('lcp-k'::text, gen_random_uuid(), gen_random_uuid(), 1::bigint, 1::bigint, gen_random_uuid())$q$,
    $q$SELECT public.activate_student_enrollment_synthetic('lcp-k'::text, gen_random_uuid(), gen_random_uuid(), 1::bigint, 1::bigint, gen_random_uuid(), now())$q$,
    $q$SELECT public.archive_student_enrollment('lcp-k'::text, gen_random_uuid(), 1::bigint, gen_random_uuid(), 'lcp'::text)$q$,
    $q$SELECT public.reactivate_student_enrollment('lcp-k'::text, gen_random_uuid(), gen_random_uuid(), 1::bigint, gen_random_uuid(), gen_random_uuid())$q$];
  q text; v text; n integer := 0;
BEGIN
  FOREACH q IN ARRAY stmts LOOP
    v := lcp_try_as(syn, q);
    IF v LIKE '%permission denied for function %' OR v LIKE '%permission denied for schema %' THEN
      RAISE EXCEPTION 'FAIL LCP-09: the synthetic identity was refused at the privilege check for [%]: %', left(q, 60), v;
    END IF;
    n := n + 1;
  END LOOP;
  RAISE NOTICE 'PASS LCP-09 the synthetic identity passed the EXECUTE check for all % commands (each failed or returned inside its own body)', n;
END $t$;

-- ============================ LCP-10 a new lifecycle-named command cannot slip past this containment ============================
DO $t$
DECLARE
  extra text;
BEGIN
  SELECT string_agg(p.oid::regprocedure::text, ', ') INTO extra
    FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname = 'public' AND p.proname ~ '^(activate|archive|reactivate)_student'
     AND p.oid <> ALL (ARRAY[
       to_regprocedure('public.activate_student_enrollment(text,uuid,uuid,bigint,bigint,uuid)')::oid,
       to_regprocedure('public.activate_student_enrollment_synthetic(text,uuid,uuid,bigint,bigint,uuid,timestamptz)')::oid,
       to_regprocedure('public.archive_student_enrollment(text,uuid,bigint,uuid,text)')::oid,
       to_regprocedure('public.reactivate_student_enrollment(text,uuid,uuid,bigint,uuid,uuid)')::oid]);
  IF extra IS NOT NULL THEN
    RAISE EXCEPTION 'FAIL LCP-10: lifecycle-named function(s) not covered by this containment test: %. Add them to LCP-01..09 and to the bootstrap verification deliberately.', extra;
  END IF;
  RAISE NOTICE 'PASS LCP-10 no other function named like a student lifecycle command exists in schema public';
END $t$;

-- ============================ LCP-11 inventory (reported, no pass criterion) ============================
-- Every SECURITY DEFINER function in schema public that an application identity can execute. A definer function runs
-- with its owner's privileges, so this is the list a reviewer must read. It asserts nothing.
DO $t$
DECLARE
  k text := current_setting('app.workspace_key');
  r record; n integer := 0;
BEGIN
  FOR r IN
    SELECT p.oid::regprocedure::text AS sig, a.rolname AS who
      FROM pg_proc p JOIN pg_namespace ns ON ns.oid = p.pronamespace
      JOIN pg_roles a ON a.rolname IN ('ws_'||k||'_runtime','ws_'||k||'_worker','ws_'||k||'_exporter',
                                       'ws_'||k||'_runtime_login','ws_'||k||'_worker_login','ws_'||k||'_exporter_login')
     WHERE ns.nspname = 'public' AND p.prosecdef AND p.prokind = 'f'
       AND has_function_privilege(a.rolname, p.oid, 'EXECUTE')
     ORDER BY 1, 2
  LOOP
    n := n + 1;
    RAISE NOTICE 'INVENTORY (no pass criterion): % is executable by %', r.sig, r.who;
  END LOOP;
  RAISE NOTICE 'LCP-11 reported % SECURITY DEFINER function/identity pair(s) reachable by an application identity (none of them is a lifecycle command)', n;
END $t$;

DROP FUNCTION lcp_try_as(text, text);
SELECT 'LIFECYCLE CONTAINMENT TESTS COMPLETED (LCP-01..LCP-11); LCP-11 is an inventory with no pass criterion' AS result;
