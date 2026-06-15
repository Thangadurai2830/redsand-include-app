/**
 * Unit tests for GET /api/owner/listings
 */

import { NextRequest } from "next/server";
import { GET } from "@/app/api/owner/listings/route";
import { mockOwner, mockListings } from "../../../helpers/mockOwner";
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
      findMany: jest.fn(),
      count: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockFindMany = prisma.listing.findMany as jest.Mock;
const mockCount = prisma.listing.count as jest.Mock;

function buildRequest(url: string, authHeader?: string): NextRequest {
  return new NextRequest(url, {
    method: "GET",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

describe("GET /api/owner/listings", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("Authentication", () => {
    it("returns 401 when no authorization header", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/listings"));
      expect(res.status).toBe(401);
    });

    it("returns 403 when user is not owner or admin", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/listings", makeAuthHeader("user-123", "USER")));
      expect(res.status).toBe(403);
    });
  });

  describe("Query Parameters", () => {
    it("returns 422 for invalid page parameter", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/listings?page=0", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid query parameters");
    });

    it("returns 422 for invalid limit parameter", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/listings?limit=150", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid query parameters");
    });

    it("returns 422 for invalid status parameter", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/listings?status=INVALID", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid query parameters");
    });
  });

  describe("Success Cases", () => {
    it("returns listings for authenticated owner", async () => {
      mockFindMany.mockResolvedValue(mockListings);
      mockCount.mockResolvedValue(2);

      const res = await GET(buildRequest("http://localhost/api/owner/listings", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toEqual(JSON.parse(JSON.stringify(mockListings)));
      expect(json.pagination).toEqual({
        page: 1,
        limit: 10,
        total: 2,
        totalPages: 1,
      });

      expect(mockFindMany).toHaveBeenCalledWith({
        where: { ownerId: mockOwner.id },
        skip: 0,
        take: 10,
        orderBy: { createdAt: "desc" },
        select: expect.any(Object),
      });
      expect(mockCount).toHaveBeenCalledWith({ where: { ownerId: mockOwner.id } });
    });

    it("filters by status when provided", async () => {
      mockFindMany.mockResolvedValue([mockListings[0]]);
      mockCount.mockResolvedValue(1);

      const res = await GET(buildRequest("http://localhost/api/owner/listings?status=ACTIVE", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toHaveLength(1);

      expect(mockFindMany).toHaveBeenCalledWith({
        where: { ownerId: mockOwner.id, status: "ACTIVE" },
        skip: 0,
        take: 10,
        orderBy: { createdAt: "desc" },
        select: expect.any(Object),
      });
    });

    it("handles pagination correctly", async () => {
      mockFindMany.mockResolvedValue([mockListings[1]]);
      mockCount.mockResolvedValue(2);

      const res = await GET(buildRequest("http://localhost/api/owner/listings?page=2&limit=1", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.pagination).toEqual({
        page: 2,
        limit: 1,
        total: 2,
        totalPages: 2,
      });

      expect(mockFindMany).toHaveBeenCalledWith({
        where: { ownerId: mockOwner.id },
        skip: 1,
        take: 1,
        orderBy: { createdAt: "desc" },
        select: expect.any(Object),
      });
    });

    it("returns empty array when no listings", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      const res = await GET(buildRequest("http://localhost/api/owner/listings", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toEqual([]);
      expect(json.pagination.total).toBe(0);
    });
  });

  describe("Error Handling", () => {
    it("returns 500 on database error", async () => {
      mockFindMany.mockRejectedValue(new Error("Database error"));

      const res = await GET(buildRequest("http://localhost/api/owner/listings", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });
  });
});
