import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";

// GET /api/listings/featured?listing_for=rent|sale
// Public — no auth required. Returns boosted + high-view listings.
export async function GET(req: NextRequest) {
  try {
    const { searchParams } = new URL(req.url);
    const listingFor = searchParams.get("listing_for")?.toUpperCase();
    const limit = Math.min(parseInt(searchParams.get("limit") || "10"), 50);

    const where: Record<string, unknown> = { status: "ACTIVE" };
    if (listingFor === "RENT") where.purpose = "RENT";
    else if (listingFor === "SALE") where.purpose = "SALE";

    const listings = await prisma.listing.findMany({
      where,
      orderBy: [{ isBoosted: "desc" }, { viewCount: "desc" }, { createdAt: "desc" }],
      take: limit,
      include: {
        media: {
          where: { type: "IMAGE" },
          orderBy: { order: "asc" },
          take: 1,
        },
      },
    });

    const data = listings.map((l) => ({
      id: l.id,
      title: l.bhk ? `${l.bhk} BHK ${l.type.charAt(0) + l.type.slice(1).toLowerCase()} in ${l.locality}` : `${l.type.charAt(0) + l.type.slice(1).toLowerCase()} in ${l.locality}`,
      locality: l.locality,
      city: l.city,
      price: l.price ?? l.rent ?? 0,
      type: l.type.toLowerCase(),
      listing_for: l.purpose.toLowerCase(),
      image_url: l.media[0]?.filePath ?? "",
      is_premium: false,
      is_boosted: l.isBoosted,
      bedrooms: l.bhk ?? 0,
      area_sqft: l.area,
      latitude: l.lat,
      longitude: l.lng,
    }));

    return NextResponse.json({ success: true, data });
  } catch (err) {
    console.error("[listings/featured]", err);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
