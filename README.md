# Game Server Infrastructure

Modular infrastructure for self-hosted game servers built with Docker, Docker Compose, WireGuard, FRP, and a public VPS.

The repository contains deployment configurations, reusable infrastructure components, and documentation for the game servers hosted on the home server.

## Architecture

The infrastructure is built around three main components:

- **Public VPS (`che-bu-rek`)** — external entry point, FRP server, and network perimeter.
- **Home Linux server (`ryzen-server`)** — Docker environment, game servers, WireGuard, and shared FRP client.
- **Mac** — development environment for configuration management and Git.

## Game Servers

| Game | Directory | Deployment |
|------|-----------|------------|
| Arma Reforger | [`games/arma-reforger`](games/arma-reforger/) | Production deployment |
| DayZ | [`games/dayz`](games/dayz/) | Production configuration and repository module |
| Battlefield 2 | [`games/battlefield-2`](games/battlefield-2/) | Test environment |
| Nuclear Option | [`games/nuclear-option`](games/nuclear-option/) | Deployed on `ryzen-server` |

Each game has its own directory with deployment configuration and related documentation.

## Repository Structure

```text
.
├── docs/       # Infrastructure and deployment documentation
├── games/      # Individual game server modules
├── infra/      # Shared infrastructure components
└── scripts/    # Maintenance and automation scripts
```

## Design Principles

- Keep each game server isolated in its own module.
- Reuse shared infrastructure components where practical.
- Keep production configurations separate from portable repository templates.
- Do not store runtime data, credentials, or private keys in Git.
- Document deployment requirements and configuration changes.

## Security

Never commit secrets or sensitive runtime configuration, including:

- Steam account credentials.
- FRP authentication tokens.
- WireGuard private keys.
- `.env` files containing real credentials.
- Game server configuration files containing passwords or other secrets.

Use `.env.example` files to document required environment variables without exposing their values.
