import { searchListings, suggestLocalities, mapSearch, SearchParams, indexListing, EsListing } from "@/lib/elasticsearch";
import { cacheGet, cacheSet } from "@/lib/redis";
import { prisma } from "@/lib/prisma";
import { Prisma, ListingStatus, ListingPurpose, PropertyType, FurnishingStatus } from "@prisma/client";

const SEARCH_CACHE_TTL = 300; // 5 minutes

// ─── Postgres fallback search ─────────────────────────────────────────────────

async function searchListingsFallback(params: SearchParams): Promise<Awaited<ReturnType<typeof searchListings>>> {
  const {
    q, city, locality, purpose, type, bhk, furnishing,
    minPrice, maxPrice, minRent, maxRent,
    page = 1, limit = 20, sortBy = "relevance",
  } = params;

  // Normalise type to uppercase so "villa" matches "VILLA"
  const typeUpper = type?.toUpperCase();
  const purposeUpper = purpose?.toUpperCase();

  const where: Prisma.ListingWhereInput = { status: ListingStatus.ACTIVE };

  if (city) where.city = { contains: city, mode: "insensitive" };
  if (locality) where.locality = { contains: locality, mode: "insensitive" };
  if (purposeUpper && Object.values(ListingPurpose).includes(purposeUpper as ListingPurpose)) {
    where.purpose = purposeUpper as ListingPurpose;
  }
  if (typeUpper && Object.values(PropertyType).includes(typeUpper as PropertyType)) {
    where.type = typeUpper as PropertyType;
  }
  if (bhk) where.bhk = bhk;
  if (furnishing) {
    const fUpper = furnishing.toUpperCase();
    if (Object.values(FurnishingStatus).includes(fUpper as FurnishingStatus)) {
      where.furnishing = fUpper as FurnishingStatus;
    }
  }

  if (purposeUpper === "RENT") {
    if (minRent !== undefined || maxRent !== undefined) {
      where.rent = {};
      if (minRent !== undefined) (where.rent as Prisma.FloatFilter).gte = minRent;
      if (maxRent !== undefined) (where.rent as Prisma.FloatFilter).lte = maxRent;
    }
  } else {
    if (minPrice !== undefined || maxPrice !== undefined) {
      where.price = {};
      if (minPrice !== undefined) (where.price as Prisma.FloatFilter).gte = minPrice;
      if (maxPrice !== undefined) (where.price as Prisma.FloatFilter).lte = maxPrice;
    }
  }

  if (q) {
    where.OR = [
      { address: { contains: q, mode: "insensitive" } },
      { locality: { contains: q, mode: "insensitive" } },
      { city: { contains: q, mode: "insensitive" } },
      { description: { contains: q, mode: "insensitive" } },
    ];
  }

  const priceOrderField = purposeUpper === "RENT" ? "rent" : "price";
  const orderBy: Prisma.ListingOrderByWithRelationInput =
    sortBy === "price_asc" ? { [priceOrderField]: "asc" } :
    sortBy === "price_desc" ? { [priceOrderField]: "desc" } :
    sortBy === "boost" ? { isBoosted: "desc" } :
    { createdAt: "desc" };

  const skip = (page - 1) * limit;

  const [rows, total] = await Promise.all([
    prisma.listing.findMany({
      where,
      orderBy,
      skip,
      take: limit,
      include: { media: { select: { filePath: true }, take: 1 } },
    }),
    prisma.listing.count({ where }),
  ]);

  const results: EsListing[] = rows.map((l) => ({
    id: l.id,
    ownerId: l.ownerId,
    purpose: l.purpose,
    type: l.type,
    listingType: l.listingType ?? undefined,
    bhk: l.bhk ?? undefined,
    area: l.area ?? undefined,
    rent: l.rent ?? undefined,
    price: l.price ?? undefined,
    furnishing: l.furnishing ?? undefined,
    description: l.description ?? undefined,
    amenities: (l.amenities as string[]) ?? [],
    address: l.address,
    city: l.city,
    locality: l.locality,
    status: l.status,
    isBoosted: l.isBoosted,
    isVerified: false,
    viewCount: l.viewCount,
    reraId: l.reraId ?? undefined,
    location: l.lat && l.lng ? { lat: l.lat, lon: l.lng } : undefined,
    mediaUrl: (l as any).media?.[0]?.filePath,
    createdAt: l.createdAt.toISOString(),
    updatedAt: l.updatedAt.toISOString(),
  }));

  return { results, total, page, limit, totalPages: Math.ceil(total / limit) };
}

