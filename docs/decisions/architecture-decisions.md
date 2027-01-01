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

**Status:** Superseded by ADR-006

**Original decision:** Immich must be accessible only through Tailscale and must not be exposed through public port forwarding, a public reverse proxy, or Tailscale Funnel.

**Original rationale:** The service contains personal photos and videos and does not need public internet access.

**Superseding context:** The mobile client must work over cellular without requiring Tailscale to be active on the phone. ADR-006 records the replacement access design and its security trade-offs.

## ADR-004: RAID redundancy is not a backup

**Status:** Accepted

**Decision:** The mirrored storage arrays are treated as availability/redundancy, not as backup copies.

**Rationale:** Mirroring reproduces deletions and corruption and does not protect against host-level loss.

**Consequences:** There is no complete independent backup of the media library or Immich data. Database exports and configuration copies are recovery aids, not a substitute for independent media storage. The current backup posture and gaps are documented in `docs/storage.md`.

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

## ADR-006: Public Immich access through Tailscale Funnel

**Status:** Accepted

**Decision:** Publish Immich through Tailscale Funnel on HTTPS port `10000`, proxying to the Immich server bound to host loopback at `127.0.0.1:2283`. Client devices can access the public HTTPS endpoint without running Tailscale.

**Context:** The phone application must be able to upload over cellular without requiring a tailnet connection. The deployment does not have a purchased domain or budget for paid hosting or tunneling services.

**Rationale:**
- Funnel provides a public HTTPS endpoint without router port forwarding or a separately purchased domain.
- The Immich backend remains bound to loopback rather than directly exposed on the LAN.
- The existing Foundry Funnel route and Jellyfin tailnet-only route remain separate and unchanged.

**Security considerations:**
- Funnel makes the Immich login page publicly reachable. It is not an identity-aware access gateway and does not restrict requests to tailnet members.
- Immich's own authentication remains required.
- Initial setup endpoints are disabled with `IMMICH_ALLOW_SETUP=false` after the administrator account was created.
- Only the existing administrator account is provisioned. Additional accounts are not intended.
- Keep Immich updated and use a unique, strong account password.
- Do not publish the backend port `2283` directly or remove its loopback binding.

**Consequences and limitations:**
- Public login endpoints may receive unsolicited internet traffic.
- The service depends on Tailscale Funnel availability and applicable plan limits.
- The mobile client's initial upload is underway; full backup completion and background-upload validation remain outstanding.
- Independent backup storage and a tested restore process do not exist yet. Keep originals on source devices and do not enable deletion/free-up-space workflows.
