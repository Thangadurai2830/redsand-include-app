import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { z } from "zod";
import { prisma } from "@/lib/prisma";

const AssignSchema = z.object({
  leadId:  z.string().uuid("leadId must be a valid UUID"),
  agentId: z.string().uuid("agentId must be a valid UUID"),
});

export async function POST(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const { userId, role } = auth;

    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return NextResponse.json(
        { success: false, error: "Invalid JSON body" },
        { status: 400 }
      );
    }

    const parsed = AssignSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        {
          success: false,
          error: "Validation failed",
          details: parsed.error.flatten().fieldErrors,
        },
        { status: 422 }
      );
    }

    const { leadId, agentId: assignedTo } = parsed.data;

    const lead = await prisma.lead.findUnique({
      where: { id: leadId },
      select: {
        id: true,
        status: true,
        assignedTo: true,
        listing: { select: { ownerId: true } },
      },
    });

    if (!lead) {
      return NextResponse.json(
        { success: false, error: "Lead not found" },
        { status: 404 }
      );
    }

    const isOwner = lead.listing.ownerId === userId;
    const isAdmin = role === "ADMIN";
    if (!isOwner && !isAdmin) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only the listing owner or admin can assign this lead" },
        { status: 403 }
      );
    }

    const assignee = await prisma.user.findUnique({
      where: { id: assignedTo },
      select: { id: true, name: true, role: true, isActive: true },
    });

    if (!assignee) {
      return NextResponse.json(
        { success: false, error: "Assignee user not found" },
        { status: 404 }
      );
    }

    if (!assignee.isActive) {
      return NextResponse.json(
        { success: false, error: "Assignee account is inactive" },
        { status: 400 }
      );
    }

    const updated = await prisma.lead.update({
      where: { id: leadId },
      data: { assignedTo },
      select: {
        id: true,
        status: true,
        score: true,
        assignedTo: true,
        listingId: true,
        updatedAt: true,
        assignee: { select: { id: true, name: true, email: true } },
      },
    });

    return NextResponse.json({
      success: true,
      data: updated,
      message: `Lead assigned to ${assignee.name} successfully`,
    });
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
