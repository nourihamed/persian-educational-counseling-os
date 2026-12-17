# Supervisor Finding — Curriculum Runtime Write Boundary (2026-12-17)

**Finding ID:** RUNTIME-WRITE-01 / CURRICULUM-OWNERSHIP-01  
**Severity:** HIGH  
**Status:** OPEN — no ACL or schema change authorized by this review  
**Scope:** `subjects`, `chapters`, `topics` and their Workspace Runtime write grants  
**Data boundary:** D-014 synthetic-only

## 1. Evidence reviewed

At the reviewed PR branch head before this note:

- `workspace_schema_draft.sql` defines `subjects.source_kind` as `platform_reference | workspace_custom` and requires `source_ref` for platform-reference rows.
- `chapters` and `topics` inherit parentage through ordinary foreign keys only; they do not carry explicit source/owner identity.
- `workspace_roles_setup_draft.sql` initially grants Runtime SELECT/INSERT/UPDATE on `subjects`, `chapters` and `topics`.
- `workspace_curriculum_tests.sql` explicitly states that it does not test platform-vs-Workspace ownership, licensing, curriculum versioning or cross-Workspace isolation of custom curriculum.
- `CURRICULUM_DOMAIN_CONTRACT.md` says Workspace Runtime must not mutate Platform reference curriculum and a Workspace must not mutate another Workspace's custom curriculum, but the contract is itself DRAFT / NOT APPROVED and WS-DOM-05 remains open.
- No backend/service implementation is present to demonstrate a trusted command boundary for curriculum writes.

## 2. Why this is HIGH

A subject's `source_kind` is descriptive metadata, not by itself an authorization policy. The current broad Runtime INSERT/UPDATE grants permit the role to attempt mutations against all subject rows it can reach. The schema shown does not establish a source-aware write fence for Platform-reference rows, and child chapter/topic ownership is not explicitly propagated or constrained to the parent's owner/source.

Consequences if this boundary is relied on without further controls:

1. Workspace Runtime may mutate a Platform-reference Subject if RLS/trigger controls do not independently reject it.
2. Child Chapter/Topic writes or updates may not be provably constrained to the source/owner of the parent curriculum.
3. A future multi-Workspace/custom-curriculum sharing implementation could expose cross-Workspace mutation paths unless ownership is explicit and relationally enforced.
4. Green schema/privilege CI cannot establish object-level command authorization when no service handler exists.

This finding is not a claim that a production exploit exists. It is a verified design/evidence gap in the synthetic draft.

## 3. Required remediation before closing

A. Resolve WS-DOM-05 and approve the curriculum ownership model: Platform reference, Workspace custom and any explicitly licensed/shared source must be distinguishable; decide whether reference customization is overlay-only.

B. Add explicit owner/source identity to the curriculum hierarchy (or a normalized ownership relation) so Chapter/Topic cannot be detached from or mutate across the parent's owner boundary. Use composite foreign keys or equivalent constraints where appropriate.

C. Enforce Platform-reference immutability for Workspace Runtime at the database boundary, not only in API convention. The policy must cover INSERT/UPDATE and any privileged function path. Do not rely on `source_kind` supplied by the caller as proof of ownership.

D. Define command authority for creating/updating Workspace-custom curriculum: verified actor, Workspace, allowed fields, audit, concurrency and immutable/versioning rules.

E. Add PostgreSQL negative tests under the actual Runtime login/group role:
- update Platform-reference Subject title/status/source fields is denied;
- mutate Platform-reference Chapter/Topic is denied;
- a child cannot be attached to a parent owned by another Workspace/source;
- changing a custom parent cannot silently transfer descendants;
- legitimate Workspace-custom creation/update succeeds only through the approved path;
- role inheritance/column ACL and direct SQL bypass are covered.

F. Add service-level authorization tests when backend routes exist. Do not claim API mediation from database-only tests.

## 4. Safe interim posture

**Supervisor recommendation (not a PO decision):** deny Runtime INSERT/UPDATE on `subjects`, `chapters` and `topics` until WS-DOM-05 ownership and command semantics are approved and enforced. Preserve scoped SELECT. If this would block a required MVP curriculum workflow, the Product Owner must explicitly choose a narrower approved write model; do not silently keep broad writes on the assumption that the API will enforce them.

No ACL was changed by this finding. No new write path, migration, production permission, key, deployment or real data is authorized.

## 5. Gate impact

- CURRICULUM-OWNERSHIP-01: HIGH / OPEN.
- RUNTIME-WRITE-01: HIGH / OPEN.
- WS-DOM-05: OPEN.
- RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL / OPEN / BLOCKING.
- Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; PR #15 Open/Draft/Unmerged; D-014 synthetic-only.
