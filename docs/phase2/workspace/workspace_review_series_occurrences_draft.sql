-- G15 normalized, immutable Review occurrence structure.
-- Synthetic-only structural increment. Load after workspace_review_templates_draft.sql.
-- This file adds no command/API grants and intentionally leaves all new access fail-closed.
\set ON_ERROR_STOP on
SET app.workspace_key = :'workspace_key';
BEGIN;

ALTER TABLE review_series
  ADD COLUMN scheduling_model text NOT NULL DEFAULT 'legacy_date_only'
    CHECK (scheduling_model IN ('legacy_date_only','template_versioned')),
  ADD COLUMN template_id uuid,
  ADD COLUMN template_version_id uuid,
  ADD COLUMN scheduled_local_time time,
  ADD COLUMN temporal_rules_snapshot jsonb,
  ADD COLUMN temporal_policy_version text,
  ADD CONSTRAINT review_series_template_version_fk
    FOREIGN KEY (template_id,template_version_id)
    REFERENCES review_template_versions(template_id,template_version_id),
  ADD CONSTRAINT review_series_scheduling_model_shape_ck CHECK (
    (scheduling_model='legacy_date_only'
      AND template_id IS NULL AND template_version_id IS NULL
      AND scheduled_local_time IS NULL AND temporal_rules_snapshot IS NULL
      AND temporal_policy_version IS NULL)
    OR
    (scheduling_model='template_versioned'
      AND template_id IS NOT NULL AND template_version_id IS NOT NULL
      AND scheduled_local_time IS NOT NULL
      AND temporal_rules_snapshot IS NOT NULL
      AND jsonb_typeof(temporal_rules_snapshot)='object'
      AND temporal_policy_version IS NOT NULL
      AND length(btrim(temporal_policy_version))>0)
  );

CREATE FUNCTION guard_review_series_template_snapshot() RETURNS trigger
LANGUAGE plpgsql AS $body$
DECLARE v_version review_template_versions%ROWTYPE;
        v_lifecycle text;
BEGIN
  IF NEW.scheduling_model='legacy_date_only' THEN
    RETURN NEW;
  END IF;
  SELECT * INTO v_version
    FROM review_template_versions
   WHERE template_id=NEW.template_id
     AND template_version_id=NEW.template_version_id
   FOR SHARE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Selected Template Version does not exist'
      USING ERRCODE='check_violation';
  END IF;
  SELECT lifecycle_state INTO v_lifecycle
    FROM review_templates WHERE template_id=NEW.template_id FOR SHARE;
  IF NOT FOUND OR v_version.version_state<>'published' OR v_lifecycle<>'active' THEN
    RAISE EXCEPTION 'A new Series requires an active Template and its exact Published Version'
      USING ERRCODE='check_violation';
  END IF;
  IF NEW.cadence_offsets IS DISTINCT FROM v_version.cadence_offsets
     OR NEW.scheduled_local_time IS DISTINCT FROM v_version.scheduled_local_time
     OR NEW.temporal_rules_snapshot IS DISTINCT FROM v_version.temporal_rules THEN
    RAISE EXCEPTION 'Series temporal snapshot must exactly match the selected Published Template Version'
      USING ERRCODE='check_violation';
  END IF;
  RETURN NEW;
END $body$;

CREATE TRIGGER review_series_template_snapshot_guard
  BEFORE INSERT ON review_series
  FOR EACH ROW EXECUTE FUNCTION guard_review_series_template_snapshot();

