import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { prisma } from "@/lib/prisma";

export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const roleCheck = requireRole(auth, "ADMIN");
    if (roleCheck) return roleCheck;

    const [
      totalUsers,
      usersByRole,
      totalListings,
      listingsByStatus,
      activeSubscriptions,
      totalReviews,
      totalLeads,
      leadsByStatus,
      totalContactEvents,
    ] = await Promise.all([
      prisma.user.count(),
      prisma.user.groupBy({ by: ["role"], _count: { id: true } }),
      prisma.listing.count(),
      prisma.listing.groupBy({ by: ["status"], _count: { id: true } }),
      prisma.user.count({ where: { plan: { not: "FREE" } } }),
      prisma.review.count(),
      prisma.lead.count(),
      prisma.lead.groupBy({ by: ["status"], _count: { id: true } }),
      prisma.contactEvent.count(),
    ]);

    const metrics = {
      users: {
        total: totalUsers,
        byRole: Object.fromEntries(
          usersByRole.map((r) => [r.role, r._count.id])
        ),
      },
      listings: {
        total: totalListings,
        byStatus: Object.fromEntries(
          listingsByStatus.map((r) => [r.status, r._count.id])
        ),
      },
      subscriptions: {
        active: activeSubscriptions,
      },
      reviews: {
        total: totalReviews,
      },
      leads: {
        total: totalLeads,
        byStatus: Object.fromEntries(
          leadsByStatus.map((r) => [r.status, r._count.id])
        ),
      },
      contactEvents: {
        total: totalContactEvents,
      },
      generatedAt: new Date().toISOString(),
    };

    return NextResponse.json({
      success: true,
      data: metrics,
      message: "Platform metrics fetched successfully",
    });
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
