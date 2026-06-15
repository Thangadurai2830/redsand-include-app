/**
 * Unit tests for GET /api/contact/history
 */

import { NextRequest } from "next/server";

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
    contactEvent: {
      findMany: jest.fn(),
      count: jest.fn(),
    },
  },
}));

import { GET } from "@/app/api/contact/history/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

const mockFindMany = prisma.contactEvent.findMany as jest.Mock;
const mockCount    = prisma.contactEvent.count as jest.Mock;

// ── Test data ─────────────────────────────────────────────────────────────────

const SEEKER_ID  = "seeker-user-111";
const OWNER_ID   = "owner-user-222";
const LISTING_ID = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";

const mockEvent = {
  id: "event-001",
  type: "REVEAL",
  revealedAt: new Date("2026-04-27T00:00:00.000Z"),
  listing: {
    id: LISTING_ID,
    purpose: "RENT",
    type: "APARTMENT",
    address: "123 Main St",
    city: "Mumbai",
    locality: "Andheri",
    status: "ACTIVE",
    owner: { id: OWNER_ID, name: "Test Owner" },
  },
};

const seekerAuth = makeAuthHeader(SEEKER_ID, "USER");

function buildRequest(url: string, authHeader?: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method: "GET",
    headers: { ...(authHeader ? { authorization: authHeader } : {}) },
  });
}

// ── Tests ─────────────────────────────────────────────────────────────────────

describe("GET /api/contact/history", () => {
  beforeEach(() => jest.clearAllMocks());

  // ── Authentication ─────────────────────────────────────────────────────────

  describe("Authentication", () => {
    it("returns 401 when authorization header is missing", async () => {
      const res = await GET(buildRequest("/api/contact/history"));
      expect(res.status).toBe(401);
      expect((await res.json()).error).toBe("Authorization token required");
    });

    it("returns 401 for an invalid token", async () => {
      const res = await GET(buildRequest("/api/contact/history", "Bearer bad.token"));
      expect(res.status).toBe(401);
      expect((await res.json()).error).toBe("Invalid or expired token");
    });
  });

  // ── Success ────────────────────────────────────────────────────────────────

  describe("Success cases", () => {
    it("returns paginated contact history for authenticated user", async () => {
      mockFindMany.mockResolvedValue([mockEvent]);
      mockCount.mockResolvedValue(1);

      const res = await GET(buildRequest("/api/contact/history", seekerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data).toHaveLength(1);
      expect(body.data[0].id).toBe("event-001");
      expect(body.pagination).toEqual({ page: 1, limit: 20, total: 1, totalPages: 1 });
    });

    it("returns empty array when user has no contact history", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      const res = await GET(buildRequest("/api/contact/history", seekerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data).toEqual([]);
      expect(body.pagination.total).toBe(0);
      expect(body.pagination.totalPages).toBe(0);
    });

    it("applies page and limit query params correctly", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      await GET(buildRequest("/api/contact/history?page=3&limit=5", seekerAuth));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ skip: 10, take: 5 })
      );
    });

    it("filters by type=REVEAL when query param provided", async () => {
      mockFindMany.mockResolvedValue([mockEvent]);
      mockCount.mockResolvedValue(1);

      await GET(buildRequest("/api/contact/history?type=REVEAL", seekerAuth));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { seekerId: SEEKER_ID, type: "REVEAL" },
        })
      );
    });

    it("filters by type=REQUEST when query param provided", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      await GET(buildRequest("/api/contact/history?type=REQUEST", seekerAuth));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { seekerId: SEEKER_ID, type: "REQUEST" },
        })
      );
    });

    it("returns no type filter when type param is absent", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      await GET(buildRequest("/api/contact/history", seekerAuth));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { seekerId: SEEKER_ID },
        })
      );
    });

    it("clamps limit to max 100", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      await GET(buildRequest("/api/contact/history?limit=500", seekerAuth));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ take: 100 })
      );
    });

    it("calculates totalPages correctly for multiple pages", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(45);

      const res = await GET(buildRequest("/api/contact/history?limit=10", seekerAuth));
      const body = await res.json();

      expect(body.pagination.totalPages).toBe(5);
    });

    it("includes listing and owner details in response", async () => {
      mockFindMany.mockResolvedValue([mockEvent]);
      mockCount.mockResolvedValue(1);

      const res = await GET(buildRequest("/api/contact/history", seekerAuth));
      const body = await res.json();

      expect(body.data[0].listing.id).toBe(LISTING_ID);
      expect(body.data[0].listing.owner.id).toBe(OWNER_ID);
    });
  });

  // ── Error handling ─────────────────────────────────────────────────────────

  describe("Error handling", () => {
    it("returns 500 when database throws", async () => {
      mockFindMany.mockRejectedValue(new Error("DB error"));
      const res = await GET(buildRequest("/api/contact/history", seekerAuth));
      expect(res.status).toBe(500);
      expect((await res.json()).error).toBe("Internal server error");
    });
  });
});
