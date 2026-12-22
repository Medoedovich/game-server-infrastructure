# Arma Reforger Dedicated Server

[English](README.md) | [Русский](README.ru.md)

Self-hosted Arma Reforger dedicated server using Docker Compose and FRP.

The game server runs on the home Linux host. A public VPS provides the external network entry point, while the shared FRP client forwards the required UDP traffic to the home server.

> **Deployment status:** A working production deployment exists on `ryzen-server`. The repository Compose template has been validated, but a fresh deployment from this module has not yet been fully tested. Production is managed separately through Portainer; do not redeploy it using this template without reviewing the production audit.

## Table of contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Requirements](#requirements)
- [Repository files](#repository-files)
- [Configuration](#configuration)
- [Network ports](#network-ports)
- [FRP configuration](#frp-configuration)
- [Deployment](#deployment)
- [Persistent data](#persistent-data)
- [Validation and production differences](#validation-and-production-differences)
- [Troubleshooting](#troubleshooting)
- [Security](#security)

## Overview

This module contains a portable Docker Compose example and sanitized configuration templates for an Arma Reforger dedicated server.

The live deployment on `ryzen-server` is managed by Portainer. Its Compose definition, environment file, bind mounts, Docker network, and volume layout differ from this repository template in several important ways.

The repository template is intended as a clean deployment reference, not as a drop-in replacement for the existing production stack.

## Architecture

    Players
       |
       | UDP 2001 / 17777
       v
    Public VPS: che-bu-rek
       |
       | FRP tunnel
       v
    Home host: ryzen-server
       |
       +-- system-frpc (shared FRP client)
       |
       +-- arma-reforger (Docker container)
              |
              +-- Arma Reforger Dedicated Server

The shared FRP client runs independently of the game container. Do not create a second FRP client for this module if the host already has the shared client running.

## Requirements

- Linux host with Docker Engine and Docker Compose.
- Public VPS with an operational FRP server (`frps`).
- Shared FRP client (`frpc`) running on the home host.
- Required UDP ports allowed by the VPS firewall.
- Sufficient CPU, RAM, disk space, and network bandwidth.
- A valid Arma Reforger server scenario and any required mod identifiers.

## Repository files

| File | Purpose |
| --- | --- |
| `compose.yaml` | Portable Docker Compose service definition |
| `.env.example` | Example environment variables |
| `frpc.toml.example` | Example FRP UDP proxy definitions |

Runtime game data is intentionally excluded from Git.

## Configuration

Clone the repository on the Linux host and enter this module directory.

Create the local environment file:

    cp .env.example .env

Configure the variables:

| Variable | Purpose |
| --- | --- |
| `SERVER_PUBLIC_ADDRESS` | Public IP address advertised by the server (the VPS address) |
| `GAME_NAME` | Server name shown to players |
| `GAME_MAX_PLAYERS` | Maximum player count |
| `GAME_PASSWORD` | Optional password for joining |
| `RCON_PASSWORD` | RCON password |
| `GAME_SCENARIO_ID` | Scenario resource identifier |
| `GAME_MODS_IDS_LIST` | Optional list of mod identifiers |

Use strong, unique passwords. Do not commit the real `.env` file.

Review `compose.yaml` before deployment. The template publishes RCON UDP port 19999 on host loopback only; this may not match the administration path used by an existing installation.

## Network ports

| Port | Protocol | Purpose | Template exposure |
| --- | --- | --- | --- |
| 2001 | UDP | Game traffic | Published |
| 17777 | UDP | A2S server query | Published |
| 19999 | UDP | RCON | Host loopback only |
| 7000 | TCP | FRP transport | VPS side; required by the FRP connection |

The VPS firewall must allow inbound UDP traffic on ports 2001 and 17777. Do not open RCON publicly unless the administration path explicitly requires it and appropriate access controls are in place.

## FRP configuration

The shared FRP client is configured at the infrastructure level.

The example file `frpc.toml.example` defines UDP proxies for:

- Game traffic: local UDP 2001 to VPS UDP 2001.
- Server query: local UDP 17777 to VPS UDP 17777.

Copy or merge the proxy definitions into the configuration directory loaded by the existing shared FRP client. The example's local target is `127.0.0.1`, which assumes the game container publishes the ports on the host.

Do not start a separate FRP client for Arma Reforger. Confirm that the shared client loads the resulting configuration and that the corresponding VPS firewall rules exist.

## Deployment

The following commands apply to a new deployment based on this repository template. They are **not** instructions for replacing the current Portainer-managed production stack.

Validate the Compose configuration:

    docker compose config --quiet

Start the service:

    docker compose up -d

Check container state and logs:

    docker compose ps
    docker compose logs --tail=100

Before deploying, confirm that the selected host paths, network layout, FRP targets, and RCON binding are appropriate for the target environment.

## Persistent data

The template stores persistent data under the module's local `data/` directory:

| Container path | Host path |
| --- | --- |
| `/reforger/Configs` | `./data/configs` |
| `/home/profile` | `./data/profile` |
| `/reforger/workshop` | `./data/workshop` |
| `/reforger/addons` | `./data/addons` |
| `/steamcmd` | Named Docker volume `steamcmd` |

The `data/` directory and Docker volume contents are not stored in Git. Back them up separately.

## Validation and production differences

The portable Compose configuration passed:

    docker compose config --quiet

This confirms that Docker Compose accepts the configuration. It does not prove that a fresh game-server deployment starts correctly or is reachable from the Internet.

The production deployment differs from the template, including:

- Portainer-managed Compose and environment files.
- Different host bind-mount paths.
- An existing external Docker network named `reforger-net`.
- An anonymous Docker volume for `/steamcmd` instead of the template's named volume.
- A different healthcheck configuration.
- RCON published on all host interfaces in production, versus loopback only in the template.

Do not copy the template over the production stack or change the live deployment to match it. Review these documents before making changes:

- [Module validation](../../docs/arma-reforger-validation.md)
- [Production deployment audit](../../docs/arma-reforger-production-audit.md)

The audit is a point-in-time, read-only record. It is not a tested recovery procedure.

## Troubleshooting

If the server appears in the server browser but players cannot connect:

1. Verify that the game container is running and healthy.
2. Check the game-server logs.
3. Verify that the shared FRP client is connected to the VPS.
4. Confirm that the FRP client loaded the Arma proxy definitions.
5. Check the VPS firewall for UDP 2001 and 17777.
6. Confirm that the FRP local targets match the actual host/container networking.

A working FRP connection does not by itself prove that the VPS firewall permits incoming game traffic. Likewise, a container healthcheck does not necessarily prove successful external player connectivity.

## Security

- Never commit production `.env` files, passwords, FRP tokens, WireGuard private keys, or generated server configuration containing secrets.
- Keep RCON inaccessible from the public Internet unless explicitly required and protected.
- Review VPS firewall rules and FRP proxy definitions before exposing a service.
- Back up persistent game data and Docker volumes before upgrades or migrations.
- Do not modify the live Portainer stack merely to make it match the repository template.
