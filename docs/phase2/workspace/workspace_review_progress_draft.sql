-- G-15 / G-17 Phase 2 domain hardening.
-- Synthetic only (D-014). Load after workspace_roles_setup_draft.sql and after the
-- workspace_counselor_rls_draft.sql so the new read view inherits FORCE RLS through its sources.
-- No runtime write path is created. Review execution authority and mastery scale remain PO-open.

\set ON_ERROR_STOP on
SET app.workspace_key = :'workspace_key';
BEGIN;

DO $domain_role$
DECLARE r text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
        bad text;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname=r) THEN
    RAISE EXCEPTION 'synthetic domain writer % must be provisioned by workspace_roles_setup_draft.sql',r
      USING ERRCODE='insufficient_privilege';
  END IF;
  SELECT string_agg(x,', ') INTO bad FROM (
    SELECT unnest(ARRAY[
      CASE WHEN rolcanlogin THEN 'LOGIN' END,
      CASE WHEN rolsuper THEN 'SUPERUSER' END,
      CASE WHEN rolcreatedb THEN 'CREATEDB' END,
      CASE WHEN rolcreaterole THEN 'CREATEROLE' END,
      CASE WHEN rolreplication THEN 'REPLICATION' END,
      CASE WHEN rolbypassrls THEN 'BYPASSRLS' END,
      CASE WHEN rolinherit THEN 'INHERIT' END
    ]) x FROM pg_roles WHERE rolname=r
    UNION ALL SELECT 'held by '||member::regrole::text FROM pg_auth_members WHERE roleid=r::regrole
    UNION ALL SELECT 'member of '||roleid::regrole::text FROM pg_auth_members WHERE member=r::regrole
  ) q WHERE x IS NOT NULL;
  IF bad IS NOT NULL THEN
    RAISE EXCEPTION 'synthetic domain writer % has unsafe role attributes or membership: %',r,bad
      USING ERRCODE='insufficient_privilege';
  END IF;
END $domain_role$;

CREATE FUNCTION guard_workspace_timezone() RETURNS trigger LANGUAGE plpgsql AS $body$
BEGIN
  IF NEW.timezone_name IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_catalog.pg_timezone_names z WHERE z.name=NEW.timezone_name) THEN
    RAISE EXCEPTION 'unknown Workspace timezone %',NEW.timezone_name USING ERRCODE='check_violation';
  END IF;
  RETURN NEW;
END; $body$;
CREATE TRIGGER workspace_timezone_guard
  BEFORE INSERT OR UPDATE OF timezone_name ON workspace_profile
  FOR EACH ROW EXECUTE FUNCTION guard_workspace_timezone();

-- Review Series creation is explicit, independently idempotent per series and anchored to the
-- Workspace-local date at the server-recorded start. The offset list is supplied per series; no default
-- cadence list is inferred. Local-date is authoritative; no midnight/DST timestamp is manufactured.
CREATE FUNCTION guard_review_series() RETURNS trigger LANGUAGE plpgsql AS $body$
DECLARE v_tz text; n integer; nd integer; positive boolean; v_expected bytea;
        v_writer text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
BEGIN
  IF TG_OP <> 'INSERT' THEN
    RAISE EXCEPTION 'Review Series history is append-only; start a new series instead of rewriting one'
      USING ERRCODE='check_violation';
  END IF;
  IF current_user IS DISTINCT FROM v_writer THEN
    RAISE EXCEPTION 'Review Series writes are synthetic-only until G-15 start authority is approved'
      USING ERRCODE='insufficient_privilege';
  END IF;
  SELECT timezone_name INTO v_tz FROM public.workspace_profile WHERE singleton=true;
  IF v_tz IS NULL OR NOT EXISTS (SELECT 1 FROM pg_catalog.pg_timezone_names z WHERE z.name=v_tz) THEN
    RAISE EXCEPTION 'Workspace timezone is not configured; Review Series start is refused'
      USING ERRCODE='check_violation';
  END IF;
  IF NEW.timezone_name IS DISTINCT FROM v_tz THEN
    RAISE EXCEPTION 'Review Series timezone must equal the current Workspace timezone'
      USING ERRCODE='check_violation';
  END IF;
  IF NEW.start_reason_code IS NULL OR NEW.start_reason_code !~ '^[a-z][a-z0-9_]{0,63}
  IF NEW.cadence_offsets IS NULL OR cardinality(NEW.cadence_offsets)=0
     OR array_position(NEW.cadence_offsets,NULL) IS NOT NULL THEN
    RAISE EXCEPTION 'a Review Series requires a non-empty list of positive cadence offsets'
      USING ERRCODE='check_violation';
  END IF;
  SELECT count(*),count(DISTINCT x),bool_and(x>0)
    INTO n,nd,positive FROM unnest(NEW.cadence_offsets) AS t(x);
  IF n<>nd OR positive IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Review Series cadence offsets must be unique positive calendar-day integers'
      USING ERRCODE='check_violation';
  END IF;
  NEW.cadence_offsets := ARRAY(SELECT x FROM unnest(NEW.cadence_offsets) AS t(x) ORDER BY x);
  NEW.started_at := clock_timestamp();
  NEW.timezone_name := v_tz;
  NEW.start_local_date := (NEW.started_at AT TIME ZONE v_tz)::date;
  NEW.created_by_db_role := current_user;
  v_expected := sha256(convert_to(concat_ws('|',NEW.original_activity_id::text,NEW.student_id::text,
                                             NEW.timezone_name,NEW.start_reason_code,array_to_string(NEW.cadence_offsets,',')),'UTF8'));
  IF NEW.payload_fingerprint IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'Review Series payload fingerprint does not match its immutable inputs'
      USING ERRCODE='check_violation';
  END IF;
  RETURN NEW;
END; $body$;
CREATE TRIGGER review_series_insert_guard
  BEFORE INSERT OR UPDATE OR DELETE ON review_series
  FOR EACH ROW EXECUTE FUNCTION guard_review_series();

CREATE FUNCTION guard_review_generated_row() RETURNS trigger LANGUAGE plpgsql AS $body$
DECLARE s review_series%ROWTYPE;
        v_writer text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
BEGIN
  IF TG_OP='INSERT' AND NEW.review_series_id IS NULL THEN
    -- Legacy fixture/import rows remain representable. Application roles have no INSERT privilege.
    RETURN NEW;
  END IF;
  IF TG_OP='INSERT' THEN
    IF current_user IS DISTINCT FROM v_writer THEN
      RAISE EXCEPTION 'generated Review writes are synthetic-only until execution authority is approved'
        USING ERRCODE='insufficient_privilege';
    END IF;
    SELECT * INTO s FROM review_series WHERE review_series_id=NEW.review_series_id;
    IF NOT FOUND OR s.student_id IS DISTINCT FROM NEW.student_id
       OR NEW.cadence_offset_days IS NULL
       OR NOT (NEW.cadence_offset_days=ANY(s.cadence_offsets))
       OR NEW.scheduled_local_date IS DISTINCT FROM (s.start_local_date+NEW.cadence_offset_days)
       OR NEW.timezone_name IS DISTINCT FROM s.timezone_name
       OR NEW.scheduled_at IS NOT NULL
       OR NEW.cadence_days IS DISTINCT FROM NEW.cadence_offset_days
       OR NEW.state IS DISTINCT FROM 'scheduled'
       OR NEW.completed_at IS NOT NULL
       OR NEW.review_method IS NOT NULL
       OR NEW.mastery_before IS NOT NULL OR NEW.mastery_after IS NOT NULL
       OR NEW.result IS NOT NULL THEN
      RAISE EXCEPTION 'generated Review must preserve the immutable series offset/local-date snapshot'
        USING ERRCODE='check_violation';
    END IF;
    RETURN NEW;
  END IF;
  IF OLD.review_series_id IS NOT NULL THEN
    RAISE EXCEPTION 'generated Review history is immutable until correction and execution semantics are approved'
      USING ERRCODE='check_violation';
  END IF;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END; $body$;
CREATE TRIGGER reviews_series_guard
  BEFORE INSERT OR UPDATE OR DELETE ON reviews
  FOR EACH ROW EXECUTE FUNCTION guard_review_generated_row();

CREATE FUNCTION guard_review_generation_command() RETURNS trigger LANGUAGE plpgsql AS $body$
DECLARE v_expected bytea; v_series review_series%ROWTYPE; v_writer text :=
  'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
BEGIN
  IF TG_OP <> 'INSERT' THEN
    RAISE EXCEPTION 'Review generation command history is append-only' USING ERRCODE='check_violation';
  END IF;
  IF current_user IS DISTINCT FROM v_writer THEN
    RAISE EXCEPTION 'Review generation commands are synthetic-only' USING ERRCODE='insufficient_privilege';
  END IF;
  SELECT * INTO v_series FROM review_series WHERE review_series_id=NEW.review_series_id;
  IF NOT FOUND OR v_series.student_id IS DISTINCT FROM NEW.student_id
     OR NOT (NEW.cadence_offset_days=ANY(v_series.cadence_offsets)) THEN
    RAISE EXCEPTION 'Review generation command does not match a configured series offset'
      USING ERRCODE='check_violation';
  END IF;
  v_expected := sha256(convert_to(concat_ws('|',NEW.review_series_id::text,
      NEW.cadence_offset_days::text,to_char(v_series.start_local_date+NEW.cadence_offset_days,'YYYY-MM-DD'),
      v_series.timezone_name),'UTF8'));
  IF NEW.payload_fingerprint IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'Review generation payload fingerprint mismatch' USING ERRCODE='check_violation';
  END IF;
  NEW.created_by_db_role := current_user;
  RETURN NEW;
END; $body$;
CREATE TRIGGER review_generation_command_guard
  BEFORE INSERT OR UPDATE OR DELETE ON review_generation_commands
  FOR EACH ROW EXECUTE FUNCTION guard_review_generation_command();

