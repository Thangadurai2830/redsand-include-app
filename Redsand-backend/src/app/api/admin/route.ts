import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";

export async function GET(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  const denied = requireRole(auth, "ADMIN");
  if (denied) return denied;

  return NextResponse.json({ success: true, message: "Admin API v1" });
}
