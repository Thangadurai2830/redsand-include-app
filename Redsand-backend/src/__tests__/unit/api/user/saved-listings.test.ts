/**
 * Unit tests for GET and POST /api/user/saved-listings
 */

import { NextRequest } from "next/server";
import { GET, POST } from "@/app/api/user/saved-listings/route";
import { makeAuthHeader } from "../../../helpers/jwt";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    savedListing: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
    },
    listing: {
      findUnique: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockSavedFindMany = prisma.savedListing.findMany as jest.Mock;
const mockSavedFindUnique = prisma.savedListing.findUnique as jest.Mock;
const mockSavedCreate = prisma.savedListing.create as jest.Mock;
const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;

const mockListing = {
  id: "listing-1",
  ownerId: "owner-1",
  purpose: "RENT",
  type: "APARTMENT",
  listingType: "OWNER",
  bhk: 2,
  area: 1000,
  rent: 15000,
  price: null,
  furnishing: "SEMI_FURNISHED",
  description: "Nice apartment",
  amenities: [],
  address: "123 Main St",
  city: "Mumbai",
  locality: "Bandra",
  lat: 19.0,
  lng: 72.8,
  status: "ACTIVE",
  viewCount: 0,
  reraId: null,
  isBoosted: false,
  boostExpiresAt: null,
  createdAt: new Date("2024-01-01"),
  updatedAt: new Date("2024-01-01"),
};

function buildGetRequest(authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/user/saved-listings", {
    method: "GET",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

function buildPostRequest(body: unknown, authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/user/saved-listings", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    body: JSON.stringify(body),
  });
}

describe("GET /api/user/saved-listings", () => {
  describe("Authentication", () => {
    it("returns 401 when Authorization header is missing", async () => {
      const res = await GET(buildGetRequest());
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Authorization token required" });
    });

    it("returns 401 when JWT is invalid", async () => {
      const res = await GET(buildGetRequest("Bearer bad.jwt"));
      expect(res.status).toBe(401);
    });

    it("returns 401 when JWT signed with wrong secret", async () => {
      const res = await GET(buildGetRequest(makeAuthHeader("user-123", "wrong")));
      expect(res.status).toBe(401);
    });
  });

  describe("Success", () => {
    it("returns 200 with empty array when no saved listings", async () => {
      mockSavedFindMany.mockResolvedValueOnce([]);
      const res = await GET(buildGetRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json).toEqual({ success: true, data: [] });
    });

    it("returns 200 with listings array", async () => {
      mockSavedFindMany.mockResolvedValueOnce([
        { userId: "user-123", listingId: "listing-1", listing: mockListing },
      ]);

      const res = await GET(buildGetRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toHaveLength(1);
      expect(json.data[0]).toMatchObject({ id: "listing-1" });
    });

    it("queries with correct userId", async () => {
      mockSavedFindMany.mockResolvedValueOnce([]);
      await GET(buildGetRequest(makeAuthHeader("user-123")));
      expect(mockSavedFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ where: { userId: "user-123" } })
      );
    });
  });

  describe("Error handling", () => {
    it("returns 500 when prisma throws", async () => {
      mockSavedFindMany.mockRejectedValueOnce(new Error("DB error"));
      const res = await GET(buildGetRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(500);
      expect((await res.json())).toEqual({ success: false, error: "Internal server error" });
    });
  });
});

describe("POST /api/user/saved-listings", () => {
  describe("Authentication", () => {
    it("returns 401 when Authorization header is missing", async () => {
      const res = await POST(buildPostRequest({ listingId: "listing-1" }));
      expect(res.status).toBe(401);
    });

    it("returns 401 when JWT is invalid", async () => {
      const res = await POST(buildPostRequest({ listingId: "listing-1" }, "Bearer bad.jwt"));
      expect(res.status).toBe(401);
    });
  });

  describe("Validation", () => {
    it("returns 422 when listingId is missing", async () => {
      const res = await POST(buildPostRequest({}, makeAuthHeader("user-123")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.error).toBe("listingId is required");
    });

    it("returns 422 when listingId is not a string", async () => {
      const res = await POST(buildPostRequest({ listingId: 123 }, makeAuthHeader("user-123")));
      expect(res.status).toBe(422);
    });
  });

  describe("Not found", () => {
    it("returns 404 when listing does not exist", async () => {
      mockListingFindUnique.mockResolvedValueOnce(null);
      const res = await POST(buildPostRequest({ listingId: "ghost-listing" }, makeAuthHeader("user-123")));
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Listing not found" });
    });
  });

  describe("Conflict", () => {
    it("returns 409 when listing already saved", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ id: "listing-1" });
      mockSavedFindUnique.mockResolvedValueOnce({ userId: "user-123", listingId: "listing-1" });

      const res = await POST(buildPostRequest({ listingId: "listing-1" }, makeAuthHeader("user-123")));
      expect(res.status).toBe(409);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Listing already saved" });
    });
  });

  describe("Success", () => {
    it("returns 201 when listing saved successfully", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ id: "listing-1" });
      mockSavedFindUnique.mockResolvedValueOnce(null);
      mockSavedCreate.mockResolvedValueOnce({ userId: "user-123", listingId: "listing-1" });

      const res = await POST(buildPostRequest({ listingId: "listing-1" }, makeAuthHeader("user-123")));
      expect(res.status).toBe(201);
      const json = await res.json();
      expect(json).toEqual({ success: true, message: "Listing saved" });
    });

    it("creates SavedListing with correct userId and listingId", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ id: "listing-1" });
      mockSavedFindUnique.mockResolvedValueOnce(null);
      mockSavedCreate.mockResolvedValueOnce({});

      await POST(buildPostRequest({ listingId: "listing-1" }, makeAuthHeader("user-123")));

      expect(mockSavedCreate).toHaveBeenCalledWith(
        expect.objectContaining({ data: { userId: "user-123", listingId: "listing-1" } })
      );
    });
  });

  describe("Error handling", () => {
    it("returns 500 when prisma throws", async () => {
      mockListingFindUnique.mockRejectedValueOnce(new Error("DB error"));
      const res = await POST(buildPostRequest({ listingId: "listing-1" }, makeAuthHeader("user-123")));
      expect(res.status).toBe(500);
      expect((await res.json())).toEqual({ success: false, error: "Internal server error" });
    });
  });
});
