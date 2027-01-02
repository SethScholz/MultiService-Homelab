# Architecture

## Overview

The homelab is a single-host Linux environment running containerized media, gaming, productivity, and personal photo-management services. Docker Compose is the deployment interface for the services. Their Compose projects are standardized under `/opt/stacks/`.

## Workload inventory

| Workload | Purpose | State |
|---|---|---|
| Jellyfin | Media streaming | Deployed and verified |
| Sonarr | Media library management | Deployed and verified |
| Bazarr | Subtitle management | Deployed and verified |
| Prowlarr | Indexer management and synchronization | Deployed and configured |
| Seerr (formerly Jellyseerr) | Media request management | Deployed; Jellyfin and Sonarr configured |
| Minecraft | Modded server, Forge 1.20.1 | Deployed and verified |
| Foundry VTT | Virtual tabletop | Deployed and verified |
| Immich | Photo and video management | Deployed; mobile backup validation in progress |

## Host directory responsibilities

| Path | Responsibility |
|---|---|
| `/opt/stacks/` | Compose files and deployment configuration |
| `/srv/appdata/` | Persistent application configuration, databases, and caches |
| `/srv/shared/` | Shared media and service-owned data |
| `/srv/immich/library/` | Immich-managed photo and video uploads |
| `/srv/backups/` | Backup staging and backup data |

Foundry retains its existing configuration, data, logs, and application-backup bind mounts under `/srv/shared/foundry/`. Its existing Docker cache volume is referenced as an external volume by its Compose project. It is not migrated into `/srv/appdata/`.

## Compose organization

```text
/opt/stacks/
├── media/{jellyfin,sonarr,bazarr,prowlarr,seerr,radarr}/
├── gaming/minecraft/
├── productivity/foundry/
└── photos/immich/
```

The repository mirrors this organization under `compose/`.

## Service-specific runtime requirements

### Jellyfin

Jellyfin runs as UID/GID 0:0 and has the host's Intel graphics device mapped through `/dev/dri`. Device availability does not prove hardware transcoding is active. Its Compose project uses Docker's default bridge network and publishes port 8096.

### Sonarr, Radarr, and Bazarr

These services use the shared external Docker bridge network named `media`. Sonarr and Radarr both mount the shared media library at `/media`, matching the path used by the media automation stack. Their Compose definitions intentionally do not attach them to the built-in `bridge` network.

### Radarr

Radarr uses the LinuxServer container image, persists configuration at the host path supplied by `RADARR_CONFIG_PATH`, and publishes its web interface on TCP port 7878. It attaches to the external `media` network and mounts the shared media library at `/media`. Configure its root folder, quality profile, and download client in the Radarr UI, then add it to Seerr for movie-request fulfillment.

### Prowlarr

Prowlarr uses the LinuxServer container image, persists its configuration at the host path supplied by `PROWLARR_CONFIG_PATH`, and publishes its web interface on TCP port 9696. It attaches to the existing external `media` network so it can reach Sonarr by its Compose service name. Indexers and application API connections are configured in the Prowlarr UI after deployment.

### Seerr

Seerr is the successor to Jellyseerr. It uses the current `ghcr.io/seerr-team/seerr` image, runs with its documented non-root UID/GID 1000, enables an init process, and persists configuration at the host path supplied by `SEERR_CONFIG_PATH`. Its web interface is published on TCP port 5055.

Seerr attaches to the external `media` network to reach Sonarr by service name. Jellyfin remains on Docker's default bridge network, so Seerr uses the `host.docker.internal` host-gateway mapping to reach Jellyfin through the host's published port 8096. Radarr is deployed on the same external `media` network and is configured separately in Seerr for movie-request fulfillment.

### Minecraft

The live server uses Minecraft 1.20.1, Minecraft Forge 47.4.23, and Java 17. Its current memory limit is 16 GiB. The Compose definition preserves the existing startup script and arguments.

### Foundry VTT

Foundry uses host bind mounts for configuration, application data, logs, and application backups. An existing Docker volume mounted at `/data` contains the container cache and downloaded Foundry package. The Compose definition references that exact volume as external and must not create a replacement. The service is bound to loopback on port 30000 for access through its existing proxy path.

### Immich

Immich runs as four Compose services: the Immich server, machine-learning service, Valkey, and PostgreSQL. Managed uploads are stored at `/srv/immich/library`; PostgreSQL is stored at `/srv/appdata/immich/postgres`; and the server cache is stored at `/srv/appdata/immich/cache`. Machine-learning models use a Docker-managed named volume.

The database resides on local HDD-backed ext4 storage and uses `DB_STORAGE_TYPE=HDD`. The server is published on host loopback at `127.0.0.1:2283`. It is not directly published on the LAN interface.

The host's Linux memory overcommit setting is configured persistently as `vm.overcommit_memory=1` for Valkey.

## Networking and remote access

Immich is exposed through Tailscale Funnel on HTTPS port `10000`, which proxies to `http://127.0.0.1:2283`. Funnel provides a public HTTPS endpoint, so the Immich login page is internet-reachable even though the container's host binding is loopback-only. Client devices do not need to run Tailscale to use the public Funnel endpoint.

Immich's initial setup endpoints are disabled with `IMMICH_ALLOW_SETUP=false`. Immich authentication is still required. Funnel does not restrict access to members of the tailnet and should not be described as an identity-aware access gateway.

Other services retain their separately configured access paths. Keep unrelated workloads isolated by default, declare shared networks explicitly, and publish only required ports. Seerr and Prowlarr are not configured for public exposure.

## Storage and resilience

Mirrored disks provide redundancy against a single member-disk failure, not backup. RAID does not protect against deletion, corruption, malicious changes, or host-level loss. An independent backup destination and tested restore procedure remain outstanding, including for Immich's uploaded assets and database. The current backup posture and gaps are documented in [Storage and Backup Posture](storage.md).

## Security

Keep secrets in host-local environment files, never Git. Use least privilege and reduced capabilities where supported. Mount persistent data explicitly so container recreation does not silently discard application state. Publicly reachable services must retain application-level authentication and have account creation controlled.
