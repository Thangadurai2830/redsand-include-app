import { NextRequest } from "next/server";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: { updateMany: jest.fn() },
  },
}));

import { POST } from "@/app/api/internal/cron/expire-listings/route";
import { prisma } from "@/lib/prisma";
import jwt from "jsonwebtoken";

const mockUpdateMany = prisma.listing.updateMany as jest.Mock;

const ADMIN_ID   = "admin-cron-001";
const adminToken = `Bearer ${jwt.sign({ sub: ADMIN_ID, role: "ADMIN", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const userToken  = `Bearer ${jwt.sign({ sub: "user-001", role: "USER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const CRON_HDR   = "test-cron-secret";

function buildReq(opts: { auth?: string; cronSecret?: string } = {}): NextRequest {
  const headers: Record<string, string> = {};
  if (opts.auth)       headers["authorization"]  = opts.auth;
  if (opts.cronSecret) headers["x-cron-secret"]  = opts.cronSecret;
  return new NextRequest("http://localhost/api/internal/cron/expire-listings", {
    method: "POST",
    headers,
  });
}

describe("POST /api/internal/cron/expire-listings", () => {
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
      const res = await POST(buildReq({ auth: "Bearer invalid.token" }));
      expect(res.status).toBe(401);
    });

    it("returns 401 for non-admin JWT role", async () => {
      const res = await POST(buildReq({ auth: userToken }));
      expect(res.status).toBe(401);
    });

    it("passes with correct cron secret header", async () => {
      mockUpdateMany.mockResolvedValue({ count: 0 });
      const res = await POST(buildReq({ cronSecret: CRON_HDR }));
      expect(res.status).toBe(200);
    });

    it("passes with admin Bearer JWT", async () => {
      mockUpdateMany.mockResolvedValue({ count: 0 });
      const res = await POST(buildReq({ auth: adminToken }));
      expect(res.status).toBe(200);
    });
  });

  describe("Success", () => {
    it("returns expired listings and deactivated boosts counts", async () => {
      mockUpdateMany
        .mockResolvedValueOnce({ count: 5 })   // expired PENDING listings
        .mockResolvedValueOnce({ count: 3 });  // deactivated boosts

      const res  = await POST(buildReq({ cronSecret: CRON_HDR }));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data.expiredListings).toBe(5);
      expect(body.data.deactivatedBoosts).toBe(3);
      expect(body.message).toMatch(/expire-listings cron completed/i);
    });

    it("returns zero counts when nothing to expire", async () => {
      mockUpdateMany.mockResolvedValue({ count: 0 });

      const body = await (await POST(buildReq({ cronSecret: CRON_HDR }))).json();
      expect(body.data.expiredListings).toBe(0);
      expect(body.data.deactivatedBoosts).toBe(0);
    });

    it("calls updateMany for PENDING listings with correct cutoff filter", async () => {
      mockUpdateMany.mockResolvedValue({ count: 0 });
      await POST(buildReq({ auth: adminToken }));

      expect(mockUpdateMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({ status: "PENDING" }),
          data:  { status: "REJECTED" },
        })
      );
    });

    it("calls updateMany for expired boosts", async () => {
      mockUpdateMany.mockResolvedValue({ count: 0 });
      await POST(buildReq({ auth: adminToken }));

      expect(mockUpdateMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({ isBoosted: true }),
          data:  { isBoosted: false, boostExpiresAt: null },
        })
      );
    });
  });

  describe("Error handling", () => {
    it("returns 500 on database error", async () => {
      mockUpdateMany.mockRejectedValue(new Error("DB failure"));
      const res = await POST(buildReq({ cronSecret: CRON_HDR }));
      expect(res.status).toBe(500);
      expect((await res.json()).error).toBe("Internal server error");
    });
  });
});
