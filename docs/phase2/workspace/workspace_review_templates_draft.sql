-- G15 Review Template structural foundation.
-- DRAFT ONLY: no commands, grants, production actor authority or migration are provided.
-- Load after workspace_roles_setup_draft.sql and workspace_review_progress_draft.sql.
-- All tables are FORCE-RLS with no policies and no application grants: deny by default.
\set ON_ERROR_STOP on
SET app.workspace_key = :'workspace_key';

BEGIN;

DO $roles$
DECLARE k text := current_setting('app.workspace_key');
BEGIN
  IF k !~ '^[0-9a-f]{32}$'
     OR NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='ws_'||k||'_table_owner')
     OR NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='ws_'||k||'_function_owner') THEN
    RAISE EXCEPTION 'Workspace table/function owner roles must be provisioned first'
      USING ERRCODE='insufficient_privilege';
  END IF;
END $roles$;

CREATE TABLE review_templates (
  template_id uuid PRIMARY KEY,
  workspace_id uuid NOT NULL REFERENCES workspace_profile(workspace_id),
  scope_key text NOT NULL CHECK (scope_key IN ('workspace_shared','counselor_private')),
  owner_membership_id uuid REFERENCES workspace_memberships(membership_id),
  display_name text NOT NULL CHECK (length(btrim(display_name))>0),
  lifecycle_state text NOT NULL DEFAULT 'active'
    CHECK (lifecycle_state IN ('active','archived','owner_locked','workspace_inactive')),
  created_by_membership_id uuid NOT NULL REFERENCES workspace_memberships(membership_id),
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  archived_at timestamptz,
  ownership_revalidated_at timestamptz,
  ownership_revalidated_by_membership_id uuid REFERENCES workspace_memberships(membership_id),
  row_revision bigint NOT NULL DEFAULT 1 CHECK (row_revision>0),
  UNIQUE (template_id,workspace_id),
  CHECK ((scope_key='workspace_shared' AND owner_membership_id IS NULL)
      OR (scope_key='counselor_private' AND owner_membership_id IS NOT NULL)),
  CHECK ((lifecycle_state='archived') = (archived_at IS NOT NULL)
      OR lifecycle_state IN ('owner_locked','workspace_inactive')),
  CHECK ((ownership_revalidated_at IS NULL) = (ownership_revalidated_by_membership_id IS NULL)),
  CHECK (lifecycle_state<>'owner_locked' OR scope_key='counselor_private')
);

CREATE TABLE review_template_versions (
  template_version_id uuid PRIMARY KEY,
  template_id uuid NOT NULL,
  workspace_id uuid NOT NULL,
  version_number integer NOT NULL CHECK (version_number>0),
  version_state text NOT NULL DEFAULT 'draft'
    CHECK (version_state IN ('draft','published','discarded')),
  display_title text NOT NULL CHECK (length(btrim(display_title))>0),
  cadence_offsets integer[] NOT NULL,
  scheduled_local_time time NOT NULL,
  temporal_rules jsonb NOT NULL CHECK (jsonb_typeof(temporal_rules)='object'),
  revision bigint NOT NULL DEFAULT 1 CHECK (revision>0),
  created_by_membership_id uuid NOT NULL REFERENCES workspace_memberships(membership_id),
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  published_at timestamptz,
  discarded_at timestamptz,
  copied_from_version_id uuid,
  UNIQUE (template_id,version_number),
  UNIQUE (template_id,template_version_id),
  FOREIGN KEY (template_id,workspace_id)
    REFERENCES review_templates(template_id,workspace_id),
  FOREIGN KEY (template_id,copied_from_version_id)
    REFERENCES review_template_versions(template_id,template_version_id),
  CHECK ((version_state='published') = (published_at IS NOT NULL)),
  CHECK ((version_state='discarded') = (discarded_at IS NOT NULL)),
  CHECK (version_state<>'draft' OR (published_at IS NULL AND discarded_at IS NULL))
);

CREATE UNIQUE INDEX review_template_one_active_draft_uq
  ON review_template_versions(template_id)
  WHERE version_state='draft';

