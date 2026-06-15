import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";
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
} as const;

const UpdateVisitSchema = z.object({
  status: z.enum(["SCHEDULED", "COMPLETED", "CANCELLED"]),
});

// PUT /api/user/site-visits/:id  body: { status }
export async function PUT(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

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
      select: { seekerId: true, status: true, listing: { select: { ownerId: true } } },
    });
    if (!existing) {
      return NextResponse.json({ success: false, error: "Site visit not found" }, { status: 404 });
    }
    if (existing.seekerId !== auth.userId) {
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

    const ownerId = existing.listing?.ownerId;
    if (ownerId) {
      emitSiteVisitUpdate(
        auth.userId,
        ownerId,
        updated as unknown as Record<string, unknown>
      );
      if (parsed.data.status !== "SCHEDULED") {
        emitNotification(ownerId, {
          type: "SITE_VISIT",
          message: `A site visit has been ${parsed.data.status.toLowerCase()} by the seeker.`,
          visitId: id,
        });
      }
    }

    return NextResponse.json({ success: true, data: updated });
  } catch (err) {
    console.error("[PUT /api/user/site-visits/:id]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// DELETE /api/user/site-visits/:id
export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  try {
    const { id } = await params;

    const visit = await prisma.siteVisit.findUnique({
      where: { id },
      select: { seekerId: true, status: true, listing: { select: { ownerId: true } } },
    });
    if (!visit) {
      return NextResponse.json({ success: false, error: "Site visit not found" }, { status: 404 });
    }
    if (visit.seekerId !== auth.userId) {
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }
    if (visit.status === "COMPLETED") {
      return NextResponse.json(
        { success: false, error: "Cannot cancel a completed visit" },
        { status: 409 }
      );
    }

    await prisma.siteVisit.delete({ where: { id } });

    const ownerId = visit.listing?.ownerId;
    if (ownerId) {
      emitNotification(ownerId, {
        type: "SITE_VISIT",
        message: "A scheduled site visit has been cancelled by the seeker.",
        visitId: id,
      });
    }

    return NextResponse.json({ success: true, message: "Site visit cancelled" });
  } catch (err) {
    console.error("[DELETE /api/user/site-visits/:id]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
