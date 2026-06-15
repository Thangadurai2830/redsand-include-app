import { NextRequest, NextResponse } from "next/server";

// Public routes that do NOT require authentication
const PUBLIC_ROUTES = new Set([
  "/api/auth/login",
  "/api/auth/register",
  "/api/auth/google",
  "/api/auth/refresh",
  "/api/search",
  "/api/search/suggestions",
  "/api/search/map",
  "/api/listings/featured",
  "/api/listings/recommended",
  "/api/health",
  "/api/docs",
]);


export function middleware(req: NextRequest) {
  const { pathname } = req.nextUrl;

  // Resolve the allowed origin:
  //   - In development/test: fall back to "*" when NEXT_PUBLIC_APP_URL is unset.
  //   - In production: NEXT_PUBLIC_APP_URL MUST be set; if missing, we refuse to
  //     emit a wildcard and fall back to a restrictive empty-string origin so
  //     browsers will block cross-origin requests rather than allowing all of them.
  const isProduction = process.env.NODE_ENV === "production";
  const allowedOrigin =
    process.env.NEXT_PUBLIC_APP_URL ?? (isProduction ? "" : "*");

  // CORS preflight
  if (req.method === "OPTIONS") {
    const preflightHeaders: Record<string, string> = {
      "Access-Control-Allow-Origin": allowedOrigin,
      "Access-Control-Allow-Methods": "GET,POST,PUT,PATCH,DELETE,OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type, Authorization, X-Requested-With",
      "Access-Control-Max-Age": "86400",
    };
    if (allowedOrigin !== "*") {
      preflightHeaders["Access-Control-Allow-Credentials"] = "true";
    }
    return new NextResponse(null, { status: 204, headers: preflightHeaders });
  }

  // CORS headers on all API responses
  const response = NextResponse.next();
  response.headers.set("Access-Control-Allow-Origin", allowedOrigin);
  response.headers.set("Access-Control-Allow-Methods", "GET,POST,PUT,PATCH,DELETE,OPTIONS");
  response.headers.set("Access-Control-Allow-Headers", "Content-Type, Authorization");
  // Only allow credentials when a specific origin is set — wildcard + credentials is invalid per spec
  if (allowedOrigin !== "*") {
    response.headers.set("Access-Control-Allow-Credentials", "true");
  }

  // Skip auth check for public routes
  if (PUBLIC_ROUTES.has(pathname)) return response;

  // Check for Bearer token presence only — full JWT verify + role check happens
  // in each route handler via requireAuth(). Middleware runs in the Edge Runtime
  // where jsonwebtoken (Node.js crypto) is unavailable, so we only gate on
  // token presence here and let route handlers enforce expiry and role.
  const authHeader = req.headers.get("authorization");
  if (!authHeader?.startsWith("Bearer ")) {
    // Allow internal cron calls with secret header
    if (pathname.startsWith("/api/internal/cron/")) {
      const cronSecret = req.headers.get("x-cron-secret");
      if (cronSecret && cronSecret === process.env.CRON_SECRET) return response;
    }
    return NextResponse.json(
      { success: false, error: "Authorization token required" },
      { status: 401 },
    );
  }

  return response;
}

export const config = {
  matcher: "/api/:path*",
};
