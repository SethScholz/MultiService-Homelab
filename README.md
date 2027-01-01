# Self-Hosted Homelab Infrastructure

A documented, containerized homelab built around a Linux server, Docker Compose, redundant storage, and private remote access.

This repository contains sanitized deployment definitions, architecture decisions, operational procedures, and service documentation. It does not contain runtime application data, credentials, private host details, or backups.

## Services

| Service | Role | Status |
|---|---|---|
| Jellyfin | Media streaming | Running |
| Sonarr | Media library management | Running |
| Bazarr | Subtitle management | Running |
| Minecraft | Modded game server, Forge 1.20.1 | Running |
| Foundry VTT | Virtual tabletop | Running |
| Immich | Photo and video management | Planned |

## Repository organization

```text
compose/
├── media/{jellyfin,sonarr,bazarr}/
├── gaming/minecraft/
├── productivity/foundry/
└── photos/immich/             # Planned
docs/
scripts/
```

Each service has an independent Compose project. Host-local `.env` files contain real paths and credentials and must never be committed.

## Target host layout

```text
/opt/stacks/                 # Compose projects and deployment configuration
/srv/appdata/                # Target location for persistent application state
/srv/shared/                 # Shared service data and media
/srv/backups/                # Reserved for backup staging or destinations
```

The target layout does not imply that existing application data is moved automatically. Compose-file relocation and data migration are separate operations.

## Migration principles

- Preserve existing bind mounts, named volumes, ports, container names, and runtime settings.
- Preserve the shared external `media` network used by Sonarr and Bazarr.
- Preserve Jellyfin's Intel graphics device mapping.
- Preserve Foundry's existing Docker-managed cache volume explicitly.
- Keep Immich tailnet-only when it is eventually deployed.
- Validate and compare Compose changes with live configuration before recreating containers.

## Storage and backup posture

The host uses mirrored storage for availability in the event of a single member-disk failure. **RAID is not a backup.** There is currently no independent local backup device and no complete independent backup of the media library. This limitation is an accepted risk.

## Documentation

- [Architecture](docs/architecture.md)
- [Deployment conventions](docs/deployment.md)
- [Storage and backup posture](docs/storage.md)
- [Architecture decisions](docs/decisions/architecture-decisions.md)

Never use `docker compose down -v` as a routine update command. Volume removal and data migration require an explicit, separately reviewed procedure.
