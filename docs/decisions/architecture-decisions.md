# Architecture Decisions

This file records decisions that constrain the homelab design. Revisit a decision when its assumptions change.

## ADR-001: One Compose project per service

**Status:** Accepted

**Decision:** Manage each service as an independent Docker Compose project under `/opt/stacks/`, grouped by workload category.

**Rationale:**
- Services can be validated, updated, restarted, and rolled back independently.
- Deployment definitions are separated from persistent application data.
- The repository can mirror the host's stack organization without containing runtime state.

**Consequences:**
- Shared networks must be declared and managed deliberately.
- Cross-service dependencies must be documented.
- Compose project names and external resources must be preserved during migration.

## ADR-002: Separate deployment files from persistent data

**Status:** Accepted

**Decision:** Keep Compose definitions under `/opt/stacks/` and persistent data under host-managed storage.

**Rationale:** Relocating a Compose file should not inherently require moving application databases, media, uploads, or configuration. Keeping deployment files and application state in separate locations makes their lifecycle and backup requirements explicit.

**Consequences:**
- Compose projects and persistent data have separate directory responsibilities.
- A Compose-only relocation should leave bind mounts and volumes unchanged.
- If application data also needs relocation, handle it as an explicit data-migration step with its own backup, verification, rollback, and cleanup gates.
- Foundry retains its established data bind mounts under `/srv/shared/foundry/` and its existing external Docker cache volume.

## ADR-003: Immich is tailnet-only

**Status:** Accepted

**Decision:** Immich must be accessible only through Tailscale. It must not be exposed through public port forwarding, a public reverse proxy, or Tailscale Funnel.

**Rationale:** The service contains personal photos and videos and does not need public internet access.

**Consequences:** The deployment must validate the actual host bind address, firewall behavior, reverse-proxy configuration if used, and Tailscale access controls.

## ADR-004: RAID redundancy is not a backup

**Status:** Accepted

**Decision:** The mirrored storage arrays are treated as availability/redundancy, not as backup copies.

**Rationale:** Mirroring reproduces deletions and corruption and does not protect against host-level loss.

**Consequences:** There is no complete independent backup of the media library. Database exports and configuration copies are recovery aids, not a substitute for independent media storage. The current backup posture and gaps are documented in `docs/storage.md`.

## ADR-005: Controlled per-service data migration

**Status:** Accepted

**Decision:** Migrate persistent application data only one service at a time, with a verified backup, service shutdown, metadata-preserving copy, source/destination comparison, application-level validation, and explicit cleanup after acceptance.

**Rationale:** A controlled sequence limits the blast radius and provides a recoverable checkpoint before old data is removed.

**Consequences:**
- Retain the original data until the replacement deployment is verified.
- Retain the verified migration archive until the migration is explicitly accepted.
- After acceptance, remove temporary migration archives only when the user explicitly authorizes cleanup and any required independent backup policy is satisfied.
- Do not delete or replace Docker volumes as part of routine Compose operations.
- A migration is not complete until the service has passed both technical and application-level checks.
