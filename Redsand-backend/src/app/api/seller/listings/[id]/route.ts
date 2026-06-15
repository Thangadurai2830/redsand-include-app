import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { z } from "zod";
import {
  FurnishingStatus,
  ListingPurpose,
  ListingStatus,
  ListingType,
  PropertyType,
} from "@prisma/client";
import {
  deleteSellerListing,
  getSellerListing,
  updateSellerListing,
} from "@/modules/seller/service";
import { emitSellerListingUpdate } from "@/lib/socket";


const UpdateListingSchema = z.object({
  purpose: z.nativeEnum(ListingPurpose).optional(),
  type: z.nativeEnum(PropertyType).optional(),
  listingType: z.nativeEnum(ListingType).optional(),
  bhk: z.number().int().positive().optional(),
  area: z.number().positive().optional(),
  rent: z.number().positive().optional(),
  price: z.number().positive().optional(),
  furnishing: z.nativeEnum(FurnishingStatus).optional(),
  description: z.string().min(10).optional(),
  amenities: z.array(z.string()).optional(),
  address: z.string().min(5).optional(),
  city: z.string().min(2).optional(),
  locality: z.string().min(2).optional(),
  lat: z.number().optional(),
  lng: z.number().optional(),
  status: z.nativeEnum(ListingStatus).optional(),
  reraId: z.string().optional(),
});

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const { id } = await params;
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const result = await getSellerListing(userId, id);
    if ("error" in result) {
      if (result.error === "not_found") {
        return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
      }
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    return NextResponse.json({ success: true, data: result.data });
  } catch (err) {
    console.error("[seller] GET /api/seller/listings/[id]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function PATCH(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const { id } = await params;
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const body = await req.json();
    const parsed = UpdateListingSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const result = await updateSellerListing(userId, id, parsed.data);
    if ("error" in result) {
      if (result.error === "not_found") {
        return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
      }
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    emitSellerListingUpdate(userId, result.data as Record<string, unknown>);

    return NextResponse.json({ success: true, data: result.data });
  } catch (err) {
    console.error("[seller] PATCH /api/seller/listings/[id]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const { id } = await params;
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const result = await deleteSellerListing(userId, id);
    if ("error" in result) {
      if (result.error === "not_found") {
        return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
      }
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    return NextResponse.json({ success: true, message: "Listing deleted successfully" });
  } catch (err) {
    console.error("[seller] DELETE /api/seller/listings/[id]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
