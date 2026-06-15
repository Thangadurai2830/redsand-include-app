import { NextRequest, NextResponse } from "next/server";
import { search } from "@/modules/search/service";
import { EsListing } from "@/lib/elasticsearch";
import { searchRateLimit } from "@/middleware/rateLimit";

// Maps Flutter's filter param names → ES SearchParams field names
function buildSearchParams(sp: URLSearchParams) {
  const purpose =
    sp.get("purpose") ??
    (sp.get("listing_for") === "buy" ? "SELL" : sp.get("listing_for") ? "RENT" : undefined) ??
    undefined;

  const sortByRaw = sp.get("sortBy") ?? sp.get("sort_by") ?? "relevance";
  const sortByMap: Record<string, string> = {
    newest: "newest",
    price_asc: "price_asc",
    price_desc: "price_desc",
    relevance: "relevance",
    boost: "boost",
  };

  return {
    q: sp.get("q") ?? undefined,
    city: sp.get("city") ?? undefined,
    locality: sp.get("locality") ?? undefined,
    purpose,
    type: sp.get("type") ?? sp.get("property_type") ?? undefined,
    bhk: sp.get("bhk") ? parseInt(sp.get("bhk")!) : undefined,
    minRent: sp.get("minRent") ? parseFloat(sp.get("minRent")!) : undefined,
    maxRent: sp.get("maxRent") ? parseFloat(sp.get("maxRent")!) : undefined,
    minPrice:
      sp.get("minPrice") != null
        ? parseFloat(sp.get("minPrice")!)
        : sp.get("budget_min") != null
          ? parseFloat(sp.get("budget_min")!)
          : undefined,
    maxPrice:
      sp.get("maxPrice") != null
        ? parseFloat(sp.get("maxPrice")!)
        : sp.get("budget_max") != null
          ? parseFloat(sp.get("budget_max")!)
          : undefined,
    furnishing: sp.get("furnishing") ?? undefined,
    lat: sp.get("lat") ? parseFloat(sp.get("lat")!) : undefined,
    lng: sp.get("lng") ? parseFloat(sp.get("lng")!) : undefined,
    radiusKm: sp.get("radiusKm") ? parseFloat(sp.get("radiusKm")!) : undefined,
    page: sp.get("page") ? parseInt(sp.get("page")!) : 1,
    limit: Math.min(parseInt(sp.get("limit") ?? "20"), 50),
    sortBy: (sortByMap[sortByRaw] ?? "relevance") as any,
  };
}

// Normalizes an ES document into the shape Flutter's ListingModel.fromJson expects
function toListingResponse(doc: EsListing) {
  return {
    id: doc.id,
    title: doc.address,
    locality: doc.locality,
    city: doc.city,
    price: doc.purpose === "RENT" ? (doc.rent ?? 0) : (doc.price ?? 0),
    type: (doc.type ?? "APARTMENT").toLowerCase(),
    listing_for: doc.purpose === "SELL" ? "buy" : "rent",
    image_url: doc.mediaUrl ?? "",
    is_premium: false,
    is_boosted: doc.isBoosted,
    bedrooms: doc.bhk ?? 0,
    area_sqft: doc.area ?? 0,
    latitude: doc.location?.lat ?? null,
    longitude: doc.location?.lon ?? null,
    amenities: doc.amenities ?? [],
  };
}

export async function GET(req: NextRequest) {
  const limited = await searchRateLimit(req);
  if (limited) return limited;

  try {
    const { searchParams } = new URL(req.url);
    const params = buildSearchParams(searchParams);
    const result = await search(params);

    return NextResponse.json({
      success: true,
      results: result.results.map(toListingResponse),
      total: result.total,
      page: result.page,
      limit: result.limit,
      totalPages: result.totalPages,
      fromCache: result.fromCache,
    });
  } catch (err) {
    console.error("[search GET]", err);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 },
    );
  }
}
