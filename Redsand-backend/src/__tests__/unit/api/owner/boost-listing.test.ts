/**
 * Unit tests for POST /api/owner/listings/[id]/boost
 */

import { NextRequest } from "next/server";
import { POST } from "@/app/api/owner/listings/[id]/boost/route";
import { mockOwner } from "../../../helpers/mockOwner";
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
      findUnique: jest.fn(),
      update: jest.fn(),
    },
    listingBoost: {
      create: jest.fn(),
    },
    $transaction: jest.fn(),
  },
}));

import { prisma } from "@/lib/prisma";
const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockTransaction = prisma.$transaction as jest.Mock;

function buildRequest(body: unknown, authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/owner/listings/listing-123/boost", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    body: JSON.stringify(body),
  });
}

describe("POST /api/owner/listings/[id]/boost", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("Authentication", () => {
    it("returns 401 when no authorization header", async () => {
      const res = await POST(buildRequest({}), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Authorization token required");
    });

    it("returns 401 when invalid token", async () => {
      const res = await POST(buildRequest({}, "Bearer invalid"), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid or expired token");
    });

    it("returns 403 when user is not owner or admin", async () => {
      // Use makeAuthHeader with USER role (not OWNER)
      const res = await POST(buildRequest({}, makeAuthHeader("user-123", "USER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: only owners can boost listings");
    });
  });

  describe("Listing Validation", () => {
    it("returns 404 when listing not found", async () => {
      mockListingFindUnique.mockResolvedValue(null);

      const res = await POST(buildRequest({ boostType: "FEATURED", duration: 7 }, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "nonexistent" }) });
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Listing not found");
    });

    it("returns 403 when boosting another owner's listing", async () => {
      mockListingFindUnique.mockResolvedValue({ ownerId: "other-owner-123", isBoosted: false });

      const res = await POST(buildRequest({ boostType: "FEATURED", duration: 7 }, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: you do not own this listing");
    });

    it("returns 409 when listing is already boosted", async () => {
      const futureDate = new Date();
      futureDate.setDate(futureDate.getDate() + 10);
      mockListingFindUnique.mockResolvedValue({
        ownerId: mockOwner.id,
        isBoosted: true,
        boostExpiresAt: futureDate
      });

      const res = await POST(buildRequest({ boostType: "FEATURED", duration: 7 }, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(409);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toContain("Listing is already boosted");
    });
  });

  describe("Validation", () => {
    beforeEach(() => {
      mockListingFindUnique.mockResolvedValue({ ownerId: mockOwner.id, isBoosted: false });
    });

    it("returns 400 for invalid JSON", async () => {
      const req = new NextRequest("http://localhost/api/owner/listings/listing-123/boost", {
        method: "POST",
        headers: { authorization: makeAuthHeader(mockOwner.id, "OWNER") },
        body: "invalid json",
      });
      const res = await POST(req, { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(400);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid JSON body");
    });

    it("returns 422 for missing required fields", async () => {
      const res = await POST(buildRequest({}, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Validation failed");
    });

    it("returns 422 for invalid boostType", async () => {
      const res = await POST(buildRequest({ boostType: "INVALID", duration: 7 }, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Validation failed");
    });

    it("returns 422 for duration too short", async () => {
      const res = await POST(buildRequest({ boostType: "FEATURED", duration: 0 }, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Validation failed");
    });

    it("returns 422 for duration too long", async () => {
      const res = await POST(buildRequest({ boostType: "FEATURED", duration: 100 }, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Validation failed");
    });
  });

  describe("Success Cases", () => {
    beforeEach(() => {
      mockListingFindUnique.mockResolvedValue({ ownerId: mockOwner.id, isBoosted: false });
    });

    it("boosts listing successfully", async () => {
      const mockBoost = {
        id: "boost-123",
        listingId: "listing-123",
        boostType: "FEATURED",
        duration: 7,
        startedAt: new Date(),
        expiresAt: new Date(),
      };
      mockTransaction.mockResolvedValue([mockBoost, {}]);

      const res = await POST(buildRequest({ boostType: "featured", duration: 7 }, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(201);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toEqual(JSON.parse(JSON.stringify(mockBoost)));
      expect(json.message).toBe("Listing boosted successfully");
    });

    it("handles different boost types", async () => {
      const mockBoost = {
        id: "boost-456",
        listingId: "listing-123",
        boostType: "TOP_SEARCH",
        duration: 30,
        startedAt: new Date(),
        expiresAt: new Date(),
      };
      mockTransaction.mockResolvedValue([mockBoost, {}]);

      const res = await POST(buildRequest({ boostType: "top_search", duration: 30 }, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(201);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data.boostType).toBe("TOP_SEARCH");
    });
  });

  describe("Error Handling", () => {
    beforeEach(() => {
      mockListingFindUnique.mockResolvedValue({ ownerId: mockOwner.id, isBoosted: false });
    });

    it("returns 500 on database error", async () => {
      mockTransaction.mockRejectedValue(new Error("Database error"));

      const res = await POST(buildRequest({ boostType: "FEATURED", duration: 7 }, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });
  });
});