CREATE FUNCTION start_review_series(
  p_review_series_id uuid,
  p_original_activity_id uuid,
  p_cadence_offsets integer[],
  p_idempotency_key text,
  p_start_reason_code text
) RETURNS uuid LANGUAGE plpgsql SECURITY INVOKER AS $body$
DECLARE v_writer text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
        v_student uuid; v_tz text; v_offsets integer[]; v_fp bytea; v_existing review_series%ROWTYPE;
        n integer; nd integer; positive boolean;
BEGIN
  IF current_user IS DISTINCT FROM v_writer THEN
    RAISE EXCEPTION 'Review Series start is synthetic-only; production authority is unresolved'
      USING ERRCODE='insufficient_privilege';
  END IF;
  IF p_review_series_id IS NULL OR p_original_activity_id IS NULL
     OR p_idempotency_key IS NULL OR length(btrim(p_idempotency_key)) NOT BETWEEN 1 AND 128
     OR p_start_reason_code IS NULL OR p_start_reason_code !~ '^[a-z][a-z0-9_]{0,63}
    RAISE EXCEPTION 'Review Series identity and idempotency key are required' USING ERRCODE='check_violation';
  END IF;
  IF p_cadence_offsets IS NULL OR cardinality(p_cadence_offsets)=0
     OR array_position(p_cadence_offsets,NULL) IS NOT NULL THEN
    RAISE EXCEPTION 'Review Series requires at least one positive offset' USING ERRCODE='check_violation';
  END IF;
  SELECT count(*),count(DISTINCT x),bool_and(x>0)
    INTO n,nd,positive FROM unnest(p_cadence_offsets) AS t(x);
  IF n<>nd OR positive IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'cadence offsets must be unique positive calendar-day integers' USING ERRCODE='check_violation';
  END IF;
  v_offsets := ARRAY(SELECT x FROM unnest(p_cadence_offsets) AS t(x) ORDER BY x);
  SELECT student_id INTO v_student FROM public.activities WHERE activity_id=p_original_activity_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'original Activity not found' USING ERRCODE='no_data_found'; END IF;
  -- Resolve an existing idempotency key against the immutable request inputs BEFORE reading
  -- the current Workspace timezone. Timezone is a server-derived snapshot, not part of a retry's
  -- mutable request: a Workspace timezone change must not invalidate replay of an earlier Series.
  SELECT * INTO v_existing FROM public.review_series
   WHERE original_activity_id=p_original_activity_id AND idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF v_existing.student_id IS DISTINCT FROM v_student
       OR v_existing.cadence_offsets IS DISTINCT FROM v_offsets
       OR v_existing.start_reason_code IS DISTINCT FROM p_start_reason_code THEN
      RAISE EXCEPTION 'Review Series idempotency key was reused with a different payload'
        USING ERRCODE='unique_violation';
    END IF;
    RETURN v_existing.review_series_id;
  END IF;
  -- Only a genuinely new Series captures the then-current Workspace timezone snapshot.
  SELECT timezone_name INTO v_tz FROM public.workspace_profile WHERE singleton=true;
  IF v_tz IS NULL OR NOT EXISTS (SELECT 1 FROM pg_catalog.pg_timezone_names z WHERE z.name=v_tz) THEN
    RAISE EXCEPTION 'Workspace timezone is not configured; Review Series start is refused'
      USING ERRCODE='check_violation';
  END IF;
  v_fp := sha256(convert_to(concat_ws('|',p_original_activity_id::text,v_student::text,
                                       v_tz,p_start_reason_code,array_to_string(v_offsets,',')),'UTF8'));
  BEGIN
    INSERT INTO public.review_series(review_series_id,student_id,original_activity_id,start_local_date,
      timezone_name,start_reason_code,cadence_offsets,idempotency_key,payload_fingerprint,created_by_db_role)
    VALUES(p_review_series_id,v_student,p_original_activity_id,current_date,v_tz,p_start_reason_code,v_offsets,
      p_idempotency_key,v_fp,current_user);
  EXCEPTION WHEN unique_violation THEN
    SELECT * INTO v_existing FROM public.review_series
   WHERE original_activity_id=p_original_activity_id AND idempotency_key=p_idempotency_key;
    IF FOUND AND v_existing.student_id IS NOT DISTINCT FROM v_student
       AND v_existing.cadence_offsets IS NOT DISTINCT FROM v_offsets
       AND v_existing.start_reason_code IS NOT DISTINCT FROM p_start_reason_code THEN
      -- A concurrent first request may have captured a different Workspace timezone snapshot.
      -- Stable request identity still matches; return the winner's immutable Series and snapshot.
      RETURN v_existing.review_series_id;
    END IF;
    RAISE;
  END;
  RETURN p_review_series_id;
END; $body$;

CREATE FUNCTION generate_review_for_offset(
  p_review_series_id uuid,
  p_cadence_offset_days integer,
  p_idempotency_key text
) RETURNS uuid LANGUAGE plpgsql SECURITY INVOKER AS $body$
DECLARE v_writer text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
        s review_series%ROWTYPE; v_review_id uuid; v_fp bytea;
        v_existing review_generation_commands%ROWTYPE;
BEGIN
  IF current_user IS DISTINCT FROM v_writer THEN
    RAISE EXCEPTION 'Review generation is synthetic-only; production scheduling authority is unresolved'
      USING ERRCODE='insufficient_privilege';
  END IF;
  IF p_review_series_id IS NULL OR p_cadence_offset_days IS NULL OR p_cadence_offset_days<=0
     OR p_idempotency_key IS NULL OR length(btrim(p_idempotency_key)) NOT BETWEEN 1 AND 128 THEN
    RAISE EXCEPTION 'Review Series, positive offset and idempotency key are required' USING ERRCODE='check_violation';
  END IF;
  SELECT * INTO s FROM public.review_series WHERE review_series_id=p_review_series_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Review Series not found' USING ERRCODE='no_data_found'; END IF;
  IF NOT (p_cadence_offset_days=ANY(s.cadence_offsets)) THEN
    RAISE EXCEPTION 'offset % is not configured on Review Series %',p_cadence_offset_days,p_review_series_id
      USING ERRCODE='check_violation';
  END IF;
  v_fp := sha256(convert_to(concat_ws('|',s.review_series_id::text,p_cadence_offset_days::text,
      to_char(s.start_local_date+p_cadence_offset_days,'YYYY-MM-DD'),s.timezone_name),'UTF8'));
  SELECT * INTO v_existing FROM public.review_generation_commands
   WHERE review_series_id=p_review_series_id AND idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF v_existing.cadence_offset_days<>p_cadence_offset_days
       OR v_existing.payload_fingerprint IS DISTINCT FROM v_fp THEN
      RAISE EXCEPTION 'Review generation idempotency key was reused with a different payload'
        USING ERRCODE='unique_violation';
    END IF;
    RETURN v_existing.review_id;
  END IF;
  SELECT review_id INTO v_review_id FROM public.reviews
   WHERE review_series_id=p_review_series_id AND cadence_offset_days=p_cadence_offset_days;
  IF NOT FOUND THEN
    v_review_id := gen_random_uuid();
    INSERT INTO public.reviews(review_id,student_id,scheduled_at,cadence_days,state,completed_at,
      review_series_id,cadence_offset_days,scheduled_local_date,timezone_name)
    VALUES(v_review_id,s.student_id,NULL,p_cadence_offset_days,'scheduled',NULL,
      p_review_series_id,p_cadence_offset_days,s.start_local_date+p_cadence_offset_days,s.timezone_name);
  END IF;
  INSERT INTO public.review_generation_commands(review_generation_command_id,review_series_id,student_id,
    cadence_offset_days,review_id,idempotency_key,payload_fingerprint,created_by_db_role)
  VALUES(gen_random_uuid(),p_review_series_id,s.student_id,p_cadence_offset_days,v_review_id,
    p_idempotency_key,v_fp,current_user);
  RETURN v_review_id;
END; $body$;

-- G15-PO-02: persisted Review state is scheduled/completed/cancelled only.
-- "missed" is a read-only projection. Series-generated items become missed after their
-- Workspace-local scheduled date has ended; legacy rows use their stored absolute scheduled_at instant.
CREATE VIEW review_effective_status WITH (security_invoker=true) AS
SELECT r.review_id,
       r.student_id,
       r.state AS persisted_state,
       CASE
         WHEN r.state IN ('completed','cancelled') THEN r.state
         WHEN r.state='scheduled' AND r.review_series_id IS NOT NULL
           AND r.scheduled_local_date < (statement_timestamp() AT TIME ZONE r.timezone_name)::date
           THEN 'missed'
         WHEN r.state='scheduled' AND r.review_series_id IS NULL
           AND r.scheduled_at < statement_timestamp()
           THEN 'missed'
         ELSE r.state
       END AS effective_state,
       r.scheduled_at,
       r.scheduled_local_date,
       r.timezone_name,
       r.completed_at
  FROM reviews r;

COMMENT ON VIEW review_effective_status IS
  'G-15 read model: missed is derived only; Series rows compare immutable local due date to current date in the Series IANA timezone; legacy rows compare stored absolute scheduled_at to statement time. No missed state is persisted.';

CREATE VIEW progress_base_facts WITH (security_invoker=true) AS
SELECT 'study_session'::text AS fact_kind, ss.student_id,
       ss.study_session_id, NULL::uuid AS test_attempt_id, NULL::uuid AS exam_result_id,
       NULL::uuid AS review_id, NULL::uuid AS class_session_id,
       ss.ended_at AS effective_at, ss.created_at AS recorded_at,
       ss.actual_minutes AS duration_minutes, NULL::integer AS question_count,
       NULL::integer AS correct_count, NULL::integer AS wrong_count, NULL::integer AS blank_count,
       NULL::numeric AS score, ss.outcome AS execution_status, NULL::text AS review_method,
       NULL::text AS learning_result, NULL::text AS attendance,
       ch.subject_id, a.topic_id, NULL::uuid AS source_actor_membership_id
  FROM study_sessions ss
  LEFT JOIN activities a ON a.activity_id=ss.activity_id AND a.student_id=ss.student_id
  LEFT JOIN topics t ON t.topic_id=a.topic_id
  LEFT JOIN chapters ch ON ch.chapter_id=t.chapter_id
 WHERE ss.ended_at IS NOT NULL AND ss.outcome IS NOT NULL
