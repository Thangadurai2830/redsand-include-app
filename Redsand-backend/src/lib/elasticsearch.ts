import { Client } from "@elastic/elasticsearch";

const ES_URL = process.env.ELASTICSEARCH_URL ?? "http://localhost:9200";

let _client: Client | null = null;

export function getEsClient(): Client {
  if (!_client) {
    _client = new Client({ node: ES_URL });
  }
  return _client;
}

export const esClient = getEsClient();

export const LISTINGS_INDEX = "redsand_listings";

// ─── Index mapping ────────────────────────────────────────────────────────────

const listingMapping = {
  mappings: {
    properties: {
      id: { type: "keyword" },
      ownerId: { type: "keyword" },
      purpose: { type: "keyword" },
      type: { type: "keyword" },
      listingType: { type: "keyword" },
      bhk: { type: "integer" },
      area: { type: "float" },
      rent: { type: "float" },
      price: { type: "float" },
      furnishing: { type: "keyword" },
      description: { type: "text", analyzer: "standard" },
      amenities: { type: "keyword" },
      address: { type: "text" },
      city: { type: "keyword" },
      locality: {
        type: "text",
        fields: { keyword: { type: "keyword" } },
        analyzer: "standard",
      },
      status: { type: "keyword" },
      isBoosted: { type: "boolean" },
      isVerified: { type: "boolean" },
      viewCount: { type: "integer" },
      reraId: { type: "keyword" },
      location: { type: "geo_point" },
      createdAt: { type: "date" },
      updatedAt: { type: "date" },
      boostExpiresAt: { type: "date" },
      mediaUrl: { type: "keyword" },
    },
  },
  settings: {
    number_of_shards: 1,
    number_of_replicas: 0,
    analysis: {
      analyzer: {
        standard: { type: "standard" },
      },
    },
  },
};

export async function ensureListingsIndex(): Promise<void> {
  try {
    const exists = await esClient.indices.exists({ index: LISTINGS_INDEX });
    if (!exists) {
      await esClient.indices.create({
        index: LISTINGS_INDEX,
        ...listingMapping,
      });
      console.log(`[elasticsearch] index '${LISTINGS_INDEX}' created`);
    }
  } catch (err) {
    console.error("[elasticsearch] ensureListingsIndex error:", err);
  }
}

// ─── Document operations ──────────────────────────────────────────────────────

export interface EsListing {
  id: string;
  ownerId: string;
  purpose: string;
  type: string;
  listingType?: string;
  bhk?: number;
  area?: number;
  rent?: number;
  price?: number;
  furnishing?: string;
  description?: string;
  amenities: string[];
  address: string;
  city: string;
  locality: string;
  status: string;
  isBoosted: boolean;
  isVerified: boolean;
  viewCount: number;
  reraId?: string;
  location?: { lat: number; lon: number };
  mediaUrl?: string;
  createdAt: string;
  updatedAt: string;
}

export async function indexListing(doc: EsListing): Promise<void> {
  await esClient.index({
    index: LISTINGS_INDEX,
    id: doc.id,
    document: doc,
    refresh: true,
  });
}

export async function updateListingInIndex(id: string, partial: Partial<EsListing>): Promise<void> {
  await esClient.update({
    index: LISTINGS_INDEX,
    id,
    doc: partial,
    refresh: true,
  });
}

export async function deleteListingFromIndex(id: string): Promise<void> {
  try {
    await esClient.delete({ index: LISTINGS_INDEX, id, refresh: true });
  } catch {
    // ignore 404 — listing may not have been indexed
  }
}

// ─── Search ───────────────────────────────────────────────────────────────────

export interface SearchParams {
  q?: string;
  city?: string;
  locality?: string;
  purpose?: string;
  type?: string;
  bhk?: number;
  minPrice?: number;
  maxPrice?: number;
  minRent?: number;
  maxRent?: number;
  furnishing?: string;
  lat?: number;
  lng?: number;
  radiusKm?: number;
  page?: number;
  limit?: number;
  sortBy?: "relevance" | "price_asc" | "price_desc" | "newest" | "boost";
}

