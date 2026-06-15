import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { prisma } from "@/lib/prisma";
import { ListingStatus } from "@prisma/client";

const VALID_STATUSES = Object.values(ListingStatus);

export async function GET(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { searchParams } = new URL(req.url);
  const pageRaw = parseInt(searchParams.get("page") ?? "1");
  const limitRaw = parseInt(searchParams.get("limit") ?? "20");
  const page = Number.isNaN(pageRaw) ? 1 : Math.max(1, pageRaw);
  const limit = Number.isNaN(limitRaw) ? 20 : Math.min(100, Math.max(1, limitRaw));
  const skip = (page - 1) * limit;

  const statusRaw = searchParams.get("status") ?? undefined;
  const cityRaw = searchParams.get("city")?.trim() ?? undefined;

  if (statusRaw && !VALID_STATUSES.includes(statusRaw as ListingStatus)) {
    return NextResponse.json(
      { success: false, error: `Invalid status. Must be one of: ${VALID_STATUSES.join(", ")}` },
      { status: 422 }
    );
  }

  const status = statusRaw as ListingStatus | undefined;
  const city = cityRaw && cityRaw.length > 0 ? cityRaw : undefined;

  const where = {
    ...(status ? { status } : {}),
    ...(city ? { city } : {}),
  };

  const [listings, total] = await Promise.all([
    prisma.listing.findMany({
      where,
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
      include: {
        owner: { select: { id: true, name: true, email: true } },
        _count: { select: { media: true, siteVisits: true } },
      },
    }),
    prisma.listing.count({ where }),
  ]);

  return NextResponse.json({
    success: true,
    data: listings,
    meta: { page, limit, total, totalPages: Math.ceil(total / limit) },
  });
}
