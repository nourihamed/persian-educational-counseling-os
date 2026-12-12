# RF-01 Implementation-Evidence Boundary — Repository Source Inventory

**Date:** 2026-12-12  
**Reviewed PR/head:** #15 / `3ad83b4cde651a288cb447ae61e41b6553e26b83`  
**Finding:** RF01-SRC-02 — CRITICAL / OPEN / BLOCKING  
**Review method:** Recursive Git tree inspection and static document/source inventory. No deployed environment was accessed.

## 1. Finding

The RF-01 Platform Security matrix and checklist define a substantial and useful design/acceptance contract, but the current repository does not contain executable backend/API service code from which complete read mediation can be verified.

At the reviewed PR head, the recursive repository tree contains:
- `backend/.gitkeep` only under `backend/`;
- `deployment/.gitkeep` only under `deployment/`;
- architectural/API/authorization documents and Workspace SQL drafts under `docs/`.

No executable route handlers, service middleware, repository/query layer, object-storage adapter, signed-URL service, notification delivery implementation, cache/search adapter, export service, or worker implementation was found in the repository tree.

This is not evidence that no such service exists outside this repository. It means its implementation and deployment cannot be independently verified from the GitHub Source of Truth currently available to this review.

## 2. Why this matters to RF-01

The Product Owner selected an online authoritative Control Plane ownership check for every protected student-data read. The existing RF01 inventory identifies 18 protected read surfaces, but several are explicitly NOT VERIFIED/PARTIAL because the repository lacks their service implementation.

A SQL-only RLS proof cannot establish complete mediation for:
- API serialization and alternate routes;
- already-issued object-storage URLs;
- queued notification payloads and delivery;
- exports and prebuilt reports;
- cache/search/materialized data;
- workers, retries, internal services and support tools.

A request-start ownership check is also insufficient unless the actual data release is serialized with cutover or bound to an equivalent current proof. The Platform Security matrix correctly leaves the protocol/topology decision open; no implementation should be guessed to fill this evidence gap.

## 3. Required evidence before RF-01 implementation approval

Platform Security and the implementation owner must provide:

1. The authoritative service/API repository and exact commit(s), if these components are intentionally maintained outside this repository; or add the approved service source to the project Source of Truth.
2. A route-to-data-path inventory linked to executable handlers and actual query/data-release points.
3. Explicit mapping for file metadata/content, signed URL issuance/use, notification enqueue/delivery, export generation/download, worker/retry, cache/search and support/admin paths.
4. An approved read/cutover serialization argument that includes long-running and streaming reads, multi-query requests, transaction retries and ambiguous cutover outcomes.
5. Tests that exercise the real service boundary as well as PostgreSQL RLS/grants, including delayed source inbox and deterministic cutover/read races.
6. Exact-head CI evidence for the service and database test suites.

The existing RF01-RP-01..18 inventory and RF01-READ test requirements remain useful, but they are not execution evidence. Do not mark a surface complete based only on a design statement or SQL helper.

## 4. Explicit limits

- No claim is made about external repositories, deployed infrastructure or runtime behavior not visible in this repository.
- No protocol, crypto, key custody, mTLS/CA, topology, grants or deployment choice is made here.
- No SQL, schema, API, grant, migration, production key or runtime behavior was changed.
- D-014 synthetic-only remains in force.

## 5. Gate

- RF01-SRC-01 (stale local ownership projection): **CRITICAL / OPEN / BLOCKING**.
- RF01-SRC-02 (service implementation/read-path evidence absent from current Source of Truth): **CRITICAL / OPEN / BLOCKING**.
- RF-01: **CRITICAL / OPEN / BLOCKING**.
- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**.
- PR #15: Open / Draft / Unmerged.
