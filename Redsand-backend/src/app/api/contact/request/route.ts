import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { z } from "zod";
import { prisma } from "@/lib/prisma";

const RequestSchema = z.object({
  listingId: z.string().uuid("listingId must be a valid UUID"),
  message: z.string().min(1).max(1000).optional(),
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

    const parsed = RequestSchema.safeParse(body);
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

    const { listingId, message } = parsed.data;

    const listing = await prisma.listing.findUnique({
      where: { id: listingId },
      select: {
        id: true,
        status: true,
        ownerId: true,
        locality: true,
        city: true,
      },
    });

    if (!listing) {
      return NextResponse.json(
        { success: false, error: "Listing not found" },
        { status: 404 }
      );
    }

    if (listing.status !== "ACTIVE") {
      return NextResponse.json(
        { success: false, error: "Listing is not active" },
        { status: 400 }
      );
    }

    if (listing.ownerId === userId) {
      return NextResponse.json(
        { success: false, error: "You cannot send an enquiry for your own listing" },
        { status: 400 }
      );
    }

    const [event] = await prisma.$transaction([
      prisma.contactEvent.create({
        data: { seekerId: userId, listingId, type: "REQUEST" },
      }),
      prisma.notification.create({
        data: {
          userId: listing.ownerId,
          type: "NEW_INTEREST",
          channel: "IN_APP",
          title: "New enquiry received",
          body: message
            ? `New enquiry for your listing at ${listing.locality}, ${listing.city}: "${message}"`
            : `You have a new enquiry for your listing at ${listing.locality}, ${listing.city}.`,
          payload: { listingId, seekerId: userId, message: message ?? null },
        },
      }),
    ]);

    return NextResponse.json(
      {
        success: true,
        data: { eventId: event.id },
        message: "Enquiry sent successfully",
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