CREATE TABLE review_series_occurrences (
  occurrence_id uuid PRIMARY KEY,
  review_series_id uuid NOT NULL,
  student_id uuid NOT NULL,
  sequence_number integer NOT NULL CHECK (sequence_number>0),
  cadence_offset_days integer NOT NULL CHECK (cadence_offset_days>0),
  scheduled_local_date date NOT NULL,
  scheduled_local_time time NOT NULL,
  timezone_name text NOT NULL,
  utc_offset_seconds integer NOT NULL CHECK (utc_offset_seconds BETWEEN -50400 AND 50400),
  scheduled_at timestamptz NOT NULL,
  dst_disambiguation text CHECK (dst_disambiguation IN ('earlier','later')),
  resolution_evidence_ref text NOT NULL CHECK (length(btrim(resolution_evidence_ref))>0),
  resolver_version text NOT NULL CHECK (length(btrim(resolver_version))>0),
  tzdb_release text NOT NULL CHECK (length(btrim(tzdb_release))>0),
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (review_series_id,sequence_number),
  UNIQUE (review_series_id,cadence_offset_days),
  UNIQUE (review_series_id,scheduled_local_date,scheduled_local_time),
  UNIQUE (review_series_id,student_id,occurrence_id),
  FOREIGN KEY (review_series_id,student_id)
    REFERENCES review_series(review_series_id,student_id),
  CHECK (
    (dst_disambiguation IS NULL AND length(btrim(resolution_evidence_ref))>0)
    OR
    (dst_disambiguation IN ('earlier','later') AND length(btrim(resolution_evidence_ref))>0)
  )
);

ALTER TABLE reviews
  ADD COLUMN occurrence_id uuid,
  ADD CONSTRAINT reviews_occurrence_fk
    FOREIGN KEY (review_series_id,student_id,occurrence_id)
    REFERENCES review_series_occurrences(review_series_id,student_id,occurrence_id);

CREATE FUNCTION guard_review_series_occurrence() RETURNS trigger
LANGUAGE plpgsql AS $body$
DECLARE s review_series%ROWTYPE;
        v_local timestamp without time zone;
        v_offset integer;
BEGIN
  IF TG_OP<>'INSERT' THEN
    RAISE EXCEPTION 'Review Series occurrences are immutable; reschedule through cancel and replacement'
      USING ERRCODE='check_violation';
  END IF;
  SELECT * INTO s FROM review_series
   WHERE review_series_id=NEW.review_series_id AND student_id=NEW.student_id;
  IF NOT FOUND OR s.scheduling_model<>'template_versioned' THEN
    RAISE EXCEPTION 'Occurrence requires a Template-versioned Review Series'
      USING ERRCODE='check_violation';
  END IF;
  IF NEW.cadence_offset_days<>ALL(s.cadence_offsets)
     OR NEW.scheduled_local_date IS DISTINCT FROM (s.start_local_date+NEW.cadence_offset_days)
     OR NEW.scheduled_local_time IS DISTINCT FROM s.scheduled_local_time
     OR NEW.timezone_name IS DISTINCT FROM s.timezone_name THEN
    RAISE EXCEPTION 'Occurrence does not match the immutable Series date/time/timezone/cadence snapshot'
      USING ERRCODE='check_violation';
  END IF;
  v_local := NEW.scheduled_at AT TIME ZONE NEW.timezone_name;
  IF v_local IS DISTINCT FROM (NEW.scheduled_local_date+NEW.scheduled_local_time) THEN
    RAISE EXCEPTION 'Occurrence UTC instant does not map to the supplied local date/time; nonexistent local times are rejected'
      USING ERRCODE='check_violation';
  END IF;
  v_offset := extract(epoch FROM (
    (NEW.scheduled_local_date+NEW.scheduled_local_time) -
    (NEW.scheduled_at AT TIME ZONE 'UTC')
  ))::integer;
  IF v_offset IS DISTINCT FROM NEW.utc_offset_seconds THEN
    RAISE EXCEPTION 'Occurrence UTC offset does not match its stored UTC instant'
      USING ERRCODE='check_violation';
  END IF;
  RETURN NEW;
END $body$;

CREATE TRIGGER review_series_occurrence_guard
  BEFORE INSERT OR UPDATE OR DELETE ON review_series_occurrences
  FOR EACH ROW EXECUTE FUNCTION guard_review_series_occurrence();
CREATE TRIGGER review_series_occurrences_truncate_guard
  BEFORE TRUNCATE ON review_series_occurrences
  FOR EACH STATEMENT EXECUTE FUNCTION guard_review_series_occurrence();


