# Self-Hosted Homelab Infrastructure

A documented, containerized homelab built around a Linux server, Docker Compose, redundant storage, and remote access.

This repository contains sanitized deployment definitions, architecture decisions, operational procedures, and service documentation. It does not contain runtime application data, credentials, private host details, or backups.

## Services

| Service | Role | Deployment status |
|---|---|---|
| Jellyfin | Media streaming | Deployed and verified |
| Sonarr | Media library management | Deployed and verified |
| Bazarr | Subtitle management | Deployed and verified |
| Prowlarr | Indexer management and synchronization | Compose definition added; deployment pending |
| Seerr (formerly Jellyseerr) | Media request management | Compose definition added; deployment pending |
| Minecraft | Modded game server, Forge 1.20.1 | Deployed and verified |
| Foundry VTT | Virtual tabletop | Deployed and verified |
| Immich | Photo and video management | Deployed; mobile backup validation in progress |

The services are managed as independent Docker Compose projects under `/opt/stacks/`. Immich is deployed with managed uploads, a local PostgreSQL database, Valkey, and machine-learning service.

## Repository organization

```text
compose/
├── media/{jellyfin,sonarr,bazarr,prowlarr,seerr}/
├── gaming/minecraft/
├── productivity/foundry/
└── photos/immich/
docs/
scripts/
```

Each service has an independent Compose project. Host-local `.env` files contain real paths and credentials and must never be committed.

## Host directory responsibilities

```text
/opt/stacks/                 # Compose projects and deployment configuration
/srv/appdata/                # Persistent service configuration, databases, and caches
/srv/shared/                 # Shared media and service-owned data, including Foundry
/srv/immich/library/         # Immich-managed photo and video uploads
/srv/backups/                # Backup staging and local backup data
```

Foundry is an intentional exception to the appdata convention: its configuration, application data, logs, and application backups remain under its existing `/srv/shared/foundry/` bind mounts. Its existing Docker cache volume is explicitly reused by Compose.

Immich stores managed uploads separately from its PostgreSQL database and cache. Its database is on local HDD-backed ext4 storage, with Immich's HDD database setting enabled. The machine-learning model cache is a Docker-managed named volume.

## Media automation and requests

Prowlarr centralizes indexer configuration and can synchronize configured indexers with Sonarr. Both Prowlarr and Seerr attach to the existing external Docker network named `media`.

Seerr is the successor to Jellyseerr. It provides the user-facing request workflow and integrates with Jellyfin and Sonarr. Its Compose definition uses the current Seerr container image and retains configuration in a host bind mount. Because Jellyfin currently uses Docker's default bridge network, Seerr reaches its published host port through the `host.docker.internal` host-gateway mapping.

The current stack does not include Radarr. Until Radarr is deployed and configured in Seerr, movie requests cannot be fulfilled through the request workflow; Sonarr can handle TV requests.

## Remote access

Immich is published through Tailscale Funnel on HTTPS port `10000`, while its Docker host port remains bound to `127.0.0.1:2283`. The phone and desktop clients can use the Funnel HTTPS endpoint without running Tailscale themselves.

Funnel makes the login page publicly reachable. Immich authentication remains required, and initial setup endpoints are disabled with `IMMICH_ALLOW_SETUP=false`. The deployment currently uses one administrator account; additional accounts are not provisioned. Do not interpret Funnel as an identity-aware access control layer.

Other services retain their separately configured access paths. Do not expose a service by changing its bind address or Funnel route without reviewing its authentication and exposure requirements. Seerr and Prowlarr are not configured for public exposure by these Compose definitions.

## Migration and operational principles

- Manage each service as an independent Compose project.
- Preserve existing bind mounts, named volumes, ports, container names, and runtime settings during deployment changes.
- Preserve the shared external `media` network used by Sonarr and Bazarr.
- Preserve Jellyfin's Intel graphics device mapping.
- Preserve Foundry's existing Docker-managed cache volume explicitly.
- Validate Compose changes and compare them with the live configuration before recreating containers.
- Retain migration backups until application-level verification and explicit acceptance are complete.

## Storage and backup posture

The host uses mirrored storage for availability in the event of a single member-disk failure. **RAID is not a backup.** An independent backup destination and restore procedure have not yet been established and verified for the full data set, including Immich uploads and its database.

The Immich mobile client has connected remotely and the initial phone upload is underway. Completion and full upload validation remain outstanding. Keep original photos and videos on the source device. Do not enable deletion or free-up-space workflows until an independent backup and restore process exists.

## Documentation

- [Architecture](docs/architecture.md)
- [Deployment conventions](docs/deployment.md)
- [Storage and backup posture](docs/storage.md)
- [Architecture decisions](docs/decisions/architecture-decisions.md)

Never use `docker compose down -v` as a routine update command. Volume removal and data migration require an explicit, separately reviewed procedure.
