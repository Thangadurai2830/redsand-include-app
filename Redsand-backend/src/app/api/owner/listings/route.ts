import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { Role, FurnishingStatus, ListingPurpose, ListingStatus, ListingType, PropertyType } from "@prisma/client";
import { createOwnerListing, getOwnerListings } from "@/modules/owner/service";
import { emitNotification } from "@/lib/socket";

// ── Schemas ────────────────────────────────────────────────────────────────────

const QuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(10),
  status: z.nativeEnum(ListingStatus).optional(),
});

const CreateListingSchema = z.object({
  purpose: z.nativeEnum(ListingPurpose),
  type: z.nativeEnum(PropertyType),
  listingType: z.nativeEnum(ListingType).optional(),
  bhk: z.number().int().min(0).optional(),
  area: z.number().positive("Area must be a positive number").optional(),
  rent: z.number().min(0).optional(),
  price: z.number().min(0).optional(),
  furnishing: z.nativeEnum(FurnishingStatus).optional(),
  description: z.string().min(10, "Description must be at least 10 characters"),
  amenities: z.array(z.string()).default([]),
  address: z.string().min(3, "Address is required"),
  city: z.string().min(2, "City is required"),
  locality: z.string().min(2, "Locality is required"),
  lat: z.number().min(-90).max(90),
  lng: z.number().min(-180).max(180),
  reraId: z.string().optional(),
});

// ── GET /api/owner/listings ────────────────────────────────────────────────────
export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners can access this resource" },
        { status: 403 }
      );
    }

    const { searchParams } = new URL(req.url);
    const parsed = QuerySchema.safeParse({
      page: searchParams.get("page") ?? undefined,
      limit: searchParams.get("limit") ?? undefined,
      status: searchParams.get("status") ?? undefined,
    });

    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Invalid query parameters", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const { listings, total, page, limit } = await getOwnerListings(auth.userId, parsed.data);

    return NextResponse.json({
      success: true,
      data: listings,
      pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
    });
  } catch (err) {
    console.error("[owner/listings GET]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// ── POST /api/owner/listings ───────────────────────────────────────────────────
export async function POST(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners can access this resource" },
        { status: 403 }
      );
    }

    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return NextResponse.json({ success: false, error: "Invalid JSON body" }, { status: 400 });
    }

    const parsed = CreateListingSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const data = parsed.data;

    if (data.purpose === ListingPurpose.RENT && !data.rent) {
      return NextResponse.json({ success: false, error: "rent is required for RENT listings" }, { status: 422 });
    }
    if (data.purpose === ListingPurpose.SALE && !data.price) {
      return NextResponse.json({ success: false, error: "price is required for SALE listings" }, { status: 422 });
    }

    const result = await createOwnerListing(auth.userId, data);

    // Notify owner in real-time that their listing was created
    emitNotification(auth.userId, {
      type: "LISTING_CREATED",
      message: "Your listing has been created and is pending review.",
      listingId: result.data.id,
    });

    return NextResponse.json(
      { success: true, data: result.data, message: "Listing created successfully" },
      { status: 201 }
    );
  } catch (err) {
    console.error("[owner/listings POST]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
