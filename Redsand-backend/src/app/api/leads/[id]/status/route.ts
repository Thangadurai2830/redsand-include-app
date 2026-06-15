import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { LeadStatus, LeadScore } from "@prisma/client";

const StatusSchema = z.object({
  status: z.nativeEnum(LeadStatus, {
    errorMap: () => ({ message: `status must be one of: ${Object.values(LeadStatus).join(", ")}` }),
  }),
  score: z.nativeEnum(LeadScore, {
    errorMap: () => ({ message: `score must be one of: ${Object.values(LeadScore).join(", ")}` }),
  }).optional(),
});

export async function PUT(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const { userId, role } = auth;

    const { id } = await params;

    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return NextResponse.json(
        { success: false, error: "Invalid JSON body" },
        { status: 400 }
      );
    }

    const parsed = StatusSchema.safeParse(body);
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

    const lead = await prisma.lead.findUnique({
      where: { id },
      select: {
        id: true,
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

    const isOwner    = lead.listing.ownerId === userId;
    const isAssignee = lead.assignedTo === userId;
    const isAdmin    = role === "ADMIN";

    if (!isOwner && !isAssignee && !isAdmin) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only the listing owner, assigned agent, or admin can update this lead" },
        { status: 403 }
      );
    }

    const updated = await prisma.lead.update({
      where: { id },
      data: {
        status: parsed.data.status,
        ...(parsed.data.score !== undefined && { score: parsed.data.score }),
      },
      select: {
        id: true,
        status: true,
        score: true,
        assignedTo: true,
        listingId: true,
        buyerId: true,
        updatedAt: true,
      },
    });

    return NextResponse.json({
      success: true,
      data: updated,
      message: "Lead status updated successfully",
    });
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
