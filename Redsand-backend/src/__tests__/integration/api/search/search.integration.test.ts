/**
 * Integration tests for Search API:
 *   GET /api/search             — full-text property search (Elasticsearch)
 *   GET /api/search/map         — map bounds search (Elasticsearch)
 *   GET /api/search/suggestions — autocomplete suggestions (Elasticsearch)
 */

import { NextRequest } from "next/server";

// ── Mocks (Jest hoists these above imports) ───────────────────────────────────
// Mock the service layer only — routes call service, not ES directly.

jest.mock("@/modules/search/service", () => ({
  search: jest.fn(),
  getMapListings: jest.fn(),
  getSearchSuggestions: jest.fn(),
  indexListingById: jest.fn(),
  reindexAllListings: jest.fn(),
}));

// ── Route imports ─────────────────────────────────────────────────────────────

import { GET as mainSearch } from "@/app/api/search/route";
import { GET as mapSearch } from "@/app/api/search/map/route";
import { GET as getSuggestions } from "@/app/api/search/suggestions/route";

import {
  search as serviceSearch,
  getMapListings as serviceMapSearch,
  getSearchSuggestions as serviceGetSuggestions,
} from "@/modules/search/service";

// ── Typed mock aliases ────────────────────────────────────────────────────────

const mockServiceSearch = serviceSearch as jest.Mock;
const mockServiceMapSearch = serviceMapSearch as jest.Mock;
const mockServiceGetSuggestions = serviceGetSuggestions as jest.Mock;

// ── Shared test data ──────────────────────────────────────────────────────────

const mockEsDoc = {
  id: "listing-001",
  ownerId: "owner-001",
  address: "123 MG Road",
  city: "Bangalore",
  locality: "MG Road",
  location: { lat: 12.9716, lon: 77.5946 },
  price: 5000000,
  rent: null,
  purpose: "SELL",
  type: "APARTMENT",
  bhk: 2,
  area: 1200,
  status: "ACTIVE",
  isBoosted: false,
  isVerified: true,
  viewCount: 10,
  amenities: ["parking", "gym"],
  mediaUrl: "https://cdn.example.com/img.jpg",
  createdAt: "2025-01-01T00:00:00.000Z",
  updatedAt: "2025-01-01T00:00:00.000Z",
};

const mockSearchResult = {
  results: [mockEsDoc],
  total: 1,
  page: 1,
  limit: 20,
  totalPages: 1,
  fromCache: false,
};

// ── Request builder ───────────────────────────────────────────────────────────

function req(url: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, { method: "GET" });
}

// ── Tests ─────────────────────────────────────────────────────────────────────

