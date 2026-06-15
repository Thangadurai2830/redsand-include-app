/**
 * Unit tests for GET /api/metrics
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

const mockUserCount        = prisma.user.count as jest.Mock;
const mockUserGroupBy      = prisma.user.groupBy as jest.Mock;
const mockListingCount     = prisma.listing.count as jest.Mock;
const mockListingGroupBy   = prisma.listing.groupBy as jest.Mock;
const mockReviewCount      = prisma.review.count as jest.Mock;
const mockLeadCount        = prisma.lead.count as jest.Mock;
const mockLeadGroupBy      = prisma.lead.groupBy as jest.Mock;
const mockContactCount     = prisma.contactEvent.count as jest.Mock;

const ADMIN_ID = "admin-001";
const USER_ID  = "user-001";

const adminAuth = makeAuthHeader(ADMIN_ID, "ADMIN");
const userAuth  = makeAuthHeader(USER_ID,  "USER");

function buildRequest(auth?: string): NextRequest {
  return new NextRequest("http://localhost/api/metrics", {
    method: "GET",
    headers: { ...(auth ? { authorization: auth } : {}) },
  });
}

function setupAllMocks() {
  // user.count called twice: totalUsers then activeSubscriptions (plan != FREE)
  mockUserCount.mockResolvedValueOnce(100).mockResolvedValueOnce(25);
  mockUserGroupBy.mockResolvedValue([
    { role: "USER",  _count: { id: 80 } },
    { role: "OWNER", _count: { id: 15 } },
    { role: "ADMIN", _count: { id: 5  } },
  ]);
  mockListingCount.mockResolvedValue(50);
  mockListingGroupBy.mockResolvedValue([
    { status: "ACTIVE",  _count: { id: 30 } },
    { status: "PENDING", _count: { id: 20 } },
  ]);
  mockReviewCount.mockResolvedValue(200);
  mockLeadCount.mockResolvedValue(75);
  mockLeadGroupBy.mockResolvedValue([
    { status: "NEW",       _count: { id: 40 } },
    { status: "CONTACTED", _count: { id: 35 } },
  ]);
  mockContactCount.mockResolvedValue(300);
}

describe("GET /api/metrics", () => {
  beforeEach(() => jest.clearAllMocks());

  describe("Authentication & authorization", () => {
    it("returns 401 without auth header", async () => {
      expect((await GET(buildRequest())).status).toBe(401);
    });

    it("returns 401 for invalid token", async () => {
      expect((await GET(buildRequest("Bearer bad.token"))).status).toBe(401);
    });

    it("returns 403 for non-admin role", async () => {
      const res = await GET(buildRequest(userAuth));
      expect(res.status).toBe(403);
      expect((await res.json()).error).toMatch(/admin access required|requires one of \[ADMIN\]/i);
    });
  });

  describe("Success", () => {
    it("returns 200 with full metrics for admin", async () => {
      setupAllMocks();
      const res = await GET(buildRequest(adminAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.message).toBe("Platform metrics fetched successfully");
    });

    it("returns correct user total and byRole", async () => {
      setupAllMocks();
      const body = await (await GET(buildRequest(adminAuth))).json();

      expect(body.data.users.total).toBe(100);
      expect(body.data.users.byRole.USER).toBe(80);
      expect(body.data.users.byRole.OWNER).toBe(15);
    });

    it("returns correct listing metrics", async () => {
      setupAllMocks();
      const body = await (await GET(buildRequest(adminAuth))).json();

      expect(body.data.listings.total).toBe(50);
      expect(body.data.listings.byStatus.ACTIVE).toBe(30);
    });

    it("returns subscriptions, reviews, leads, contactEvents", async () => {
      setupAllMocks();
      const body = await (await GET(buildRequest(adminAuth))).json();

      expect(body.data.subscriptions.active).toBe(25);
      expect(body.data.reviews.total).toBe(200);
      expect(body.data.leads.total).toBe(75);
      expect(body.data.contactEvents.total).toBe(300);
    });

    it("includes generatedAt timestamp", async () => {
      setupAllMocks();
      const body = await (await GET(buildRequest(adminAuth))).json();
      expect(body.data.generatedAt).toBeDefined();
      expect(new Date(body.data.generatedAt).getTime()).not.toBeNaN();
    });
  });

  describe("Error handling", () => {
    it("returns 500 on database error", async () => {
      mockUserCount.mockRejectedValue(new Error("DB error"));
      expect((await GET(buildRequest(adminAuth))).status).toBe(500);
    });
  });
});
