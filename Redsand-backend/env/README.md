# Environment Files

| File | Tracked | Purpose |
|------|---------|---------|
| `.env.example` | Yes (git) | Template — all keys, safe placeholder values |
| `.env.development` | No (gitignored) | Local dev values — copy from `.env.example` |
| `.env.production` | No (gitignored) | Production secrets — fill before deploying |

## Setup (first time)

```bash
# Local dev
cp env/.env.example env/.env.development
# Edit env/.env.development with your local values

# Root symlink (so `npm run dev` and prisma pick up .env automatically)
ln -sf env/.env.development .env
```

## Usage with Docker

```bash
# Dev infra (postgres, redis, elasticsearch, mongodb)
docker compose -f docker/docker-compose.dev.yml --env-file env/.env.development up -d

# Production
docker compose -f docker/docker-compose.yml --env-file env/.env.production up -d --build
```

## CI/CD (buildspec.yml / Jenkins)

Secrets are pulled from AWS Parameter Store — no `.env.production` needed in CI.
The `docker build` command uses `docker/Dockerfile` with context set to the backend root.
