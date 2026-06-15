/**
 * Integration tests for System Metrics API:
 *   GET /api/metrics — platform metrics (admin only)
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
    user:         { count: jest.fn(), groupBy: jest.fn() },
    listing:      { count: jest.fn(), groupBy: jest.fn() },
    review:       { count: jest.fn() },
    lead:         { count: jest.fn(), groupBy: jest.fn() },
    contactEvent: { count: jest.fn() },
  },
}));

import { GET } from "@/app/api/metrics/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

const mockUserCount      = prisma.user.count as jest.Mock;
const mockUserGroupBy    = prisma.user.groupBy as jest.Mock;
const mockListingCount   = prisma.listing.count as jest.Mock;
const mockListingGroupBy = prisma.listing.groupBy as jest.Mock;
const mockReviewCount    = prisma.review.count as jest.Mock;
const mockLeadCount      = prisma.lead.count as jest.Mock;
const mockLeadGroupBy    = prisma.lead.groupBy as jest.Mock;
const mockContactCount   = prisma.contactEvent.count as jest.Mock;

const ADMIN_ID = "admin-metrics-001";
const USER_ID  = "user-metrics-002";

const adminAuth = makeAuthHeader(ADMIN_ID, "ADMIN");
const userAuth  = makeAuthHeader(USER_ID,  "USER");

function buildReq(auth?: string): NextRequest {
  return new NextRequest("http://localhost/api/metrics", {
    method: "GET",
    headers: { ...(auth ? { authorization: auth } : {}) },
  });
}

function setupMocks() {
  // user.count called twice: totalUsers then activeSubscriptions (plan != FREE)
  mockUserCount.mockResolvedValueOnce(150).mockResolvedValueOnce(35);
  mockUserGroupBy.mockResolvedValue([
    { role: "USER",    _count: { id: 100 } },
    { role: "OWNER",   _count: { id: 40  } },
    { role: "SELLER",  _count: { id: 5   } },
    { role: "COMPANY", _count: { id: 3   } },
    { role: "ADMIN",   _count: { id: 2   } },
  ]);
  mockListingCount.mockResolvedValue(80);
  mockListingGroupBy.mockResolvedValue([
    { status: "ACTIVE",   _count: { id: 50 } },
    { status: "PENDING",  _count: { id: 20 } },
    { status: "SOLD",     _count: { id: 10 } },
  ]);
  mockReviewCount.mockResolvedValue(420);
  mockLeadCount.mockResolvedValue(95);
  mockLeadGroupBy.mockResolvedValue([
    { status: "NEW",         _count: { id: 40 } },
    { status: "CONTACTED",   _count: { id: 30 } },
    { status: "NEGOTIATION", _count: { id: 25 } },
  ]);
  mockContactCount.mockResolvedValue(890);
}

describe("Metrics API Integration", () => {
  beforeEach(() => jest.clearAllMocks());

  describe("GET /api/metrics", () => {
    it("returns 401 without token", async () => {
      expect((await GET(buildReq())).status).toBe(401);
    });

    it("returns 403 for non-admin role", async () => {
      const res = await GET(buildReq(userAuth));
      expect(res.status).toBe(403);
      expect((await res.json()).error).toMatch(/admin access required|requires one of \[ADMIN\]/i);
    });

    it("returns 200 with full metrics for admin", async () => {
      setupMocks();
      const res = await GET(buildReq(adminAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.message).toBe("Platform metrics fetched successfully");
    });

    it("returns correct user metrics", async () => {
      setupMocks();
      const body = await (await GET(buildReq(adminAuth))).json();

      expect(body.data.users.total).toBe(150);
      expect(body.data.users.byRole.USER).toBe(100);
      expect(body.data.users.byRole.OWNER).toBe(40);
    });

    it("returns correct listing metrics", async () => {
      setupMocks();
      const body = await (await GET(buildReq(adminAuth))).json();

      expect(body.data.listings.total).toBe(80);
      expect(body.data.listings.byStatus.ACTIVE).toBe(50);
      expect(body.data.listings.byStatus.PENDING).toBe(20);
    });

    it("returns subscriptions, reviews, contact events", async () => {
      setupMocks();
      const body = await (await GET(buildReq(adminAuth))).json();

      expect(body.data.subscriptions.active).toBe(35);
      expect(body.data.reviews.total).toBe(420);
      expect(body.data.contactEvents.total).toBe(890);
    });

    it("returns correct lead metrics", async () => {
      setupMocks();
      const body = await (await GET(buildReq(adminAuth))).json();

      expect(body.data.leads.total).toBe(95);
      expect(body.data.leads.byStatus.NEW).toBe(40);
      expect(body.data.leads.byStatus.CONTACTED).toBe(30);
    });

    it("includes generatedAt ISO timestamp", async () => {
      setupMocks();
      const body = await (await GET(buildReq(adminAuth))).json();
      expect(() => new Date(body.data.generatedAt)).not.toThrow();
    });

    it("returns 500 on database error", async () => {
      mockUserCount.mockRejectedValue(new Error("DB failure"));
      expect((await GET(buildReq(adminAuth))).status).toBe(500);
    });
  });
});
