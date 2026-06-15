import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";

const LISTING_SELECT = {
  id: true,
  ownerId: true,
  purpose: true,
  type: true,
  listingType: true,
  bhk: true,
  area: true,
  rent: true,
  price: true,
  furnishing: true,
  description: true,
  amenities: true,
  address: true,
  city: true,
  locality: true,
  lat: true,
  lng: true,
  status: true,
  viewCount: true,
  reraId: true,
  isBoosted: true,
  boostExpiresAt: true,
  createdAt: true,
  updatedAt: true,
  media: {
    select: { filePath: true, type: true, order: true },
    where: { type: "IMAGE" },
    orderBy: { order: "asc" as const },
    take: 1,
  },
} as const;

type ListingRow = {
  id: string;
  purpose: string;
  type: string;
  bhk: number | null;
  area: number;
  rent: number | null;
  price: number | null;
  description: string;
  amenities: string[];
  city: string;
  locality: string;
  lat: number;
  lng: number;
  isBoosted: boolean;
  media: { filePath: string; type: string; order: number }[];
  [key: string]: unknown;
};

function toFlutterListing(listing: ListingRow, savedAt: Date) {
  const purposeLower = listing.purpose.toLowerCase();
  const listingFor = purposeLower === "rent" ? "rent" : "sale";
  const price = listingFor === "rent"
    ? (listing.rent ?? listing.price ?? 0)
    : (listing.price ?? listing.rent ?? 0);
  const imageUrl = listing.media?.[0]?.filePath ?? "";

  return {
    savedAt,
    id: listing.id,
    title: listing.description.slice(0, 80),
    locality: listing.locality,
    city: listing.city,
    price,
    type: listing.type.toLowerCase(),
    listing_for: listingFor,
    image_url: imageUrl,
    is_premium: false,
    is_boosted: listing.isBoosted,
    bedrooms: listing.bhk ?? 0,
    area_sqft: listing.area,
    latitude: listing.lat,
    longitude: listing.lng,
    amenities: listing.amenities,
  };
}

// GET /api/user/saved-listings
export async function GET(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  try {
    const saved = await prisma.savedListing.findMany({
      where: { userId: auth.userId },
      include: { listing: { select: LISTING_SELECT } },
      orderBy: { createdAt: "desc" },
    });

    return NextResponse.json({
      success: true,
      data: saved.map((s) => toFlutterListing(s.listing as ListingRow, s.createdAt)),
    });
  } catch (err) {
    console.error("[GET /api/user/saved-listings]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// POST /api/user/saved-listings  body: { listingId: string }
export async function POST(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  try {
    const body = await req.json();
    const { listingId } = body ?? {};

    if (!listingId || typeof listingId !== "string") {
      return NextResponse.json({ success: false, error: "listingId is required" }, { status: 422 });
    }

    const listing = await prisma.listing.findUnique({
      where: { id: listingId },
      select: { id: true },
    });
    if (!listing) {
      return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
    }

    const existing = await prisma.savedListing.findUnique({
      where: { userId_listingId: { userId: auth.userId, listingId } },
    });
    if (existing) {
      return NextResponse.json({ success: false, error: "Listing already saved" }, { status: 409 });
    }

    await prisma.savedListing.create({
      data: { userId: auth.userId, listingId },
    });

    return NextResponse.json({ success: true, message: "Listing saved" }, { status: 201 });
  } catch (err) {
    console.error("[POST /api/user/saved-listings]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
