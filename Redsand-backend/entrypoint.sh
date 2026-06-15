#!/bin/sh
set -e

# ── Validate critical env vars are present ────────────────────────────────────
check_required() {
  for var in \
    DATABASE_URL \
    REDIS_URL \
    JWT_SECRET \
    JWT_REFRESH_SECRET; do
    eval val=\$$var
    if [ -z "$val" ]; then
      echo "[entrypoint] ERROR: required env var $var is not set"
      exit 1
    fi
  done
}

# ── Wait for Postgres to accept connections ───────────────────────────────────
wait_for_postgres() {
  echo "[entrypoint] Waiting for PostgreSQL..."
  MAX=30
  COUNT=0
  until npx prisma db execute --stdin <<< "SELECT 1" > /dev/null 2>&1; do
    COUNT=$((COUNT + 1))
    if [ "$COUNT" -ge "$MAX" ]; then
      echo "[entrypoint] ERROR: PostgreSQL not ready after ${MAX} attempts"
      exit 1
    fi
    echo "[entrypoint] PostgreSQL not ready — retrying ($COUNT/$MAX)..."
    sleep 2
  done
  echo "[entrypoint] PostgreSQL ready."
}

# ── Run Prisma migrations ─────────────────────────────────────────────────────
run_migrations() {
  echo "[entrypoint] Running Prisma migrations..."
  npx prisma migrate deploy
  echo "[entrypoint] Migrations complete."
}

# ─────────────────────────────────────────────────────────────────────────────
check_required
wait_for_postgres
run_migrations

echo "[entrypoint] Starting Redsand server (NODE_ENV=${NODE_ENV})..."
exec node server.js
