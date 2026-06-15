# Redsand — Production Deployment Guide

Two paths are supported:
- **VPS** (recommended for early production): Docker Compose on a single Linux server
- **Kubernetes**: Kustomize overlays for multi-node clusters

---

## Prerequisites

| Tool | Version |
|------|---------|
| Docker + Docker Compose | Docker ≥ 24, Compose ≥ 2.20 |
| Node.js (CI only) | 20 LTS |
| kubectl + kustomize (K8s only) | kubectl ≥ 1.29, kustomize ≥ 5 |

---

## Option A — VPS with Docker Compose

### 1. Provision the server

Minimum specs: **4 vCPU / 8 GB RAM / 80 GB SSD** (Ubuntu 22.04 LTS).

```bash
# Install Docker
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
newgrp docker
```

### 2. Clone the repo and set env vars

```bash
git clone https://github.com/your-org/redsand-app.git /opt/redsand
cd /opt/redsand/Redsand-backend

cp .env.example .env
nano .env          # fill in every value — see the section below
```

### 3. Required env var checklist

Generate secrets before filling .env:

```bash
# JWT secrets
openssl rand -hex 64   # paste into JWT_SECRET
openssl rand -hex 64   # paste into JWT_REFRESH_SECRET

# Cron secret
openssl rand -hex 32   # paste into CRON_SECRET

# Redis password (optional but recommended)
openssl rand -hex 16   # paste into REDIS_PASSWORD
```

Mandatory vars that must NOT be empty in production:

```
DATABASE_URL / POSTGRES_PASSWORD
REDIS_URL
JWT_SECRET
JWT_REFRESH_SECRET
CRON_SECRET
ALLOWED_ORIGINS          # e.g. https://app.redsand.in
SMTP_USER / SMTP_PASS
TWILIO_ACCOUNT_SID / TWILIO_AUTH_TOKEN / TWILIO_PHONE_NUMBER
FIREBASE_PROJECT_ID / FIREBASE_PRIVATE_KEY / FIREBASE_CLIENT_EMAIL
RAZORPAY_KEY_ID / RAZORPAY_KEY_SECRET / RAZORPAY_WEBHOOK_SECRET
STRIPE_SECRET_KEY / STRIPE_WEBHOOK_SECRET
AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY / AWS_S3_BUCKET
```

### 4. Build and start

```bash
docker compose up -d --build

# Tail logs
docker compose logs -f app

# Check health
curl http://localhost:3000/api/health
```

Migrations run automatically inside the container on every startup via `entrypoint.sh`.

### 5. Nginx reverse proxy (HTTPS)

Install Nginx and Certbot on the host:

```bash
sudo apt install -y nginx certbot python3-certbot-nginx

# Obtain certificate
sudo certbot --nginx -d api.redsand.in

# Nginx config: /etc/nginx/sites-available/redsand
server {
    listen 443 ssl;
    server_name api.redsand.in;

    client_max_body_size 50m;
    proxy_read_timeout   120s;

    # WebSocket support for Socket.io
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;

    location / {
        proxy_pass http://127.0.0.1:3000;
    }
}
```

```bash
sudo nginx -t && sudo systemctl reload nginx
```

### 6. Set up cron jobs (server-side)

The `/api/internal/cron/*` endpoints are protected by `CRON_SECRET`. Add these to the host crontab:

```bash
crontab -e
```

```cron
# Site visit reminders — 8 AM IST (2:30 AM UTC)
30 2 * * * curl -sf -X POST https://api.redsand.in/api/internal/cron/send-reminders \
  -H "x-cron-secret: YOUR_CRON_SECRET" > /dev/null

# Expire stale listings — midnight UTC
0 0 * * * curl -sf -X POST https://api.redsand.in/api/internal/cron/expire-listings \
  -H "x-cron-secret: YOUR_CRON_SECRET" > /dev/null

# Daily report — 1 AM UTC
0 1 * * * curl -sf -X POST https://api.redsand.in/api/internal/cron/generate-reports \
  -H "x-cron-secret: YOUR_CRON_SECRET" > /dev/null

# Plan expiry check — 9 AM IST (3:30 AM UTC)
30 3 * * * curl -sf -X POST https://api.redsand.in/api/internal/cron/check-plan-expiry \
  -H "x-cron-secret: YOUR_CRON_SECRET" > /dev/null
```

### 7. Zero-downtime updates

```bash
cd /opt/redsand/Redsand-backend
git pull
docker compose up -d --build app
```

Docker Compose replaces the container; Nginx keeps accepting traffic during rebuild.

---

## Option B — Kubernetes (k8s/)

### 1. Fill in secrets

```bash
./k8s/deploy.sh secrets
# Paste output into k8s/base/secret.yaml
```

### 2. Build & push image

```bash
REGISTRY=ghcr.io/your-org/redsand-app ./k8s/deploy.sh build
```

### 3. Deploy

```bash
# Development cluster
./k8s/deploy.sh apply dev

# Production cluster
./k8s/deploy.sh apply prod
```

### 4. TLS (cert-manager)

```bash
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/latest/download/cert-manager.yaml

# After cert-manager is ready, uncomment the tls block in k8s/base/ingress.yaml
```

---

## CI/CD (GitHub Actions)

| Workflow | Trigger | What it does |
|----------|---------|--------------|
| `.github/workflows/ci.yml` | PR / push to main or develop | Lint, unit tests, Docker build check |
| `.github/workflows/deploy.yml` | Push to main / manual dispatch | Build + push image to GHCR, `kubectl apply`, wait for rollout |

### Required GitHub secrets

Set these under **Settings → Secrets → Actions**:

| Secret | Description |
|--------|-------------|
| `KUBECONFIG` | Base64-encoded kubeconfig for the target cluster |

The Docker image is pushed to GHCR using the built-in `GITHUB_TOKEN` — no extra secret needed.

---

## Health & monitoring

- Health endpoint: `GET /api/health`
- Metrics: `GET /api/metrics` (admin token required)
- Container logs: `docker compose logs -f app`
- Postgres backup: `docker exec redsand_postgres pg_dump -U postgres redsand | gzip > backup_$(date +%Y%m%d).sql.gz`

---

## Troubleshooting

| Problem | Fix |
|---------|-----|
| Container exits immediately | `docker compose logs app` — check for missing required env vars |
| `ECONNREFUSED` to Postgres | Check `POSTGRES_PASSWORD` matches between app and postgres service |
| Prisma migration fails | Run `docker compose run --rm app npx prisma migrate status` |
| Socket.io connections failing | Ensure Nginx has `Upgrade` / `Connection` headers set |
| Elasticsearch yellow/red health | Check disk space; ES needs ≥ 15% free disk |
