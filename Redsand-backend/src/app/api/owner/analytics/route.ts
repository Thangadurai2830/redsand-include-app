import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { Role } from "@prisma/client";
import { getOwnerAnalytics } from "@/modules/owner/service";

// ── GET /api/owner/analytics ───────────────────────────────────────────────────
export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners can view analytics" },
        { status: 403 }
      );
    }

    const data = await getOwnerAnalytics(auth.userId);
    return NextResponse.json({ success: true, data });
  } catch (err) {
    console.error("[owner/analytics GET]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