CREATE FUNCTION guard_review_occurrence_link() RETURNS trigger
LANGUAGE plpgsql AS $body$
DECLARE s review_series%ROWTYPE;
        o review_series_occurrences%ROWTYPE;
BEGIN
  IF NEW.review_series_id IS NULL THEN
    IF NEW.occurrence_id IS NOT NULL THEN
      RAISE EXCEPTION 'Legacy Review cannot reference a Series occurrence'
        USING ERRCODE='check_violation';
    END IF;
    RETURN NEW;
  END IF;
  SELECT * INTO s FROM review_series WHERE review_series_id=NEW.review_series_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Review Series not found' USING ERRCODE='foreign_key_violation';
  END IF;
  IF s.scheduling_model='legacy_date_only' AND NEW.occurrence_id IS NULL THEN
    RETURN NEW;
  END IF;
  IF s.scheduling_model<>'template_versioned' OR NEW.occurrence_id IS NULL THEN
    RAISE EXCEPTION 'Template-versioned Review must reference exactly one normalized occurrence'
      USING ERRCODE='check_violation';
  END IF;
  SELECT * INTO o FROM review_series_occurrences
   WHERE occurrence_id=NEW.occurrence_id
     AND review_series_id=NEW.review_series_id
     AND student_id=NEW.student_id;
  IF NOT FOUND OR NEW.scheduled_local_date IS DISTINCT FROM o.scheduled_local_date
     OR NEW.timezone_name IS DISTINCT FROM o.timezone_name THEN
    RAISE EXCEPTION 'Review and occurrence schedule snapshots do not match'
      USING ERRCODE='check_violation';
  END IF;
  RETURN NEW;
END $body$;

CREATE TRIGGER review_occurrence_link_guard
  BEFORE INSERT OR UPDATE OF review_series_id,student_id,occurrence_id,scheduled_local_date,timezone_name
  ON reviews FOR EACH ROW EXECUTE FUNCTION guard_review_occurrence_link();

ALTER TABLE review_series_occurrences ENABLE ROW LEVEL SECURITY;
ALTER TABLE review_series_occurrences FORCE ROW LEVEL SECURITY;

DO $ownership$
DECLARE k text := current_setting('app.workspace_key');
        t text := 'ws_'||current_setting('app.workspace_key')||'_table_owner';
        f text := 'ws_'||current_setting('app.workspace_key')||'_function_owner';
BEGIN
  EXECUTE format('ALTER TABLE review_series_occurrences OWNER TO %I',t);
  EXECUTE format('ALTER FUNCTION guard_review_series_template_snapshot() OWNER TO %I',f);
  EXECUTE format('ALTER FUNCTION guard_review_series_occurrence() OWNER TO %I',f);
  EXECUTE format('ALTER FUNCTION guard_review_occurrence_link() OWNER TO %I',f);
  EXECUTE format('REVOKE ALL ON TABLE review_series_occurrences FROM PUBLIC,%I,%I,%I,%I',
    'ws_'||k||'_runtime','ws_'||k||'_worker','ws_'||k||'_exporter',f);
  EXECUTE format('REVOKE ALL ON FUNCTION guard_review_series_template_snapshot(),guard_review_series_occurrence(),guard_review_occurrence_link() FROM PUBLIC,%I,%I,%I,%I',
    'ws_'||k||'_runtime','ws_'||k||'_worker','ws_'||k||'_exporter',f);
END $ownership$;

COMMIT;

-- LIMITATIONS:
-- 1. No Series-creation command populates these columns/occurrences yet.
-- 2. Application-level timezone resolver must prove DST fold ambiguity and bind the chosen offset/instant;
--    the DB trigger verifies the persisted local/UTC/offset mapping, not the resolver's truthfulness.
-- 3. No canonical full-intent idempotency, actor authorization, Template eligibility revalidation,
--    all-Reviews atomic creation, cancellation/replacement/completion, or Outbox is implemented here.
-- 4. All access remains denied by FORCE RLS with no policy and explicit privilege revocation.
