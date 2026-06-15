import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { emitNotification } from "@/lib/socket";

const CreateLeadSchema = z.object({
  listingId: z.string().uuid("listingId must be a valid UUID"),
  message:   z.string().min(1).max(1000).optional(),
});

export async function POST(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const { userId } = auth;

    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return NextResponse.json(
        { success: false, error: "Invalid JSON body" },
        { status: 400 }
      );
    }

    const parsed = CreateLeadSchema.safeParse(body);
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

    const { listingId } = parsed.data;

    const listing = await prisma.listing.findUnique({
      where: { id: listingId },
      select: { id: true, ownerId: true, status: true, city: true, locality: true },
    });

    if (!listing) {
      return NextResponse.json(
        { success: false, error: "Listing not found" },
        { status: 404 }
      );
    }

    if (listing.status !== "ACTIVE") {
      return NextResponse.json(
        { success: false, error: "Listing is not active. Only active listings can receive leads." },
        { status: 400 }
      );
    }

    if (listing.ownerId === userId) {
      return NextResponse.json(
        { success: false, error: "You cannot create a lead on your own listing" },
        { status: 400 }
      );
    }

    const existing = await prisma.lead.findFirst({
      where: { listingId, buyerId: userId },
    });

    if (existing) {
      return NextResponse.json(
        {
          success: false,
          error: "You have already expressed interest in this listing.",
          data: { leadId: existing.id },
        },
        { status: 409 }
      );
    }

    const lead = await prisma.$transaction(async (tx) => {
      const newLead = await tx.lead.create({
        data: {
          listingId,
          buyerId: userId,
          status: "NEW",
          score: "COLD",
        },
        select: {
          id: true,
          listingId: true,
          buyerId: true,
          status: true,
          score: true,
          assignedTo: true,
          createdAt: true,
        },
      });

      await tx.notification.create({
        data: {
          userId: listing.ownerId,
          type: "NEW_INTEREST",
          channel: "IN_APP",
          title: "New lead received",
          body: `A buyer is interested in your listing at ${listing.locality}, ${listing.city}.`,
          payload: { listingId, buyerId: userId, leadId: newLead.id },
        },
      });

      return newLead;
    });

    emitNotification(listing.ownerId, {
      type: "NEW_INTEREST",
      title: "New lead received",
      body: `A buyer is interested in your listing at ${listing.locality}, ${listing.city}.`,
      listingId,
      buyerId: userId,
      leadId: lead.id,
    });

    return NextResponse.json(
      {
        success: true,
        data: lead,
        message: "Lead created successfully",
      },
      { status: 201 }
    );
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
