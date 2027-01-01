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

**Rationale:** Relocating a Compose file should not require moving application databases, media, uploads, or configuration. Separating these concerns reduces migration risk.

**Consequences:** Existing bind mounts and volumes remain unchanged during the first standardization pass. Data consolidation is a separate project.

## ADR-003: Immich is tailnet-only

**Status:** Accepted

**Decision:** Immich must be accessible only through Tailscale. It must not be exposed through public port forwarding, a public reverse proxy, or Tailscale Funnel.

**Rationale:** The service contains personal photos and videos and does not need public internet access.

**Consequences:** The deployment must validate the actual host bind address, firewall behavior, reverse-proxy configuration if used, and Tailscale access controls.

## ADR-004: RAID redundancy is not a backup

**Status:** Accepted

**Decision:** The mirrored storage arrays are treated as availability/redundancy, not as backup copies.

**Rationale:** Mirroring reproduces deletions and corruption and does not protect against host-level loss.

**Consequences:** There is currently no independent local backup device and no complete independent backup of the media library. This is an accepted risk. Database exports and configuration copies are recovery aids, not a substitute for independent media storage.

## ADR-005: Preserve existing data paths during Compose migration

**Status:** Accepted

**Decision:** The first migration pass relocates Compose definitions without relocating persistent application data.

**Rationale:** Changing deployment location and data location simultaneously makes failures harder to diagnose and rollback harder.

**Consequences:** Existing host paths may remain nonuniform temporarily. Each service must be validated before a later data-layout migration is considered.
