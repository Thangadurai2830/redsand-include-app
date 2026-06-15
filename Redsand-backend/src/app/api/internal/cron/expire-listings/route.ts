import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { prisma } from "@/lib/prisma";

const CRON_SECRET  = process.env.CRON_SECRET;
const PENDING_DAYS = 30;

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

    const cutoff = new Date();
    cutoff.setDate(cutoff.getDate() - PENDING_DAYS);

    const expiredResult = await prisma.listing.updateMany({
      where: { status: "PENDING", createdAt: { lt: cutoff } },
      data:  { status: "REJECTED" },
    });

    return NextResponse.json({
      success: true,
      data: {
        expiredListings: expiredResult.count,
      },
      message: "Expire-listings cron completed successfully",
    });
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