CREATE TABLE review_template_events (
  template_event_id uuid PRIMARY KEY,
  template_id uuid NOT NULL,
  workspace_id uuid NOT NULL,
  template_version_id uuid,
  event_code text NOT NULL CHECK (event_code IN (
    'created','draft_created','draft_edited','published','discarded',
    'archived','restored','owner_locked','ownership_revalidated','workspace_inactivated'
  )),
  actor_membership_id uuid NOT NULL REFERENCES workspace_memberships(membership_id),
  actor_assertion_ref text NOT NULL CHECK (length(btrim(actor_assertion_ref))>0),
  authentication_event_ref text NOT NULL CHECK (length(btrim(authentication_event_ref))>0),
  reason_code text,
  recorded_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  transaction_id bigint NOT NULL DEFAULT txid_current(),
  command_version text NOT NULL CHECK (length(btrim(command_version))>0),
  FOREIGN KEY (template_id,workspace_id)
    REFERENCES review_templates(template_id,workspace_id),
  FOREIGN KEY (template_id,template_version_id)
    REFERENCES review_template_versions(template_id,template_version_id)
);

CREATE FUNCTION guard_review_template_identity() RETURNS trigger
LANGUAGE plpgsql AS $body$
DECLARE v_status text;
BEGIN
  IF TG_OP='DELETE' THEN
    RAISE EXCEPTION 'Review Templates are archived/locked, never physically deleted'
      USING ERRCODE='check_violation';
  END IF;
  IF TG_OP='INSERT' THEN
    IF NEW.lifecycle_state<>'active' OR NEW.archived_at IS NOT NULL OR NEW.row_revision<>1
       OR NEW.ownership_revalidated_at IS NOT NULL
       OR NEW.ownership_revalidated_by_membership_id IS NOT NULL THEN
      RAISE EXCEPTION 'Template must be created active at revision 1 without restore evidence'
        USING ERRCODE='check_violation';
    END IF;
    SELECT status INTO v_status FROM workspace_memberships
     WHERE membership_id=NEW.created_by_membership_id;
    IF v_status IS DISTINCT FROM 'active' THEN
      RAISE EXCEPTION 'Template creator must be an active Workspace membership'
        USING ERRCODE='check_violation';
    END IF;
    IF NEW.scope_key='counselor_private' THEN
      SELECT status INTO v_status FROM workspace_memberships
       WHERE membership_id=NEW.owner_membership_id;
      IF v_status IS DISTINCT FROM 'active' THEN
        RAISE EXCEPTION 'Private Template owner must be an active Workspace membership'
          USING ERRCODE='check_violation';
      END IF;
    END IF;
    RETURN NEW;
  END IF;
  IF NEW.template_id IS DISTINCT FROM OLD.template_id
     OR NEW.workspace_id IS DISTINCT FROM OLD.workspace_id
     OR NEW.scope_key IS DISTINCT FROM OLD.scope_key
     OR NEW.owner_membership_id IS DISTINCT FROM OLD.owner_membership_id
     OR NEW.created_by_membership_id IS DISTINCT FROM OLD.created_by_membership_id
     OR NEW.created_at IS DISTINCT FROM OLD.created_at
     OR NEW.row_revision IS DISTINCT FROM OLD.row_revision+1 THEN
    RAISE EXCEPTION 'Template identity/scope/owner is immutable; every mutable update increments row_revision exactly once'
      USING ERRCODE='check_violation';
  END IF;
  IF NEW.lifecycle_state IS NOT DISTINCT FROM OLD.lifecycle_state
     AND NEW.archived_at IS DISTINCT FROM OLD.archived_at THEN
    RAISE EXCEPTION 'Template archive timestamp is immutable outside a lifecycle transition'
      USING ERRCODE='check_violation';
  END IF;
  IF NEW.lifecycle_state IS DISTINCT FROM OLD.lifecycle_state
     AND NOT (
       (OLD.lifecycle_state='active' AND NEW.lifecycle_state IN ('archived','owner_locked','workspace_inactive'))
       OR (OLD.lifecycle_state='archived' AND NEW.lifecycle_state IN ('active','workspace_inactive'))
       OR (OLD.lifecycle_state='owner_locked' AND NEW.lifecycle_state IN ('active','workspace_inactive'))
       OR (OLD.lifecycle_state='workspace_inactive' AND NEW.lifecycle_state IN ('active','archived'))
     ) THEN
    RAISE EXCEPTION 'Invalid Review Template lifecycle transition'
      USING ERRCODE='check_violation';
  END IF;
  IF OLD.lifecycle_state='owner_locked' AND NEW.lifecycle_state='active' THEN
    IF NEW.ownership_revalidated_at IS NULL
       OR NEW.ownership_revalidated_by_membership_id IS NULL
       OR NOT EXISTS (SELECT 1 FROM workspace_memberships
                       WHERE membership_id=OLD.owner_membership_id AND status='active')
       OR NOT EXISTS (SELECT 1 FROM workspace_memberships
                       WHERE membership_id=NEW.ownership_revalidated_by_membership_id AND status='active') THEN
      RAISE EXCEPTION 'Private Template restore requires active owner and explicit active-membership revalidation evidence'
        USING ERRCODE='check_violation';
    END IF;
  ELSIF NEW.ownership_revalidated_at IS DISTINCT FROM OLD.ownership_revalidated_at
     OR NEW.ownership_revalidated_by_membership_id IS DISTINCT FROM OLD.ownership_revalidated_by_membership_id THEN
    RAISE EXCEPTION 'Ownership revalidation evidence may change only during explicit owner-locked restoration'
      USING ERRCODE='check_violation';
  END IF;
  IF NEW.lifecycle_state='archived' AND OLD.lifecycle_state<>'archived' THEN
    NEW.archived_at := clock_timestamp();
  ELSIF NEW.lifecycle_state<>'archived' THEN
    NEW.archived_at := NULL;
  END IF;
  RETURN NEW;
