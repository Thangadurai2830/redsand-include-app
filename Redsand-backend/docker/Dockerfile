FROM node:20-alpine AS base

# ─── deps stage ────────────────────────────────────────────────────────────────
FROM base AS deps
RUN apk add --no-cache libc6-compat openssl
WORKDIR /app

COPY package.json package-lock.json* ./
RUN PUPPETEER_SKIP_DOWNLOAD=1 npm install --legacy-peer-deps

# ─── builder stage ─────────────────────────────────────────────────────────────
FROM base AS builder
WORKDIR /app

COPY --from=deps /app/node_modules ./node_modules
COPY . .

# Generate Prisma client before building
RUN npx prisma generate

ENV NEXT_TELEMETRY_DISABLED=1
ENV NODE_ENV=production

# Build Next.js (produces .next/standalone)
RUN npm run build

# Compile the custom server (server.ts → server.js) using the server tsconfig.
# This is required because standalone mode replaces Next's default server.js
# with our custom one that boots Socket.io.
RUN npx tsc --project tsconfig.server.json

# ─── runner stage ──────────────────────────────────────────────────────────────
FROM base AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1

RUN apk add --no-cache curl openssl

RUN addgroup --system --gid 1001 nodejs
RUN adduser  --system --uid 1001 nextjs

# Public assets
RUN mkdir -p ./public
COPY --from=builder /app/public ./public

# Next.js standalone bundle
RUN mkdir .next && chown nextjs:nodejs .next
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static     ./.next/static

# Prisma schema + migrations (migrate deploy runs at container startup)
COPY --from=builder --chown=nextjs:nodejs /app/prisma ./prisma

# node_modules — needed for prisma CLI and native deps not bundled by standalone
COPY --from=deps --chown=nextjs:nodejs /app/node_modules ./node_modules

# Compiled custom server (overwrites the Next.js stub server.js in standalone)
COPY --from=builder --chown=nextjs:nodejs /app/.server-dist/server.js ./server.js

# Entrypoint
COPY --chown=nextjs:nodejs entrypoint.sh ./entrypoint.sh
RUN chmod +x ./entrypoint.sh

USER nextjs

EXPOSE 3000

ENV PORT=3000
ENV HOSTNAME="0.0.0.0"

HEALTHCHECK --interval=30s --timeout=10s --start-period=90s --retries=5 \
  CMD curl -fs http://localhost:3000/api/health || exit 1

ENTRYPOINT ["./entrypoint.sh"]
