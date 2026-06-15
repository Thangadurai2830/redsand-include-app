import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { prisma } from "@/lib/prisma";

const CRON_SECRET = process.env.CRON_SECRET;

function verifyCronSecret(req: NextRequest): boolean {
  const cronHeader = req.headers.get("x-cron-secret");
  return !!(CRON_SECRET && cronHeader === CRON_SECRET);
}

export async function POST(req: NextRequest) {
  try {
    if (!verifyCronSecret(req)) {
      const auth = await requireAuth(req);
      if (!isAuthContext(auth)) return auth;
      if (auth.role !== "ADMIN") {
        return NextResponse.json(
          { success: false, error: "Unauthorized: valid x-cron-secret or admin token required" },
          { status: 401 }
        );
      }
    }

    const today     = new Date();
    today.setHours(0, 0, 0, 0);
    const tomorrow  = new Date(today.getTime() + 24 * 60 * 60 * 1000);

    const [
      totalUsers,
      totalListings,
      activeListings,
      newLeadsToday,
    ] = await Promise.all([
      prisma.user.count(),
      prisma.listing.count(),
      prisma.listing.count({ where: { status: "ACTIVE" } }),
      prisma.lead.count({ where: { createdAt: { gte: today, lt: tomorrow } } }),
    ]);

    const report = {
      date:           today.toISOString().split("T")[0],
      totalUsers,
      totalListings,
      activeListings,
      newLeadsToday,
      generatedAt:    new Date().toISOString(),
    };

    return NextResponse.json({
      success: true,
      data: { report },
      message: "Generate-reports cron completed successfully",
    });
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