END $body$;

CREATE TRIGGER review_template_identity_guard
  BEFORE INSERT OR UPDATE OR DELETE ON review_templates
  FOR EACH ROW EXECUTE FUNCTION guard_review_template_identity();

CREATE FUNCTION guard_review_template_version() RETURNS trigger
LANGUAGE plpgsql AS $body$
DECLARE n integer; nd integer; positive boolean; sorted integer[]; v_status text;
BEGIN
  IF TG_OP='DELETE' THEN
    RAISE EXCEPTION 'Template Version rows are never deleted; discard Drafts instead'
      USING ERRCODE='check_violation';
  END IF;
  SELECT count(*),count(DISTINCT x),bool_and(x>0),array_agg(x ORDER BY x)
    INTO n,nd,positive,sorted
    FROM unnest(NEW.cadence_offsets) AS t(x);
  IF n=0 OR n<>nd OR positive IS DISTINCT FROM true
     OR NEW.cadence_offsets IS DISTINCT FROM sorted THEN
    RAISE EXCEPTION 'Template cadence offsets must be non-empty, positive, unique and canonically sorted'
      USING ERRCODE='check_violation';
  END IF;
  IF TG_OP='INSERT' THEN
    IF NEW.version_state<>'draft' OR NEW.published_at IS NOT NULL OR NEW.discarded_at IS NOT NULL
       OR NEW.revision<>1 THEN
      RAISE EXCEPTION 'Template Versions must be created as Draft at revision 1'
        USING ERRCODE='check_violation';
    END IF;
    SELECT status INTO v_status FROM workspace_memberships
     WHERE membership_id=NEW.created_by_membership_id;
    IF v_status IS DISTINCT FROM 'active' THEN
      RAISE EXCEPTION 'Template Version creator must be an active Workspace membership'
        USING ERRCODE='check_violation';
    END IF;
    RETURN NEW;
  END IF;
  IF OLD.version_state<>'draft' THEN
    RAISE EXCEPTION 'Published and Discarded Template Versions are immutable'
      USING ERRCODE='check_violation';
  END IF;
  IF NEW.template_version_id IS DISTINCT FROM OLD.template_version_id
     OR NEW.template_id IS DISTINCT FROM OLD.template_id
     OR NEW.workspace_id IS DISTINCT FROM OLD.workspace_id
     OR NEW.version_number IS DISTINCT FROM OLD.version_number
     OR NEW.created_by_membership_id IS DISTINCT FROM OLD.created_by_membership_id
     OR NEW.created_at IS DISTINCT FROM OLD.created_at
     OR NEW.copied_from_version_id IS DISTINCT FROM OLD.copied_from_version_id
     OR NEW.revision IS DISTINCT FROM OLD.revision+1 THEN
    RAISE EXCEPTION 'Template Version identity is immutable and every Draft edit must increment revision exactly once'
      USING ERRCODE='check_violation';
  END IF;
  IF NEW.version_state=OLD.version_state THEN
    IF NEW.published_at IS NOT NULL OR NEW.discarded_at IS NOT NULL THEN
      RAISE EXCEPTION 'Draft cannot carry publication/discard timestamps'
        USING ERRCODE='check_violation';
    END IF;
  ELSIF NEW.version_state='published' THEN
    NEW.published_at := clock_timestamp();
    NEW.discarded_at := NULL;
  ELSIF NEW.version_state='discarded' THEN
    NEW.discarded_at := clock_timestamp();
    NEW.published_at := NULL;
  ELSE
    RAISE EXCEPTION 'Invalid Template Version state transition'
      USING ERRCODE='check_violation';
  END IF;
  RETURN NEW;
