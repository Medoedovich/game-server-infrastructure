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

### Persistent SteamCMD installation

SteamCMD is kept in a persistent host directory so that temporary update
containers can reuse its installed files and do not download the SteamCMD
bootstrap updates on every run.

Host directory:

    /home/phil/steamcmd

Container path:

    /home/steam/steamcmd

Prepare this directory once on `ryzen-server`:

    mkdir -p /home/phil/steamcmd

    docker run --rm \
      --network none \
      -v /home/phil/steamcmd:/mnt/steamcmd \
      --entrypoint /bin/bash \
      cm2network/steamcmd:latest \
      -lc 'cp -a /home/steam/steamcmd/. /mnt/steamcmd/'

The copy is made from the SteamCMD directory included in the image. Keep the
host directory mounted at exactly `/home/steam/steamcmd` in subsequent
containers; SteamCMD contains symbolic links that use this absolute path.

The first online launch may download and install SteamCMD self-updates. This
was tested with `steamcmd.sh +quit` on 24 December 2026. A second launch
verified the installation without downloading the same updates again.

### Manual update

The dedicated server uses Steam App ID `3930080` and the `public` branch.
The following procedure was successfully tested on `ryzen-server` on
24 December 2026. It updates the files in place; it does not change the
Docker image or the running Compose definition.

1. Stop the game server and leave it stopped during the update:

       docker stop --timeout 120 nuclear-option

2. Inspect the current app manifest:

       grep -E '"(buildid|TargetBuildID|UpdateResult)"' \
         /home/phil/nuclear-option/server/steamapps/appmanifest_3930080.acf

   The incident that motivated this procedure showed an installed
   `buildid` of `27560913`, a different `TargetBuildID` of `27636054`,
   and `UpdateResult` of `6`. SteamCMD's `content_log.txt` showed
   `Access Denied` while requesting the manifest for depot `3930081`.

3. Preserve the old app manifest by moving it out of SteamCMD's active
   manifest filename. Do not delete it. Use a unique backup name if a
   `.disabled` copy already exists:

       mv /home/phil/nuclear-option/server/steamapps/appmanifest_3930080.acf \
          "/home/phil/nuclear-option/server/steamapps/appmanifest_3930080.acf.disabled.$(date +%Y%m%d-%H%M%S)"

   In the successful recovery, moving the stale manifest aside allowed
   SteamCMD to recreate the app state and update anonymously. No Steam
   account login was required.

4. Run SteamCMD in a temporary container, mounting the existing server
   directory. This is the command that completed successfully:

       docker run --rm -it \
         --network host \
         -v /home/phil/nuclear-option/server:/home/steam/NuclearOptionServer \
         -v /home/phil/steamcmd:/home/steam/steamcmd \
         --entrypoint /home/steam/steamcmd/steamcmd.sh \
         cm2network/steamcmd:latest \
         +force_install_dir /home/steam/NuclearOptionServer \
         +login anonymous \
         +app_update 3930080 -beta public validate \
         +quit

   Wait for the explicit success message:

       Success! App '3930080' fully installed.

   If SteamCMD reports an error, do not start the old server. Inspect
   `/home/phil/nuclear-option/steamcmd/logs/content_log.txt` when that
   log directory is mounted, and diagnose the actual failure before
   proceeding.

5. Verify the installed build and update result:

       grep -E '"(buildid|TargetBuildID|UpdateResult)"' \
         /home/phil/nuclear-option/server/steamapps/appmanifest_3930080.acf

   In the successful 24 December 2026 update, the values were
   `buildid=27636054`, `TargetBuildID=27636054`, and `UpdateResult=0`.

6. Start the server only after SteamCMD succeeds and the manifest confirms
   the target build:

       docker start nuclear-option

   Then inspect startup:

       docker logs --tail 100 nuclear-option
       docker inspect -f 'Status={{.State.Status}} RestartCount={{.RestartCount}}' nuclear-option

   A successful startup was confirmed by
   `Steam Game Server logged on successfully`, `Starting run loop`,
   mission loading, `Waiting for Players before loading next map`,
   and the server appearing in the in-game browser.

**Important:** this is a tested manual recovery procedure for the observed
stale app-manifest / `Access Denied` failure, not a general remedy for every
SteamCMD update error. Do not remove other files under `steamapps`, and do
not overwrite or discard the preserved manifest backup.

### Automatic updates

Automatic or periodic SteamCMD updates are not configured yet. The server's
Docker restart policy only restarts the server process; it does not run
SteamCMD or update the game files. Design and validate an update workflow
separately before enabling it in production.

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
