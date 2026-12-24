# Catkin auth Docker image

The Catkin container image is a **Python-only authentication service** (Quart + Uvicorn on port 5000). It does not include Caddy. In the included `docker-compose.yml`, Caddy runs as a **sibling service** that proxies to `auth:5000` and applies `forward_auth`.

## Features

- **Lockfile-based installs**: Dependencies come from `poetry.lock` via `poetry export` at build time
- **PostgreSQL wait**: Entrypoint waits for the database before starting Uvicorn
- **Health check**: `GET /health` on port 5000
- **Python 3.14** slim base image

## Pre-built images

Images are published to GitHub Container Registry:

```bash
docker pull ghcr.io/agritheory/catkin:latest
docker pull ghcr.io/agritheory/catkin:main
docker pull ghcr.io/agritheory/catkin:v1.0.0
```

## Quick start (standalone auth)

```bash
docker run -p 5000:5000 \
  -e DATABASE_URL="postgresql://user:pass@your-db-host:5432/catkin_auth" \
  -e JWT_SECRET="your-secure-jwt-secret" \
  -e FERNET_KEY="your-fernet-key" \
  ghcr.io/agritheory/catkin:latest
```

Health: `curl http://localhost:5000/health`

## Full stack with Caddy (recommended for demos)

```bash
touch .env   # FERNET_KEY, JWT_SECRET, ADMIN_* , optional OAuth vars
docker compose up -d
```

- Auth API (direct): http://localhost:5000
- Login via Caddy: http://localhost:8000/auth/login
- Caddy image: `caddy:2.11.9-alpine` (see `docker-compose.yml`)
- Caddyfile: `caddy/configs/Caddyfile`

## Environment variables

| Variable | Description | Default |
|----------|-------------|---------|
| `DATABASE_URL` | PostgreSQL connection string (required) | None |
| `JWT_SECRET` | Secret key for JWT token generation | insecure dev default if unset |
| `FERNET_KEY` | Key for password/OAuth secret encryption | None |
| `DEFAULT_REDIRECT` | Default redirect after login | `/` |
| `CATKIN_PORT` | Port Uvicorn listens on inside the container | `5000` |
| `CATKIN_UVICORN_OPTS` | Extra Uvicorn CLI flags when using the default command | None |

## Helper script

`./run.sh` builds and runs the **auth image only** on a host port (default 5000). Use `docker compose` when you need Caddy and the demo apps.

## Building locally

```bash
docker build -t catkin-auth:latest .
```

## Troubleshooting

### Database connection

When not using Compose, set `DATABASE_URL` to a hostname the container can resolve (not `db` unless that host exists on the network).

The entrypoint runs `wait-for-it.sh` against the host and port parsed from `DATABASE_URL` before starting Uvicorn.

### Development reload in Compose

The `auth` service overrides the container command with `uvicorn ... --reload` and mounts `./catkin` for live code edits. The entrypoint still validates `DATABASE_URL` and waits for Postgres, then `exec`s that command.