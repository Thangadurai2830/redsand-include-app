import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { FurnishingStatus, ListingPurpose, ListingStatus, ListingType, PropertyType } from "@prisma/client";

const ALLOWED_STATUSES = Object.values(ListingStatus);

// GET /api/listings - Public (no auth needed)
export async function GET(req: NextRequest) {
  try {
    const { searchParams } = new URL(req.url);
    const page = Math.max(1, parseInt(searchParams.get("page") || "1"));
    const limit = Math.min(100, Math.max(1, parseInt(searchParams.get("limit") || "20")));
    const skip = (page - 1) * limit;
    const city = searchParams.get("city");
    const purpose = searchParams.get("purpose");
    const type = searchParams.get("type");
    const minPrice = parseInt(searchParams.get("minPrice") || "0");
    const maxPrice = parseInt(searchParams.get("maxPrice") || "999999999");
    const statusParam = searchParams.get("status") || "ACTIVE";

    if (!(ALLOWED_STATUSES as string[]).includes(statusParam)) {
      return NextResponse.json(
        { success: false, error: `Invalid status. Must be one of: ${ALLOWED_STATUSES.join(", ")}` },
        { status: 422 }
      );
    }
    const status = statusParam as ListingStatus;

    const where: Record<string, unknown> = { status };

    if (city) where.city = { contains: city, mode: "insensitive" };
    if (purpose) where.purpose = purpose;
    if (type) where.type = type;

    if (purpose === "SALE") {
      where.price = { gte: minPrice, lte: maxPrice };
    } else if (purpose === "RENT") {
      where.rent = { gte: minPrice, lte: maxPrice };
    }

    const [listings, total] = await Promise.all([
      prisma.listing.findMany({
        where,
        orderBy: { createdAt: "desc" },
        skip,
        take: limit,
      }),
      prisma.listing.count({ where }),
    ]);

    return NextResponse.json({
      success: true,
      data: listings,
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    });
  } catch (error) {
    console.error("Error fetching listings:", error);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}

const CreateListingSchema = z.object({
  purpose: z.nativeEnum(ListingPurpose),
  type: z.nativeEnum(PropertyType),
  listingType: z.nativeEnum(ListingType).optional(),
  bhk: z.number().int().min(0).optional(),
  area: z.number().positive("Area must be a positive number"),
  rent: z.number().min(0).optional(),
  price: z.number().min(0).optional(),
  furnishing: z.nativeEnum(FurnishingStatus).optional(),
  description: z.string().min(10, "Description must be at least 10 characters"),
  amenities: z.array(z.string()).default([]),
  address: z.string().min(3, "Address is required"),
  city: z.string().min(2, "City is required"),
  locality: z.string().min(2, "Locality is required"),
  lat: z.number().min(-90).max(90).optional(),
  lng: z.number().min(-180).max(180).optional(),
  reraId: z.string().optional(),
});

const ALLOWED_ROLES = ["OWNER", "SELLER", "ADMIN", "COMPANY"];

// POST /api/listings - Requires authentication + role check
export async function POST(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (!ALLOWED_ROLES.includes(auth.role)) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners, sellers, or admins can create listings" },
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
      return NextResponse.json(
        { success: false, error: "rent is required for RENT listings" },
        { status: 422 }
      );
    }
    if (data.purpose === ListingPurpose.SALE && !data.price) {
      return NextResponse.json(
        { success: false, error: "price is required for SALE listings" },
        { status: 422 }
      );
    }

    const listing = await prisma.listing.create({
      data: {
        ownerId: auth.userId,
        purpose: data.purpose,
        type: data.type,
        listingType: data.listingType ?? "DIRECT_RESALE",
        bhk: data.bhk ?? 0,
        area: data.area,
        rent: data.rent ?? null,
        price: data.price ?? null,
        furnishing: data.furnishing ?? "UNFURNISHED",
        description: data.description,
        amenities: data.amenities,
        address: data.address,
        city: data.city,
        locality: data.locality,
        lat: data.lat ?? 0,
        lng: data.lng ?? 0,
        reraId: data.reraId ?? null,
        status: "PENDING",
        viewCount: 0,
        isBoosted: false,
        boostExpiresAt: null,
      },
    });

    return NextResponse.json(
      { success: true, message: "Listing created successfully", data: listing },
      { status: 201 }
    );
  } catch (error) {
    console.error("Error creating listing:", error);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
