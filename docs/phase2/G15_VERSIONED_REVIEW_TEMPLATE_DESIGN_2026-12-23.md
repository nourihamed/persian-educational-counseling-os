# G-15 Versioned Review Template — Design Decision Record

Date: 2026-12-23
Status: SUPERVISOR DESIGN PROPOSAL — NOT IMPLEMENTED / NOT ACCEPTED AS SECURITY APPROVAL
Related: G-15 Product Owner approval (2026-12-12); current `start_review_series` implementation; RF-01; LIFECYCLE-ACTOR-01; D-014.

## 1. Product Owner decision recorded

The Product Owner selected **Option A — hybrid ownership**:

- Workspace-shared templates are managed by the Workspace manager.
- A counselor may create and manage counselor-private templates owned by that counselor.
- A counselor may select Workspace-shared templates and their own private templates.
- A counselor must not list, inspect, select, edit, or infer the existence/content of another counselor's private templates.
- Published template versions are immutable. Any change creates a new version.
- This decision defines product ownership and visibility only. It does not grant production write authority, approve a runtime principal, or authorize deployment/migration.

## 2. Current implementation gap

At reviewed PR head `11fd4d4697d00e9c591cd0f03c7f1862774429ed`, `start_review_series` accepts caller-supplied `p_cadence_offsets integer[]`. The current Review Series stores the offsets and timezone/local-date snapshot but has no selected template identity or template-version reference. No template/template-version tables were found in the inspected Workspace schema draft.

Consequently, a Series cannot prove which approved template version supplied its cadence. The current function remains synthetic-only and must not be treated as production-ready.

## 2.1 Existing authorization vocabulary — unresolved implementation mapping

Inspection of the current Workspace draft schema confirms that `membership_roles.role_key` is free text and has no CHECK constraint or in-schema canonical role catalog. The inspected role bootstrap grants SELECT to Runtime but does not define a concrete `workspace_manager` role key or a dedicated Template-management permission. Therefore:

- “Workspace manager” is the Product Owner-approved conceptual owner for shared templates, but its exact existing role/permission mapping is **not verified** in the inspected repository.
- Do not silently add a new role key, platform-admin role, or broad governance permission as part of this design.
- Before implementation, map Workspace-template management to the already approved role/permission vocabulary and verify it against the authorization contract and governance workflow. If no approved mapping exists, record a separate PO decision rather than inventing one.
- Counselor-private template visibility is a resource-level boundary and cannot rely only on the current student-scoped RLS generator. It needs an explicit private-template policy/command authorization path with tests for guessed IDs, joins, exports and direct object access.

## 3. Proposed logical model (design only)

### 3.1 ReviewTemplate

Candidate fields:

- `template_id` — immutable identity.
- `workspace_id` — tenant boundary; required for both scopes.
- `scope` — controlled value: `workspace` or `counselor`.
- `owner_counselor_membership_id` — NULL for Workspace scope; required for counselor scope.
- `created_at`, `created_by` — trusted audit attribution, not caller-asserted free-form IDs.
- `archived_at` — optional lifecycle marker; must not erase historical references.

Integrity rules:

- Workspace scope: owner is NULL; manager-only create/update/archive authority.
- Counselor scope: owner is non-NULL and belongs to the same Workspace; only that current owner may manage it, subject to current membership/role checks.
- Composite tenant keys/FKs must prevent cross-Workspace ownership.
- Scope/owner identity cannot be rewritten after creation. Transfer of counselor responsibility does not silently transfer template ownership.
- A counselor cannot access another counselor's private template through guessed IDs, joins, search, exports, or error differences.

### 3.2 ReviewTemplateVersion

Candidate fields:

- `template_version_id` — immutable version identity.
- `template_id`, `workspace_id` — composite FK to the owning template.
- `version_number` — unique and monotonically increasing within a template.
- `cadence_offsets` — non-empty, unique, positive calendar-day integers, stored in canonical sorted order.
- `created_at`, `created_by` — trusted actor attribution.
- `published_at` — NULL until publication; publication is a one-way transition.
- Optional human-readable label/description may be versioned content, not mutable global metadata.

