/**
 * Integration tests for Internal Cron APIs:
 *   POST /api/internal/cron/expire-listings  — expires PENDING listings + boosts
 *   POST /api/internal/cron/send-reminders   — sends site-visit reminder notifications
 *   POST /api/internal/cron/generate-reports — aggregates daily platform metrics
 */

import { NextRequest } from "next/server";
import jwt from "jsonwebtoken";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing:      { updateMany:  jest.fn(), count: jest.fn() },
    siteVisit:    { findMany:    jest.fn() },
    notification: { createMany:  jest.fn() },
    user:         { count:       jest.fn() },
    lead:         { count:       jest.fn() },
  },
}));

import { POST as expireListings }  from "@/app/api/internal/cron/expire-listings/route";
import { POST as sendReminders }   from "@/app/api/internal/cron/send-reminders/route";
import { POST as generateReports } from "@/app/api/internal/cron/generate-reports/route";
import { prisma } from "@/lib/prisma";

const mockUpdateMany   = prisma.listing.updateMany      as jest.Mock;
const mockFindMany     = prisma.siteVisit.findMany      as jest.Mock;
const mockCreateMany   = prisma.notification.createMany as jest.Mock;
const mockUserCount    = prisma.user.count              as jest.Mock;
const mockListingCount = prisma.listing.count           as jest.Mock;
const mockLeadCount    = prisma.lead.count              as jest.Mock;

