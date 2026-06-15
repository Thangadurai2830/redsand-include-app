import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { emitSiteVisitUpdate } from "@/lib/socket";
import { notifySiteVisitScheduled } from "@/modules/notifications/service";

const VISIT_SELECT = {
  id: true,
  listingId: true,
  seekerId: true,
  scheduledAt: true,
  status: true,
  createdAt: true,
  listing: {
    select: { address: true, city: true, locality: true, type: true, ownerId: true },
  },
} as const;

const VALID_STATUSES = ["SCHEDULED", "COMPLETED", "CANCELLED"] as const;

const CreateVisitSchema = z.object({
  listingId: z.string().uuid("listingId must be a valid UUID"),
  scheduledAt: z.string().datetime("scheduledAt must be an ISO-8601 datetime").refine(
    (v) => new Date(v) > new Date(),
    { message: "scheduledAt must be a future date" }
  ),
});

// GET /api/user/site-visits  ?status=SCHEDULED|COMPLETED|CANCELLED
export async function GET(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  try {
    const { searchParams } = new URL(req.url);
    const statusParam = searchParams.get("status");
    const status =
      statusParam && (VALID_STATUSES as readonly string[]).includes(statusParam)
        ? (statusParam as (typeof VALID_STATUSES)[number])
        : null;

    const visits = await prisma.siteVisit.findMany({
      where: {
        seekerId: auth.userId,
        ...(status ? { status } : {}),
      },
      select: VISIT_SELECT,
      orderBy: { scheduledAt: "asc" },
    });

    return NextResponse.json({ success: true, data: visits });
  } catch (err) {
    console.error("[GET /api/user/site-visits]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// POST /api/user/site-visits  body: { listingId, scheduledAt }
export async function POST(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  try {
    const parsed = CreateVisitSchema.safeParse(await req.json());
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const { listingId, scheduledAt } = parsed.data;
    const scheduledDate = new Date(scheduledAt);

    const [listing, seeker] = await Promise.all([
      prisma.listing.findUnique({
        where: { id: listingId },
        select: { id: true, ownerId: true, address: true, city: true, locality: true },
      }),
      prisma.user.findUnique({
        where: { id: auth.userId },
        select: { name: true },
      }),
    ]);
    if (!listing) {
      return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
    }

    const visit = await prisma.siteVisit.create({
      data: { listingId, seekerId: auth.userId, scheduledAt: scheduledDate },
      select: VISIT_SELECT,
    });

    if (listing.ownerId) {
      const address = [listing.locality, listing.city].filter(Boolean).join(", ") || listing.address;
      emitSiteVisitUpdate(
        auth.userId,
        listing.ownerId,
        visit as unknown as Record<string, unknown>
      );
      notifySiteVisitScheduled(
        listing.ownerId,
        seeker?.name ?? "A buyer",
        scheduledDate,
        address,
      ).catch((err) => console.error("[site-visit] notify failed:", err));
    }

    return NextResponse.json(
      { success: true, data: visit, message: "Site visit scheduled" },
      { status: 201 }
    );
  } catch (err) {
    console.error("[POST /api/user/site-visits]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