UNION ALL
SELECT 'test_attempt'::text, ta.student_id,
       NULL::uuid, ta.attempt_id, NULL::uuid, NULL::uuid, NULL::uuid,
       ta.started_at, ta.submitted_at, NULL::integer, ta.question_count,
       ta.correct_count, ta.wrong_count, ta.blank_count, ta.score, ta.state,
       NULL::text, NULL::text, NULL::text, td.subject_id, td.topic_id, NULL::uuid
  FROM test_attempts ta JOIN test_definitions td ON td.test_id=ta.test_id
 WHERE ta.state IN ('submitted','analysed') AND ta.submitted_at IS NOT NULL
UNION ALL
SELECT 'exam_result'::text, er.student_id,
       NULL::uuid, NULL::uuid, er.exam_result_id, NULL::uuid, NULL::uuid,
       e.exam_at, er.recorded_at, NULL::integer, NULL::integer,
       er.correct_count, er.wrong_count, er.blank_count, er.score, NULL::text,
       NULL::text, NULL::text, NULL::text, NULL::uuid, NULL::uuid, NULL::uuid
  FROM exam_results er JOIN exams e ON e.exam_id=er.exam_id AND e.student_id=er.student_id
UNION ALL
SELECT 'review'::text, r.student_id,
       NULL::uuid, NULL::uuid, NULL::uuid, r.review_id, NULL::uuid,
       r.completed_at, r.created_at, NULL::integer, NULL::integer,
       NULL::integer, NULL::integer, NULL::integer, NULL::numeric, r.state,
       r.review_method, r.result, NULL::text, ch.subject_id, r.topic_id, NULL::uuid
  FROM reviews r
  LEFT JOIN topics t ON t.topic_id=r.topic_id
  LEFT JOIN chapters ch ON ch.chapter_id=t.chapter_id
 WHERE r.state='completed' AND r.completed_at IS NOT NULL
UNION ALL
SELECT 'class_session_attendance'::text, csp.student_id,
       NULL::uuid, NULL::uuid, NULL::uuid, NULL::uuid, csp.class_session_id,
       cs.starts_at, csp.recorded_at, NULL::integer, NULL::integer,
       NULL::integer, NULL::integer, NULL::integer, NULL::numeric, NULL::text,
       NULL::text, NULL::text, csp.attendance, cl.subject_id, NULL::uuid, NULL::uuid
  FROM class_session_participants csp
  JOIN class_sessions cs ON cs.class_session_id=csp.class_session_id AND cs.class_id=csp.class_id
  JOIN classes cl ON cl.class_id=cs.class_id
 WHERE csp.attendance IN ('attended','absent','excused');

COMMENT ON VIEW progress_base_facts IS
  'G-17 Phase 2: read-only typed projection over authoritative source records. No aggregate formula, weighting, mastery scale or Risk Engine is applied. Actor membership is NULL unless the source row records it; never infer an actor from the Activity author.';

-- All domain write paths remain disabled for application identities. The synthetic writer is the only
-- identity allowed to start/generate Review Series; it cannot record execution/result corrections.
DO $domain_grants$
DECLARE rt text := 'ws_'||current_setting('app.workspace_key')||'_runtime';
        wk text := 'ws_'||current_setting('app.workspace_key')||'_worker';
        ex text := 'ws_'||current_setting('app.workspace_key')||'_exporter';
        dw text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
