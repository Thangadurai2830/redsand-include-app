/**
 * Unit tests for GET /api/owner/analytics
 */

import { NextRequest } from "next/server";
import { GET } from "@/app/api/owner/analytics/route";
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
      groupBy: jest.fn(),
      aggregate: jest.fn(),
      findMany: jest.fn(),
    },
    lead: {
      groupBy: jest.fn(),
      findMany: jest.fn(),
    },
    listingBoost: {
      count: jest.fn(),
    },
    listingMedia: {
      count: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockListingGroupBy = prisma.listing.groupBy as jest.Mock;
const mockListingAggregate = prisma.listing.aggregate as jest.Mock;
const mockListingFindMany = prisma.listing.findMany as jest.Mock;
const mockLeadGroupBy = prisma.lead.groupBy as jest.Mock;
const mockLeadFindMany = prisma.lead.findMany as jest.Mock;
const mockBoostCount = prisma.listingBoost.count as jest.Mock;
const mockMediaCount = prisma.listingMedia.count as jest.Mock;

function buildRequest(authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/owner/analytics", {
    method: "GET",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

describe("GET /api/owner/analytics", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("Authentication", () => {
    it("returns 401 when no authorization header", async () => {
      const res = await GET(buildRequest());
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Authorization token required");
    });

    it("returns 401 when invalid token", async () => {
      const res = await GET(buildRequest("Bearer invalid"));
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid or expired token");
    });

    it("returns 403 when user is not owner or admin", async () => {
      const res = await GET(buildRequest(makeAuthHeader("user-123", "USER")));
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: only owners can view analytics");
    });
  });

  describe("Success Cases", () => {
    beforeEach(() => {
      // Mock all the database queries
      mockListingGroupBy.mockResolvedValue([
        { status: "ACTIVE", _count: { id: 5 } },
        { status: "PENDING", _count: { id: 2 } },
      ]);

      mockListingAggregate.mockResolvedValue({ _sum: { viewCount: 150 } });

      mockLeadGroupBy
        .mockResolvedValueOnce([
          { status: "NEW", _count: { id: 10 } },
          { status: "CONTACTED", _count: { id: 5 } },
        ])
        .mockResolvedValueOnce([
          { score: "HOT", _count: { id: 8 } },
          { score: "WARM", _count: { id: 7 } },
        ]);

      mockBoostCount.mockResolvedValue(3);

      mockListingFindMany.mockResolvedValue([
        {
          id: "listing-1",
          address: "123 Main St",
          city: "Mumbai",
          locality: "Andheri",
          purpose: "RENT",
          type: "APARTMENT",
          rent: 25000,
          price: null,
          status: "ACTIVE",
          viewCount: 50,
          isBoosted: true,
        },
      ]);

      mockLeadFindMany.mockResolvedValue([
        {
          id: "lead-1",
          status: "NEW",
          score: "HOT",
          createdAt: new Date(),
          listing: { id: "listing-1", address: "123 Main St", city: "Mumbai" },
          buyer: { id: "buyer-1", name: "John Doe", phone: "+919876543210" },
        },
      ]);

      mockMediaCount.mockResolvedValue(25);
    });

    it("returns analytics data for authenticated owner", async () => {
      const res = await GET(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      
      // Check response structure
      expect(json.data).toHaveProperty("listings");
      expect(json.data).toHaveProperty("totalViews");
      expect(json.data).toHaveProperty("leads");
      expect(json.data).toHaveProperty("activeBoosts");
      expect(json.data).toHaveProperty("totalMedia");
      expect(json.data).toHaveProperty("topListings");
      expect(json.data).toHaveProperty("recentLeads");
      
      // Check listings data
      expect(json.data.listings.total).toBe(7);
      expect(json.data.listings.byStatus).toEqual({ ACTIVE: 5, PENDING: 2 });
      
      // Check total views
      expect(json.data.totalViews).toBe(150);
      
      // Check leads data
      expect(json.data.leads.total).toBe(15);
      expect(json.data.leads.byStatus).toEqual({ NEW: 10, CONTACTED: 5 });
      expect(json.data.leads.byScore).toEqual({ HOT: 8, WARM: 7 });
      
      // Check other metrics
      expect(json.data.activeBoosts).toBe(3);
      expect(json.data.totalMedia).toBe(25);
      expect(json.data.topListings).toHaveLength(1);
      expect(json.data.recentLeads).toHaveLength(1);

      // Verify all queries were called with correct filters
      expect(mockListingGroupBy).toHaveBeenCalledWith({
        by: ["status"],
        where: { ownerId: mockOwner.id },
        _count: { id: true },
      });

      expect(mockListingAggregate).toHaveBeenCalledWith({
        where: { ownerId: mockOwner.id },
        _sum: { viewCount: true },
      });

      expect(mockBoostCount).toHaveBeenCalledWith({
        where: {
          listing: { ownerId: mockOwner.id },
          expiresAt: { gt: expect.any(Date) },
        },
      });

      expect(mockListingFindMany).toHaveBeenCalledWith({
        where: { ownerId: mockOwner.id },
        orderBy: { viewCount: "desc" },
        take: 5,
        select: expect.any(Object),
      });

      expect(mockMediaCount).toHaveBeenCalledWith({
        where: { listing: { ownerId: mockOwner.id } },
      });
    });

    it("handles empty results correctly", async () => {
      // Reset and override beforeEach mocks with empty results
      mockListingGroupBy.mockReset();
      mockListingGroupBy.mockResolvedValue([]);
      mockListingAggregate.mockReset();
      mockListingAggregate.mockResolvedValue({ _sum: { viewCount: null } });
      mockLeadGroupBy.mockReset();
      mockLeadGroupBy.mockResolvedValue([]);
      mockBoostCount.mockReset();
      mockBoostCount.mockResolvedValue(0);
      mockListingFindMany.mockReset();
      mockListingFindMany.mockResolvedValue([]);
      mockLeadFindMany.mockReset();
      mockLeadFindMany.mockResolvedValue([]);
      mockMediaCount.mockReset();
      mockMediaCount.mockResolvedValue(0);

      const res = await GET(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data.listings.total).toBe(0);
      expect(json.data.totalViews).toBe(0);
      expect(json.data.leads.total).toBe(0);
      expect(json.data.activeBoosts).toBe(0);
      expect(json.data.totalMedia).toBe(0);
      expect(json.data.topListings).toEqual([]);
      expect(json.data.recentLeads).toEqual([]);
    });
  });

  describe("Error Handling", () => {
    it("returns 500 on database error", async () => {
      mockListingGroupBy.mockRejectedValue(new Error("Database error"));

      const res = await GET(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });
  });
});