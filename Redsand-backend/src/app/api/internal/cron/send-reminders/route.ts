import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { prisma } from "@/lib/prisma";
import { emitNotification } from "@/lib/socket";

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

    const now     = new Date();
    const in24h   = new Date(now.getTime() + 24 * 60 * 60 * 1000);

    const upcoming = await prisma.siteVisit.findMany({
      where: {
        status:      "SCHEDULED",
        scheduledAt: { gte: now, lte: in24h },
      },
      select: {
        id:          true,
        scheduledAt: true,
        seekerId:    true,
        listing: {
          select: { id: true, address: true, city: true, locality: true },
        },
      },
    });

    if (upcoming.length === 0) {
      return NextResponse.json({
        success: true,
        data: { remindersSent: 0 },
        message: "No upcoming site visits — no reminders sent",
      });
    }

    await prisma.notification.createMany({
      data: upcoming.map((visit) => ({
        userId:  visit.seekerId,
        type:    "SITE_VISIT" as const,
        channel: "IN_APP" as const,
        title:   "Site visit reminder",
        body:    `Your site visit at ${visit.listing.locality}, ${visit.listing.city} is scheduled for ${visit.scheduledAt.toLocaleString()}.`,
        payload: { siteVisitId: visit.id, listingId: visit.listing.id },
      })),
      skipDuplicates: true,
    });

    for (const visit of upcoming) {
      emitNotification(visit.seekerId, {
        type: "SITE_VISIT",
        title: "Site visit reminder",
        body: `Your site visit at ${visit.listing.locality}, ${visit.listing.city} is scheduled for ${visit.scheduledAt.toLocaleString()}.`,
        siteVisitId: visit.id,
        listingId: visit.listing.id,
      });
    }

    return NextResponse.json({
      success: true,
      data: { remindersSent: upcoming.length },
      message: `Send-reminders cron completed — ${upcoming.length} reminder(s) sent`,
    });
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
