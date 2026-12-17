# AUDIT-ACTOR-ATTRIBUTION-01 — Caller-controlled audit actor attribution

**Severity:** HIGH  
**Status:** OPEN  
**Scope:** Phase 2 Workspace draft SQL; synthetic-only; no production exploit is claimed.

## Finding

The Workspace role bootstrap grants the Runtime role `INSERT` on `audit_events`. The table accepts a caller-supplied nullable `actor_membership_id` referencing a Workspace membership. Its append-only trigger prevents UPDATE and DELETE, but does not bind INSERT attribution to the verified principal and does not establish that the referenced membership is the actual actor.

The same bootstrap separately grants Runtime read access to authorization source tables, but that does not make an actor ID supplied in an INSERT trustworthy. A Runtime caller able to insert can potentially attribute an event to another membership, use NULL, or write a misleading target/event/outcome/metadata tuple. This weakens the audit trail used to investigate authorization and lifecycle decisions.

## Evidence reviewed

- `workspace_schema_draft.sql`: `audit_events.actor_membership_id` is a nullable FK; the append-only trigger rejects UPDATE/DELETE only.
- `workspace_roles_setup_draft.sql`: Runtime receives `GRANT INSERT ON TABLE audit_events`.
- The reviewed `workspace_counselor_rls_draft.sql` RLS generator applies only to the catalog of student-scoped tables; `audit_events` is not shown as a student-scoped row with verified-principal actor binding.
- The reviewed audit table definition has no INSERT trigger or constraint binding `actor_membership_id` to `current_principal_membership()`.

## Impact

An append-only ledger is not necessarily a trustworthy ledger. Forged or incomplete actor attribution can undermine incident response, accountability, audit evidence and later dispute resolution. This is a draft authorization/provenance gap; no executable application backend or production exposure is claimed.

## Required remediation

1. Revoke direct Runtime INSERT on `audit_events` until a reviewed command boundary exists, or route writes through a narrowly scoped SECURITY DEFINER command.
2. Derive actor identity from the verified principal inside the trusted database boundary; never accept caller-supplied actor membership as proof.
3. Validate target scope and event/outcome vocabulary, and bind correlation/metadata to a documented schema with sensitive-data minimization.
4. Add negative tests for forged actor, NULL actor where actor is required, revoked/wrong-Workspace membership, wrong student/target scope, and no-principal execution.
5. Add concurrency/revocation tests where the event is coupled to a protected state transition; ensure event and state change commit or roll back atomically.
6. Keep non-human/system events on explicit, separately authenticated actor identities; do not overload a human membership ID for workers.

## Disposition

No ACL, schema or runtime change is made by this finding. The safe interim recommendation is to revoke Runtime INSERT until the verified-principal audit command and its regression tests exist. Platform Security must approve the trusted actor boundary. No new Product Owner choice is required for this containment.

**Gate impact:** HIGH / OPEN; contributes to the Phase 2 authorization/provenance blockers. D-014 synthetic-only remains in force.
