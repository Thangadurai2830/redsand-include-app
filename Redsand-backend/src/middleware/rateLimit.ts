import { NextRequest, NextResponse } from "next/server";
import { rateLimitIncr } from "@/lib/redis";

interface RateLimitOptions {
  windowSeconds: number;
  maxRequests: number;
  keyPrefix?: string;
}

export async function rateLimit(
  req: NextRequest,
  opts: RateLimitOptions,
): Promise<NextResponse | null> {
  const { windowSeconds, maxRequests, keyPrefix = "rl" } = opts;

  const ip =
    req.headers.get("x-forwarded-for")?.split(",")[0].trim() ??
    req.headers.get("x-real-ip") ??
    "unknown";

  const key = `${keyPrefix}:${ip}:${req.nextUrl.pathname}`;

  let count: number;
  try {
    count = await rateLimitIncr(key, windowSeconds);
  } catch {
    return null; // Redis unavailable — allow request
  }

  if (count > maxRequests) {
    return NextResponse.json(
      { success: false, error: "Too many requests — please slow down" },
      {
        status: 429,
        headers: {
          "Retry-After": String(windowSeconds),
          "X-RateLimit-Limit": String(maxRequests),
          "X-RateLimit-Remaining": "0",
          "X-RateLimit-Reset": String(Math.floor(Date.now() / 1000) + windowSeconds),
        },
      },
    );
  }

  return null;
}

export const authRateLimit = (req: NextRequest) =>
  rateLimit(req, { windowSeconds: 60, maxRequests: 10, keyPrefix: "rl:auth" });

export const searchRateLimit = (req: NextRequest) =>
  rateLimit(req, { windowSeconds: 60, maxRequests: 60, keyPrefix: "rl:search" });

export const uploadRateLimit = (req: NextRequest) =>
  rateLimit(req, { windowSeconds: 60, maxRequests: 20, keyPrefix: "rl:upload" });

export const generalRateLimit = (req: NextRequest) =>
  rateLimit(req, { windowSeconds: 60, maxRequests: 100, keyPrefix: "rl:general" });

export const maintenanceRateLimit = (req: NextRequest) =>
  rateLimit(req, { windowSeconds: 60, maxRequests: 30, keyPrefix: "rl:maintenance" });

// ─── WebSocket event rate limiter ─────────────────────────────────────────────
// Returns true if the event is rate-limited (caller should drop it silently).
// Uses the same Redis incr/expire helper as HTTP rate limits.

interface WsRateLimitOptions {
  windowSeconds: number;
  maxEvents: number;
}

export async function wsRateLimit(
  userId: string,
  event: string,
  opts: WsRateLimitOptions,
): Promise<boolean> {
  const { windowSeconds, maxEvents } = opts;
  const key = `rl:ws:${userId}:${event}`;
  try {
    const count = await rateLimitIncr(key, windowSeconds);
    return count > maxEvents;
  } catch {
    return false; // Redis unavailable — allow event
  }
}

// Per-event limits applied in socket.ts
export const wsChatLimit = (userId: string) =>
  wsRateLimit(userId, "chat:message", { windowSeconds: 10, maxEvents: 20 });

export const wsLeadLimit = (userId: string) =>
  wsRateLimit(userId, "lead:create", { windowSeconds: 60, maxEvents: 10 });

export const wsListingLimit = (userId: string) =>
  wsRateLimit(userId, "listing:create", { windowSeconds: 60, maxEvents: 5 });
