# Self-Hosted Homelab Infrastructure

A documented, containerized homelab built around a Linux server, Docker Compose, redundant storage, and remote access.

This repository contains sanitized deployment definitions, architecture decisions, operational procedures, and service documentation. It does not contain runtime application data, credentials, private host details, or backups.

## Services

| Service | Role | Deployment status |
|---|---|---|
| Jellyfin | Media streaming | Deployed; NVIDIA transcoding enablement in progress |
| Sonarr | TV library management | Deployed and configured |
| Radarr | Movie library management | Deployed and configured |
| Bazarr | Subtitle management | Deployed and configured |
| Prowlarr | Indexer management and synchronization | Deployed; connected to Sonarr and Radarr |
| Seerr | Media request management | Deployed; connected to Jellyfin, Sonarr, and Radarr |
| Minecraft | Modded game server | Deployed; NeoForge |
| Foundry VTT | Virtual tabletop | Deployed and verified |
| Immich | Photo and video management | Deployed; mobile photo/video backups actively running |

Services are independent Docker Compose projects under `/opt/stacks/`. Immich uses managed uploads, local PostgreSQL, Valkey, and a machine-learning service.

## Repository organization

```text
compose/
├── media/{jellyfin,sonarr,bazarr,prowlarr,seerr,radarr}/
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

Immich stores managed uploads separately from its PostgreSQL database and cache. Its database is on local HDD-backed ext4 storage with Immich's HDD database setting enabled. The machine-learning model cache is a Docker-managed named volume.

## Media automation and requests

Prowlarr centralizes indexer configuration and synchronizes configured indexers with both Sonarr and Radarr. Prowlarr, Seerr, and the media automation services attach to the existing external Docker network named `media`.

Seerr provides the user-facing request workflow and is integrated with Jellyfin, Sonarr, and Radarr. Jellyfin uses Docker's default bridge network, so Seerr reaches its published host port through the `host.docker.internal` host-gateway mapping. Sonarr and Radarr are reached by container name over the external `media` network.

Radarr manages movie requests and Sonarr manages TV requests. Both use the shared `/media` mount. No download client is currently part of the deployed media stack; deployment is deferred until the VPN and download workflow are selected.

## Remote access

Immich is published through Tailscale Funnel on HTTPS port `10000`, while its Docker host port remains bound to `127.0.0.1:2283`. Mobile devices can use the Funnel HTTPS endpoint without running Tailscale themselves.

Funnel makes the login page publicly reachable. Immich authentication remains required, and initial setup endpoints are disabled with `IMMICH_ALLOW_SETUP=false`. The deployment currently uses one administrator account; additional accounts are not provisioned. Funnel is not an identity-aware access control layer.

Other services retain their separately configured access paths. Seerr and Prowlarr are not configured for public exposure by these Compose definitions.

## GPU transcoding status

Jellyfin currently retains its `/dev/dri` device mapping. NVIDIA driver packages have been installed on the host, but driver activation, Docker GPU passthrough, and successful NVENC/NVDEC transcoding have not yet been verified. Do not describe NVIDIA transcoding as operational or change the Compose GPU configuration until those checks pass.

## Migration and operational principles

- Manage each service as an independent Compose project.
- Preserve existing bind mounts, named volumes, ports, container names, and runtime settings during deployment changes.
- Preserve the shared external `media` network used by media automation services.
- Preserve Jellyfin's current graphics-device mapping until NVIDIA access is verified and the deployment is deliberately switched.
- Preserve Foundry's existing Docker-managed cache volume explicitly.
- Validate Compose changes and compare them with the live configuration before recreating containers.
- Retain migration backups until application-level verification and explicit acceptance are complete.
- Update the repository in the same change cycle as each live deployment change.

## Storage and backup posture

The host uses mirrored storage for availability in the event of a single member-disk failure. **RAID is not a backup.** An independent backup destination and restore procedure have not yet been established and verified for the full data set, including Immich uploads and its database.

The Immich mobile client is actively uploading photos and videos. This does not establish that the initial backup is complete or that every asset has been validated. Keep original photos and videos on the source device. Do not enable deletion or free-up-space workflows until an independent backup and restore process exists.

## Documentation

- [Architecture](docs/architecture.md)
- [Deployment conventions](docs/deployment.md)
- [Storage and backup posture](docs/storage.md)
- [Architecture decisions](docs/decisions/architecture-decisions.md)

Never use `docker compose down -v` as a routine update command. Volume removal and data migration require an explicit, separately reviewed procedure.
