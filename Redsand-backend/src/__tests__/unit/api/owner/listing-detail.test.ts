/**
 * Unit tests for GET /api/owner/listings/[id]
 */

import { NextRequest } from "next/server";
import { GET } from "@/app/api/owner/listings/[id]/route";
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
      findUnique: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockFindUnique = prisma.listing.findUnique as jest.Mock;

function buildRequest(url: string, authHeader?: string): NextRequest {
  return new NextRequest(url, {
    method: "GET",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

describe("GET /api/owner/listings/[id]", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("Authentication", () => {
    it("returns 401 when no authorization header", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/listings/listing-123"), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Authorization token required");
    });

    it("returns 401 when invalid token", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/listings/listing-123", "Bearer invalid"), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid or expired token");
    });

    it("returns 403 when user is not owner or admin", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/listings/listing-123", makeAuthHeader("user-123", "USER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: only owners can access this resource");
    });
  });

  describe("Success Cases", () => {
    it("returns listing details for owner's listing", async () => {
      mockFindUnique.mockResolvedValue(mockListing);

      const res = await GET(buildRequest("http://localhost/api/owner/listings/listing-123", makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toEqual(mockListing);

      expect(mockFindUnique).toHaveBeenCalledWith({
        where: { id: "listing-123" },
        select: expect.any(Object),
      });
    });
  });

  describe("Error Cases", () => {
    it("returns 404 when listing not found", async () => {
      mockFindUnique.mockResolvedValue(null);

      const res = await GET(buildRequest("http://localhost/api/owner/listings/nonexistent", makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "nonexistent" }) });
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Listing not found");
    });

    it("returns 403 when accessing another owner's listing", async () => {
      const otherOwnerListing = { ...mockListing, ownerId: "other-owner-123" };
      mockFindUnique.mockResolvedValue(otherOwnerListing);

      const res = await GET(buildRequest("http://localhost/api/owner/listings/listing-123", makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: you do not own this listing");
    });
  });

  describe("Error Handling", () => {
    it("returns 500 on database error", async () => {
      mockFindUnique.mockRejectedValue(new Error("Database error"));

      const res = await GET(buildRequest("http://localhost/api/owner/listings/listing-123", makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });
  });
});
