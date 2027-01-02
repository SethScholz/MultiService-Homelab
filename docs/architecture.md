# Architecture

## Overview

The homelab is a single-host Linux environment running containerized media, gaming, productivity, and personal photo-management services. Docker Compose is the deployment interface. Compose projects are standardized under `/opt/stacks/`.

## Workload inventory

| Workload | Purpose | State |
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

## Host directory responsibilities

| Path | Responsibility |
|---|---|
| `/opt/stacks/` | Compose files and deployment configuration |
| `/srv/appdata/` | Persistent application configuration, databases, and caches |
| `/srv/shared/` | Shared media and service-owned data |
| `/srv/immich/library/` | Immich-managed photo and video uploads |
| `/srv/backups/` | Backup staging and backup data |

Foundry retains its existing configuration, data, logs, and application-backup bind mounts under `/srv/shared/foundry/`. Its existing Docker cache volume is referenced as an external volume and is not migrated into `/srv/appdata/`.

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

Jellyfin runs as UID/GID 0:0, uses Docker's default bridge network, and publishes TCP port 8096. Its current Compose definition maps the host's `/dev/dri` devices into the container.

NVIDIA driver packages have been installed on the host as the first step toward using the dedicated NVIDIA GPU for transcoding. Successful NVIDIA kernel-module activation, Docker GPU passthrough, and NVENC/NVDEC transcoding have not yet been verified. Keep the existing graphics-device mapping until those checks pass. Update the Compose definition and this section together when the GPU configuration is verified.

### Sonarr, Radarr, and Bazarr

These services use the shared external Docker bridge network named `media`. Sonarr and Radarr both mount the shared media library at `/media`. Their Compose definitions intentionally do not attach them to the built-in `bridge` network.

### Radarr

Radarr uses the LinuxServer container image, persists configuration at the host path supplied by `RADARR_CONFIG_PATH`, and publishes TCP port 7878. It attaches to the external `media` network, mounts the shared media library at `/media`, and is integrated with Seerr for movie requests.

### Prowlarr

Prowlarr uses the LinuxServer container image, persists configuration at the host path supplied by `PROWLARR_CONFIG_PATH`, and publishes TCP port 9696. It attaches to the external `media` network and is connected to both Sonarr and Radarr for indexer synchronization. Indexer definitions and API credentials remain in application configuration, not Git.

### Seerr

Seerr uses the `ghcr.io/seerr-team/seerr` image, runs with UID/GID 1000, enables an init process, and persists configuration at the host path supplied by `SEERR_CONFIG_PATH`. Its web interface is published on TCP port 5055.

Seerr attaches to the external `media` network to reach Sonarr and Radarr by service name. Jellyfin remains on Docker's default bridge network, so Seerr uses the `host.docker.internal` host-gateway mapping to reach Jellyfin through the host's published port 8096. Jellyfin, Sonarr, and Radarr are all configured as Seerr integrations.

### Minecraft

The Minecraft server is deployed as an independent Compose project and uses a Java 17 runtime with the existing server startup script and arguments. The live server has been migrated to NeoForge. Loader and game versions are controlled by the server installation and startup files in its persistent data directory, rather than by a version-specific Compose image.

The Compose definition preserves the existing data bind mount, published port, 16 GiB memory limit, and container hardening. Do not replace the persistent server installation or startup script as part of a routine container update.

### Foundry VTT

Foundry uses host bind mounts for configuration, application data, logs, and application backups. An existing Docker volume mounted at `/data` contains the container cache and downloaded Foundry package. The Compose definition references that exact volume as external and must not create a replacement. The service is bound to loopback on port 30000 for access through its existing proxy path.

### Immich

Immich runs as four Compose services: the Immich server, machine-learning service, Valkey, and PostgreSQL. Managed uploads are stored at `/srv/immich/library`; PostgreSQL is stored at `/srv/appdata/immich/postgres`; and the server cache is stored at `/srv/appdata/immich/cache`. Machine-learning models use a Docker-managed named volume.

The database resides on local HDD-backed ext4 storage and uses `DB_STORAGE_TYPE=HDD`. The server is published on host loopback at `127.0.0.1:2283`, not directly on the LAN. Mobile photo and video uploads are actively running; completion and full asset validation remain outstanding.

The host's Linux memory overcommit setting is configured persistently as `vm.overcommit_memory=1` for Valkey.

## Networking and remote access

Immich is exposed through Tailscale Funnel on HTTPS port `10000`, which proxies to `http://127.0.0.1:2283`. Funnel provides a public HTTPS endpoint, so the Immich login page is internet-reachable even though the container's host binding is loopback-only. Client devices do not need to run Tailscale to use the public Funnel endpoint.

Immich's initial setup endpoints are disabled with `IMMICH_ALLOW_SETUP=false`. Immich authentication is still required. Funnel does not restrict access to members of the tailnet and is not an identity-aware access gateway.

Other services retain their separately configured access paths. Keep unrelated workloads isolated by default, declare shared networks explicitly, and publish only required ports. Seerr and Prowlarr are not configured for public exposure.

## Storage and resilience

Mirrored disks provide redundancy against a single member-disk failure, not backup. RAID does not protect against deletion, corruption, malicious changes, or host-level loss. An independent backup destination and tested restore procedure remain outstanding, including for Immich's uploaded assets and database. The current backup posture and gaps are documented in [Storage and Backup Posture](storage.md).

## Security

Keep secrets in host-local environment files, never Git. Use least privilege and reduced capabilities where supported. Mount persistent data explicitly so container recreation does not silently discard application state. Publicly reachable services must retain application-level authentication and have account creation controlled.
