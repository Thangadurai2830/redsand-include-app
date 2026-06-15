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
import { prisma } from "@/lib/prisma";


const CreateListingSchema = z.object({
  purpose: z.nativeEnum(ListingPurpose),
  type: z.nativeEnum(PropertyType),
  listingType: z.nativeEnum(ListingType).optional(),
  bhk: z.number().int().positive().optional(),
  area: z.number().positive("Area must be positive"),
  rent: z.number().positive().optional(),
  price: z.number().positive().optional(),
  furnishing: z.nativeEnum(FurnishingStatus).optional(),
  description: z.string().min(10),
  amenities: z.array(z.string()).optional(),
  address: z.string().min(5),
  city: z.string().min(2),
  locality: z.string().min(2),
  lat: z.number(),
  lng: z.number(),
  reraId: z.string().optional(),
});

export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const { searchParams } = new URL(req.url);
    const page = Math.max(1, parseInt(searchParams.get("page") ?? "1", 10) || 1);
    const limit = Math.min(100, Math.max(1, parseInt(searchParams.get("limit") ?? "10", 10) || 10));
    const statusParam = searchParams.get("status");
    const status =
      statusParam && Object.values(ListingStatus).includes(statusParam as ListingStatus)
        ? (statusParam as ListingStatus)
        : undefined;

    const where = { ownerId: userId, ...(status ? { status } : {}) };
    const skip = (page - 1) * limit;

    const listings = await prisma.listing.findMany({
      where,
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
    });

    return NextResponse.json({
      success: true,
      data: listings,
    });
  } catch (err) {
    console.error("[seller] GET /api/seller/listings", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function POST(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const body = await req.json();
    const parsed = CreateListingSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const listing = await prisma.listing.create({
      data: {
        ownerId: userId,
        ...parsed.data,
        amenities: parsed.data.amenities ?? [],
        status: ListingStatus.PENDING,
      },
    });

    return NextResponse.json({ success: true, data: listing }, { status: 201 });
  } catch (err) {
    console.error("[seller] POST /api/seller/listings", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
