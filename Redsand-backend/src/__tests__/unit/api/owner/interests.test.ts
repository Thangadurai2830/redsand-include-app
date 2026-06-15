/**
 * Unit tests for GET /api/owner/interests
 */

import { NextRequest } from "next/server";
import { GET } from "@/app/api/owner/interests/route";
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
    lead: {
      findMany: jest.fn(),
      count: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockFindMany = prisma.lead.findMany as jest.Mock;
const mockCount = prisma.lead.count as jest.Mock;

const mockLeads = [
  {
    id: "lead-1",
    status: "NEW",
    score: "HOT",
    createdAt: "2024-01-01T00:00:00.000Z",
    updatedAt: "2024-01-01T00:00:00.000Z",
    listing: {
      id: "listing-123",
      purpose: "RENT",
      type: "APARTMENT",
      address: "123 Main St",
      city: "Mumbai",
      locality: "Andheri",
      rent: 25000,
      price: null,
    },
    buyer: {
      id: "buyer-1",
      name: "John Doe",
      email: "john@example.com",
      phone: "+919876543210",
    },
    assignee: {
      id: "assignee-1",
      name: "Jane Smith",
    },
  },
];

function buildRequest(url: string, authHeader?: string): NextRequest {
  return new NextRequest(url, {
    method: "GET",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

describe("GET /api/owner/interests", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("Authentication", () => {
    it("returns 401 when no authorization header", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/interests"));
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Authorization token required");
    });

    it("returns 401 when invalid token", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/interests", "Bearer invalid"));
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid or expired token");
    });

    it("returns 403 when user is not owner or admin", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/interests", makeAuthHeader("user-123", "USER")));
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: only owners can access interests");
    });
  });

  describe("Query Parameters", () => {
    it("returns 422 for invalid page parameter", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/interests?page=0", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid query parameters");
    });

    it("returns 422 for invalid limit parameter", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/interests?limit=150", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid query parameters");
    });

    it("returns 422 for invalid status parameter", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/interests?status=INVALID", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid query parameters");
    });

    it("returns 422 for invalid score parameter", async () => {
      const res = await GET(buildRequest("http://localhost/api/owner/interests?score=INVALID", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid query parameters");
    });
  });

  describe("Success Cases", () => {
    it("returns interests for authenticated owner", async () => {
      mockFindMany.mockResolvedValue(mockLeads);
      mockCount.mockResolvedValue(1);

      const res = await GET(buildRequest("http://localhost/api/owner/interests", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toEqual(mockLeads);
      expect(json.pagination).toEqual({
        page: 1,
        limit: 10,
        total: 1,
        totalPages: 1,
      });

      expect(mockFindMany).toHaveBeenCalledWith({
        where: { listing: { ownerId: mockOwner.id } },
        skip: 0,
        take: 10,
        orderBy: { createdAt: "desc" },
        select: expect.any(Object),
      });
      expect(mockCount).toHaveBeenCalledWith({ where: { listing: { ownerId: mockOwner.id } } });
    });

    it("filters by status when provided", async () => {
      mockFindMany.mockResolvedValue([mockLeads[0]]);
      mockCount.mockResolvedValue(1);

      const res = await GET(buildRequest("http://localhost/api/owner/interests?status=NEW", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);

      expect(mockFindMany).toHaveBeenCalledWith({
        where: { listing: { ownerId: mockOwner.id }, status: "NEW" },
        skip: 0,
        take: 10,
        orderBy: { createdAt: "desc" },
        select: expect.any(Object),
      });
    });

    it("filters by score when provided", async () => {
      mockFindMany.mockResolvedValue([mockLeads[0]]);
      mockCount.mockResolvedValue(1);

      const res = await GET(buildRequest("http://localhost/api/owner/interests?score=HOT", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);

      expect(mockFindMany).toHaveBeenCalledWith({
        where: { listing: { ownerId: mockOwner.id }, score: "HOT" },
        skip: 0,
        take: 10,
        orderBy: { createdAt: "desc" },
        select: expect.any(Object),
      });
    });

    it("handles pagination correctly", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(1);

      const res = await GET(buildRequest("http://localhost/api/owner/interests?page=2&limit=1", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.pagination).toEqual({
        page: 2,
        limit: 1,
        total: 1,
        totalPages: 1,
      });

      expect(mockFindMany).toHaveBeenCalledWith({
        where: { listing: { ownerId: mockOwner.id } },
        skip: 1,
        take: 1,
        orderBy: { createdAt: "desc" },
        select: expect.any(Object),
      });
    });

    it("returns empty array when no interests", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      const res = await GET(buildRequest("http://localhost/api/owner/interests", makeAuthHeader(mockOwner.id, "OWNER")));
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

      const res = await GET(buildRequest("http://localhost/api/owner/interests", makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });
  });
});
