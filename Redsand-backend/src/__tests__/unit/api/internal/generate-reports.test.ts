import { NextRequest } from "next/server";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user:    { count:     jest.fn() },
    listing: { count:     jest.fn() },
    lead:    { count:     jest.fn() },
  },
}));

import { POST } from "@/app/api/internal/cron/generate-reports/route";
import { prisma } from "@/lib/prisma";
import jwt from "jsonwebtoken";

const mockUserCount    = prisma.user.count       as jest.Mock;
const mockListingCount = prisma.listing.count    as jest.Mock;
const mockLeadCount    = prisma.lead.count       as jest.Mock;

const ADMIN_ID   = "admin-report-001";
const adminToken = `Bearer ${jwt.sign({ sub: ADMIN_ID, role: "ADMIN", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const CRON_HDR   = "test-cron-secret";

function buildReq(opts: { auth?: string; cronSecret?: string } = {}): NextRequest {
  const headers: Record<string, string> = {};
  if (opts.auth)       headers["authorization"] = opts.auth;
  if (opts.cronSecret) headers["x-cron-secret"] = opts.cronSecret;
  return new NextRequest("http://localhost/api/internal/cron/generate-reports", {
    method: "POST",
    headers,
  });
}

function setupMocks(overrides: Partial<{
  users: number; listings: number; active: number; leadsToday: number;
}> = {}) {
  const v = { users: 120, listings: 80, active: 50, leadsToday: 5, ...overrides };
  mockUserCount.mockResolvedValue(v.users);
  mockListingCount
    .mockResolvedValueOnce(v.listings)  // total listings
    .mockResolvedValueOnce(v.active);   // active listings
  mockLeadCount.mockResolvedValue(v.leadsToday);
}

describe("POST /api/internal/cron/generate-reports", () => {
  beforeEach(() => jest.clearAllMocks());

  describe("Authorization", () => {
    it("returns 401 when no auth provided", async () => {
      const res = await POST(buildReq());
      expect(res.status).toBe(401);
      expect((await res.json()).error).toMatch(/Authorization token required|x-cron-secret or admin token/i);
    });

    it("returns 401 for wrong cron secret", async () => {
      const res = await POST(buildReq({ cronSecret: "wrong-secret" }));
      expect(res.status).toBe(401);
    });

    it("returns 401 for invalid JWT", async () => {
      const res = await POST(buildReq({ auth: "Bearer invalid.jwt" }));
      expect(res.status).toBe(401);
    });

    it("returns 401 for non-admin role", async () => {
      const token = `Bearer ${jwt.sign({ sub: "u", role: "USER", jti: require("uuid").v4() }, "test-secret")}`;
      const res = await POST(buildReq({ auth: token }));
      expect(res.status).toBe(401);
    });

    it("passes with correct cron secret", async () => {
      setupMocks();
      const res = await POST(buildReq({ cronSecret: CRON_HDR }));
      expect(res.status).toBe(200);
    });

    it("passes with admin JWT", async () => {
      setupMocks();
      const res = await POST(buildReq({ auth: adminToken }));
      expect(res.status).toBe(200);
    });
  });

  describe("Success", () => {
    it("returns all report fields", async () => {
      setupMocks({ users: 120, listings: 80, active: 50, leadsToday: 5 });

      const res  = await POST(buildReq({ cronSecret: CRON_HDR }));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.message).toMatch(/generate-reports cron completed/i);

      const r = body.data.report;
      expect(r.totalUsers).toBe(120);
      expect(r.totalListings).toBe(80);
      expect(r.activeListings).toBe(50);
      expect(r.newLeadsToday).toBe(5);
    });

    it("returns a valid YYYY-MM-DD date string in report.date", async () => {
      setupMocks();
      const body = await (await POST(buildReq({ auth: adminToken }))).json();
      expect(body.data.report.date).toMatch(/^\d{4}-\d{2}-\d{2}$/);
    });

    it("returns generatedAt ISO timestamp", async () => {
      setupMocks();
      const body = await (await POST(buildReq({ auth: adminToken }))).json();
      expect(new Date(body.data.report.generatedAt).getTime()).not.toBeNaN();
    });

  });

  describe("Error handling", () => {
    it("returns 500 on database error", async () => {
      mockUserCount.mockRejectedValue(new Error("DB failure"));
      const res = await POST(buildReq({ cronSecret: CRON_HDR }));
      expect(res.status).toBe(500);
      expect((await res.json()).error).toBe("Internal server error");
    });
  });
});
