# Architecture

## Overview

The homelab is a single-host Linux environment running containerized media, gaming, productivity, and personal photo-management services. Docker Compose is the intended deployment interface for every service. The live host is being migrated incrementally, so the target organization is not proof that every service has already moved.

## Workload inventory

| Workload | Purpose | State |
|---|---|---|
| Jellyfin | Media streaming | Running |
| Sonarr | Media library management | Running |
| Bazarr | Subtitle management | Running |
| Minecraft | Modded server, Forge 1.20.1 | Running |
| Foundry VTT | Virtual tabletop | Running |
| Immich | Photo and video management | Planned |

## Directory responsibilities

| Path | Responsibility |
|---|---|
| `/opt/stacks/` | Compose files and deployment configuration |
| `/srv/appdata/` | Target location for application configuration and databases |
| `/srv/shared/` | Shared media and service data |
| `/srv/backups/` | Reserved for backup staging or destinations |

Existing bind mounts and Docker volumes remain unchanged during initial Compose standardization. Data consolidation is a separate migration.

## Compose organization

```text
compose/
├── media/{jellyfin,sonarr,bazarr}/
├── gaming/minecraft/
├── productivity/foundry/
└── photos/immich/  # Planned
```

## Service-specific runtime requirements

### Jellyfin

Jellyfin runs as UID/GID 0:0 and has the host's Intel graphics device mapped through `/dev/dri`. Device availability does not prove hardware transcoding is active.

### Sonarr and Bazarr

Both services are attached to Docker's existing `bridge` network and the shared external bridge network named `media`. Compose must retain both network attachments.

### Minecraft

The live server uses Minecraft 1.20.1, Minecraft Forge 47.4.23, and Java 17. Its current memory limit is 16 GiB. The Compose definition preserves the existing startup script and arguments.

### Foundry VTT

Foundry uses host bind mounts for configuration, application data, logs, and backups. An anonymous Docker volume mounted at `/data` contains the container cache and downloaded Foundry package. The Compose definition must reference that exact volume as external and must not create a replacement.

## Networking

Keep unrelated workloads isolated by default. Declare shared networks explicitly, publish only required ports, and bind reverse-proxy backends to loopback where appropriate. Immich is intended to be Tailscale-only.

## Storage and resilience

Mirrored disks provide redundancy against a single member-disk failure, not backup. RAID does not protect against deletion, corruption, malicious changes, or host-level loss. There is currently no independent local backup device.

## Security

Keep secrets in host-local environment files, never Git. Use least privilege and reduced capabilities where supported. Mount persistent data explicitly so container recreation does not silently discard application state.
