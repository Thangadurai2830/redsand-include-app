/**
 * Integration tests for Boosts API:
 *   GET /api/boosts/history — get boost history for current user
 */

import { NextRequest } from "next/server";

jest.mock("../../../helpers/jwt", () => {
  const jwt = require("jsonwebtoken");
  return {
    makeAuthHeader: (sub: string, role = "USER") =>
      `Bearer ${jwt.sign({ sub, role, jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`,
  };
});

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listingBoost: { findMany: jest.fn(), count: jest.fn() },
  },
}));

import { GET } from "@/app/api/boosts/history/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

const mockFindMany = prisma.listingBoost.findMany as jest.Mock;
const mockCount    = prisma.listingBoost.count as jest.Mock;

const OWNER_ID = "owner-boost-integration-001";
const ownerAuth = makeAuthHeader(OWNER_ID, "OWNER");

const now    = new Date();
const future = new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000);
const past   = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);

const activeBoost = {
  id: "boost-active-001",
  boostType: "FEATURED",
  duration: 7,
  startedAt: new Date("2026-04-20T00:00:00.000Z"),
  expiresAt: future,
  listing: { id: "listing-001", address: "123 Main", city: "Mumbai", locality: "Andheri", status: "ACTIVE", isBoosted: true },
};

const expiredBoost = {
  id: "boost-expired-001",
  boostType: "PREMIUM",
  duration: 3,
  startedAt: new Date("2026-04-01T00:00:00.000Z"),
  expiresAt: past,
  listing: { id: "listing-002", address: "456 Park", city: "Delhi", locality: "CP", status: "ACTIVE", isBoosted: false },
};

function buildReq(query = "", auth?: string): NextRequest {
  return new NextRequest(`http://localhost/api/boosts/history${query}`, {
    method: "GET",
    headers: { ...(auth ? { authorization: auth } : {}) },
  });
}

describe("Boosts API Integration", () => {
  beforeEach(() => jest.clearAllMocks());

  describe("GET /api/boosts/history", () => {
    it("returns paginated boost history for authenticated owner", async () => {
      mockFindMany.mockResolvedValue([activeBoost, expiredBoost]);
      mockCount.mockResolvedValue(2);

      const res = await GET(buildReq("", ownerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data).toHaveLength(2);
      expect(body.pagination).toEqual({ page: 1, limit: 20, total: 2, totalPages: 1 });
    });

    it("correctly computes isActive for active boost", async () => {
      mockFindMany.mockResolvedValue([activeBoost]);
      mockCount.mockResolvedValue(1);

      const body = await (await GET(buildReq("", ownerAuth))).json();
      expect(body.data[0].isActive).toBe(true);
      expect(body.data[0].listing.city).toBe("Mumbai");
    });

    it("correctly computes isActive: false for expired boost", async () => {
      mockFindMany.mockResolvedValue([expiredBoost]);
      mockCount.mockResolvedValue(1);

      const body = await (await GET(buildReq("", ownerAuth))).json();
      expect(body.data[0].isActive).toBe(false);
    });

    it("returns empty list when owner has no boosts", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      const body = await (await GET(buildReq("", ownerAuth))).json();
      expect(body.data).toEqual([]);
      expect(body.pagination.total).toBe(0);
    });

    it("applies custom pagination", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      await GET(buildReq("?page=2&limit=5", ownerAuth));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ skip: 5, take: 5 })
      );
    });

    it("only returns boosts for authenticated owner", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      await GET(buildReq("", ownerAuth));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { listing: { ownerId: OWNER_ID } },
        })
      );
    });

    it("returns 401 without token", async () => {
      expect((await GET(buildReq(""))).status).toBe(401);
    });

    it("returns 500 on database error", async () => {
      mockFindMany.mockRejectedValue(new Error("DB failure"));
      expect((await GET(buildReq("", ownerAuth))).status).toBe(500);
    });
  });
});
