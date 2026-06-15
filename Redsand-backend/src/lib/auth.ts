import jwt from "jsonwebtoken";
import { NextRequest, NextResponse } from "next/server";

const JWT_SECRET = process.env.JWT_SECRET ?? "change-me-in-production";

export interface JwtPayload {
  sub: string;
  role: string;
}

type AuthOk = { userId: string; role: string; error: null; response: null };
type AuthFail = { userId: null; role: null; error: string; response: NextResponse };

export type AuthResult = AuthOk | AuthFail;

export function isAuthFail(auth: AuthResult): auth is AuthFail {
  return auth.userId === null;
}

export function requireAuth(req: NextRequest): AuthResult {
  const authHeader = req.headers.get("authorization");
  if (!authHeader?.startsWith("Bearer ")) {
    return {
      userId: null,
      role: null,
      error: "Unauthorized",
      response: NextResponse.json({ success: false, error: "Unauthorized" }, { status: 401 }),
    };
  }

  try {
    const payload = jwt.verify(authHeader.slice(7), JWT_SECRET) as JwtPayload;
    if (!payload.sub) {
      return {
        userId: null,
        role: null,
        error: "Unauthorized",
        response: NextResponse.json({ success: false, error: "Unauthorized" }, { status: 401 }),
      };
    }
    return { userId: payload.sub, role: payload.role ?? "USER", error: null, response: null };
  } catch {
    return {
      userId: null,
      role: null,
      error: "Invalid or expired token",
      response: NextResponse.json({ success: false, error: "Invalid or expired token" }, { status: 401 }),
    };
  }
}