export async function searchListings(params: SearchParams) {
  const {
    q,
    city,
    locality,
    purpose,
    type,
    bhk,
    minPrice,
    maxPrice,
    minRent,
    maxRent,
    furnishing,
    lat,
    lng,
    radiusKm = 10,
    page = 1,
    limit = 20,
    sortBy = "relevance",
  } = params;

  const must: object[] = [{ term: { status: "ACTIVE" } }];
  const filter: object[] = [];
  const should: object[] = [];

  if (q) {
    must.push({
      multi_match: {
        query: q,
        fields: ["locality^3", "city^2", "address", "description"],
        fuzziness: "AUTO",
      },
    });
  }

  if (city) filter.push({ term: { city } });
  if (locality) {
    filter.push({
      match: { locality: { query: locality, fuzziness: "AUTO" } },
    });
  }
  if (purpose) filter.push({ term: { purpose } });
  if (type) filter.push({ term: { type } });
  if (bhk) filter.push({ term: { bhk } });
  if (furnishing) filter.push({ term: { furnishing } });

  const priceField = purpose === "RENT" ? "rent" : "price";
  const minVal = purpose === "RENT" ? minRent : minPrice;
  const maxVal = purpose === "RENT" ? maxRent : maxPrice;
  if (minVal !== undefined || maxVal !== undefined) {
    const range: Record<string, number> = {};
    if (minVal !== undefined) range.gte = minVal;
    if (maxVal !== undefined) range.lte = maxVal;
    filter.push({ range: { [priceField]: range } });
  }

  if (lat !== undefined && lng !== undefined) {
    filter.push({
      geo_distance: {
        distance: `${radiusKm}km`,
        location: { lat, lon: lng },
      },
    });
  }

  // Boost verified + boosted listings
  should.push(
    { term: { isBoosted: { value: true, boost: 3 } } },
    { term: { isVerified: { value: true, boost: 2 } } },
  );

  const sortClause: object[] = [];
  if (sortBy === "price_asc") sortClause.push({ [priceField]: "asc" });
  else if (sortBy === "price_desc") sortClause.push({ [priceField]: "desc" });
  else if (sortBy === "newest") sortClause.push({ createdAt: "desc" });
  else if (sortBy === "boost") {
    sortClause.push({ isBoosted: "desc" }, { isVerified: "desc" }, { viewCount: "desc" });
  }
  sortClause.push({ _score: { order: "desc" } });

  const from = (page - 1) * limit;

  const response = await esClient.search({
    index: LISTINGS_INDEX,
    from,
    size: limit,
    query: {
      bool: { must, filter, should, minimum_should_match: 0 },
    },
    sort: sortClause as any,
  });

  const hits = response.hits.hits;
  const total =
    typeof response.hits.total === "number"
      ? response.hits.total
      : (response.hits.total?.value ?? 0);

  return {
    results: hits.map((h) => h._source as EsListing),
    total,
    page,
    limit,
    totalPages: Math.ceil(total / limit),
  };
}

export async function suggestLocalities(query: string, city?: string): Promise<string[]> {
  const filter: object[] = [{ term: { status: "ACTIVE" } }];
  if (city) filter.push({ term: { city } });

  const response = await esClient.search({
    index: LISTINGS_INDEX,
    size: 0,
    query: {
      bool: {
        must: [{ match: { locality: { query, fuzziness: "AUTO" } } }],
        filter,
      },
    },
    aggs: {
      localities: {
        terms: { field: "locality.keyword", size: 10 },
      },
    },
  });

  const buckets = (response.aggregations?.localities as any)?.buckets ?? [];
  return buckets.map((b: any) => b.key as string);
}

export async function mapSearch(params: {
  swLat: number;
  swLng: number;
  neLat: number;
  neLng: number;
  purpose?: string;
  type?: string;
}): Promise<EsListing[]> {
  const { swLat, swLng, neLat, neLng, purpose, type } = params;
  const filter: object[] = [
    { term: { status: "ACTIVE" } },
    {
      geo_bounding_box: {
        location: {
          top_left: { lat: neLat, lon: swLng },
          bottom_right: { lat: swLat, lon: neLng },
        },
      },
    },
  ];
  if (purpose) filter.push({ term: { purpose } });
  if (type) filter.push({ term: { type } });

  const response = await esClient.search({
    index: LISTINGS_INDEX,
    size: 200,
    query: { bool: { filter } },
  });

  return response.hits.hits.map((h) => h._source as EsListing);
}
