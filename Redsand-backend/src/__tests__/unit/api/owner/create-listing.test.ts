/**
 * Unit tests for POST /api/owner/listings
 */

import { NextRequest } from "next/server";
import { POST } from "@/app/api/owner/listings/route";
import { mockOwner } from "../../../helpers/mockOwner";
import { mockListing } from "../../../helpers/mockListing";
import { makeAuthHeader } from "../../../helpers/jwt";

jest.mock("../../../helpers/jwt", () => {
  const jwt = require("jsonwebtoken");
  return {
    makeAuthHeader: (sub: string, role = "USER") =>
      `Bearer ${jwt.sign({ sub, role, jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`,
    TEST_JWT_SECRET: "test-secret",
  };
});

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: {
      create: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockCreate = prisma.listing.create as jest.Mock;

function buildRequest(body: unknown, authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/owner/listings", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    body: JSON.stringify(body),
  });
}

describe("POST /api/owner/listings", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("Authentication", () => {
    it("returns 401 when no authorization header", async () => {
      const res = await POST(buildRequest({}));
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Authorization token required");
    });

    it("returns 401 when invalid token", async () => {
      const res = await POST(buildRequest({}, "Bearer invalid"));
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid or expired token");
    });

    it("returns 403 when user is not owner or admin", async () => {
      const res = await POST(buildRequest({}, makeAuthHeader("user-123", "USER")));
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: only owners can access this resource");
    });
  });

  describe("Validation", () => {
    it("returns 400 for invalid JSON", async () => {
      const req = new NextRequest("http://localhost/api/owner/listings", {
        method: "POST",
        headers: { authorization: makeAuthHeader(mockOwner.id, "OWNER") },
        body: "invalid json",
      });
      const res = await POST(req);
      expect(res.status).toBe(400);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid JSON body");
    });

    it("returns 422 for missing required fields", async () => {
      const res = await POST(buildRequest({}, makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Validation failed");
      expect(json.details).toBeDefined();
    });

    it("returns 422 for invalid purpose", async () => {
      const res = await POST(buildRequest({
        purpose: "INVALID",
        type: "APARTMENT",
        area: 1200,
        description: "Test description",
        address: "123 Main St",
        city: "Mumbai",
        locality: "Andheri",
        lat: 19.0760,
        lng: 72.8777,
      }, makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Validation failed");
    });

    it("returns 422 for description too short", async () => {
      const res = await POST(buildRequest({
        purpose: "RENT",
        type: "APARTMENT",
        area: 1200,
        description: "Short",
        address: "123 Main St",
        city: "Mumbai",
        locality: "Andheri",
        lat: 19.0760,
        lng: 72.8777,
      }, makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Validation failed");
    });

    it("returns 422 for RENT listing without rent", async () => {
      const res = await POST(buildRequest({
        purpose: "RENT",
        type: "APARTMENT",
        area: 1200,
        description: "Beautiful apartment for rent",
        address: "123 Main St",
        city: "Mumbai",
        locality: "Andheri",
        lat: 19.0760,
        lng: 72.8777,
      }, makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("rent is required for RENT listings");
    });

    it("returns 422 for SALE listing without price", async () => {
      const res = await POST(buildRequest({
        purpose: "SALE",
        type: "APARTMENT",
        area: 1200,
        description: "Beautiful apartment for sale",
        address: "123 Main St",
        city: "Mumbai",
        locality: "Andheri",
        lat: 19.0760,
        lng: 72.8777,
      }, makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("price is required for SALE listings");
    });
  });

  describe("Success Cases", () => {
    it("creates RENT listing successfully", async () => {
      const newListing = { ...mockListing, id: "new-listing-id" };
      mockCreate.mockResolvedValue(newListing);

      const requestBody = {
        purpose: "RENT",
        type: "APARTMENT",
        listingType: "DIRECT_RESALE",
        bhk: 2,
        area: 1200,
        rent: 25000,
        furnishing: "SEMI_FURNISHED",
        description: "Beautiful 2BHK apartment in prime location",
        amenities: ["Parking", "Gym"],
        address: "123 Main Street",
        city: "Mumbai",
        locality: "Andheri",
        lat: 19.0760,
        lng: 72.8777,
        reraId: "RERA123456",
      };

      const res = await POST(buildRequest(requestBody, makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(201);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toEqual(newListing);
      expect(json.message).toBe("Listing created successfully");

      expect(mockCreate).toHaveBeenCalledWith({
        data: {
          ownerId: mockOwner.id,
          ...requestBody,
          status: "PENDING",
        },
        select: expect.any(Object),
      });
    });

    it("creates SALE listing successfully", async () => {
      const newListing = { ...mockListing, id: "new-sale-listing", purpose: "SALE", rent: null, price: 5000000 };
      mockCreate.mockResolvedValue(newListing);

      const requestBody = {
        purpose: "SALE",
        type: "APARTMENT",
        area: 1200,
        price: 5000000,
        description: "Beautiful apartment for sale",
        address: "123 Main Street",
        city: "Mumbai",
        locality: "Andheri",
        lat: 19.0760,
        lng: 72.8777,
      };

      const res = await POST(buildRequest(requestBody, makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(201);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toEqual(newListing);

      expect(mockCreate).toHaveBeenCalledWith({
        data: {
          ownerId: mockOwner.id,
          purpose: "SALE",
          type: "APARTMENT",
          area: 1200,
          price: 5000000,
          description: "Beautiful apartment for sale",
          address: "123 Main Street",
          city: "Mumbai",
          locality: "Andheri",
          lat: 19.0760,
          lng: 72.8777,
          status: "PENDING",
          amenities: [],
          listingType: undefined,
          bhk: undefined,
          rent: undefined,
          furnishing: undefined,
          reraId: undefined,
        },
        select: expect.any(Object),
      });
    });

    it("creates listing with minimal required fields", async () => {
      const minimalListing = {
        id: "minimal-listing",
        ownerId: mockOwner.id,
        purpose: "RENT",
        type: "APARTMENT",
        area: 1000,
        rent: 20000,
        description: "Minimal description with at least 10 characters",
        address: "123 Main St",
        city: "Mumbai",
        locality: "Andheri",
        lat: 19.0760,
        lng: 72.8777,
        status: "PENDING",
        viewCount: 0,
        isBoosted: false,
        amenities: [],
        createdAt: new Date(),
        updatedAt: new Date(),
      };
      mockCreate.mockResolvedValue(minimalListing);

      const requestBody = {
        purpose: "RENT",
        type: "APARTMENT",
        area: 1000,
        rent: 20000,
        description: "Minimal description with at least 10 characters",
        address: "123 Main St",
        city: "Mumbai",
        locality: "Andheri",
        lat: 19.0760,
        lng: 72.8777,
      };

      const res = await POST(buildRequest(requestBody, makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(201);
      const json = await res.json();
      expect(json.success).toBe(true);
    });
  });

  describe("Error Handling", () => {
    it("returns 500 on database error", async () => {
      mockCreate.mockRejectedValue(new Error("Database error"));

      const requestBody = {
        purpose: "RENT",
        type: "APARTMENT",
        area: 1200,
        rent: 25000,
        description: "Beautiful apartment for rent",
        address: "123 Main St",
        city: "Mumbai",
        locality: "Andheri",
        lat: 19.0760,
        lng: 72.8777,
      };

      const res = await POST(buildRequest(requestBody, makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });
  });
});