// ─── Main search ──────────────────────────────────────────────────────────────

export async function search(params: SearchParams) {
  const cacheKey = `search:${JSON.stringify(params)}`;
  const cached = await cacheGet<Awaited<ReturnType<typeof searchListings>>>(cacheKey);
  if (cached) return { ...cached, fromCache: true };

  let results: Awaited<ReturnType<typeof searchListings>>;
  try {
    results = await searchListings(params);
  } catch {
    // Elasticsearch unavailable — fall back to Postgres
    results = await searchListingsFallback(params);
  }

  cacheSet(cacheKey, results, SEARCH_CACHE_TTL).catch(() => {});

  return { ...results, fromCache: false };
}

// ─── Suggestions / autocomplete ───────────────────────────────────────────────

export async function getSearchSuggestions(query: string, city?: string): Promise<string[]> {
  const cacheKey = `suggest:${query}:${city ?? ""}`;
  const cached = await cacheGet<string[]>(cacheKey);
  if (cached) return cached;

  const suggestions = await suggestLocalities(query, city);
  cacheSet(cacheKey, suggestions, 60).catch(() => {});
  return suggestions;
}

// ─── Map search ───────────────────────────────────────────────────────────────

export async function getMapListings(params: {
  swLat: number;
  swLng: number;
  neLat: number;
  neLng: number;
  purpose?: string;
  type?: string;
}) {
  return mapSearch(params);
}

// ─── Index a listing into Elasticsearch ──────────────────────────────────────

export async function indexListingById(listingId: string): Promise<void> {
  const listing = await prisma.listing.findUnique({
    where: { id: listingId },
    include: {
      media: { select: { filePath: true }, take: 1 },
      owner: { select: { isVerified: true } },
    },
  });

  if (!listing || listing.status !== "ACTIVE") return;

  const doc: EsListing = {
    id: listing.id,
    ownerId: listing.ownerId,
    purpose: listing.purpose,
    type: listing.type,
    listingType: listing.listingType ?? undefined,
    bhk: listing.bhk ?? undefined,
    area: listing.area ?? undefined,
    rent: listing.rent ?? undefined,
    price: listing.price ?? undefined,
    furnishing: listing.furnishing ?? undefined,
    description: listing.description ?? undefined,
    amenities: (listing.amenities as string[]) ?? [],
    address: listing.address,
    city: listing.city,
    locality: listing.locality,
    status: listing.status,
    isBoosted: listing.isBoosted,
    isVerified: listing.owner?.isVerified ?? false,
    viewCount: listing.viewCount,
    reraId: listing.reraId ?? undefined,
    location:
      listing.lat && listing.lng
        ? { lat: listing.lat, lon: listing.lng }
        : undefined,
    mediaUrl: listing.media[0]?.filePath,
    createdAt: listing.createdAt.toISOString(),
    updatedAt: listing.updatedAt.toISOString(),
  };

  await indexListing(doc);
}

// ─── Bulk re-index (admin utility) ───────────────────────────────────────────

export async function reindexAllListings(): Promise<{ indexed: number; errors: number }> {
  const listings = await prisma.listing.findMany({
    where: { status: "ACTIVE" },
    include: {
      media: { select: { filePath: true }, take: 1 },
      owner: { select: { isVerified: true } },
    },
  });

  let indexed = 0;
  let errors = 0;

  for (const listing of listings) {
    try {
      const doc: EsListing = {
        id: listing.id,
        ownerId: listing.ownerId,
        purpose: listing.purpose,
        type: listing.type,
        listingType: listing.listingType ?? undefined,
        bhk: listing.bhk ?? undefined,
        area: listing.area ?? undefined,
        rent: listing.rent ?? undefined,
        price: listing.price ?? undefined,
        furnishing: listing.furnishing ?? undefined,
        description: listing.description ?? undefined,
        amenities: (listing.amenities as string[]) ?? [],
        address: listing.address,
        city: listing.city,
        locality: listing.locality,
        status: listing.status,
        isBoosted: listing.isBoosted,
        isVerified: listing.owner?.isVerified ?? false,
        viewCount: listing.viewCount,
        reraId: listing.reraId ?? undefined,
        location:
          listing.lat && listing.lng
            ? { lat: listing.lat, lon: listing.lng }
            : undefined,
        mediaUrl: listing.media[0]?.filePath,
        createdAt: listing.createdAt.toISOString(),
        updatedAt: listing.updatedAt.toISOString(),
      };
      await indexListing(doc);
      indexed++;
    } catch {
      errors++;
    }
  }

  return { indexed, errors };
}
