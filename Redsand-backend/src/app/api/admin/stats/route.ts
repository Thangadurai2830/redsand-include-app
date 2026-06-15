import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { prisma } from "@/lib/prisma";

export async function GET(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  try {
    const [
      usersByRole,
      listingsByStatus,
      listingsByPurpose,
      subscriptionsByPlan,
      recentAuditLogs,
    ] = await Promise.all([
      prisma.user.groupBy({ by: ["role"], _count: { _all: true } }),
      prisma.listing.groupBy({ by: ["status"], _count: { _all: true } }),
      prisma.listing.groupBy({ by: ["purpose"], _count: { _all: true } }),
      prisma.user.groupBy({ by: ["plan"], _count: { _all: true } }),
      prisma.auditLog.findMany({ take: 10, orderBy: { ts: "desc" }, select: { action: true, entityType: true, ts: true } }),
    ]);

    return NextResponse.json({
      success: true,
      data: {
        usersByRole,
        listingsByStatus,
        listingsByPurpose,
        subscriptionsByPlan,
        recentAuditLogs,
      },
    });
  } catch {
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
