# Deployment Conventions

## Host layout

Each service has an independent Compose project under `/opt/stacks/`:

```text
/opt/stacks/
├── media/{jellyfin,sonarr,bazarr}/
├── gaming/minecraft/
├── productivity/foundry/
└── photos/immich/  # Planned
```

Each directory contains a `compose.yaml` and, where needed, a host-local `.env`. Persistent data remains outside the Compose project.

## Repository and host separation

The repository contains sanitized Compose definitions, examples, scripts, and documentation. Never commit passwords, API keys, admin keys, tokens, private certificates, populated `.env` files, runtime data, media, uploads, backups, logs, or unnecessary private host identifiers.

## Compose validation

From a service directory:

```bash
docker compose config -q
docker compose ps
```

The quiet config check validates the Compose model without printing interpolated secrets. It does not prove that mounts, permissions, networks, or application settings are correct.

## Migration prerequisites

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

Compose relocation and application-data relocation are distinct operations, but may be coordinated in one per-service migration when the data-migration safeguards above are followed. Do not migrate multiple services in the same maintenance window without a separately reviewed plan.

## Existing service requirements

- **Jellyfin:** Preserve its config, cache, and media mounts, published port, root user setting, and `/dev/dri` mapping.
- **Sonarr and Bazarr:** Preserve config and media mounts, published ports, and attachment to the external `media` network.
- **Minecraft:** Preserve the server data directory, Java 17, Forge startup script, command arguments, port, 16 GiB memory limit, and container hardening. The server is Minecraft 1.20.1 with Forge 47.4.23.
- **Foundry VTT:** Preserve all four bind mounts and reference the exact existing anonymous Docker volume as an external volume mounted at `/data`. Populate the host-local `.env` with the existing admin key, release URL, and private hostname. Never replace the external volume with a new empty volume.

The `.env.example` files contain placeholders only. Replace them with the existing host values before validation.

## Updates and rollback

Use service-specific update procedures, especially for stateful applications. Do not use `docker compose down -v` as a routine update or troubleshooting step.

After migration, verify container state, logs, application access, network communication, and persistence. Retain the previous Compose definition and verified backup until the migration is accepted. Do not remove old containers, volumes, or data before verification. Remove old data only after explicit confirmation and retain the migration backup according to the backup policy.

## Access

Publish only required ports. Bind reverse-proxy backends to loopback where appropriate. Private services must not be exposed publicly by accident.