BEGIN
  EXECUTE format('REVOKE INSERT,UPDATE,DELETE ON TABLE reviews,review_series,review_generation_commands,progress_snapshots,risk_assessments FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  -- G-17 lifecycle writes are command-authorized, not general table DML. The approved transition
  -- matrix does not authorize direct Runtime INSERT/UPDATE of Activity or Assignment rows. Until
  -- the verified-principal command/event-ledger path is approved and implemented, fail closed for
  -- Runtime, Worker and Exporter. Keep the existing Runtime SELECT grant from the base role setup.
  EXECUTE format('REVOKE INSERT,UPDATE,DELETE ON TABLE activities,assignments FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  -- G17's five Progress source families are read-only to application identities until each family has
  -- an approved actor/authority/correction contract and a trusted-principal command path. Preserve
  -- SELECT for scoped reads and the security-invoker Progress projection; no direct source-fact DML.
  EXECUTE format('REVOKE INSERT,UPDATE,DELETE ON TABLE study_sessions,test_attempts,test_responses,exam_results,class_session_participants FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  EXECUTE format('GRANT SELECT ON TABLE review_series,review_generation_commands,review_effective_status,progress_base_facts TO %I',rt);
  EXECUTE format('GRANT SELECT ON TABLE progress_base_facts TO %I',dw);
  EXECUTE format('REVOKE ALL ON FUNCTION start_review_series(uuid,uuid,integer[],text,text), generate_review_for_offset(uuid,integer,text) FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  EXECUTE format('GRANT EXECUTE ON FUNCTION start_review_series(uuid,uuid,integer[],text,text), generate_review_for_offset(uuid,integer,text) TO %I',dw);
END $domain_grants$;

COMMIT;
 THEN
    RAISE EXCEPTION 'Review Series requires a non-empty normalized reason code'
      USING ERRCODE='check_violation';
  END IF;
  IF NEW.cadence_offsets IS NULL OR cardinality(NEW.cadence_offsets)=0
     OR array_position(NEW.cadence_offsets,NULL) IS NOT NULL THEN
    RAISE EXCEPTION 'a Review Series requires a non-empty list of positive cadence offsets'
      USING ERRCODE='check_violation';
  END IF;
  SELECT count(*),count(DISTINCT x),bool_and(x>0)
    INTO n,nd,positive FROM unnest(NEW.cadence_offsets) AS t(x);
  IF n<>nd OR positive IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Review Series cadence offsets must be unique positive calendar-day integers'
      USING ERRCODE='check_violation';
  END IF;
  NEW.cadence_offsets := ARRAY(SELECT x FROM unnest(NEW.cadence_offsets) AS t(x) ORDER BY x);
  NEW.started_at := clock_timestamp();
  NEW.timezone_name := v_tz;
  NEW.start_local_date := (NEW.started_at AT TIME ZONE v_tz)::date;
  NEW.created_by_db_role := current_user;
  v_expected := sha256(convert_to(concat_ws('|',NEW.original_activity_id::text,NEW.student_id::text,
                                             NEW.timezone_name,array_to_string(NEW.cadence_offsets,',')),'UTF8'));
  IF NEW.payload_fingerprint IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'Review Series payload fingerprint does not match its immutable inputs'
      USING ERRCODE='check_violation';
  END IF;
  RETURN NEW;
END; $body$;
CREATE TRIGGER review_series_insert_guard
  BEFORE INSERT OR UPDATE OR DELETE ON review_series
  FOR EACH ROW EXECUTE FUNCTION guard_review_series();

CREATE FUNCTION guard_review_generated_row() RETURNS trigger LANGUAGE plpgsql AS $body$
DECLARE s review_series%ROWTYPE;
        v_writer text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
BEGIN
  IF TG_OP='INSERT' AND NEW.review_series_id IS NULL THEN
    -- Legacy fixture/import rows remain representable. Application roles have no INSERT privilege.
    RETURN NEW;
  END IF;
  IF TG_OP='INSERT' THEN
    IF current_user IS DISTINCT FROM v_writer THEN
      RAISE EXCEPTION 'generated Review writes are synthetic-only until execution authority is approved'
        USING ERRCODE='insufficient_privilege';
    END IF;
    SELECT * INTO s FROM review_series WHERE review_series_id=NEW.review_series_id;
    IF NOT FOUND OR s.student_id IS DISTINCT FROM NEW.student_id
       OR NEW.cadence_offset_days IS NULL
       OR NOT (NEW.cadence_offset_days=ANY(s.cadence_offsets))
       OR NEW.scheduled_local_date IS DISTINCT FROM (s.start_local_date+NEW.cadence_offset_days)
       OR NEW.timezone_name IS DISTINCT FROM s.timezone_name
       OR NEW.scheduled_at IS NOT NULL
       OR NEW.cadence_days IS DISTINCT FROM NEW.cadence_offset_days
       OR NEW.state IS DISTINCT FROM 'scheduled'
       OR NEW.completed_at IS NOT NULL
       OR NEW.review_method IS NOT NULL
       OR NEW.mastery_before IS NOT NULL OR NEW.mastery_after IS NOT NULL
       OR NEW.result IS NOT NULL THEN
      RAISE EXCEPTION 'generated Review must preserve the immutable series offset/local-date snapshot'
        USING ERRCODE='check_violation';
    END IF;
    RETURN NEW;
  END IF;
  IF OLD.review_series_id IS NOT NULL THEN
    RAISE EXCEPTION 'generated Review history is immutable until correction and execution semantics are approved'
      USING ERRCODE='check_violation';
  END IF;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END; $body$;
CREATE TRIGGER reviews_series_guard
  BEFORE INSERT OR UPDATE OR DELETE ON reviews
  FOR EACH ROW EXECUTE FUNCTION guard_review_generated_row();

CREATE FUNCTION guard_review_generation_command() RETURNS trigger LANGUAGE plpgsql AS $body$
DECLARE v_expected bytea; v_series review_series%ROWTYPE; v_writer text :=
  'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
BEGIN
  IF TG_OP <> 'INSERT' THEN
    RAISE EXCEPTION 'Review generation command history is append-only' USING ERRCODE='check_violation';
  END IF;
  IF current_user IS DISTINCT FROM v_writer THEN
    RAISE EXCEPTION 'Review generation commands are synthetic-only' USING ERRCODE='insufficient_privilege';
  END IF;
  SELECT * INTO v_series FROM review_series WHERE review_series_id=NEW.review_series_id;
  IF NOT FOUND OR v_series.student_id IS DISTINCT FROM NEW.student_id
     OR NOT (NEW.cadence_offset_days=ANY(v_series.cadence_offsets)) THEN
    RAISE EXCEPTION 'Review generation command does not match a configured series offset'
      USING ERRCODE='check_violation';
  END IF;
  v_expected := sha256(convert_to(concat_ws('|',NEW.review_series_id::text,
      NEW.cadence_offset_days::text,to_char(v_series.start_local_date+NEW.cadence_offset_days,'YYYY-MM-DD'),
      v_series.timezone_name),'UTF8'));
  IF NEW.payload_fingerprint IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'Review generation payload fingerprint mismatch' USING ERRCODE='check_violation';
  END IF;
  NEW.created_by_db_role := current_user;
  RETURN NEW;
END; $body$;
CREATE TRIGGER review_generation_command_guard
  BEFORE INSERT OR UPDATE OR DELETE ON review_generation_commands
  FOR EACH ROW EXECUTE FUNCTION guard_review_generation_command();

CREATE FUNCTION start_review_series(
  p_review_series_id uuid,
  p_original_activity_id uuid,
  p_cadence_offsets integer[],
  p_idempotency_key text
) RETURNS uuid LANGUAGE plpgsql SECURITY INVOKER AS $body$
DECLARE v_writer text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
        v_student uuid; v_tz text; v_offsets integer[]; v_fp bytea; v_existing review_series%ROWTYPE;
        n integer; nd integer; positive boolean;
BEGIN
  IF current_user IS DISTINCT FROM v_writer THEN
    RAISE EXCEPTION 'Review Series start is synthetic-only; production authority is unresolved'
      USING ERRCODE='insufficient_privilege';
  END IF;
  IF p_review_series_id IS NULL OR p_original_activity_id IS NULL
     OR p_idempotency_key IS NULL OR length(btrim(p_idempotency_key)) NOT BETWEEN 1 AND 128 THEN
    RAISE EXCEPTION 'Review Series identity and idempotency key are required' USING ERRCODE='check_violation';
  END IF;
  IF p_cadence_offsets IS NULL OR cardinality(p_cadence_offsets)=0
     OR array_position(p_cadence_offsets,NULL) IS NOT NULL THEN
    RAISE EXCEPTION 'Review Series requires at least one positive offset' USING ERRCODE='check_violation';
  END IF;
  SELECT count(*),count(DISTINCT x),bool_and(x>0)
    INTO n,nd,positive FROM unnest(p_cadence_offsets) AS t(x);
  IF n<>nd OR positive IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'cadence offsets must be unique positive calendar-day integers' USING ERRCODE='check_violation';
  END IF;
  v_offsets := ARRAY(SELECT x FROM unnest(p_cadence_offsets) AS t(x) ORDER BY x);
  SELECT student_id INTO v_student FROM public.activities WHERE activity_id=p_original_activity_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'original Activity not found' USING ERRCODE='no_data_found'; END IF;
  -- Resolve an existing idempotency key against the immutable request inputs BEFORE reading
  -- the current Workspace timezone. Timezone is a server-derived snapshot, not part of a retry's
  -- mutable request: a Workspace timezone change must not invalidate replay of an earlier Series.
  SELECT * INTO v_existing FROM public.review_series
   WHERE original_activity_id=p_original_activity_id AND idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF v_existing.student_id IS DISTINCT FROM v_student
       OR v_existing.cadence_offsets IS DISTINCT FROM v_offsets THEN
      RAISE EXCEPTION 'Review Series idempotency key was reused with a different payload'
        USING ERRCODE='unique_violation';
    END IF;
    RETURN v_existing.review_series_id;
  END IF;
  -- Only a genuinely new Series captures the then-current Workspace timezone snapshot.
  SELECT timezone_name INTO v_tz FROM public.workspace_profile WHERE singleton=true;
  IF v_tz IS NULL OR NOT EXISTS (SELECT 1 FROM pg_catalog.pg_timezone_names z WHERE z.name=v_tz) THEN
    RAISE EXCEPTION 'Workspace timezone is not configured; Review Series start is refused'
      USING ERRCODE='check_violation';
  END IF;
  v_fp := sha256(convert_to(concat_ws('|',p_original_activity_id::text,v_student::text,
                                       v_tz,array_to_string(v_offsets,',')),'UTF8'));
  BEGIN
    INSERT INTO public.review_series(review_series_id,student_id,original_activity_id,start_local_date,
      timezone_name,cadence_offsets,idempotency_key,payload_fingerprint,created_by_db_role)
    VALUES(p_review_series_id,v_student,p_original_activity_id,current_date,v_tz,v_offsets,
      p_idempotency_key,v_fp,current_user);
  EXCEPTION WHEN unique_violation THEN
    SELECT * INTO v_existing FROM public.review_series
   WHERE original_activity_id=p_original_activity_id AND idempotency_key=p_idempotency_key;
    IF FOUND AND v_existing.student_id IS NOT DISTINCT FROM v_student
       AND v_existing.cadence_offsets IS NOT DISTINCT FROM v_offsets THEN
      -- A concurrent first request may have captured a different Workspace timezone snapshot.
      -- Stable request identity still matches; return the winner's immutable Series and snapshot.
      RETURN v_existing.review_series_id;
    END IF;
    RAISE;
  END;
  RETURN p_review_series_id;
END; $body$;

CREATE FUNCTION generate_review_for_offset(
  p_review_series_id uuid,
  p_cadence_offset_days integer,
  p_idempotency_key text
) RETURNS uuid LANGUAGE plpgsql SECURITY INVOKER AS $body$
DECLARE v_writer text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
        s review_series%ROWTYPE; v_review_id uuid; v_fp bytea;
        v_existing review_generation_commands%ROWTYPE;
BEGIN
  IF current_user IS DISTINCT FROM v_writer THEN
    RAISE EXCEPTION 'Review generation is synthetic-only; production scheduling authority is unresolved'
      USING ERRCODE='insufficient_privilege';
  END IF;
  IF p_review_series_id IS NULL OR p_cadence_offset_days IS NULL OR p_cadence_offset_days<=0
     OR p_idempotency_key IS NULL OR length(btrim(p_idempotency_key)) NOT BETWEEN 1 AND 128 THEN
    RAISE EXCEPTION 'Review Series, positive offset and idempotency key are required' USING ERRCODE='check_violation';
  END IF;
  SELECT * INTO s FROM public.review_series WHERE review_series_id=p_review_series_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Review Series not found' USING ERRCODE='no_data_found'; END IF;
  IF NOT (p_cadence_offset_days=ANY(s.cadence_offsets)) THEN
    RAISE EXCEPTION 'offset % is not configured on Review Series %',p_cadence_offset_days,p_review_series_id
      USING ERRCODE='check_violation';
  END IF;
  v_fp := sha256(convert_to(concat_ws('|',s.review_series_id::text,p_cadence_offset_days::text,
      to_char(s.start_local_date+p_cadence_offset_days,'YYYY-MM-DD'),s.timezone_name),'UTF8'));
  SELECT * INTO v_existing FROM public.review_generation_commands
   WHERE review_series_id=p_review_series_id AND idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF v_existing.cadence_offset_days<>p_cadence_offset_days
       OR v_existing.payload_fingerprint IS DISTINCT FROM v_fp THEN
      RAISE EXCEPTION 'Review generation idempotency key was reused with a different payload'
        USING ERRCODE='unique_violation';
    END IF;
    RETURN v_existing.review_id;
  END IF;
  SELECT review_id INTO v_review_id FROM public.reviews
   WHERE review_series_id=p_review_series_id AND cadence_offset_days=p_cadence_offset_days;
  IF NOT FOUND THEN
    v_review_id := gen_random_uuid();
    INSERT INTO public.reviews(review_id,student_id,scheduled_at,cadence_days,state,completed_at,
      review_series_id,cadence_offset_days,scheduled_local_date,timezone_name)
    VALUES(v_review_id,s.student_id,NULL,p_cadence_offset_days,'scheduled',NULL,
      p_review_series_id,p_cadence_offset_days,s.start_local_date+p_cadence_offset_days,s.timezone_name);
  END IF;
  INSERT INTO public.review_generation_commands(review_generation_command_id,review_series_id,student_id,
    cadence_offset_days,review_id,idempotency_key,payload_fingerprint,created_by_db_role)
  VALUES(gen_random_uuid(),p_review_series_id,s.student_id,p_cadence_offset_days,v_review_id,
    p_idempotency_key,v_fp,current_user);
  RETURN v_review_id;
END; $body$;

-- G15-PO-02: persisted Review state is scheduled/completed/cancelled only.
-- "missed" is a read-only projection. Series-generated items become missed after their
-- Workspace-local scheduled date has ended; legacy rows use their stored absolute scheduled_at instant.
CREATE VIEW review_effective_status WITH (security_invoker=true) AS
SELECT r.review_id,
       r.student_id,
       r.state AS persisted_state,
       CASE
         WHEN r.state IN ('completed','cancelled') THEN r.state
         WHEN r.state='scheduled' AND r.review_series_id IS NOT NULL
           AND r.scheduled_local_date < (statement_timestamp() AT TIME ZONE r.timezone_name)::date
           THEN 'missed'
         WHEN r.state='scheduled' AND r.review_series_id IS NULL
           AND r.scheduled_at < statement_timestamp()
           THEN 'missed'
         ELSE r.state
       END AS effective_state,
       r.scheduled_at,
       r.scheduled_local_date,
       r.timezone_name,
       r.completed_at
  FROM reviews r;

COMMENT ON VIEW review_effective_status IS
  'G-15 read model: missed is derived only; Series rows compare immutable local due date to current date in the Series IANA timezone; legacy rows compare stored absolute scheduled_at to statement time. No missed state is persisted.';

CREATE VIEW progress_base_facts WITH (security_invoker=true) AS
SELECT 'study_session'::text AS fact_kind, ss.student_id,
       ss.study_session_id, NULL::uuid AS test_attempt_id, NULL::uuid AS exam_result_id,
       NULL::uuid AS review_id, NULL::uuid AS class_session_id,
       ss.ended_at AS effective_at, ss.created_at AS recorded_at,
       ss.actual_minutes AS duration_minutes, NULL::integer AS question_count,
       NULL::integer AS correct_count, NULL::integer AS wrong_count, NULL::integer AS blank_count,
       NULL::numeric AS score, ss.outcome AS execution_status, NULL::text AS review_method,
       NULL::text AS learning_result, NULL::text AS attendance,
       ch.subject_id, a.topic_id, NULL::uuid AS source_actor_membership_id
  FROM study_sessions ss
  LEFT JOIN activities a ON a.activity_id=ss.activity_id AND a.student_id=ss.student_id
  LEFT JOIN topics t ON t.topic_id=a.topic_id
  LEFT JOIN chapters ch ON ch.chapter_id=t.chapter_id
 WHERE ss.ended_at IS NOT NULL AND ss.outcome IS NOT NULL
UNION ALL
SELECT 'test_attempt'::text, ta.student_id,
       NULL::uuid, ta.attempt_id, NULL::uuid, NULL::uuid, NULL::uuid,
       ta.started_at, ta.submitted_at, NULL::integer, ta.question_count,
       ta.correct_count, ta.wrong_count, ta.blank_count, ta.score, ta.state,
       NULL::text, NULL::text, NULL::text, td.subject_id, td.topic_id, NULL::uuid
  FROM test_attempts ta JOIN test_definitions td ON td.test_id=ta.test_id
 WHERE ta.state IN ('submitted','analysed') AND ta.submitted_at IS NOT NULL
UNION ALL
SELECT 'exam_result'::text, er.student_id,
       NULL::uuid, NULL::uuid, er.exam_result_id, NULL::uuid, NULL::uuid,
       e.exam_at, er.recorded_at, NULL::integer, NULL::integer,
       er.correct_count, er.wrong_count, er.blank_count, er.score, NULL::text,
       NULL::text, NULL::text, NULL::text, NULL::uuid, NULL::uuid, NULL::uuid
  FROM exam_results er JOIN exams e ON e.exam_id=er.exam_id AND e.student_id=er.student_id
UNION ALL
SELECT 'review'::text, r.student_id,
       NULL::uuid, NULL::uuid, NULL::uuid, r.review_id, NULL::uuid,
       r.completed_at, r.created_at, NULL::integer, NULL::integer,
       NULL::integer, NULL::integer, NULL::integer, NULL::numeric, r.state,
       r.review_method, r.result, NULL::text, ch.subject_id, r.topic_id, NULL::uuid
  FROM reviews r
  LEFT JOIN topics t ON t.topic_id=r.topic_id
  LEFT JOIN chapters ch ON ch.chapter_id=t.chapter_id
 WHERE r.state='completed' AND r.completed_at IS NOT NULL
UNION ALL
SELECT 'class_session_attendance'::text, csp.student_id,
       NULL::uuid, NULL::uuid, NULL::uuid, NULL::uuid, csp.class_session_id,
       cs.starts_at, csp.recorded_at, NULL::integer, NULL::integer,
       NULL::integer, NULL::integer, NULL::integer, NULL::numeric, NULL::text,
       NULL::text, NULL::text, csp.attendance, cl.subject_id, NULL::uuid, NULL::uuid
  FROM class_session_participants csp
  JOIN class_sessions cs ON cs.class_session_id=csp.class_session_id AND cs.class_id=csp.class_id
  JOIN classes cl ON cl.class_id=cs.class_id
 WHERE csp.attendance IN ('attended','absent','excused');

COMMENT ON VIEW progress_base_facts IS
  'G-17 Phase 2: read-only typed projection over authoritative source records. No aggregate formula, weighting, mastery scale or Risk Engine is applied. Actor membership is NULL unless the source row records it; never infer an actor from the Activity author.';

-- All domain write paths remain disabled for application identities. The synthetic writer is the only
-- identity allowed to start/generate Review Series; it cannot record execution/result corrections.
DO $domain_grants$
DECLARE rt text := 'ws_'||current_setting('app.workspace_key')||'_runtime';
        wk text := 'ws_'||current_setting('app.workspace_key')||'_worker';
        ex text := 'ws_'||current_setting('app.workspace_key')||'_exporter';
        dw text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
BEGIN
  EXECUTE format('REVOKE INSERT,UPDATE,DELETE ON TABLE reviews,review_series,review_generation_commands,progress_snapshots,risk_assessments FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  -- G-17 lifecycle writes are command-authorized, not general table DML. The approved transition
  -- matrix does not authorize direct Runtime INSERT/UPDATE of Activity or Assignment rows. Until
  -- the verified-principal command/event-ledger path is approved and implemented, fail closed for
  -- Runtime, Worker and Exporter. Keep the existing Runtime SELECT grant from the base role setup.
  EXECUTE format('REVOKE INSERT,UPDATE,DELETE ON TABLE activities,assignments FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  -- G17's five Progress source families are read-only to application identities until each family has
  -- an approved actor/authority/correction contract and a trusted-principal command path. Preserve
  -- SELECT for scoped reads and the security-invoker Progress projection; no direct source-fact DML.
  EXECUTE format('REVOKE INSERT,UPDATE,DELETE ON TABLE study_sessions,test_attempts,test_responses,exam_results,class_session_participants FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  EXECUTE format('GRANT SELECT ON TABLE review_series,review_generation_commands,review_effective_status,progress_base_facts TO %I',rt);
  EXECUTE format('GRANT SELECT ON TABLE progress_base_facts TO %I',dw);
  EXECUTE format('REVOKE ALL ON FUNCTION start_review_series(uuid,uuid,integer[],text), generate_review_for_offset(uuid,integer,text) FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  EXECUTE format('GRANT EXECUTE ON FUNCTION start_review_series(uuid,uuid,integer[],text), generate_review_for_offset(uuid,integer,text) TO %I',dw);
END $domain_grants$;

COMMIT;
 THEN
    RAISE EXCEPTION 'Review Series identity and idempotency key are required' USING ERRCODE='check_violation';
  END IF;
  IF p_cadence_offsets IS NULL OR cardinality(p_cadence_offsets)=0
     OR array_position(p_cadence_offsets,NULL) IS NOT NULL THEN
    RAISE EXCEPTION 'Review Series requires at least one positive offset' USING ERRCODE='check_violation';
  END IF;
  SELECT count(*),count(DISTINCT x),bool_and(x>0)
    INTO n,nd,positive FROM unnest(p_cadence_offsets) AS t(x);
  IF n<>nd OR positive IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'cadence offsets must be unique positive calendar-day integers' USING ERRCODE='check_violation';
  END IF;
  v_offsets := ARRAY(SELECT x FROM unnest(p_cadence_offsets) AS t(x) ORDER BY x);
  SELECT student_id INTO v_student FROM public.activities WHERE activity_id=p_original_activity_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'original Activity not found' USING ERRCODE='no_data_found'; END IF;
  -- Resolve an existing idempotency key against the immutable request inputs BEFORE reading
  -- the current Workspace timezone. Timezone is a server-derived snapshot, not part of a retry's
  -- mutable request: a Workspace timezone change must not invalidate replay of an earlier Series.
  SELECT * INTO v_existing FROM public.review_series
   WHERE original_activity_id=p_original_activity_id AND idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF v_existing.student_id IS DISTINCT FROM v_student
       OR v_existing.cadence_offsets IS DISTINCT FROM v_offsets THEN
      RAISE EXCEPTION 'Review Series idempotency key was reused with a different payload'
        USING ERRCODE='unique_violation';
    END IF;
    RETURN v_existing.review_series_id;
  END IF;
  -- Only a genuinely new Series captures the then-current Workspace timezone snapshot.
  SELECT timezone_name INTO v_tz FROM public.workspace_profile WHERE singleton=true;
  IF v_tz IS NULL OR NOT EXISTS (SELECT 1 FROM pg_catalog.pg_timezone_names z WHERE z.name=v_tz) THEN
    RAISE EXCEPTION 'Workspace timezone is not configured; Review Series start is refused'
      USING ERRCODE='check_violation';
  END IF;
  v_fp := sha256(convert_to(concat_ws('|',p_original_activity_id::text,v_student::text,
                                       v_tz,array_to_string(v_offsets,',')),'UTF8'));
  BEGIN
    INSERT INTO public.review_series(review_series_id,student_id,original_activity_id,start_local_date,
      timezone_name,cadence_offsets,idempotency_key,payload_fingerprint,created_by_db_role)
    VALUES(p_review_series_id,v_student,p_original_activity_id,current_date,v_tz,v_offsets,
      p_idempotency_key,v_fp,current_user);
  EXCEPTION WHEN unique_violation THEN
    SELECT * INTO v_existing FROM public.review_series
   WHERE original_activity_id=p_original_activity_id AND idempotency_key=p_idempotency_key;
    IF FOUND AND v_existing.student_id IS NOT DISTINCT FROM v_student
       AND v_existing.cadence_offsets IS NOT DISTINCT FROM v_offsets THEN
      -- A concurrent first request may have captured a different Workspace timezone snapshot.
      -- Stable request identity still matches; return the winner's immutable Series and snapshot.
      RETURN v_existing.review_series_id;
    END IF;
    RAISE;
  END;
  RETURN p_review_series_id;
END; $body$;

CREATE FUNCTION generate_review_for_offset(
  p_review_series_id uuid,
  p_cadence_offset_days integer,
  p_idempotency_key text
) RETURNS uuid LANGUAGE plpgsql SECURITY INVOKER AS $body$
DECLARE v_writer text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
        s review_series%ROWTYPE; v_review_id uuid; v_fp bytea;
        v_existing review_generation_commands%ROWTYPE;
BEGIN
  IF current_user IS DISTINCT FROM v_writer THEN
    RAISE EXCEPTION 'Review generation is synthetic-only; production scheduling authority is unresolved'
      USING ERRCODE='insufficient_privilege';
  END IF;
  IF p_review_series_id IS NULL OR p_cadence_offset_days IS NULL OR p_cadence_offset_days<=0
     OR p_idempotency_key IS NULL OR length(btrim(p_idempotency_key)) NOT BETWEEN 1 AND 128 THEN
    RAISE EXCEPTION 'Review Series, positive offset and idempotency key are required' USING ERRCODE='check_violation';
  END IF;
  SELECT * INTO s FROM public.review_series WHERE review_series_id=p_review_series_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Review Series not found' USING ERRCODE='no_data_found'; END IF;
  IF NOT (p_cadence_offset_days=ANY(s.cadence_offsets)) THEN
    RAISE EXCEPTION 'offset % is not configured on Review Series %',p_cadence_offset_days,p_review_series_id
      USING ERRCODE='check_violation';
  END IF;
  v_fp := sha256(convert_to(concat_ws('|',s.review_series_id::text,p_cadence_offset_days::text,
      to_char(s.start_local_date+p_cadence_offset_days,'YYYY-MM-DD'),s.timezone_name),'UTF8'));
  SELECT * INTO v_existing FROM public.review_generation_commands
   WHERE review_series_id=p_review_series_id AND idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF v_existing.cadence_offset_days<>p_cadence_offset_days
       OR v_existing.payload_fingerprint IS DISTINCT FROM v_fp THEN
      RAISE EXCEPTION 'Review generation idempotency key was reused with a different payload'
        USING ERRCODE='unique_violation';
    END IF;
    RETURN v_existing.review_id;
  END IF;
  SELECT review_id INTO v_review_id FROM public.reviews
   WHERE review_series_id=p_review_series_id AND cadence_offset_days=p_cadence_offset_days;
  IF NOT FOUND THEN
    v_review_id := gen_random_uuid();
    INSERT INTO public.reviews(review_id,student_id,scheduled_at,cadence_days,state,completed_at,
      review_series_id,cadence_offset_days,scheduled_local_date,timezone_name)
    VALUES(v_review_id,s.student_id,NULL,p_cadence_offset_days,'scheduled',NULL,
      p_review_series_id,p_cadence_offset_days,s.start_local_date+p_cadence_offset_days,s.timezone_name);
  END IF;
  INSERT INTO public.review_generation_commands(review_generation_command_id,review_series_id,student_id,
    cadence_offset_days,review_id,idempotency_key,payload_fingerprint,created_by_db_role)
  VALUES(gen_random_uuid(),p_review_series_id,s.student_id,p_cadence_offset_days,v_review_id,
    p_idempotency_key,v_fp,current_user);
  RETURN v_review_id;
END; $body$;

-- G15-PO-02: persisted Review state is scheduled/completed/cancelled only.
-- "missed" is a read-only projection. Series-generated items become missed after their
-- Workspace-local scheduled date has ended; legacy rows use their stored absolute scheduled_at instant.
CREATE VIEW review_effective_status WITH (security_invoker=true) AS
SELECT r.review_id,
       r.student_id,
       r.state AS persisted_state,
       CASE
         WHEN r.state IN ('completed','cancelled') THEN r.state
         WHEN r.state='scheduled' AND r.review_series_id IS NOT NULL
           AND r.scheduled_local_date < (statement_timestamp() AT TIME ZONE r.timezone_name)::date
           THEN 'missed'
         WHEN r.state='scheduled' AND r.review_series_id IS NULL
           AND r.scheduled_at < statement_timestamp()
           THEN 'missed'
         ELSE r.state
       END AS effective_state,
       r.scheduled_at,
       r.scheduled_local_date,
       r.timezone_name,
       r.completed_at
  FROM reviews r;

COMMENT ON VIEW review_effective_status IS
  'G-15 read model: missed is derived only; Series rows compare immutable local due date to current date in the Series IANA timezone; legacy rows compare stored absolute scheduled_at to statement time. No missed state is persisted.';

CREATE VIEW progress_base_facts WITH (security_invoker=true) AS
SELECT 'study_session'::text AS fact_kind, ss.student_id,
       ss.study_session_id, NULL::uuid AS test_attempt_id, NULL::uuid AS exam_result_id,
       NULL::uuid AS review_id, NULL::uuid AS class_session_id,
       ss.ended_at AS effective_at, ss.created_at AS recorded_at,
       ss.actual_minutes AS duration_minutes, NULL::integer AS question_count,
       NULL::integer AS correct_count, NULL::integer AS wrong_count, NULL::integer AS blank_count,
       NULL::numeric AS score, ss.outcome AS execution_status, NULL::text AS review_method,
       NULL::text AS learning_result, NULL::text AS attendance,
       ch.subject_id, a.topic_id, NULL::uuid AS source_actor_membership_id
  FROM study_sessions ss
  LEFT JOIN activities a ON a.activity_id=ss.activity_id AND a.student_id=ss.student_id
  LEFT JOIN topics t ON t.topic_id=a.topic_id
  LEFT JOIN chapters ch ON ch.chapter_id=t.chapter_id
 WHERE ss.ended_at IS NOT NULL AND ss.outcome IS NOT NULL
UNION ALL
SELECT 'test_attempt'::text, ta.student_id,
       NULL::uuid, ta.attempt_id, NULL::uuid, NULL::uuid, NULL::uuid,
       ta.started_at, ta.submitted_at, NULL::integer, ta.question_count,
       ta.correct_count, ta.wrong_count, ta.blank_count, ta.score, ta.state,
       NULL::text, NULL::text, NULL::text, td.subject_id, td.topic_id, NULL::uuid
  FROM test_attempts ta JOIN test_definitions td ON td.test_id=ta.test_id
 WHERE ta.state IN ('submitted','analysed') AND ta.submitted_at IS NOT NULL
UNION ALL
SELECT 'exam_result'::text, er.student_id,
       NULL::uuid, NULL::uuid, er.exam_result_id, NULL::uuid, NULL::uuid,
       e.exam_at, er.recorded_at, NULL::integer, NULL::integer,
       er.correct_count, er.wrong_count, er.blank_count, er.score, NULL::text,
       NULL::text, NULL::text, NULL::text, NULL::uuid, NULL::uuid, NULL::uuid
  FROM exam_results er JOIN exams e ON e.exam_id=er.exam_id AND e.student_id=er.student_id
UNION ALL
SELECT 'review'::text, r.student_id,
       NULL::uuid, NULL::uuid, NULL::uuid, r.review_id, NULL::uuid,
       r.completed_at, r.created_at, NULL::integer, NULL::integer,
       NULL::integer, NULL::integer, NULL::integer, NULL::numeric, r.state,
       r.review_method, r.result, NULL::text, ch.subject_id, r.topic_id, NULL::uuid
  FROM reviews r
  LEFT JOIN topics t ON t.topic_id=r.topic_id
  LEFT JOIN chapters ch ON ch.chapter_id=t.chapter_id
 WHERE r.state='completed' AND r.completed_at IS NOT NULL
UNION ALL
SELECT 'class_session_attendance'::text, csp.student_id,
       NULL::uuid, NULL::uuid, NULL::uuid, NULL::uuid, csp.class_session_id,
       cs.starts_at, csp.recorded_at, NULL::integer, NULL::integer,
       NULL::integer, NULL::integer, NULL::integer, NULL::numeric, NULL::text,
       NULL::text, NULL::text, csp.attendance, cl.subject_id, NULL::uuid, NULL::uuid
  FROM class_session_participants csp
  JOIN class_sessions cs ON cs.class_session_id=csp.class_session_id AND cs.class_id=csp.class_id
  JOIN classes cl ON cl.class_id=cs.class_id
 WHERE csp.attendance IN ('attended','absent','excused');

COMMENT ON VIEW progress_base_facts IS
  'G-17 Phase 2: read-only typed projection over authoritative source records. No aggregate formula, weighting, mastery scale or Risk Engine is applied. Actor membership is NULL unless the source row records it; never infer an actor from the Activity author.';

-- All domain write paths remain disabled for application identities. The synthetic writer is the only
-- identity allowed to start/generate Review Series; it cannot record execution/result corrections.
DO $domain_grants$
DECLARE rt text := 'ws_'||current_setting('app.workspace_key')||'_runtime';
        wk text := 'ws_'||current_setting('app.workspace_key')||'_worker';
        ex text := 'ws_'||current_setting('app.workspace_key')||'_exporter';
        dw text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
BEGIN
  EXECUTE format('REVOKE INSERT,UPDATE,DELETE ON TABLE reviews,review_series,review_generation_commands,progress_snapshots,risk_assessments FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  -- G-17 lifecycle writes are command-authorized, not general table DML. The approved transition
  -- matrix does not authorize direct Runtime INSERT/UPDATE of Activity or Assignment rows. Until
  -- the verified-principal command/event-ledger path is approved and implemented, fail closed for
  -- Runtime, Worker and Exporter. Keep the existing Runtime SELECT grant from the base role setup.
  EXECUTE format('REVOKE INSERT,UPDATE,DELETE ON TABLE activities,assignments FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  -- G17's five Progress source families are read-only to application identities until each family has
  -- an approved actor/authority/correction contract and a trusted-principal command path. Preserve
  -- SELECT for scoped reads and the security-invoker Progress projection; no direct source-fact DML.
  EXECUTE format('REVOKE INSERT,UPDATE,DELETE ON TABLE study_sessions,test_attempts,test_responses,exam_results,class_session_participants FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  EXECUTE format('GRANT SELECT ON TABLE review_series,review_generation_commands,review_effective_status,progress_base_facts TO %I',rt);
  EXECUTE format('GRANT SELECT ON TABLE progress_base_facts TO %I',dw);
  EXECUTE format('REVOKE ALL ON FUNCTION start_review_series(uuid,uuid,integer[],text), generate_review_for_offset(uuid,integer,text) FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  EXECUTE format('GRANT EXECUTE ON FUNCTION start_review_series(uuid,uuid,integer[],text), generate_review_for_offset(uuid,integer,text) TO %I',dw);
END $domain_grants$;

COMMIT;
 THEN
    RAISE EXCEPTION 'Review Series requires a non-empty normalized reason code'
      USING ERRCODE='check_violation';
  END IF;
  IF NEW.cadence_offsets IS NULL OR cardinality(NEW.cadence_offsets)=0
     OR array_position(NEW.cadence_offsets,NULL) IS NOT NULL THEN
    RAISE EXCEPTION 'a Review Series requires a non-empty list of positive cadence offsets'
      USING ERRCODE='check_violation';
  END IF;
  SELECT count(*),count(DISTINCT x),bool_and(x>0)
    INTO n,nd,positive FROM unnest(NEW.cadence_offsets) AS t(x);
  IF n<>nd OR positive IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Review Series cadence offsets must be unique positive calendar-day integers'
      USING ERRCODE='check_violation';
  END IF;
  NEW.cadence_offsets := ARRAY(SELECT x FROM unnest(NEW.cadence_offsets) AS t(x) ORDER BY x);
  NEW.started_at := clock_timestamp();
  NEW.timezone_name := v_tz;
  NEW.start_local_date := (NEW.started_at AT TIME ZONE v_tz)::date;
  NEW.created_by_db_role := current_user;
  v_expected := sha256(convert_to(concat_ws('|',NEW.original_activity_id::text,NEW.student_id::text,
                                             NEW.timezone_name,array_to_string(NEW.cadence_offsets,',')),'UTF8'));
  IF NEW.payload_fingerprint IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'Review Series payload fingerprint does not match its immutable inputs'
      USING ERRCODE='check_violation';
  END IF;
  RETURN NEW;
END; $body$;
CREATE TRIGGER review_series_insert_guard
  BEFORE INSERT OR UPDATE OR DELETE ON review_series
  FOR EACH ROW EXECUTE FUNCTION guard_review_series();

CREATE FUNCTION guard_review_generated_row() RETURNS trigger LANGUAGE plpgsql AS $body$
DECLARE s review_series%ROWTYPE;
        v_writer text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
BEGIN
  IF TG_OP='INSERT' AND NEW.review_series_id IS NULL THEN
    -- Legacy fixture/import rows remain representable. Application roles have no INSERT privilege.
    RETURN NEW;
  END IF;
  IF TG_OP='INSERT' THEN
    IF current_user IS DISTINCT FROM v_writer THEN
      RAISE EXCEPTION 'generated Review writes are synthetic-only until execution authority is approved'
        USING ERRCODE='insufficient_privilege';
    END IF;
    SELECT * INTO s FROM review_series WHERE review_series_id=NEW.review_series_id;
    IF NOT FOUND OR s.student_id IS DISTINCT FROM NEW.student_id
       OR NEW.cadence_offset_days IS NULL
       OR NOT (NEW.cadence_offset_days=ANY(s.cadence_offsets))
       OR NEW.scheduled_local_date IS DISTINCT FROM (s.start_local_date+NEW.cadence_offset_days)
       OR NEW.timezone_name IS DISTINCT FROM s.timezone_name
       OR NEW.scheduled_at IS NOT NULL
       OR NEW.cadence_days IS DISTINCT FROM NEW.cadence_offset_days
       OR NEW.state IS DISTINCT FROM 'scheduled'
       OR NEW.completed_at IS NOT NULL
       OR NEW.review_method IS NOT NULL
       OR NEW.mastery_before IS NOT NULL OR NEW.mastery_after IS NOT NULL
       OR NEW.result IS NOT NULL THEN
      RAISE EXCEPTION 'generated Review must preserve the immutable series offset/local-date snapshot'
        USING ERRCODE='check_violation';
    END IF;
    RETURN NEW;
  END IF;
  IF OLD.review_series_id IS NOT NULL THEN
    RAISE EXCEPTION 'generated Review history is immutable until correction and execution semantics are approved'
      USING ERRCODE='check_violation';
  END IF;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END; $body$;
CREATE TRIGGER reviews_series_guard
  BEFORE INSERT OR UPDATE OR DELETE ON reviews
  FOR EACH ROW EXECUTE FUNCTION guard_review_generated_row();

CREATE FUNCTION guard_review_generation_command() RETURNS trigger LANGUAGE plpgsql AS $body$
DECLARE v_expected bytea; v_series review_series%ROWTYPE; v_writer text :=
  'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
BEGIN
  IF TG_OP <> 'INSERT' THEN
    RAISE EXCEPTION 'Review generation command history is append-only' USING ERRCODE='check_violation';
  END IF;
  IF current_user IS DISTINCT FROM v_writer THEN
    RAISE EXCEPTION 'Review generation commands are synthetic-only' USING ERRCODE='insufficient_privilege';
  END IF;
  SELECT * INTO v_series FROM review_series WHERE review_series_id=NEW.review_series_id;
  IF NOT FOUND OR v_series.student_id IS DISTINCT FROM NEW.student_id
     OR NOT (NEW.cadence_offset_days=ANY(v_series.cadence_offsets)) THEN
    RAISE EXCEPTION 'Review generation command does not match a configured series offset'
      USING ERRCODE='check_violation';
  END IF;
  v_expected := sha256(convert_to(concat_ws('|',NEW.review_series_id::text,
      NEW.cadence_offset_days::text,to_char(v_series.start_local_date+NEW.cadence_offset_days,'YYYY-MM-DD'),
      v_series.timezone_name),'UTF8'));
  IF NEW.payload_fingerprint IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'Review generation payload fingerprint mismatch' USING ERRCODE='check_violation';
  END IF;
  NEW.created_by_db_role := current_user;
  RETURN NEW;
END; $body$;
CREATE TRIGGER review_generation_command_guard
  BEFORE INSERT OR UPDATE OR DELETE ON review_generation_commands
  FOR EACH ROW EXECUTE FUNCTION guard_review_generation_command();

CREATE FUNCTION start_review_series(
  p_review_series_id uuid,
  p_original_activity_id uuid,
  p_cadence_offsets integer[],
  p_idempotency_key text
) RETURNS uuid LANGUAGE plpgsql SECURITY INVOKER AS $body$
DECLARE v_writer text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
        v_student uuid; v_tz text; v_offsets integer[]; v_fp bytea; v_existing review_series%ROWTYPE;
        n integer; nd integer; positive boolean;
BEGIN
  IF current_user IS DISTINCT FROM v_writer THEN
    RAISE EXCEPTION 'Review Series start is synthetic-only; production authority is unresolved'
      USING ERRCODE='insufficient_privilege';
  END IF;
  IF p_review_series_id IS NULL OR p_original_activity_id IS NULL
     OR p_idempotency_key IS NULL OR length(btrim(p_idempotency_key)) NOT BETWEEN 1 AND 128 THEN
    RAISE EXCEPTION 'Review Series identity and idempotency key are required' USING ERRCODE='check_violation';
  END IF;
  IF p_cadence_offsets IS NULL OR cardinality(p_cadence_offsets)=0
     OR array_position(p_cadence_offsets,NULL) IS NOT NULL THEN
    RAISE EXCEPTION 'Review Series requires at least one positive offset' USING ERRCODE='check_violation';
  END IF;
  SELECT count(*),count(DISTINCT x),bool_and(x>0)
    INTO n,nd,positive FROM unnest(p_cadence_offsets) AS t(x);
  IF n<>nd OR positive IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'cadence offsets must be unique positive calendar-day integers' USING ERRCODE='check_violation';
  END IF;
  v_offsets := ARRAY(SELECT x FROM unnest(p_cadence_offsets) AS t(x) ORDER BY x);
  SELECT student_id INTO v_student FROM public.activities WHERE activity_id=p_original_activity_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'original Activity not found' USING ERRCODE='no_data_found'; END IF;
  -- Resolve an existing idempotency key against the immutable request inputs BEFORE reading
  -- the current Workspace timezone. Timezone is a server-derived snapshot, not part of a retry's
  -- mutable request: a Workspace timezone change must not invalidate replay of an earlier Series.
  SELECT * INTO v_existing FROM public.review_series
   WHERE original_activity_id=p_original_activity_id AND idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF v_existing.student_id IS DISTINCT FROM v_student
       OR v_existing.cadence_offsets IS DISTINCT FROM v_offsets THEN
      RAISE EXCEPTION 'Review Series idempotency key was reused with a different payload'
        USING ERRCODE='unique_violation';
    END IF;
    RETURN v_existing.review_series_id;
  END IF;
  -- Only a genuinely new Series captures the then-current Workspace timezone snapshot.
  SELECT timezone_name INTO v_tz FROM public.workspace_profile WHERE singleton=true;
  IF v_tz IS NULL OR NOT EXISTS (SELECT 1 FROM pg_catalog.pg_timezone_names z WHERE z.name=v_tz) THEN
    RAISE EXCEPTION 'Workspace timezone is not configured; Review Series start is refused'
      USING ERRCODE='check_violation';
  END IF;
  v_fp := sha256(convert_to(concat_ws('|',p_original_activity_id::text,v_student::text,
                                       v_tz,array_to_string(v_offsets,',')),'UTF8'));
  BEGIN
    INSERT INTO public.review_series(review_series_id,student_id,original_activity_id,start_local_date,
      timezone_name,cadence_offsets,idempotency_key,payload_fingerprint,created_by_db_role)
    VALUES(p_review_series_id,v_student,p_original_activity_id,current_date,v_tz,v_offsets,
      p_idempotency_key,v_fp,current_user);
  EXCEPTION WHEN unique_violation THEN
    SELECT * INTO v_existing FROM public.review_series
   WHERE original_activity_id=p_original_activity_id AND idempotency_key=p_idempotency_key;
    IF FOUND AND v_existing.student_id IS NOT DISTINCT FROM v_student
       AND v_existing.cadence_offsets IS NOT DISTINCT FROM v_offsets THEN
      -- A concurrent first request may have captured a different Workspace timezone snapshot.
      -- Stable request identity still matches; return the winner's immutable Series and snapshot.
      RETURN v_existing.review_series_id;
    END IF;
    RAISE;
  END;
  RETURN p_review_series_id;
END; $body$;

CREATE FUNCTION generate_review_for_offset(
  p_review_series_id uuid,
  p_cadence_offset_days integer,
  p_idempotency_key text
) RETURNS uuid LANGUAGE plpgsql SECURITY INVOKER AS $body$
DECLARE v_writer text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
        s review_series%ROWTYPE; v_review_id uuid; v_fp bytea;
        v_existing review_generation_commands%ROWTYPE;
BEGIN
  IF current_user IS DISTINCT FROM v_writer THEN
    RAISE EXCEPTION 'Review generation is synthetic-only; production scheduling authority is unresolved'
      USING ERRCODE='insufficient_privilege';
  END IF;
  IF p_review_series_id IS NULL OR p_cadence_offset_days IS NULL OR p_cadence_offset_days<=0
     OR p_idempotency_key IS NULL OR length(btrim(p_idempotency_key)) NOT BETWEEN 1 AND 128 THEN
    RAISE EXCEPTION 'Review Series, positive offset and idempotency key are required' USING ERRCODE='check_violation';
  END IF;
  SELECT * INTO s FROM public.review_series WHERE review_series_id=p_review_series_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Review Series not found' USING ERRCODE='no_data_found'; END IF;
  IF NOT (p_cadence_offset_days=ANY(s.cadence_offsets)) THEN
    RAISE EXCEPTION 'offset % is not configured on Review Series %',p_cadence_offset_days,p_review_series_id
      USING ERRCODE='check_violation';
  END IF;
  v_fp := sha256(convert_to(concat_ws('|',s.review_series_id::text,p_cadence_offset_days::text,
      to_char(s.start_local_date+p_cadence_offset_days,'YYYY-MM-DD'),s.timezone_name),'UTF8'));
  SELECT * INTO v_existing FROM public.review_generation_commands
   WHERE review_series_id=p_review_series_id AND idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF v_existing.cadence_offset_days<>p_cadence_offset_days
       OR v_existing.payload_fingerprint IS DISTINCT FROM v_fp THEN
      RAISE EXCEPTION 'Review generation idempotency key was reused with a different payload'
        USING ERRCODE='unique_violation';
    END IF;
    RETURN v_existing.review_id;
  END IF;
  SELECT review_id INTO v_review_id FROM public.reviews
   WHERE review_series_id=p_review_series_id AND cadence_offset_days=p_cadence_offset_days;
  IF NOT FOUND THEN
    v_review_id := gen_random_uuid();
    INSERT INTO public.reviews(review_id,student_id,scheduled_at,cadence_days,state,completed_at,
      review_series_id,cadence_offset_days,scheduled_local_date,timezone_name)
    VALUES(v_review_id,s.student_id,NULL,p_cadence_offset_days,'scheduled',NULL,
      p_review_series_id,p_cadence_offset_days,s.start_local_date+p_cadence_offset_days,s.timezone_name);
  END IF;
  INSERT INTO public.review_generation_commands(review_generation_command_id,review_series_id,student_id,
    cadence_offset_days,review_id,idempotency_key,payload_fingerprint,created_by_db_role)
  VALUES(gen_random_uuid(),p_review_series_id,s.student_id,p_cadence_offset_days,v_review_id,
    p_idempotency_key,v_fp,current_user);
  RETURN v_review_id;
END; $body$;

-- G15-PO-02: persisted Review state is scheduled/completed/cancelled only.
-- "missed" is a read-only projection. Series-generated items become missed after their
-- Workspace-local scheduled date has ended; legacy rows use their stored absolute scheduled_at instant.
CREATE VIEW review_effective_status WITH (security_invoker=true) AS
SELECT r.review_id,
       r.student_id,
       r.state AS persisted_state,
       CASE
         WHEN r.state IN ('completed','cancelled') THEN r.state
         WHEN r.state='scheduled' AND r.review_series_id IS NOT NULL
           AND r.scheduled_local_date < (statement_timestamp() AT TIME ZONE r.timezone_name)::date
           THEN 'missed'
         WHEN r.state='scheduled' AND r.review_series_id IS NULL
           AND r.scheduled_at < statement_timestamp()
           THEN 'missed'
         ELSE r.state
       END AS effective_state,
       r.scheduled_at,
       r.scheduled_local_date,
       r.timezone_name,
       r.completed_at
  FROM reviews r;

COMMENT ON VIEW review_effective_status IS
  'G-15 read model: missed is derived only; Series rows compare immutable local due date to current date in the Series IANA timezone; legacy rows compare stored absolute scheduled_at to statement time. No missed state is persisted.';

CREATE VIEW progress_base_facts WITH (security_invoker=true) AS
SELECT 'study_session'::text AS fact_kind, ss.student_id,
       ss.study_session_id, NULL::uuid AS test_attempt_id, NULL::uuid AS exam_result_id,
       NULL::uuid AS review_id, NULL::uuid AS class_session_id,
       ss.ended_at AS effective_at, ss.created_at AS recorded_at,
       ss.actual_minutes AS duration_minutes, NULL::integer AS question_count,
       NULL::integer AS correct_count, NULL::integer AS wrong_count, NULL::integer AS blank_count,
       NULL::numeric AS score, ss.outcome AS execution_status, NULL::text AS review_method,
       NULL::text AS learning_result, NULL::text AS attendance,
       ch.subject_id, a.topic_id, NULL::uuid AS source_actor_membership_id
  FROM study_sessions ss
  LEFT JOIN activities a ON a.activity_id=ss.activity_id AND a.student_id=ss.student_id
  LEFT JOIN topics t ON t.topic_id=a.topic_id
  LEFT JOIN chapters ch ON ch.chapter_id=t.chapter_id
 WHERE ss.ended_at IS NOT NULL AND ss.outcome IS NOT NULL
UNION ALL
SELECT 'test_attempt'::text, ta.student_id,
       NULL::uuid, ta.attempt_id, NULL::uuid, NULL::uuid, NULL::uuid,
       ta.started_at, ta.submitted_at, NULL::integer, ta.question_count,
       ta.correct_count, ta.wrong_count, ta.blank_count, ta.score, ta.state,
       NULL::text, NULL::text, NULL::text, td.subject_id, td.topic_id, NULL::uuid
  FROM test_attempts ta JOIN test_definitions td ON td.test_id=ta.test_id
 WHERE ta.state IN ('submitted','analysed') AND ta.submitted_at IS NOT NULL
UNION ALL
SELECT 'exam_result'::text, er.student_id,
       NULL::uuid, NULL::uuid, er.exam_result_id, NULL::uuid, NULL::uuid,
       e.exam_at, er.recorded_at, NULL::integer, NULL::integer,
       er.correct_count, er.wrong_count, er.blank_count, er.score, NULL::text,
       NULL::text, NULL::text, NULL::text, NULL::uuid, NULL::uuid, NULL::uuid
  FROM exam_results er JOIN exams e ON e.exam_id=er.exam_id AND e.student_id=er.student_id
UNION ALL
SELECT 'review'::text, r.student_id,
       NULL::uuid, NULL::uuid, NULL::uuid, r.review_id, NULL::uuid,
       r.completed_at, r.created_at, NULL::integer, NULL::integer,
       NULL::integer, NULL::integer, NULL::integer, NULL::numeric, r.state,
       r.review_method, r.result, NULL::text, ch.subject_id, r.topic_id, NULL::uuid
  FROM reviews r
  LEFT JOIN topics t ON t.topic_id=r.topic_id
  LEFT JOIN chapters ch ON ch.chapter_id=t.chapter_id
 WHERE r.state='completed' AND r.completed_at IS NOT NULL
UNION ALL
SELECT 'class_session_attendance'::text, csp.student_id,
       NULL::uuid, NULL::uuid, NULL::uuid, NULL::uuid, csp.class_session_id,
       cs.starts_at, csp.recorded_at, NULL::integer, NULL::integer,
       NULL::integer, NULL::integer, NULL::integer, NULL::numeric, NULL::text,
       NULL::text, NULL::text, csp.attendance, cl.subject_id, NULL::uuid, NULL::uuid
  FROM class_session_participants csp
  JOIN class_sessions cs ON cs.class_session_id=csp.class_session_id AND cs.class_id=csp.class_id
  JOIN classes cl ON cl.class_id=cs.class_id
 WHERE csp.attendance IN ('attended','absent','excused');

COMMENT ON VIEW progress_base_facts IS
  'G-17 Phase 2: read-only typed projection over authoritative source records. No aggregate formula, weighting, mastery scale or Risk Engine is applied. Actor membership is NULL unless the source row records it; never infer an actor from the Activity author.';

-- All domain write paths remain disabled for application identities. The synthetic writer is the only
-- identity allowed to start/generate Review Series; it cannot record execution/result corrections.
DO $domain_grants$
DECLARE rt text := 'ws_'||current_setting('app.workspace_key')||'_runtime';
        wk text := 'ws_'||current_setting('app.workspace_key')||'_worker';
        ex text := 'ws_'||current_setting('app.workspace_key')||'_exporter';
        dw text := 'ws_'||current_setting('app.workspace_key')||'_synth_domain_writer';
BEGIN
  EXECUTE format('REVOKE INSERT,UPDATE,DELETE ON TABLE reviews,review_series,review_generation_commands,progress_snapshots,risk_assessments FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  -- G-17 lifecycle writes are command-authorized, not general table DML. The approved transition
  -- matrix does not authorize direct Runtime INSERT/UPDATE of Activity or Assignment rows. Until
  -- the verified-principal command/event-ledger path is approved and implemented, fail closed for
  -- Runtime, Worker and Exporter. Keep the existing Runtime SELECT grant from the base role setup.
  EXECUTE format('REVOKE INSERT,UPDATE,DELETE ON TABLE activities,assignments FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  -- G17's five Progress source families are read-only to application identities until each family has
  -- an approved actor/authority/correction contract and a trusted-principal command path. Preserve
  -- SELECT for scoped reads and the security-invoker Progress projection; no direct source-fact DML.
  EXECUTE format('REVOKE INSERT,UPDATE,DELETE ON TABLE study_sessions,test_attempts,test_responses,exam_results,class_session_participants FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  EXECUTE format('GRANT SELECT ON TABLE review_series,review_generation_commands,review_effective_status,progress_base_facts TO %I',rt);
  EXECUTE format('GRANT SELECT ON TABLE progress_base_facts TO %I',dw);
  EXECUTE format('REVOKE ALL ON FUNCTION start_review_series(uuid,uuid,integer[],text), generate_review_for_offset(uuid,integer,text) FROM PUBLIC,%I,%I,%I',rt,wk,ex);
  EXECUTE format('GRANT EXECUTE ON FUNCTION start_review_series(uuid,uuid,integer[],text), generate_review_for_offset(uuid,integer,text) TO %I',dw);
END $domain_grants$;

COMMIT;
