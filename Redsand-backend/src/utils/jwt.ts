import jwt from "jsonwebtoken";
import { v4 as uuidv4 } from "uuid";

if (!process.env.JWT_SECRET || !process.env.JWT_REFRESH_SECRET) {
  throw new Error("JWT_SECRET and JWT_REFRESH_SECRET environment variables are required");
}

const JWT_SECRET = process.env.JWT_SECRET;
const JWT_REFRESH_SECRET = process.env.JWT_REFRESH_SECRET;
const ACCESS_TTL = process.env.JWT_EXPIRES_IN ?? "15m";
const REFRESH_TTL = process.env.JWT_REFRESH_EXPIRES_IN ?? "7d";

export interface TokenPayload {
  sub: string;
  role: string;
  jti: string;
}

export function signAccessToken(userId: string, role: string): { token: string; jti: string } {
  const jti = uuidv4();
  const token = jwt.sign(
    { sub: userId, role, jti },
    JWT_SECRET,
    { expiresIn: ACCESS_TTL } as jwt.SignOptions,
  );
  return { token, jti };
}

export function signRefreshToken(userId: string, role: string): { token: string; jti: string } {
  const jti = uuidv4();
  const token = jwt.sign(
    { sub: userId, role, jti },
    JWT_REFRESH_SECRET,
    { expiresIn: REFRESH_TTL } as jwt.SignOptions,
  );
  return { token, jti };
}

export function verifyAccessToken(token: string): TokenPayload {
  return jwt.verify(token, JWT_SECRET) as TokenPayload;
}

export function verifyRefreshToken(token: string): TokenPayload {
  return jwt.verify(token, JWT_REFRESH_SECRET) as TokenPayload;
}

export function decodeToken(token: string): TokenPayload | null {
  try {
    return jwt.decode(token) as TokenPayload;
  } catch {
    return null;
  }
}

export function getRefreshTtlSeconds(): number {
  return 7 * 24 * 60 * 60;
}

export function getAccessTtlSeconds(): number {
  return 15 * 60; // 15 minutes
}

export function extractBearerToken(authHeader: string | null | undefined): string | null {
  if (!authHeader?.startsWith("Bearer ")) return null;
  return authHeader.slice(7);
}
