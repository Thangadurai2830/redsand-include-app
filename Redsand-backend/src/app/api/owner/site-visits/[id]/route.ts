import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { Role } from "@prisma/client";
import { emitNotification, emitSiteVisitUpdate } from "@/lib/socket";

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

const UpdateVisitSchema = z.object({
  status: z.enum(["SCHEDULED", "COMPLETED", "CANCELLED"]),
});

// PATCH /api/owner/site-visits/:id  body: { status }
export async function PATCH(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
    return NextResponse.json(
      { success: false, error: "Forbidden: only owners can update site visits" },
      { status: 403 }
    );
  }

  try {
    const { id } = await params;

    const parsed = UpdateVisitSchema.safeParse(await req.json());
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const existing = await prisma.siteVisit.findUnique({
      where: { id },
      select: {
        seekerId: true,
        status: true,
        listing: { select: { ownerId: true } },
      },
    });
    if (!existing) {
      return NextResponse.json({ success: false, error: "Site visit not found" }, { status: 404 });
    }
    if (existing.listing?.ownerId !== auth.userId && auth.role !== Role.ADMIN) {
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }
    if (existing.status === "COMPLETED" || existing.status === "CANCELLED") {
      return NextResponse.json(
        { success: false, error: `Cannot update a ${existing.status.toLowerCase()} visit` },
        { status: 409 }
      );
    }

    const updated = await prisma.siteVisit.update({
      where: { id },
      data: { status: parsed.data.status },
      select: VISIT_SELECT,
    });

    emitSiteVisitUpdate(
      existing.seekerId,
      auth.userId,
      updated as unknown as Record<string, unknown>
    );

    if (parsed.data.status !== "SCHEDULED") {
      emitNotification(existing.seekerId, {
        type: "SITE_VISIT",
        message: `Your site visit has been ${parsed.data.status.toLowerCase()} by the owner.`,
        visitId: id,
      });
    }

    return NextResponse.json({ success: true, data: updated });
  } catch (err) {
    console.error("[PATCH /api/owner/site-visits/:id]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
