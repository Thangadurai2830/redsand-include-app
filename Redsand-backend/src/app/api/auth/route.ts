import { NextResponse } from "next/server";

export async function GET() {
  return NextResponse.json({
    success: true,
    data: {
      description: "Redsand Authentication API",
      endpoints: {
        "POST /api/auth/register":    "Register a new account (email, phone, password, role)",
        "POST /api/auth/login":       "Login with email/phone + password → access & refresh tokens",
        "POST /api/auth/refresh":     "Rotate refresh token → new access & refresh tokens",
        "POST /api/auth/logout":      "Revoke tokens and invalidate session",
        "GET  /api/auth/me":          "Return currently authenticated user profile",
        "GET  /api/auth/google":      "Initiate Google OAuth2 flow",
      },
      tokenInfo: {
        accessToken:  "Bearer token · expires in 15 minutes",
        refreshToken: "HttpOnly cookie · expires in 7 days · rotated on each use",
      },
    },
  });
}
