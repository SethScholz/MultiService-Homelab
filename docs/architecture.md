# Architecture

## Overview

The homelab is a single-host Linux environment running containerized media, gaming, productivity, and personal photo-management services. Docker provides workload isolation, while Docker Compose is the intended deployment interface for every service.

The repository describes the desired architecture and sanitized deployment patterns. The live host is being migrated incrementally, so a target-state diagram must not be mistaken for proof that every service has already been moved.

## Workload inventory

| Workload | Purpose | Current state |
|---|---|---|
| Jellyfin | Media streaming | Running |
| Sonarr | Media library management | Running |
| Bazarr | Subtitle management | Running |
| Minecraft | Game server | Running |
| Foundry VTT | Virtual tabletop | Running |
| Immich | Photo and video management | Planned |

## Host and container model

The host runs Docker Engine with the Compose plugin. Each service is intended to have an independent Compose project under `/opt/stacks/`.

The Compose project defines the container image, runtime settings, networks, ports, and persistent mounts. Application state is stored outside the container's writable layer.

## Directory responsibilities

| Path | Responsibility |
|---|---|
| `/opt/stacks/` | Compose files and deployment configuration |
| `/srv/appdata/` | Target location for persistent application configuration and databases |
| `/srv/shared/` | Shared media and service data |
| `/srv/backups/` | Reserved for backup staging or backup destinations |

Existing services currently use a mixture of host paths and Docker-managed volumes. Those paths will remain unchanged during the initial Compose standardization. Consolidating application data under a common directory is a separate migration that requires service-specific validation and rollback.

## Compose project organization

The target repository and host organization is:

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

The categories are organizational only. Services may use dedicated Docker networks where communication is required. Network membership and port publishing must be explicit in each service definition.

## Networking

The current host has a mixture of default bridge networking, a shared media network, and Compose-created per-project networks. Migration should preserve required service-to-service communication before any network redesign is attempted.

Network design principles:

- Keep unrelated workloads isolated by default.
- Put services on a shared network only when they need to communicate.
- Publish only required host ports.
- Bind services intended for a local reverse proxy to loopback where appropriate.
- Keep personal services such as Immich private to the tailnet. Do not publish Immich directly to the public internet.

The Immich deployment is intended to use Tailscale-only access. Its final ingress configuration will be documented and validated before deployment.

## Hardware acceleration

Jellyfin currently has access to the host's Intel graphics device through a device mapping. This documents device availability, not proof that hardware transcoding is active or correctly configured. Runtime verification is required before making performance claims.

GPU acceleration for Immich machine learning or other workloads is optional and must be evaluated against driver, runtime, and application compatibility.

## Storage and resilience

The host uses mirrored disks for redundancy against a single member-disk failure. Persistent media and application data reside on host-managed filesystems and are mounted into containers.

RAID does not protect against deletion, corruption, malicious changes, or loss affecting the entire array. There is currently no independent local backup device. The absence of an independent media backup is an accepted risk and must remain visible in operational documentation.

## Security boundaries

- Secrets are stored in host-local environment files or another host-side secret mechanism, never committed to the repository.
- Containers should use non-root identities and reduced capabilities when supported.
- Service ports should be restricted to the intended trust boundary.
- Immich is restricted to Tailscale access.
- Persistent data must be mounted explicitly so container recreation does not silently discard application state.
