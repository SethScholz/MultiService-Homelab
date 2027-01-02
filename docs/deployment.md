# Deployment Conventions

## Host layout

Each service has an independent Compose project under `/opt/stacks/`:

```text
/opt/stacks/
├── media/{jellyfin,sonarr,bazarr,prowlarr,seerr,radarr}/
├── gaming/minecraft/
├── productivity/foundry/
└── photos/immich/
```

Each service directory contains a `compose.yaml` and, where needed, a host-local `.env`. Persistent data remains outside the Compose project.

## Repository and host separation

The repository contains sanitized Compose definitions, examples, scripts, and documentation. Never commit passwords, API keys, admin keys, tokens, private certificates, populated `.env` files, runtime data, media, uploads, backups, logs, or unnecessary private host identifiers.

## Compose validation

From a service directory:

```bash
docker compose config -q
docker compose ps
```

The quiet config check validates the Compose model without printing interpolated secrets. It does not prove that mounts, permissions, networks, or application settings are correct.

## Existing deployment conventions

The services have been migrated to the standardized stack layout and verified. Preserve these live deployment assumptions during future maintenance.

- **Jellyfin:** Preserve its config, cache, and media mounts, published port, root user setting, default bridge network, and current `/dev/dri` mapping. NVIDIA driver packages have been installed on the host, but kernel-module activation, Docker GPU passthrough, and actual NVENC/NVDEC transcoding remain unverified. Do not change the Compose device/runtime configuration until those checks pass.
- **Sonarr, Radarr, and Bazarr:** Preserve config and media mounts, published ports, and attachment to the external `media` network. Sonarr and Radarr both mount the shared library at `/media`.
- **Prowlarr:** Use the external `media` network, publish TCP port 9696, and persist application state at the host path supplied by `PROWLARR_CONFIG_PATH`. Prowlarr is connected to both Sonarr and Radarr. Indexers and application API credentials are configured in Prowlarr and must not be committed to Git.
- **Radarr:** Use the LinuxServer image, publish TCP port 7878, persist configuration at the host path supplied by `RADARR_CONFIG_PATH`, and mount the shared media library at `/media`. Attach it to the external `media` network. Radarr is integrated with Seerr for movie requests.
- **Seerr:** Use the current Seerr image, enable `init: true`, run as UID/GID 1000, and persist configuration at the host path supplied by `SEERR_CONFIG_PATH`. Seerr joins the external `media` network for Sonarr and Radarr connectivity. The `host.docker.internal` host-gateway mapping allows it to reach Jellyfin, which remains on Docker's default bridge network. Ensure the config directory is writable by UID/GID 1000 before first start. Jellyfin, Sonarr, and Radarr are all configured as Seerr integrations.
- **Minecraft:** Preserve the server data directory, Java 17 runtime, existing NeoForge server installation and startup script, command arguments, published port, 16 GiB memory limit, and container hardening. Loader and game versions are managed inside the persistent server data, not by changing the Compose image tag.
- **Foundry VTT:** Preserve the four bind mounts under the existing Foundry data directory and reference the exact existing Docker cache volume as an external volume mounted at `/data`. Keep the port bound to `127.0.0.1`. The host-local `.env` supplies the existing admin key, time-limited release URL, hostname, bind paths, and external volume identifier. Never commit the populated `.env` or replace the external volume with a new empty volume.
- **Immich:** Preserve the upstream service topology (server, machine learning, Valkey, and PostgreSQL), managed upload path, local PostgreSQL path, cache path, and named model-cache volume. Keep the host publication bound to `127.0.0.1:2283`, enable `DB_STORAGE_TYPE=HDD` for HDD-backed database storage, and retain `IMMICH_ALLOW_SETUP=false` after initial account creation. The public Funnel listener uses HTTPS port `10000` and proxies to the loopback server. Mobile photo and video uploads are actively running, but this is not confirmation of a complete or independently backed-up library. Do not publish port 2283 directly to the LAN or internet.

The `.env.example` files contain placeholders only. Copy them to host-local `.env` files and populate them with the deployment's actual values before validation. The Immich database password must be generated uniquely and kept in the host-local `.env`.

## New service deployment and migration procedure

For a new service or a future migration:

1. Capture current container inspection and Compose metadata.
2. Record image, ports, networks, mounts, restart policy, user, devices, and resource limits.
3. Back up the current Compose definition and host-local environment file securely.
4. Confirm every persistent host path exists and has sufficient capacity.
5. Confirm every external Docker network and volume exists.
6. Populate the new host-local `.env` using existing values. Do not copy secrets into Git.
7. If application data is moving, stop the service, create and verify a restorable backup, copy data while preserving ownership and metadata, and checksum-compare source and destination before recreation.
8. Run `docker compose config -q` and inspect the rendered model locally.
9. Compare the proposed model with the live container before recreating it.
10. Recreate one service at a time and verify mounts, networks, logs, application access, integrations, and persistence before removing old data.

Compose relocation and application-data relocation are distinct operations. Do not migrate multiple services in the same maintenance window without a separately reviewed plan.

## Updates and rollback

Use service-specific update procedures, especially for stateful applications. Do not use `docker compose down -v` as a routine update or troubleshooting step.

After migration, verify container state, logs, application access, network communication, and persistence. Retain the previous Compose definition and verified backup until the migration is accepted. Remove temporary migration backups only after explicit acceptance and in accordance with the independent backup policy. Do not remove old containers, volumes, or data before verification.

## Repository synchronization

Treat the live server and its application configuration as the operational source of truth. When a deployment is changed, update the corresponding sanitized Compose definition, environment example, architecture description, and deployment procedure as applicable in the same feature branch and pull request. Do not commit secrets, live application databases, or unredacted host-specific configuration.

Before proposing a Compose update, compare it with the live service's effective configuration and container inspection. Do not infer that a setting is active merely because it appears in the repository.

## Access

Publish only required ports. Bind reverse-proxy backends to loopback where appropriate. Publicly reachable services must require application authentication, and account provisioning must be controlled. Immich is exposed through Tailscale Funnel on HTTPS port `10000`; this is public exposure, not tailnet-only access. The Immich backend remains bound to `127.0.0.1:2283`. Seerr and Prowlarr are published on their host ports for private-network access and are not configured for public Funnel exposure.
