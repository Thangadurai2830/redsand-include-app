import { NextRequest } from "next/server";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    siteVisit:    { findMany:      jest.fn() },
    notification: { createMany:    jest.fn() },
  },
}));

import { POST } from "@/app/api/internal/cron/send-reminders/route";
import { prisma } from "@/lib/prisma";
import jwt from "jsonwebtoken";

const mockFindMany    = prisma.siteVisit.findMany    as jest.Mock;
const mockCreateMany  = prisma.notification.createMany as jest.Mock;

const ADMIN_ID   = "admin-remind-001";
const adminToken = `Bearer ${jwt.sign({ sub: ADMIN_ID, role: "ADMIN", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const CRON_HDR   = "test-cron-secret";

function buildReq(opts: { auth?: string; cronSecret?: string } = {}): NextRequest {
  const headers: Record<string, string> = {};
  if (opts.auth)       headers["authorization"] = opts.auth;
  if (opts.cronSecret) headers["x-cron-secret"] = opts.cronSecret;
  return new NextRequest("http://localhost/api/internal/cron/send-reminders", {
    method: "POST",
    headers,
  });
}

const sampleVisits = [
  {
    id:          "visit-001",
    scheduledAt: new Date(Date.now() + 2 * 60 * 60 * 1000),
    seekerId:    "seeker-001",
    listing: {
      id:       "listing-001",
      address:  "123 Main St",
      city:     "Chennai",
      locality: "Adyar",
    },
  },
  {
    id:          "visit-002",
    scheduledAt: new Date(Date.now() + 10 * 60 * 60 * 1000),
    seekerId:    "seeker-002",
    listing: {
      id:       "listing-002",
      address:  "456 Park Ave",
      city:     "Bangalore",
      locality: "Koramangala",
    },
  },
];

describe("POST /api/internal/cron/send-reminders", () => {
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
      const res = await POST(buildReq({ auth: "Bearer bad.token" }));
      expect(res.status).toBe(401);
    });

    it("returns 401 for non-admin role", async () => {
      const token = `Bearer ${jwt.sign({ sub: "u", role: "USER", jti: require("uuid").v4() }, "test-secret")}`;
      const res = await POST(buildReq({ auth: token }));
      expect(res.status).toBe(401);
    });

    it("passes with correct cron secret", async () => {
      mockFindMany.mockResolvedValue([]);
      const res = await POST(buildReq({ cronSecret: CRON_HDR }));
      expect(res.status).toBe(200);
    });

    it("passes with admin JWT", async () => {
      mockFindMany.mockResolvedValue([]);
      const res = await POST(buildReq({ auth: adminToken }));
      expect(res.status).toBe(200);
    });
  });

  describe("No upcoming visits", () => {
    it("returns 0 reminders and skips createMany", async () => {
      mockFindMany.mockResolvedValue([]);

      const res  = await POST(buildReq({ cronSecret: CRON_HDR }));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data.remindersSent).toBe(0);
      expect(body.message).toMatch(/no reminders sent/i);
      expect(mockCreateMany).not.toHaveBeenCalled();
    });
  });

  describe("With upcoming visits", () => {
    it("sends reminders and returns count", async () => {
      mockFindMany.mockResolvedValue(sampleVisits);
      mockCreateMany.mockResolvedValue({ count: 2 });

      const res  = await POST(buildReq({ cronSecret: CRON_HDR }));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data.remindersSent).toBe(2);
      expect(body.message).toMatch(/2 reminder/i);
    });

    it("creates notifications with correct payload", async () => {
      mockFindMany.mockResolvedValue([sampleVisits[0]]);
      mockCreateMany.mockResolvedValue({ count: 1 });

      await POST(buildReq({ auth: adminToken }));

      expect(mockCreateMany).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.arrayContaining([
            expect.objectContaining({
              userId:  "seeker-001",
              type:    "SITE_VISIT",
              channel: "IN_APP",
              title:   "Site visit reminder",
              payload: expect.objectContaining({
                siteVisitId: "visit-001",
                listingId:   "listing-001",
              }),
            }),
          ]),
          skipDuplicates: true,
        })
      );
    });

    it("queries SCHEDULED visits in the next 24 hours", async () => {
      mockFindMany.mockResolvedValue([]);

      await POST(buildReq({ auth: adminToken }));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({ status: "SCHEDULED" }),
        })
      );
    });
  });

  describe("Error handling", () => {
    it("returns 500 on findMany error", async () => {
      mockFindMany.mockRejectedValue(new Error("DB failure"));
      const res = await POST(buildReq({ cronSecret: CRON_HDR }));
      expect(res.status).toBe(500);
      expect((await res.json()).error).toBe("Internal server error");
    });

    it("returns 500 on createMany error", async () => {
      mockFindMany.mockResolvedValue(sampleVisits);
      mockCreateMany.mockRejectedValue(new Error("DB failure"));
      const res = await POST(buildReq({ cronSecret: CRON_HDR }));
      expect(res.status).toBe(500);
    });
  });
});