END $body$;

CREATE TRIGGER review_template_version_guard
  BEFORE INSERT OR UPDATE OR DELETE ON review_template_versions
  FOR EACH ROW EXECUTE FUNCTION guard_review_template_version();

CREATE FUNCTION reject_review_template_event_mutation() RETURNS trigger
LANGUAGE plpgsql AS $body$
BEGIN
  RAISE EXCEPTION 'Review Template events are append-only'
    USING ERRCODE='check_violation';
END $body$;
CREATE TRIGGER review_template_events_append_only
  BEFORE UPDATE OR DELETE ON review_template_events
  FOR EACH ROW EXECUTE FUNCTION reject_review_template_event_mutation();
CREATE TRIGGER review_template_events_no_truncate
  BEFORE TRUNCATE ON review_template_events
  FOR EACH STATEMENT EXECUTE FUNCTION reject_review_template_event_mutation();

-- These are structural draft objects only. No application role, Runtime, Worker, Exporter,
-- Function Owner or ordinary Workspace user receives direct access. FORCE RLS with no policies
-- is an additional fail-closed barrier until an independently reviewed command/RLS design exists.
ALTER TABLE review_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE review_templates FORCE ROW LEVEL SECURITY;
ALTER TABLE review_template_versions ENABLE ROW LEVEL SECURITY;
ALTER TABLE review_template_versions FORCE ROW LEVEL SECURITY;
ALTER TABLE review_template_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE review_template_events FORCE ROW LEVEL SECURITY;

DO $ownership$
DECLARE k text := current_setting('app.workspace_key');
        t text := 'ws_'||current_setting('app.workspace_key')||'_table_owner';
        f text := 'ws_'||current_setting('app.workspace_key')||'_function_owner';
BEGIN
  EXECUTE format('ALTER TABLE review_templates OWNER TO %I',t);
  EXECUTE format('ALTER TABLE review_template_versions OWNER TO %I',t);
  EXECUTE format('ALTER TABLE review_template_events OWNER TO %I',t);
  EXECUTE format('ALTER FUNCTION guard_review_template_identity() OWNER TO %I',f);
  EXECUTE format('ALTER FUNCTION guard_review_template_version() OWNER TO %I',f);
  EXECUTE format('ALTER FUNCTION reject_review_template_event_mutation() OWNER TO %I',f);
  EXECUTE format('REVOKE ALL ON TABLE review_templates,review_template_versions,review_template_events FROM PUBLIC,%I,%I,%I,%I',
    'ws_'||k||'_runtime','ws_'||k||'_worker','ws_'||k||'_exporter',f);
  EXECUTE format('REVOKE ALL ON FUNCTION guard_review_template_identity(),guard_review_template_version(),reject_review_template_event_mutation() FROM PUBLIC,%I,%I,%I,%I',
    'ws_'||k||'_runtime','ws_'||k||'_worker','ws_'||k||'_exporter',f);
END $ownership$;

COMMIT;
