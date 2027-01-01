# Self-Hosted Homelab Infrastructure

A documented, containerized homelab built around a Linux server, Docker Compose, redundant storage, and private remote access.

This repository is the source of truth for **sanitized deployment definitions, architecture decisions, operational procedures, and service documentation**. It does not contain runtime application data, credentials, private host details, or backups.

## Project goals

- Deploy each service as an independently managed Docker Compose project.
- Keep deployment definitions separate from persistent application data.
- Make changes reviewable, reproducible, and recoverable.
- Limit service exposure to the network access each service actually requires.
- Document storage, security, maintenance, and recovery limitations honestly.

## Services

| Service | Role | Status |
|---|---|---|
| Jellyfin | Media streaming | Running |
| Sonarr | Media library management | Running |
| Bazarr | Subtitle management | Running |
| Minecraft | Game server | Running |
| Foundry VTT | Virtual tabletop | Running |
| Immich | Photo and video management | Planned |

Service deployment definitions are being standardized under the `compose/` directory. The live server migration is staged separately and will preserve existing application data.

## Target host layout

```text
/opt/stacks/                 # Compose projects and deployment configuration
/srv/appdata/                # Target location for persistent application state
/srv/shared/                 # Shared service data and media
/srv/backups/                # Reserved for backup staging or destinations
```

The target layout does not imply that existing application data is moved automatically. Compose-file relocation and data migration are separate operations.

## Target Compose organization

```text
compose/
├── media/
│   ├── jellyfin/
│   ├── sonarr/
│   └── bazarr/
├── gaming/
│   └── minecraft/
├── productivity/
│   └── foundry/
└── photos/
    └── immich/
```

Each service directory will contain its own `compose.yaml`. Environment files containing secrets remain on the host and are excluded from version control. Tracked `.env.example` files may document required variable names with placeholder values.

## Storage and backup posture

The host uses mirrored storage for availability in the event of a single member-disk failure. **RAID is not a backup.** It does not protect against accidental deletion, corruption, malware, or loss affecting the array.

There is currently no independent local backup device, and a complete independent backup of the media library is not available. Database exports and configuration copies are useful recovery aids, but they do not constitute a backup of the media itself. This limitation is documented as an accepted risk.

## Network and security principles

- Expose only the ports required by each service.
- Prefer private tailnet access for administrative and personal services.
- Immich is intended to be accessible through Tailscale only, with no public ingress.
- Keep credentials and host-specific configuration out of Git.
- Use least privilege, explicit persistence, and container hardening where compatible with each workload.
- Validate Compose changes before applying them to a running service.

## Documentation

- [Architecture](docs/architecture.md)
- [Deployment conventions](docs/deployment.md)
- [Storage and backup posture](docs/storage.md)
- [Architecture decisions](docs/decisions/architecture-decisions.md)

## Operational safety

Before applying a Compose change:

```bash
docker compose config -q
docker compose ps
```

Review the effective configuration and persistent mounts before recreating a service. Never use `docker compose down -v` as a routine update command. Volume removal and data migration require an explicit, separately reviewed procedure.

## Technologies

- Linux / Ubuntu Server
- Docker Engine and Docker Compose
- Bash
- Git and GitHub
- Linux software RAID and ext4
- Jellyfin, Sonarr, Bazarr, Minecraft, Foundry VTT, and Immich
