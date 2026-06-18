import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { Role } from "@prisma/client";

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
  seeker: {
    select: { id: true, name: true, email: true, phone: true },
  },
} as const;

const VALID_STATUSES = ["SCHEDULED", "COMPLETED", "CANCELLED"] as const;

// GET /api/owner/site-visits  ?status=SCHEDULED|COMPLETED|CANCELLED
export async function GET(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
    return NextResponse.json(
      { success: false, error: "Forbidden: only owners can access this resource" },
      { status: 403 }
    );
  }

  try {
    const { searchParams } = new URL(req.url);
    const statusParam = searchParams.get("status");
    const status =
      statusParam && (VALID_STATUSES as readonly string[]).includes(statusParam)
        ? (statusParam as (typeof VALID_STATUSES)[number])
        : null;

    const visits = await prisma.siteVisit.findMany({
      where: {
        listing: { ownerId: auth.userId },
        ...(status ? { status } : {}),
      },
      select: VISIT_SELECT,
      orderBy: { scheduledAt: "asc" },
    });

    return NextResponse.json({ success: true, data: visits });
  } catch (err) {
    console.error("[GET /api/owner/site-visits]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
