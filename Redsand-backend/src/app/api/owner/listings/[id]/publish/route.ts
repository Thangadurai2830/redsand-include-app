import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { Role, ModerationEntityType, ModerationStatus } from "@prisma/client";
import { prisma } from "@/lib/prisma";
import { sendNotification } from "@/modules/notifications/service";

export async function POST(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners can publish listings" },
        { status: 403 }
      );
    }

    const { id: listingId } = await params;

    const listing = await prisma.listing.findUnique({
      where: { id: listingId },
      select: { id: true, ownerId: true, status: true, address: true, city: true, locality: true },
    });

    if (!listing) {
      return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
    }

    if (listing.ownerId !== auth.userId && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: you do not own this listing" },
        { status: 403 }
      );
    }

    if (listing.status === "ACTIVE") {
      return NextResponse.json(
        { success: false, error: "Listing is already active" },
        { status: 409 }
      );
    }

    if (listing.status === "PENDING") {
      return NextResponse.json(
        { success: false, error: "Listing is already submitted for review" },
        { status: 409 }
      );
    }

    // Atomic: set to PENDING + upsert moderation queue entry + audit log
    await prisma.$transaction(async (tx) => {
      await tx.listing.update({
        where: { id: listingId },
        data: { status: "PENDING" },
      });

      // Remove any old rejected/approved queue entry and create a fresh one
      await tx.moderationQueue.deleteMany({
        where: { entityId: listingId, entityType: ModerationEntityType.LISTING },
      });

      await tx.moderationQueue.create({
        data: {
          entityType: ModerationEntityType.LISTING,
          entityId: listingId,
          status: ModerationStatus.PENDING,
        },
      });

      await tx.auditLog.create({
        data: {
          userId: auth.userId,
          action: "LISTING_SUBMITTED",
          entityType: "LISTING",
          entityId: listingId,
          newVal: { status: "PENDING" },
        },
      });
    });

    // Notify all admins about the new submission
    const admins = await prisma.user.findMany({
      where: { role: Role.ADMIN, isActive: true },
      select: { id: true },
    });

    const shortAddress = listing.locality
      ? `${listing.locality}, ${listing.city}`
      : listing.address;

    await Promise.allSettled(
      admins.map((admin) =>
        sendNotification({
          userId: admin.id,
          type: "NEW_PROPERTY",
          title: "New listing submitted for review",
          body: `A property at ${shortAddress} is awaiting moderation.`,
          payload: { listingId, action: "review" },
          channels: ["IN_APP", "PUSH"],
        })
      )
    );

    // Notify owner that their listing is under review
    sendNotification({
      userId: auth.userId,
      type: "LISTING_APPROVED",
      title: "Listing submitted!",
      body: `Your property at ${shortAddress} is under review. We'll notify you once it's approved.`,
      payload: { listingId },
      channels: ["IN_APP"],
    }).catch(() => {});

    return NextResponse.json({
      success: true,
      message: "Listing submitted for review",
      data: { listingId, status: "PENDING" },
    });
  } catch (err) {
    console.error("[owner/listings/:id/publish POST]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
