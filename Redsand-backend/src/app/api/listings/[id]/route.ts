import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { FurnishingStatus, ListingPurpose, ListingType, PropertyType } from "@prisma/client";
import { emitOwnerAnalyticsRefresh, emitListingViewCount } from "@/lib/socket";

const UpdateListingSchema = z.object({
  purpose: z.nativeEnum(ListingPurpose).optional(),
  type: z.nativeEnum(PropertyType).optional(),
  listingType: z.nativeEnum(ListingType).optional(),
  bhk: z.number().int().min(0).optional(),
  area: z.number().positive().optional(),
  rent: z.number().min(0).optional(),
  price: z.number().min(0).optional(),
  furnishing: z.nativeEnum(FurnishingStatus).optional(),
  description: z.string().min(1).optional(),
  amenities: z.array(z.string()).optional(),
  address: z.string().min(3).optional(),
  city: z.string().min(2).optional(),
  locality: z.string().min(2).optional(),
  lat: z.number().min(-90).max(90).optional(),
  lng: z.number().min(-180).max(180).optional(),
  reraId: z.string().optional(),
});

// GET /api/listings/[id] - Public (no auth needed)
export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const { id } = await params;

    const listing = await prisma.listing.findUnique({
      where: { id },
      include: {
        media: true,
        owner: {
          select: {
            id: true,
            name: true,
            avatar: true,
            // email and phone intentionally omitted — use /api/contact/reveal to get contact info
          },
        },
      },
    });

    if (!listing) {
      return NextResponse.json(
        { success: false, error: "Listing not found" },
        { status: 404 }
      );
    }

    const { viewCount } = await prisma.listing.update({
      where: { id },
      data: { viewCount: { increment: 1 } },
      select: { viewCount: true },
    });

    emitOwnerAnalyticsRefresh(listing.ownerId);
    emitListingViewCount(listing.ownerId, id, viewCount);

    return NextResponse.json({ success: true, data: listing });
  } catch (error) {
    console.error("Error fetching listing:", error);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}

// PUT /api/listings/[id] - Requires authentication + ownership check
export async function PUT(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    const { id } = await params;

    const existingListing = await prisma.listing.findUnique({
      where: { id },
      select: { ownerId: true },
    });

    if (!existingListing) {
      return NextResponse.json(
        { success: false, error: "Listing not found" },
        { status: 404 }
      );
    }

    if (existingListing.ownerId !== auth.userId && auth.role !== "ADMIN") {
      return NextResponse.json(
        { success: false, error: "Forbidden: you do not own this listing" },
        { status: 403 }
      );
    }

    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return NextResponse.json({ success: false, error: "Invalid JSON body" }, { status: 400 });
    }

    const parsed = UpdateListingSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    if (Object.keys(parsed.data).length === 0) {
      return NextResponse.json({ success: false, error: "No fields provided to update" }, { status: 400 });
    }

    const updatedListing = await prisma.listing.update({
      where: { id },
      data: { ...parsed.data, updatedAt: new Date() },
    });

    return NextResponse.json({
      success: true,
      message: "Listing updated successfully",
      data: updatedListing,
    });
  } catch (error) {
    console.error("Error updating listing:", error);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}

// DELETE /api/listings/[id] - Requires authentication + ownership check
export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    const { id } = await params;

    const existingListing = await prisma.listing.findUnique({
      where: { id },
      select: { ownerId: true },
    });

    if (!existingListing) {
      return NextResponse.json(
        { success: false, error: "Listing not found" },
        { status: 404 }
      );
    }

    if (existingListing.ownerId !== auth.userId && auth.role !== "ADMIN") {
      return NextResponse.json(
        { success: false, error: "Forbidden: you do not own this listing" },
        { status: 403 }
      );
    }

    await prisma.listing.delete({ where: { id } });

    return NextResponse.json({ success: true, message: "Listing deleted successfully" });
  } catch (error) {
    console.error("Error deleting listing:", error);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
