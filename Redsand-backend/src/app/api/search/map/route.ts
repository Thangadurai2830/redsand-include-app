import { NextRequest, NextResponse } from "next/server";
import { getMapListings } from "@/modules/search/service";
import { searchRateLimit } from "@/middleware/rateLimit";

export async function GET(req: NextRequest) {
  const limited = await searchRateLimit(req);
  if (limited) return limited;

  try {
    const { searchParams } = new URL(req.url);

    const swLat = searchParams.get("swLat");
    const swLng = searchParams.get("swLng");
    const neLat = searchParams.get("neLat");
    const neLng = searchParams.get("neLng");

    if (!swLat || !swLng || !neLat || !neLng) {
      return NextResponse.json(
        {
          success: false,
          error: "Missing coordinates: provide swLat/swLng/neLat/neLng for bounds search",
        },
        { status: 400 },
      );
    }

    const purpose = searchParams.get("purpose") ?? undefined;
    const type = searchParams.get("type") ?? undefined;

    const listings = await getMapListings({
      swLat: parseFloat(swLat),
      swLng: parseFloat(swLng),
      neLat: parseFloat(neLat),
      neLng: parseFloat(neLng),
      purpose,
      type,
    });

    const data = listings.map((l) => ({
      id: l.id,
      address: l.address,
      city: l.city,
      locality: l.locality,
      lat: l.location?.lat ?? null,
      lng: l.location?.lon ?? null,
      price: l.price ?? null,
      rent: l.rent ?? null,
      purpose: l.purpose,
      type: l.type,
      bhk: l.bhk ?? null,
      area: l.area ?? null,
      status: l.status,
    }));

    return NextResponse.json({
      success: true,
      data,
      count: data.length,
    });
  } catch (err) {
    console.error("[search/map GET]", err);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 },
    );
  }
}