Integrity rules:

- Published version content is immutable; UPDATE/DELETE must be rejected at the database boundary.
- A new version is inserted for every content change. Version numbering must be concurrency-safe.
- A published version cannot be replaced by editing the same row.
- Selection must resolve to a published version only.
- No implicit default cadence is introduced.

### 3.3 ReviewSeries linkage and immutable snapshot

Add to Review Series:

- `template_id`
- `template_version_id`
- Keep `cadence_offsets` as a copied immutable snapshot, not as caller-authoritative input.
- Keep existing UTC start instant, IANA timezone and Workspace-local start-date snapshot.

At Series creation, the database command must resolve the selected template/version, verify current tenant and actor authorization, verify that the version is published and visible to that actor, then copy its cadence offsets and persist both identifiers. The template-version FK and copied cadence must remain consistent. Later template edits/new versions must never change existing Series or generated Review dates.

## 4. Authorization matrix

| Operation | Workspace template | Counselor-private template |
|---|---|---|
| List/select | Current Workspace counselors | Owning counselor only |
| Create | Workspace manager | Current counselor for self |
| Publish new version | Workspace manager | Owning counselor |
| Read version/history | Current Workspace counselors | Owning counselor only |
| Archive template | Workspace manager | Owning counselor |
| Mutate published version | Prohibited | Prohibited |

All actions require current verified principal, active Workspace membership, object-level authorization and tenant scope. A DB role, supplied membership UUID, template UUID or caller-provided scope is not proof of identity or authority.

The exact Workspace-manager role name must reuse the approved role vocabulary; do not introduce a new platform-admin role.

## 5. Command/API boundary

The production command should accept a selected `template_version_id`, Series identity, original Activity, idempotency key and mandatory normalized start reason. It must not accept cadence offsets as authoritative input.

