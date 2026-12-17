# PRIVATE-DATA-ACCESS-01 — File, export and notification access-path review

**Date:** 2026-12-17  
**Reviewed PR:** #15, Draft / Unmerged  
**Reviewed branch head before this finding:** `dca15c9b14f028f7a801b512588cc6351f1bf58d`  
**Severity:** HIGH / OPEN, tracked under RF-01  
**Data boundary:** D-014 synthetic-only

## Summary

The database draft has meaningful fail-closed controls for private file metadata, counselor-scoped notification visibility and export roles. These controls are not equivalent to a complete protected-data access path. No backend, storage adapter, file-ingestion/scanning service, signed-URL issuer, download gateway, export service or notification delivery worker exists in the repository tree. Therefore the project cannot yet demonstrate fresh authorization at the moment bytes are downloaded/exported or a notification is delivered, nor invalidation of already-issued access capabilities after counselor revocation or ownership transfer.

This is a design/implementation evidence gap, not evidence of a current production exposure. There is no production deployment or real student data in scope.

## Positive controls found in the draft SQL/tests

### Private file metadata
- `private_file_objects` stores provider-neutral metadata, a Workspace-prefixed object key (not a URL), content type, size, SHA-256, encryption key version, lifecycle state and uploader membership.
- Runtime receives SELECT but INSERT/UPDATE/DELETE are revoked for Runtime, Worker, Exporter and Function Owner. The role-privilege test checks table-level and Runtime column-level DML denial.
- File objects are included in the student-scoped table catalog. The counselor principal/RLS suite includes another counselor's file in its guessed-ID negative test and asserts that, with no verified principal, no file rows are visible.
- File metadata immutability/state-transition and transfer freeze coverage have draft SQL tests.

### Exports
- Exporter has no base-table grants by design. Scope-safe export views and an export service are not yet present.
- This is fail-closed and should remain so; do not grant Exporter base-table access as a shortcut.

### Notifications
- The notification row has an explicit subject `student_id` separate from recipient identity.
- Insert-time guards test active membership, verified guardian-of-that-student, counselor assignment scope, immutable recipient/payload, and rejection of plaintext mobile data in payload.
- Notification rows are included in the student-scoped RLS catalog and transfer write barrier.
- Runtime/Worker/Exporter/Function Owner cannot write notification rows; Worker has SELECT only and no ability to establish a user principal. Tests assert no notification is visible to Worker without a principal and no UPDATE privilege exists.
- Delivery-time revalidation is explicitly unimplemented and tracked by `OPS-NOTIF-DELIVERY`.

## Open gaps

1. **No byte-serving path:** there is no code proving that object keys are derived server-side from an authorized file row, that the selected storage provider/bucket is private, or that a user cannot substitute another Workspace's key.
2. **No signed-URL/download implementation:** `SECURITY.md` requires scoped, time-limited download links and fresh authorization before URL issuance, but there is no issuer or gateway implementation/test.
3. **Revocation and transfer invalidation:** a conventional pre-signed object-store URL is a bearer capability. Once issued, a counselor revocation or ownership-generation change may not invalidate it until expiry unless the download path checks current authorization or the capability can be revoked. The repository does not yet specify/prove the maximum URL lifetime, invalidation mechanism, cache behavior, or post-transfer rejection of an already-issued URL.
4. **No upload quarantine/scanning pipeline:** schema has `quarantined/available/archived` states and role comments require ingestion/scanning and Platform Security key/storage approval, but no scanner, trusted state-transition command, malware/type validation or KMS integration exists.
5. **No export path:** exporter base-table denial is correct containment, but no approved scope-safe view, fresh-authorization command, job identity, artifact storage or download re-check exists.
6. **No notification delivery path:** insert-time recipient checks do not prove delivery-time recipient/consent/assignment/ownership revalidation. A queued notification may become stale after transfer, revocation or guardian permission change. The Worker remains intentionally unable to deliver.
7. **Production principal trust remains unresolved:** the file/notification RLS behavior is tested with a test-only signed-principal key. PS-1..PS-4 production verification/key lifecycle and RF-01 remain open.

## Required closure evidence

- Choose and document a private object-store boundary and server-generated object-key scheme; no public buckets or caller-selected provider/key.
- Implement an ingestion command that creates quarantined metadata, scans content, validates type/size, verifies hash, and only then marks an object available. Bind uploader to verified principal; log every transition.
- Choose one download model:
  - authorization-checking gateway/proxy on every download request (strongest revocation and transfer semantics); or
  - short-lived signed URLs with a strictly bounded maximum TTL, private storage, no public cache, and a documented/reviewed residual exposure window after revocation/transfer.
- If signed URLs are retained, define whether ownership switch/revocation can actively invalidate the URL; otherwise explicitly accept and bound the residual exposure window as a Product Owner + Platform Security decision. Do not silently claim immediate revocation.
- Add negative tests for guessed file ID, cross-counselor file, cross-Workspace object key, archived/quarantined object, stale ownership generation, revoked membership, expired URL, URL reuse after transfer, and storage/cache leakage.
- Keep Exporter deny-by-default until scope-safe export views and a verified export job identity exist. Add per-row scope and artifact-download authorization tests before any grant.
- Keep Worker notification writes/delivery disabled until a trusted job principal and delivery-time revalidation contract cover current recipient, guardian permission, counselor assignment, Workspace, student ownership generation and idempotent delivery.
- Obtain Platform Security approval for production principal verification, key management, storage encryption and revocation semantics.

## Supervisor recommendation (not a Product Owner decision)

Maintain the current fail-closed database grants. Do not add a direct object-store URL path or grant Exporter/Worker write privileges. Prefer a download gateway that revalidates the current verified principal and Control Plane ownership generation for every request. If product/latency constraints require pre-signed URLs, their residual validity window must be explicitly bounded and approved.

## Status

- PRIVATE-DATA-ACCESS-01: **HIGH / OPEN**, tracked under RF-01.
- RF-01: **CRITICAL / OPEN / BLOCKING**.
- OPS-NOTIF-DELIVERY: **OPEN**.
- D-014: **synthetic-only**.
- Phase 2: **NOT READY**. Phase 3: **NOT AUTHORIZED**.
