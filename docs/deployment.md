# Deployment Conventions

## Scope

This document defines how services are organized and operated. It is not a claim that every live service has completed migration to the target layout.

## Host directory convention

Each service has an independent Compose project under `/opt/stacks/`:

```text
/opt/stacks/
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

Each directory contains a `compose.yaml` and, where needed, a host-local `.env` file. Persistent application data is stored separately from the Compose project.

## Repository and host separation

The Git repository contains sanitized Compose definitions, examples, scripts, and documentation. It must not contain:

- Real passwords, API keys, admin keys, tokens, or private certificates
- Host-local `.env` files
- Runtime application databases or configuration directories
- Media, uploads, backups, or logs
- Private hostnames, usernames, disk identifiers, or other unnecessary infrastructure identifiers

Use `.env.example` to document required variable names. Values must be placeholders, not working credentials.

## Compose validation

Run commands from the service's stack directory:

```bash
cd /opt/stacks/<category>/<service>
docker compose config -q
docker compose ps
```

The quiet config check validates the Compose model without printing interpolated secrets. A successful validation does not prove that bind mounts, permissions, networks, or application settings are correct. Those must be reviewed separately.

Before applying a change:

1. Inspect the current container and Compose project metadata.
2. Record current image, ports, networks, mounts, restart policy, user, devices, and resource limits.
3. Confirm that all persistent source paths exist and are backed up or otherwise recoverable.
4. Review the proposed Compose diff.
5. Validate the Compose model.
6. Apply the change to one service at a time.
7. Verify container health, logs, application access, and persistent data.
8. Retain the previous Compose file and rollback procedure until validation is complete.

## Updating services

Use explicit image versions for services where reproducibility matters. Avoid silently adopting a new major version through an unrestricted `:latest` tag.

A typical update workflow is:

```bash
docker compose pull
docker compose up -d
docker compose ps
docker compose logs --tail=100
```

The exact update procedure may differ for services with database migrations or other stateful upgrade requirements. Consult the service-specific documentation first.

Do not use `docker compose down -v` as a routine update or troubleshooting step. It can remove named volumes and destroy persistent state.

## Migration rules

Compose-file relocation and persistent-data relocation are separate operations. Moving a Compose file must not implicitly change its bind mounts, named volumes, container names, networks, ports, or resource limits.

For existing services:

- Preserve current data paths during initial Compose migration.
- Preserve existing Docker volumes explicitly when they contain required state.
- Preserve required network membership.
- Compare the desired Compose model with the live container configuration before recreation.
- Use a service-specific rollback plan.
- Do not remove old containers, volumes, or data until the new deployment is verified and the rollback window is accepted.

## Access and ingress

Only publish ports required by the service. Bind to loopback when access is intended to come through a local reverse proxy or another explicitly configured private ingress path.

Immich must remain tailnet-only. Do not configure public port forwarding, public reverse-proxy exposure, or Tailscale Funnel for it.
