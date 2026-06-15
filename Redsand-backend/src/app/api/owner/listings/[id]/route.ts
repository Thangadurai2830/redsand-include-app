import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { Role, FurnishingStatus, ListingPurpose, ListingStatus, ListingType, PropertyType } from "@prisma/client";
import { deleteOwnerListing, getOwnerListing, updateOwnerListing } from "@/modules/owner/service";
import { emitNotification } from "@/lib/socket";

// ── PATCH schema ───────────────────────────────────────────────────────────────

const UpdateListingSchema = z.object({
  title: z.string().min(3).optional(),
  status: z.nativeEnum(ListingStatus).optional(),
  purpose: z.nativeEnum(ListingPurpose).optional(),
  type: z.nativeEnum(PropertyType).optional(),
  listingType: z.nativeEnum(ListingType).optional(),
  bhk: z.number().int().min(0).optional(),
  area: z.number().positive("Area must be a positive number").optional(),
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

// ── GET /api/owner/listings/{id} ───────────────────────────────────────────────
export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners can access this resource" },
        { status: 403 }
      );
    }

    const { id } = await params;
    const result = await getOwnerListing(auth.userId, id);

    if (result.error === "not_found") {
      return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
    }
    if (result.error === "forbidden") {
      return NextResponse.json(
        { success: false, error: "Forbidden: you do not own this listing" },
        { status: 403 }
      );
    }

    return NextResponse.json({ success: true, data: result.data });
  } catch (err) {
    console.error("[owner/listings/:id GET]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// ── PATCH /api/owner/listings/{id} ────────────────────────────────────────────
export async function PATCH(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners can access this resource" },
        { status: 403 }
      );
    }

    // 1. Parse and validate body first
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

    // 2. Perform update with merged ownership WHERE — eliminates TOCTOU race
    const { id } = await params;
    const result = await updateOwnerListing(auth.userId, id, parsed.data);

    if (result.error === "not_found") {
      return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
    }

    emitNotification(auth.userId, {
      type: "LISTING_UPDATED",
      message: "Your listing has been updated.",
      listingId: id,
    });

    return NextResponse.json({
      success: true,
      data: result.data,
      message: "Listing updated successfully",
    });
  } catch (err) {
    console.error("[owner/listings/:id PATCH]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// ── DELETE /api/owner/listings/{id} ───────────────────────────────────────────
export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners can access this resource" },
        { status: 403 }
      );
    }

    const { id } = await params;
    const result = await deleteOwnerListing(auth.userId, id);

    if (result.error === "not_found") {
      return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
    }
    if (result.error === "forbidden") {
      return NextResponse.json(
        { success: false, error: "Forbidden: you do not own this listing" },
        { status: 403 }
      );
    }

    emitNotification(auth.userId, {
      type: "LISTING_DELETED",
      message: "Your listing has been deleted.",
      listingId: id,
    });

    return NextResponse.json({ success: true, message: "Listing deleted successfully" });
  } catch (err) {
    console.error("[owner/listings/:id DELETE]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
