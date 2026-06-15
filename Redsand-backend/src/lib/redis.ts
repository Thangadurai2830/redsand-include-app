import Redis from "ioredis";

const REDIS_URL = process.env.REDIS_URL ?? "redis://localhost:6379";

let _client: Redis | null = null;

export function getRedis(): Redis {
  if (!_client) {
    _client = new Redis(REDIS_URL, {
      maxRetriesPerRequest: 3,
      enableReadyCheck: true,
      lazyConnect: true,
    });

    _client.on("error", (err) => {
      console.error("[redis] connection error:", err.message);
    });

    _client.on("connect", () => {
      console.log("[redis] connected");
    });
  }
  return _client;
}

export const redis = getRedis();

// ─── Token blocklist (logout / rotation) ──────────────────────────────────────

export async function blockToken(jti: string, ttlSeconds: number): Promise<void> {
  await redis.set(`blocklist:${jti}`, "1", "EX", ttlSeconds);
}

export async function isTokenBlocked(jti: string): Promise<boolean> {
  const val = await redis.get(`blocklist:${jti}`);
  return val === "1";
}

// ─── Refresh token store ───────────────────────────────────────────────────────
// Each JTI is stored as an individual key (with TTL for auto-expiry) AND tracked
// in a per-user Set so logout can revoke all sessions in O(1) without KEYS scan.

const SESSION_SET_TTL_BUFFER = 60; // seconds of extra margin on the set key

export async function storeRefreshToken(
  userId: string,
  jti: string,
  ttlSeconds: number,
): Promise<void> {
  const sessionKey = `user_sessions:${userId}`;
  const tokenKey = `refresh:${userId}:${jti}`;
  await Promise.all([
    redis.set(tokenKey, "1", "EX", ttlSeconds),
    // SADD + keep the set alive slightly longer than the longest possible token
    redis.sadd(sessionKey, jti),
    redis.expire(sessionKey, ttlSeconds + SESSION_SET_TTL_BUFFER),
  ]);
}

export async function verifyRefreshToken(userId: string, jti: string): Promise<boolean> {
  const val = await redis.get(`refresh:${userId}:${jti}`);
  return val === "1";
}

export async function revokeRefreshToken(userId: string, jti: string): Promise<void> {
  const sessionKey = `user_sessions:${userId}`;
  await Promise.all([
    redis.del(`refresh:${userId}:${jti}`),
    redis.srem(sessionKey, jti),
  ]);
}

export async function revokeAllUserTokens(userId: string): Promise<void> {
  // O(1) DEL on the session set + O(M) DEL on individual token keys where M is
  // the number of active sessions for this user — no keyspace scan needed.
  const sessionKey = `user_sessions:${userId}`;
  const jtis = await redis.smembers(sessionKey);
  const tokenKeys = jtis.map((jti) => `refresh:${userId}:${jti}`);
  await Promise.all([
    tokenKeys.length > 0 ? redis.del(...tokenKeys) : Promise.resolve(),
    redis.del(sessionKey),
  ]);
}

// ─── Generic cache helpers ─────────────────────────────────────────────────────

export async function cacheGet<T>(key: string): Promise<T | null> {
  const raw = await redis.get(key);
  if (!raw) return null;
  try {
    return JSON.parse(raw) as T;
  } catch {
    return null;
  }
}

export async function cacheSet(key: string, value: unknown, ttlSeconds: number): Promise<void> {
  await redis.set(key, JSON.stringify(value), "EX", ttlSeconds);
}

export async function cacheDel(key: string): Promise<void> {
  await redis.del(key);
}

export async function cacheDelPattern(pattern: string): Promise<void> {
  // Use SCAN cursor loop instead of KEYS to avoid blocking the Redis event loop
  // on large keyspaces. SCAN is O(N) in total but yields in small increments.
  let cursor = "0";
  const batch: string[] = [];
  do {
    const [nextCursor, keys] = await redis.scan(cursor, "MATCH", pattern, "COUNT", 100);
    cursor = nextCursor;
    batch.push(...keys);
  } while (cursor !== "0");

  if (batch.length > 0) {
    // DEL accepts multiple keys; chunk to avoid exceeding command size limits
    const CHUNK = 500;
    for (let i = 0; i < batch.length; i += CHUNK) {
      await redis.del(...batch.slice(i, i + CHUNK));
    }
  }
}

// ─── Rate-limit counter ────────────────────────────────────────────────────────

export async function rateLimitIncr(key: string, windowSeconds: number): Promise<number> {
  const count = await redis.incr(key);
  if (count === 1) await redis.expire(key, windowSeconds);
  return count;
}

// ─── Pub/Sub helpers ──────────────────────────────────────────────────────────

export function createSubscriber(): Redis {
  return new Redis(REDIS_URL);
}

export function createPublisher(): Redis {
  return new Redis(REDIS_URL);
}
