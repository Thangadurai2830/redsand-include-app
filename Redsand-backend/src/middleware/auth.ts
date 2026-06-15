import { NextRequest, NextResponse } from "next/server";
import { verifyAccessToken, extractBearerToken } from "@/utils/jwt";
import { isTokenBlocked } from "@/lib/redis";

export interface AuthContext {
  userId: string;
  role: string;
  jti: string;
}

export async function requireAuth(req: NextRequest): Promise<AuthContext | NextResponse> {
  const token = extractBearerToken(req.headers.get("authorization"));
  if (!token) {
    return NextResponse.json(
      { success: false, error: "Authorization token required" },
      { status: 401 },
    );
  }

  let payload: ReturnType<typeof verifyAccessToken>;
  try {
    payload = verifyAccessToken(token);
  } catch {
    return NextResponse.json(
      { success: false, error: "Invalid or expired token" },
      { status: 401 },
    );
  }

  if (!payload.sub || !payload.role || !payload.jti) {
    return NextResponse.json({ success: false, error: "Malformed token" }, { status: 401 });
  }

  try {
    const blocked = await isTokenBlocked(payload.jti);
    if (blocked) {
      return NextResponse.json(
        { success: false, error: "Token has been revoked" },
        { status: 401 },
      );
    }
  } catch {
    // Redis unavailable — token revocation cannot be verified; reject request to stay secure
    console.error("[auth] Redis unavailable — rejecting request to enforce token revocation");
    return NextResponse.json(
      { success: false, error: "Service temporarily unavailable" },
      { status: 503 },
    );
  }

  return { userId: payload.sub, role: payload.role, jti: payload.jti };
}

export function isAuthContext(val: AuthContext | NextResponse): val is AuthContext {
  return "userId" in val;
}
