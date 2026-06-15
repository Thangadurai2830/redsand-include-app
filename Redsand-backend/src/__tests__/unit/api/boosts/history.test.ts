/**
 * Unit tests for GET /api/boosts/history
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

const OWNER_ID = "owner-111";
const ownerAuth = makeAuthHeader(OWNER_ID, "OWNER");

const now = new Date();
const future = new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000);
const past   = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);

const mockActiveBoost = {
  id: "boost-001",
  boostType: "FEATURED",
  duration: 7,
  startedAt: new Date("2026-04-20T00:00:00.000Z"),
  expiresAt: future,
  listing: { id: "listing-001", address: "123 Main", city: "Mumbai", locality: "Andheri", status: "ACTIVE", isBoosted: true },
};

const mockExpiredBoost = {
  id: "boost-002",
  boostType: "PREMIUM",
  duration: 3,
  startedAt: new Date("2026-04-10T00:00:00.000Z"),
  expiresAt: past,
  listing: { id: "listing-002", address: "456 Park", city: "Delhi", locality: "CP", status: "ACTIVE", isBoosted: false },
};

function buildRequest(query = "", auth?: string): NextRequest {
  return new NextRequest(`http://localhost/api/boosts/history${query}`, {
    method: "GET",
    headers: { ...(auth ? { authorization: auth } : {}) },
  });
}

describe("GET /api/boosts/history", () => {
  beforeEach(() => jest.clearAllMocks());

  describe("Authentication", () => {
    it("returns 401 without auth header", async () => {
      expect((await GET(buildRequest())).status).toBe(401);
    });

    it("returns 401 for invalid token", async () => {
      expect((await GET(buildRequest("", "Bearer bad.token"))).status).toBe(401);
    });
  });

  describe("Success cases", () => {
    it("returns paginated boost history", async () => {
      mockFindMany.mockResolvedValue([mockActiveBoost]);
      mockCount.mockResolvedValue(1);

      const res = await GET(buildRequest("", ownerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data).toHaveLength(1);
      expect(body.pagination).toEqual({ page: 1, limit: 20, total: 1, totalPages: 1 });
    });

    it("marks active boost as isActive: true", async () => {
      mockFindMany.mockResolvedValue([mockActiveBoost]);
      mockCount.mockResolvedValue(1);

      const body = await (await GET(buildRequest("", ownerAuth))).json();
      expect(body.data[0].isActive).toBe(true);
    });

    it("marks expired boost as isActive: false", async () => {
      mockFindMany.mockResolvedValue([mockExpiredBoost]);
      mockCount.mockResolvedValue(1);

      const body = await (await GET(buildRequest("", ownerAuth))).json();
      expect(body.data[0].isActive).toBe(false);
    });

    it("returns empty array when no boosts", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      const body = await (await GET(buildRequest("", ownerAuth))).json();
      expect(body.data).toEqual([]);
      expect(body.pagination.total).toBe(0);
    });

    it("applies pagination correctly", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      await GET(buildRequest("?page=2&limit=5", ownerAuth));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ skip: 5, take: 5 })
      );
    });

    it("filters boosts by listing owner", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      await GET(buildRequest("", ownerAuth));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { listing: { ownerId: OWNER_ID } },
        })
      );
    });

    it("includes listing details in response", async () => {
      mockFindMany.mockResolvedValue([mockActiveBoost]);
      mockCount.mockResolvedValue(1);

      const body = await (await GET(buildRequest("", ownerAuth))).json();
      expect(body.data[0].listing.city).toBe("Mumbai");
    });
  });

  describe("Error handling", () => {
    it("returns 500 on database error", async () => {
      mockFindMany.mockRejectedValue(new Error("DB error"));
      expect((await GET(buildRequest("", ownerAuth))).status).toBe(500);
    });
  });
});