Required order (subject to the project's Student-first lock-order contract):

1. Bind verified principal to the current actor.
2. Resolve and authorize the actor, Workspace, student and original Activity.
3. Resolve template + version within the same Workspace and verify visibility/ownership and publication.
4. Bind the idempotency key to the complete immutable intent, including template/version identity.
5. Serialize concurrent creation and transfer/ownership changes under the approved lock protocol.
6. Persist Series with template/version references and copied offsets/timezone/local-date snapshot.
7. Record business actor and technical executor separately in the approved audit model.

Replay must re-check current authorization before returning a prior result. A reused key with different intent must fail. The exact lock ordering and replay protocol must be aligned with LIFECYCLE-ACTOR-01 and RF-01 rather than independently invented here.

## 6. Security and tenant-isolation requirements

- RLS is defense in depth; command-level object authorization is also required.
- Every lookup, uniqueness constraint, FK and join must be tenant-scoped.
- Private-template IDs must not create IDOR, existence oracle, cross-tenant join, export or notification leakage.
- Workspace manager permissions do not imply access to another tenant.
- Counselor transfer must not expose the former counselor's private templates to the incoming counselor.
- A Review Series historical reference must remain valid after template archival; archival must not cascade-delete versions or Series.
- Fail closed on missing principal, inactive membership, ambiguous ownership, missing version, unpublished version or tenant mismatch.
- No stale local authorization cache may bypass current ownership/transfer rules.
- Audit must distinguish business actor, technical executor and template owner/creator where applicable.

## 7. Required test inventory (not yet implemented or run)

1. Workspace manager can create/manage Workspace template; ordinary counselor cannot.
2. Counselor A can create/list/select their own private template.
3. Counselor B cannot list/read/select/update/archive Counselor A's private template, including guessed UUIDs and direct SQL/API object paths.
4. Cross-Workspace template/version references fail at FK and command boundaries.
5. Counselor-private template owner must be an active counselor membership in the same Workspace.
6. Published version UPDATE/DELETE is rejected for all application roles and table-owner trigger path.
7. New version creation is monotonic and safe under concurrent requests.
8. Only published versions can be selected.
9. Series stores template ID, version ID and matching immutable cadence snapshot.
10. Creating a later version does not alter existing Series or generated Review rows.
11. Archiving a template does not invalidate historical Series/version references.
12. Idempotent replay with same template version returns original Series only after current authorization; different version with same key fails.
13. Workspace timezone changes after Series start do not alter its stored timezone/local-date snapshot.
14. Counselor transfer and concurrent template access cannot reveal old counselor-private templates to the new counselor.
15. Audit records verified business actor and technical executor separately.
16. Role/column privilege tests prove Runtime, Worker, Exporter and Function Owner cannot bypass the intended command boundary.

These are proposed acceptance cases, not executable tests and not passed evidence.

## 8. Required follow-up before implementation approval

- Reconcile exact Workspace/counselor role vocabulary with the existing role matrix.
- Specify whether template creation/publication is one-step or draft-then-publish; this proposal requires immutable published versions but does not silently decide the UI workflow.
- Specify whether archived templates remain selectable for new Series (recommended: no) while remaining readable for historical audit.
- Define concurrency-safe version-number allocation and idempotency uniqueness.
- Produce schema/constraint/RLS tests and command tests before any production authority is considered.
- Align template read paths with RF-01's authoritative ownership/read-revocation design.
- Keep all writes synthetic-only until the trusted principal and Platform Security gates are independently approved.

## 9. Gate

This document records the Product Owner's Option A decision and a supervisor design proposal. It is not implementation, migration, production authorization, or Phase 2 acceptance. G-15 remains incomplete. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; Phase 2 remains NOT READY; Phase 3 remains NOT AUTHORIZED; D-014 remains synthetic-only.


## 10. Product Owner role-mapping decision — 2026-12-23

The Product Owner selected **Option A** for Workspace-shared Template management: reuse the already-approved **Organization Manager** role, scoped strictly to that manager's own Workspace. This is a mapping of the conceptual “Workspace manager” label in this design to the existing approved role; it does not create a new role.

- Organization Manager may create, publish new versions of, and archive Workspace-shared Review Templates only within their own Workspace, through authenticated and audited commands.
- This capability does not grant general Workspace write access, unrestricted student-record access, or access to counselor-private Templates.
- Counselors may select Workspace-shared Templates and their own private Templates only. They cannot inspect, select, manage or infer another counselor's private Templates.
- Existing restrictions on Organization Manager appointment/delegation remain unchanged. The Platform Admin's narrow appointment approval is not Template-management authority.
- The existing schema's free-text role_key still requires implementation-time binding to the canonical Organization Manager identity and verified membership. Do not treat a caller-supplied role string or membership UUID as proof.
- This PO decision does not approve production DML, API activation, migration, deployment, merge, or real data. Synthetic-only/fail-closed restrictions remain.

The role/permission mapping decision is now **PO-DECIDED**. Schema, command, object-level authorization, private-template isolation and executable acceptance evidence remain OPEN.


## 11. Product Owner decision — Draft then Published lifecycle (2026-12-23)

The Product Owner selected **Option A — Draft then Published**:

- A Template version is first created in Draft state.
- The authorized owner/manager may edit the Draft before publication.
- Publication is a separate explicit action, not an implicit side effect of saving.
- Once Published, the version is immutable; any subsequent content change requires a new Draft version followed by a separate publication action.
- Only Published versions may be selected when creating a new Review Series.
- Draft versions are never selectable by counselors for Series creation.

This decision defines the product lifecycle. It does not grant any production write authority, approve a runtime principal, authorize migration/deployment/merge, or change D-014 synthetic-only restrictions. Database-level transition enforcement and executable tests remain required.
