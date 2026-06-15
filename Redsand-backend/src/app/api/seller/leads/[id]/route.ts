import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { z } from "zod";
import { LeadStatus } from "@prisma/client";
import { getSellerLead } from "@/modules/seller/service";
import { prisma } from "@/lib/prisma";


const UpdateLeadSchema = z.object({
  status: z.nativeEnum(LeadStatus).optional(),
  assignedTo: z.string().optional(),
});

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const { id: leadId } = await params;
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const result = await getSellerLead(userId, leadId);
    if ("error" in result) {
      return NextResponse.json({ success: false, error: "Lead not found or access denied" }, { status: 404 });
    }

    return NextResponse.json({ success: true, data: result.data });
  } catch (err) {
    console.error("[seller] GET /api/seller/leads/[id]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function PATCH(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const { id: leadId } = await params;
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const body = await req.json();
    const parsed = UpdateLeadSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    // Verify ownership via lead → listing → ownerId
    const lead = await prisma.lead.findUnique({
      where: { id: leadId },
      select: { listing: { select: { ownerId: true } } },
    });
    if (!lead) {
      return NextResponse.json({ success: false, error: "Lead not found" }, { status: 404 });
    }
    if (lead.listing.ownerId !== userId) {
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    const updated = await prisma.lead.update({
      where: { id: leadId },
      data: parsed.data,
      select: { id: true, status: true, assignedTo: true, updatedAt: true },
    });

    return NextResponse.json({ success: true, data: updated });
  } catch (err) {
    console.error("[seller] PATCH /api/seller/leads/[id]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const { id: leadId } = await params;
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const lead = await prisma.lead.findUnique({
      where: { id: leadId },
      select: { listing: { select: { ownerId: true } } },
    });
    if (!lead) {
      return NextResponse.json({ success: false, error: "Lead not found" }, { status: 404 });
    }
    if (lead.listing.ownerId !== userId) {
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    await prisma.lead.delete({ where: { id: leadId } });

    return NextResponse.json({ success: true, message: "Lead deleted successfully" });
  } catch (err) {
    console.error("[seller] DELETE /api/seller/leads/[id]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