const ADMIN_ID    = "admin-cron-int-001";
const adminToken  = `Bearer ${jwt.sign({ sub: ADMIN_ID, role: "ADMIN", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const CRON_SECRET = "test-cron-secret";

function cronReq(url: string, opts: { auth?: string; cronSecret?: string } = {}): NextRequest {
  const headers: Record<string, string> = {};
  if (opts.auth)       headers["authorization"] = opts.auth;
  if (opts.cronSecret) headers["x-cron-secret"] = opts.cronSecret;
  return new NextRequest(url, { method: "POST", headers });
}

// ─── Shared auth tests ────────────────────────────────────────────────────────

function sharedAuthTests(
  handler: (req: NextRequest) => Promise<Response>,
  url: string,
  setupMocks: () => void
) {
  describe("Authorization (shared)", () => {
    it("returns 401 with no credentials", async () => {
      const res = await handler(cronReq(url));
      expect(res.status).toBe(401);
    });

    it("returns 401 with wrong cron secret", async () => {
      const res = await handler(cronReq(url, { cronSecret: "wrong" }));
      expect(res.status).toBe(401);
    });

    it("returns 401 with invalid JWT", async () => {
      const res = await handler(cronReq(url, { auth: "Bearer garbage" }));
      expect(res.status).toBe(401);
    });

    it("returns 401 for non-admin role", async () => {
      const token = `Bearer ${jwt.sign({ sub: "u", role: "USER", jti: require("uuid").v4() }, "test-secret")}`;
      const res = await handler(cronReq(url, { auth: token }));
      expect(res.status).toBe(401);
    });

    it("passes with valid cron secret", async () => {
      setupMocks();
      const res = await handler(cronReq(url, { cronSecret: CRON_SECRET }));
      expect(res.status).toBe(200);
    });

    it("passes with admin JWT", async () => {
      setupMocks();
      const res = await handler(cronReq(url, { auth: adminToken }));
      expect(res.status).toBe(200);
    });
  });
}

// ─── expire-listings ─────────────────────────────────────────────────────────

describe("POST /api/internal/cron/expire-listings", () => {
  const url = "http://localhost/api/internal/cron/expire-listings";

  beforeEach(() => jest.clearAllMocks());

  sharedAuthTests(
    expireListings,
    url,
    () => mockUpdateMany.mockResolvedValue({ count: 0 })
  );

  describe("Listing expiry logic", () => {
    it("returns correct expired and boost counts", async () => {
      mockUpdateMany
        .mockResolvedValueOnce({ count: 7 })
        .mockResolvedValueOnce({ count: 2 });

      const body = await (await expireListings(cronReq(url, { auth: adminToken }))).json();

      expect(body.success).toBe(true);
      expect(body.data.expiredListings).toBe(7);
      expect(body.data.deactivatedBoosts).toBe(2);
    });

    it("marks PENDING listings as REJECTED", async () => {
      mockUpdateMany.mockResolvedValue({ count: 0 });
      await expireListings(cronReq(url, { cronSecret: CRON_SECRET }));

      expect(mockUpdateMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({ status: "PENDING" }),
          data:  { status: "REJECTED" },
        })
      );
    });

    it("clears isBoosted and boostExpiresAt for expired boosts", async () => {
      mockUpdateMany.mockResolvedValue({ count: 0 });
      await expireListings(cronReq(url, { cronSecret: CRON_SECRET }));

      expect(mockUpdateMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({ isBoosted: true }),
          data:  { isBoosted: false, boostExpiresAt: null },
        })
      );
    });

    it("handles zero affected rows gracefully", async () => {
      mockUpdateMany.mockResolvedValue({ count: 0 });
      const body = await (await expireListings(cronReq(url, { auth: adminToken }))).json();
      expect(body.data.expiredListings).toBe(0);
      expect(body.data.deactivatedBoosts).toBe(0);
    });

    it("returns 500 on database failure", async () => {
      mockUpdateMany.mockRejectedValue(new Error("timeout"));
      const res = await expireListings(cronReq(url, { cronSecret: CRON_SECRET }));
      expect(res.status).toBe(500);
    });
  });
});

// ─── send-reminders ───────────────────────────────────────────────────────────

describe("POST /api/internal/cron/send-reminders", () => {
  const url = "http://localhost/api/internal/cron/send-reminders";

  beforeEach(() => jest.clearAllMocks());

  sharedAuthTests(
    sendReminders,
    url,
    () => mockFindMany.mockResolvedValue([])
  );

  describe("Reminder logic", () => {
    it("returns 0 reminders when no visits upcoming", async () => {
      mockFindMany.mockResolvedValue([]);
      const body = await (await sendReminders(cronReq(url, { auth: adminToken }))).json();

      expect(body.data.remindersSent).toBe(0);
      expect(mockCreateMany).not.toHaveBeenCalled();
    });

    it("sends one reminder per upcoming visit", async () => {
      const visits = [
        {
          id: "v1", scheduledAt: new Date(Date.now() + 3_600_000),
          seekerId: "s1",
          listing: { id: "l1", address: "1 Main", city: "Chennai", locality: "Adyar" },
        },
        {
          id: "v2", scheduledAt: new Date(Date.now() + 7_200_000),
          seekerId: "s2",
          listing: { id: "l2", address: "2 Park", city: "Mumbai", locality: "Bandra" },
        },
      ];
      mockFindMany.mockResolvedValue(visits);
      mockCreateMany.mockResolvedValue({ count: 2 });

      const body = await (await sendReminders(cronReq(url, { auth: adminToken }))).json();

      expect(body.data.remindersSent).toBe(2);
      expect(mockCreateMany).toHaveBeenCalledTimes(1);
      expect(mockCreateMany).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.arrayContaining([
            expect.objectContaining({ userId: "s1", type: "SITE_VISIT" }),
            expect.objectContaining({ userId: "s2", type: "SITE_VISIT" }),
          ]),
          skipDuplicates: true,
        })
      );
    });

    it("notification body mentions city and locality", async () => {
      mockFindMany.mockResolvedValue([{
        id: "v1", scheduledAt: new Date(Date.now() + 3_600_000),
        seekerId: "s1",
        listing: { id: "l1", address: "1 Main", city: "Bangalore", locality: "Koramangala" },
      }]);
      mockCreateMany.mockResolvedValue({ count: 1 });

      await sendReminders(cronReq(url, { auth: adminToken }));

      const callArg = mockCreateMany.mock.calls[0][0];
      expect(callArg.data[0].body).toMatch(/Koramangala/);
      expect(callArg.data[0].body).toMatch(/Bangalore/);
    });

    it("queries only SCHEDULED visits within 24h window", async () => {
      mockFindMany.mockResolvedValue([]);
      await sendReminders(cronReq(url, { cronSecret: CRON_SECRET }));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({
            status:      "SCHEDULED",
            scheduledAt: expect.objectContaining({ gte: expect.any(Date), lte: expect.any(Date) }),
          }),
        })
      );
    });

    it("returns 500 on database failure", async () => {
      mockFindMany.mockRejectedValue(new Error("DB error"));
      const res = await sendReminders(cronReq(url, { cronSecret: CRON_SECRET }));
      expect(res.status).toBe(500);
    });
  });
});

// ─── generate-reports ────────────────────────────────────────────────────────

describe("POST /api/internal/cron/generate-reports", () => {
  const url = "http://localhost/api/internal/cron/generate-reports";

  beforeEach(() => jest.clearAllMocks());

  function setupReportMocks() {
    mockUserCount.mockResolvedValue(200);
    mockListingCount
      .mockResolvedValueOnce(100)  // total
      .mockResolvedValueOnce(75);  // active
    mockLeadCount.mockResolvedValue(8);
  }

  sharedAuthTests(generateReports, url, setupReportMocks);

  describe("Report generation", () => {
    it("returns all expected fields", async () => {
      setupReportMocks();
      const body = await (await generateReports(cronReq(url, { auth: adminToken }))).json();

      expect(body.success).toBe(true);
      const r = body.data.report;
      expect(r.totalUsers).toBe(200);
      expect(r.totalListings).toBe(100);
      expect(r.activeListings).toBe(75);
      expect(r.newLeadsToday).toBe(8);
    });

    it("report.date is a valid YYYY-MM-DD string", async () => {
      setupReportMocks();
      const body = await (await generateReports(cronReq(url, { auth: adminToken }))).json();
      expect(body.data.report.date).toMatch(/^\d{4}-\d{2}-\d{2}$/);
    });

    it("report.generatedAt is a valid ISO timestamp", async () => {
      setupReportMocks();
      const body = await (await generateReports(cronReq(url, { auth: adminToken }))).json();
      expect(new Date(body.data.report.generatedAt).getTime()).not.toBeNaN();
    });


    it("cron secret and admin JWT produce identical report structure", async () => {
      setupReportMocks();
      const res1 = await generateReports(cronReq(url, { cronSecret: CRON_SECRET }));

      setupReportMocks();
      const res2 = await generateReports(cronReq(url, { auth: adminToken }));

      const [b1, b2] = await Promise.all([res1.json(), res2.json()]);
      expect(Object.keys(b1.data.report)).toEqual(Object.keys(b2.data.report));
    });

    it("returns 500 on database failure", async () => {
      mockUserCount.mockRejectedValue(new Error("timeout"));
      const res = await generateReports(cronReq(url, { cronSecret: CRON_SECRET }));
      expect(res.status).toBe(500);
    });
  });
});