describe("Search API Integration", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  // ── 1. Main Search ──────────────────────────────────────────────────────────

  describe("GET /api/search", () => {
    it("returns normalized listing results", async () => {
      mockServiceSearch.mockResolvedValueOnce(mockSearchResult);

      const res = await mainSearch(req("/api/search?q=MG+Road&city=Bangalore"));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.results).toHaveLength(1);

      const listing = body.results[0];
      expect(listing.id).toBe("listing-001");
      expect(listing.listing_for).toBe("buy");
      expect(listing.is_boosted).toBe(false);
      expect(listing.bedrooms).toBe(2);
      expect(listing.area_sqft).toBe(1200);
      expect(listing.price).toBe(5000000);
      expect(listing.image_url).toBe("https://cdn.example.com/img.jpg");
      expect(listing.latitude).toBe(12.9716);
      expect(listing.longitude).toBe(77.5946);
    });

    it("maps Flutter listing_for=rent → purpose=RENT for rent listings", async () => {
      const rentDoc = { ...mockEsDoc, purpose: "RENT", rent: 25000, price: null };
      mockServiceSearch.mockResolvedValueOnce({ ...mockSearchResult, results: [rentDoc] });

      const res = await mainSearch(req("/api/search?listing_for=rent"));
      const body = await res.json();

      expect(res.status).toBe(200);
      const listing = body.results[0];
      expect(listing.listing_for).toBe("rent");
      expect(listing.price).toBe(25000);
    });

    it("maps Flutter listing_for=buy → purpose=SELL", async () => {
      mockServiceSearch.mockResolvedValueOnce(mockSearchResult);

      const res = await mainSearch(req("/api/search?listing_for=buy"));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(mockServiceSearch).toHaveBeenCalledWith(
        expect.objectContaining({ purpose: "SELL" }),
      );
    });

    it("maps Flutter budget_min/budget_max to minPrice/maxPrice", async () => {
      mockServiceSearch.mockResolvedValueOnce(mockSearchResult);

      await mainSearch(req("/api/search?budget_min=1000000&budget_max=5000000"));

      expect(mockServiceSearch).toHaveBeenCalledWith(
        expect.objectContaining({ minPrice: 1000000, maxPrice: 5000000 }),
      );
    });

    it("maps Flutter property_type to type", async () => {
      mockServiceSearch.mockResolvedValueOnce(mockSearchResult);

      await mainSearch(req("/api/search?property_type=APARTMENT"));

      expect(mockServiceSearch).toHaveBeenCalledWith(
        expect.objectContaining({ type: "APARTMENT" }),
      );
    });

    it("returns pagination metadata", async () => {
      mockServiceSearch.mockResolvedValueOnce({
        ...mockSearchResult,
        total: 50,
        page: 2,
        limit: 10,
        totalPages: 5,
      });

      const res = await mainSearch(req("/api/search?page=2&limit=10"));
      const body = await res.json();

      expect(body.total).toBe(50);
      expect(body.page).toBe(2);
      expect(body.totalPages).toBe(5);
    });

    it("returns 500 on search service error", async () => {
      mockServiceSearch.mockRejectedValueOnce(new Error("Service down"));

      const res = await mainSearch(req("/api/search?q=test"));
      expect(res.status).toBe(500);
      const body = await res.json();
      expect(body.success).toBe(false);
    });
  });

  // ── 2. Map Search ───────────────────────────────────────────────────────────

  describe("GET /api/search/map", () => {
    it("returns listings within map bounds", async () => {
      mockServiceMapSearch.mockResolvedValueOnce([mockEsDoc]);

      const res = await mapSearch(
        req("/api/search/map?swLat=12.9&swLng=77.5&neLat=13.0&neLng=77.6"),
      );
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data).toHaveLength(1);
      expect(body.data[0].id).toBe("listing-001");
      expect(body.count).toBe(1);
      expect(mockServiceMapSearch).toHaveBeenCalledWith(
        expect.objectContaining({
          swLat: 12.9,
          swLng: 77.5,
          neLat: 13.0,
          neLng: 77.6,
        }),
      );
    });

    it("filters by purpose when provided", async () => {
      mockServiceMapSearch.mockResolvedValueOnce([mockEsDoc]);

      await mapSearch(
        req("/api/search/map?swLat=12.9&swLng=77.5&neLat=13.0&neLng=77.6&purpose=RENT"),
      );

      expect(mockServiceMapSearch).toHaveBeenCalledWith(
        expect.objectContaining({ purpose: "RENT" }),
      );
    });

    it("filters by property type when provided", async () => {
      mockServiceMapSearch.mockResolvedValueOnce([mockEsDoc]);

      await mapSearch(
        req("/api/search/map?swLat=12.9&swLng=77.5&neLat=13.0&neLng=77.6&type=APARTMENT"),
      );

      expect(mockServiceMapSearch).toHaveBeenCalledWith(
        expect.objectContaining({ type: "APARTMENT" }),
      );
    });

    it("returns empty array when no listings match bounds", async () => {
      mockServiceMapSearch.mockResolvedValueOnce([]);

      const res = await mapSearch(
        req("/api/search/map?swLat=0&swLng=0&neLat=1&neLng=1"),
      );
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data).toHaveLength(0);
      expect(body.count).toBe(0);
    });

    it("returns 400 when bounds coordinates are missing", async () => {
      const res = await mapSearch(req("/api/search/map"));
      const body = await res.json();

      expect(res.status).toBe(400);
      expect(body.success).toBe(false);
      expect(body.error).toContain("coordinates");
    });

    it("returns 500 on Elasticsearch error", async () => {
      mockServiceMapSearch.mockRejectedValueOnce(new Error("ES error"));

      const res = await mapSearch(
        req("/api/search/map?swLat=12.9&swLng=77.5&neLat=13.0&neLng=77.6"),
      );
      expect(res.status).toBe(500);
      const body = await res.json();
      expect(body.success).toBe(false);
    });
  });

  // ── 3. Suggestions ──────────────────────────────────────────────────────────

  describe("GET /api/search/suggestions", () => {
    it("returns suggestions as {id, text, type} objects", async () => {
      mockServiceGetSuggestions.mockResolvedValueOnce(["MG Road", "Indiranagar"]);

      const res = await getSuggestions(req("/api/search/suggestions?q=MG"));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data).toHaveLength(2);
      expect(body.data[0]).toMatchObject({ text: "MG Road", type: "locality" });
      expect(body.data[1]).toMatchObject({ text: "Indiranagar", type: "locality" });
    });

    it("filters by city when provided", async () => {
      mockServiceGetSuggestions.mockResolvedValueOnce(["Koramangala"]);

      await getSuggestions(req("/api/search/suggestions?q=Koram&city=Bangalore"));

      expect(mockServiceGetSuggestions).toHaveBeenCalledWith("Koram", "Bangalore");
    });

    it("returns empty array when query is missing", async () => {
      const res = await getSuggestions(req("/api/search/suggestions"));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data).toHaveLength(0);
      expect(mockServiceGetSuggestions).not.toHaveBeenCalled();
    });

    it("returns empty array when ES returns nothing", async () => {
      mockServiceGetSuggestions.mockResolvedValueOnce([]);

      const res = await getSuggestions(req("/api/search/suggestions?q=xyz"));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data).toHaveLength(0);
    });

    it("returns 500 on Elasticsearch error", async () => {
      mockServiceGetSuggestions.mockRejectedValueOnce(new Error("ES error"));

      const res = await getSuggestions(req("/api/search/suggestions?q=MG"));
      expect(res.status).toBe(500);
    });
  });
});
