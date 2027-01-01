# Architecture

## Overview

The homelab is a single-host Linux environment running containerized media, gaming, productivity, and personal photo-management services. Docker Compose is the deployment interface for the five existing services. Their Compose projects have been standardized under `/opt/stacks/` and functionally verified after migration. Immich remains planned, pending backup design and deployment preparation.

## Workload inventory

| Workload | Purpose | State |
|---|---|---|
| Jellyfin | Media streaming | Deployed and verified |
| Sonarr | Media library management | Deployed and verified |
| Bazarr | Subtitle management | Deployed and verified |
| Minecraft | Modded server, Forge 1.20.1 | Deployed and verified |
| Foundry VTT | Virtual tabletop | Deployed and verified |
| Immich | Photo and video management | Planned |

## Host directory responsibilities

| Path | Responsibility |
|---|---|
| `/opt/stacks/` | Compose files and deployment configuration |
| `/srv/appdata/` | Persistent application configuration for services assigned to appdata |
| `/srv/shared/` | Shared media and service-owned data |
| `/srv/backups/` | Backup staging and backup data |

Foundry retains its existing configuration, data, logs, and application-backup bind mounts under `/srv/shared/foundry/`. Its existing Docker cache volume is referenced as an external volume by its Compose project. It is not migrated into `/srv/appdata/`.

## Compose organization

```text
/opt/stacks/
├── media/{jellyfin,sonarr,bazarr}/
├── gaming/minecraft/
├── productivity/foundry/
└── photos/immich/  # Planned
```

The repository mirrors this organization under `compose/`.

## Service-specific runtime requirements

### Jellyfin

Jellyfin runs as UID/GID 0:0 and has the host's Intel graphics device mapped through `/dev/dri`. Device availability does not prove hardware transcoding is active.

### Sonarr and Bazarr

Both services use the shared external Docker bridge network named `media`. Their Compose definitions intentionally do not attach them to the built-in `bridge` network.

### Minecraft

The live server uses Minecraft 1.20.1, Minecraft Forge 47.4.23, and Java 17. Its current memory limit is 16 GiB. The Compose definition preserves the existing startup script and arguments.

### Foundry VTT

Foundry uses host bind mounts for configuration, application data, logs, and application backups. An existing Docker volume mounted at `/data` contains the container cache and downloaded Foundry package. The Compose definition references that exact volume as external and must not create a replacement. The service is bound to loopback on port 30000 for access through its existing proxy path.

## Networking

Keep unrelated workloads isolated by default. Declare shared networks explicitly, publish only required ports, and bind reverse-proxy backends to loopback where appropriate. Immich is intended to be Tailscale-only.

## Storage and resilience

Mirrored disks provide redundancy against a single member-disk failure, not backup. RAID does not protect against deletion, corruption, malicious changes, or host-level loss. An independent backup destination and tested restore procedure remain outstanding. The current backup posture and gaps are documented in [Storage and Backup Posture](storage.md).

## Security

Keep secrets in host-local environment files, never Git. Use least privilege and reduced capabilities where supported. Mount persistent data explicitly so container recreation does not silently discard application state.
