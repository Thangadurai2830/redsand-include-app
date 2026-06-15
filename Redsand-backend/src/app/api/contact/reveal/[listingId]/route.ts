import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { prisma } from "@/lib/prisma";
import { emitNotification, emitOwnerNewLead } from "@/lib/socket";
import { sendPushNotification } from "@/modules/notifications/service";

export async function POST(
  req: NextRequest,
  { params }: { params: Promise<{ listingId: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const { userId } = auth;

    const { listingId } = await params;

    const listing = await prisma.listing.findUnique({
      where: { id: listingId },
      select: {
        id: true,
        status: true,
        ownerId: true,
        address: true,
        city: true,
        locality: true,
        owner: {
          select: { id: true, name: true, email: true, phone: true },
        },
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
        { success: false, error: "You cannot reveal contact for your own listing" },
        { status: 400 }
      );
    }

    const alreadyRevealed = await prisma.contactEvent.findFirst({
      where: { seekerId: userId, listingId, type: "REVEAL" },
    });

    if (!alreadyRevealed) {
      const existingLead = await prisma.lead.findFirst({
        where: { listingId, buyerId: userId },
        select: { id: true },
      });

      const [, savedNotification, lead] = await prisma.$transaction([
        prisma.contactEvent.create({
          data: { seekerId: userId, listingId, type: "REVEAL" },
        }),
        prisma.notification.create({
          data: {
            userId: listing.ownerId,
            type: "NEW_INTEREST",
            channel: "IN_APP",
            title: "Someone viewed your contact details",
            body: `A user revealed your contact for the listing at ${listing.locality}, ${listing.city}.`,
            payload: { listingId, seekerId: userId },
          },
        }),
        existingLead
          ? prisma.lead.update({
              where: { id: existingLead.id },
              data: { status: "CONTACTED" },
            })
          : prisma.lead.create({
              data: { listingId, buyerId: userId, status: "CONTACTED", score: "WARM" },
            }),
      ]);

      emitNotification(listing.ownerId, {
        id: savedNotification.id,
        userId: savedNotification.userId,
        type: savedNotification.type,
        channel: savedNotification.channel,
        title: savedNotification.title,
        body: savedNotification.body,
        payload: savedNotification.payload,
        readAt: savedNotification.readAt,
        createdAt: savedNotification.createdAt,
      });

      sendPushNotification(
        listing.ownerId,
        savedNotification.title,
        savedNotification.body,
        { listingId, seekerId: userId },
      ).catch((err) => console.error("[contact-reveal] push failed:", err));

      emitOwnerNewLead(listing.ownerId, {
        id: lead.id,
        listingId,
        seekerId: userId,
        status: "CONTACTED",
        score: "WARM",
      });
    }

    return NextResponse.json({
      success: true,
      data: { owner: listing.owner },
      message: "Owner contact revealed successfully",
    });
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
