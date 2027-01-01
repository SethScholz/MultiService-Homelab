# Self-Hosted Homelab Infrastructure

A documented, containerized homelab built around a Linux server, Docker Compose, redundant storage, and private remote access.

This repository contains sanitized deployment definitions, architecture decisions, operational procedures, and service documentation. It does not contain runtime application data, credentials, private host details, or backups.

## Services

| Service | Role | Deployment status |
|---|---|---|
| Jellyfin | Media streaming | Deployed and verified |
| Sonarr | Media library management | Deployed and verified |
| Bazarr | Subtitle management | Deployed and verified |
| Minecraft | Modded game server, Forge 1.20.1 | Deployed and verified |
| Foundry VTT | Virtual tabletop | Deployed and verified |
| Immich | Photo and video management | Planned |

The five existing services have been standardized as independent Docker Compose projects under `/opt/stacks/`. Immich is intentionally deferred until the independent backup strategy and deployment prerequisites are established.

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

## Host directory responsibilities

```text
/opt/stacks/                 # Compose projects and deployment configuration
/srv/appdata/                # Persistent configuration for services using appdata
/srv/shared/                 # Shared media and service-owned data, including Foundry
/srv/backups/                # Backup staging and local backup data
```

Foundry is an intentional exception to the appdata convention: its configuration, application data, logs, and application backups remain under its existing `/srv/shared/foundry/` bind mounts. Its existing Docker cache volume is explicitly reused by Compose.

The target layout does not imply that application data is moved automatically. Compose-file relocation and data migration are separate operations.

## Migration and operational principles

- Manage each service as an independent Compose project.
- Preserve existing bind mounts, named volumes, ports, container names, and runtime settings during deployment changes.
- Preserve the shared external `media` network used by Sonarr and Bazarr.
- Preserve Jellyfin's Intel graphics device mapping.
- Preserve Foundry's existing Docker-managed cache volume explicitly.
- Keep Immich tailnet-only when it is eventually deployed.
- Validate Compose changes and compare them with the live configuration before recreating containers.
- Retain migration backups until application-level verification and explicit acceptance are complete.

## Storage and backup posture

The host uses mirrored storage for availability in the event of a single member-disk failure. **RAID is not a backup.** An independent backup destination and restore procedure have not yet been established and verified for the full data set. This is the next infrastructure priority before Immich deployment.

## Documentation

- [Architecture](docs/architecture.md)
- [Deployment conventions](docs/deployment.md)
- [Storage and backup posture](docs/storage.md)
- [Architecture decisions](docs/decisions/architecture-decisions.md)

Never use `docker compose down -v` as a routine update command. Volume removal and data migration require an explicit, separately reviewed procedure.
