# Nuclear Option Dedicated Server

[English](README.md) | [Русский](README.ru.md)

Deployment configuration for the Nuclear Option Dedicated Server on
`ryzen-server`.

## Table of contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Requirements](#requirements)
- [Files](#files)
- [Configuration](#configuration)
- [Network](#network)
- [Deployment](#deployment)
- [Logs and persistent data](#logs-and-persistent-data)
- [Updating](#updating)
- [Troubleshooting](#troubleshooting)
- [Security](#security)

## Overview

The server runs in Docker using the `cm2network/steamcmd:latest` image.
The game files are installed and maintained outside the repository.

The deployment reuses an existing WireGuard container and the shared FRP
client. It does not create a separate FRP client or expose game ports directly
on the home host.

## Architecture

    Home host: ryzen-server
       |
       +-- system-frpc (host network)
       |
       +-- nuclear-wg-test
              |
              +-- WireGuard tunnel
              |
              +-- nuclear-option
                     |
                     +-- Nuclear Option Dedicated Server

The game server shares the network namespace of `nuclear-wg-test`.
The FRP client forwards traffic to the WireGuard container's address on
the `nuclear-wg-net` Docker network.

## Requirements

- Docker Engine and Docker Compose.
- An existing `nuclear-wg-test` WireGuard container.
- The shared `system-frpc` client.
- A configured FRP server on `che-bu-rek`.
- Nuclear Option Dedicated Server files installed using SteamCMD.

## Files

| File | Purpose |
| --- | --- |
| `compose.yaml` | Docker Compose service definition |
| `.env.example` | Deployment-specific host paths and container name |
| `RunServer.sh` | Starts the server and forwards its log to Docker stdout |
| `DedicatedServerConfig.json.example` | Example dedicated server configuration |
| `frpc.toml.example` | FRP proxy definitions |

## Configuration

Copy the environment example and adjust it to the deployment:

    cp .env.example .env

Set:

- `NUCLEAR_WG_CONTAINER` to the name of the existing WireGuard container.
- `NUCLEAR_SERVER_DIR` to the host directory containing the installed server files.

Place `DedicatedServerConfig.json` in the server installation directory.
The example uses the built-in missions `Escalation`, `Terminal Control`,
and `Cold Front`.

The `MissionRotation` entries use the `Key.Name` structure expected by the
dedicated server configuration.

Do not commit `.env` or the production server configuration.

## Network

The server uses the network namespace of the WireGuard container.
The game and query ports are configured in `DedicatedServerConfig.json`:

| Purpose | Protocol | Port |
| --- | --- | --- |
| Game traffic | UDP | 7777 |
| Server query | UDP | 7778 |
| WireGuard transport through FRP | UDP | 51824 |

The FRP client configuration is included in `frpc.toml.example`.
In the current deployment, the game and query proxies target
`172.26.0.2`, the address of `nuclear-wg-test` on `nuclear-wg-net`.

If the Docker network or container address changes, update the FRP proxy
configuration accordingly.

The `nuclear-wg-transport` proxy forwards UDP port `51824` to the local
WireGuard endpoint. It is required by the current tunnel architecture.

Merge these proxy definitions into the existing FRP client configuration.
Do not start a second FRP client for this game server.

The VPS firewall must allow inbound UDP traffic on ports `7777`, `7778`,
and `51824`.

## Deployment

Run Compose from this directory after configuring `.env` and ensuring that
the WireGuard container is running:

    docker compose config
    docker compose up -d
    docker compose logs -f nuclear-option

The Compose service uses `network_mode: container:...`; therefore the
referenced WireGuard container must already exist.

## Logs and persistent data

The server installation directory is mounted from the host.
Game logs are written to its `logs/` directory.

`RunServer.sh` creates a timestamped log file for each server process start
and follows that file so game output is also available through Docker logs.

The server files and logs are not stored in the repository.

## Updating

The server was initially installed using SteamCMD (App ID `3930080`).
A repeatable update procedure has not yet been validated for this deployment.
Verify the update command and restart procedure before documenting or
automating updates.

## Troubleshooting

- **Container fails to start:** check that the WireGuard container exists
  and is running.
- **Compose reports an invalid network namespace:** verify
  `NUCLEAR_WG_CONTAINER` in `.env`.
- **Game server is not reachable:** check the WireGuard tunnel, FRP proxy
  status, VPS firewall, and the configured game/query ports.
- **No game output in Docker logs:** inspect the timestamped files in
  the server installation directory's `logs/` folder.

## Security

- Keep production `.env` and `DedicatedServerConfig.json` out of Git.
- Do not commit server passwords, FRP tokens, or WireGuard private keys.
- Keep the existing FRP and WireGuard configuration in their respective
  infrastructure locations.
