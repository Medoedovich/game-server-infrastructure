# DayZ Dedicated Server

[Русская версия](README.ru.md)

Deployment template for a self-hosted DayZ Dedicated Server.

## Overview

The server runs in Docker using the `cm2network/steamcmd:latest` image.
SteamCMD updates the server files before each server start.

The deployment uses a dedicated WireGuard container for network access
and the existing shared FRP client for public UDP forwarding.

The Compose file is a portable template. It is not a drop-in replacement
for the current Portainer production stack.

## Architecture

- `dayz` runs the DayZ Dedicated Server.
- `wireguard` provides the network namespace used by the game server.
- `dayz` shares the WireGuard network namespace.
- The existing shared FRP client forwards public UDP traffic to the
  WireGuard container's published host ports.
- SteamCMD updates AppID `223350` before the server starts.

## Repository files

| File | Purpose |
| --- | --- |
| `compose.yaml` | Docker Compose deployment template |
| `.env.example` | Environment variable template |
| `config/start.sh` | Update, log archival, and server startup script |
| `frpc.toml.example` | Example FRP proxy definitions |

The actual server configuration (`Nasdara.cfg`), WireGuard credentials,
Steam credentials, and runtime data must remain outside Git.

## Requirements

- Docker Engine
- Docker Compose plugin
- Linux host with `linux/amd64` support
- Steam account usable by SteamCMD
- WireGuard configuration
- Existing shared FRP client and public FRP server

## Configuration

Create a local `.env` file from the example:

```bash
cp .env.example .env
```

Set the Steam account credentials and persistent data directories
in `.env`.

Do not commit `.env`.

Create the local configuration file:

```text
config/Nasdara.cfg
```

The file must contain the DayZ server configuration. It is intentionally
not included in this repository because it contains server-specific
settings and passwords.

The WireGuard configuration directory must contain the configuration
required by the LinuxServer WireGuard image.

## Network ports

| Port | Protocol | Purpose |
| --- | --- | --- |
| `2302` | UDP | DayZ game traffic |
| `27016` | UDP | DayZ query traffic |
| `8766` | UDP | Steam query traffic |
| `51821` | UDP | WireGuard transport, bound to localhost |

The game server uses the WireGuard container's network namespace.
Ports are published by the `wireguard` service.

## FRP configuration

The deployment reuses the existing shared FRP client.

The example proxy definitions are provided in `frpc.toml.example`.
They must be merged into the shared FRP client configuration;
do not deploy a separate FRP client for DayZ.

## Deployment

Review the Compose file and environment variables before deployment.

Validate the configuration:

```bash
docker compose config --quiet
```

Start the services:

```bash
docker compose up -d
```

Check service status:

```bash
docker compose ps
```

The DayZ container runs `config/start.sh`, which:

1. Archives logs from the previous session.
2. Updates the DayZ server files using SteamCMD.
3. Starts `DayZServer` with the configured server settings.

## Persistent data

Keep all runtime data outside Git.

The deployment uses separate directories for:

- DayZ server files
- Mission files
- Server configuration
- Server logs and profiles
- SteamCMD data
- WireGuard configuration

Back up server configuration, mission data, and persistent game data
according to your operational requirements.

## Updating

The startup script runs SteamCMD with AppID `223350` and validates
the installed files before launching the server.

The production environment also has a separate systemd-based update
timer. That host-level automation is not managed by this Compose template.

## Troubleshooting

Inspect service status:

```bash
docker compose ps
```

Inspect logs:

```bash
docker compose logs --tail=100 dayz
docker compose logs --tail=100 wireguard
```

If the server does not start, check:

- SteamCMD authentication and update output.
- The contents and permissions of `Nasdara.cfg`.
- The WireGuard tunnel status.
- FRP proxy status and VPS firewall rules.
- Whether the required UDP ports are reachable.

## Security

- Never commit `.env`, Steam credentials, WireGuard private keys,
  or `Nasdara.cfg`.
- Keep the shared FRP authentication token private.
- Do not expose the WireGuard transport port publicly unless required.
- Restrict access to server administration passwords.
