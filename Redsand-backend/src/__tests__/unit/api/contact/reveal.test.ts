/**
 * Unit tests for POST /api/contact/reveal/{listingId}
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
    listing: { findUnique: jest.fn() },
    contactEvent: { findFirst: jest.fn(), create: jest.fn() },
    notification: { create: jest.fn() },
    lead: { findFirst: jest.fn(), create: jest.fn(), update: jest.fn() },
    $transaction: jest.fn(),
  },
}));

jest.mock("@/lib/socket", () => ({
  emitNotification: jest.fn(),
  emitOwnerNewLead: jest.fn(),
}));

import { POST } from "@/app/api/contact/reveal/[listingId]/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockContactFindFirst = prisma.contactEvent.findFirst as jest.Mock;
const mockContactCreate = prisma.contactEvent.create as jest.Mock;
const mockNotificationCreate = prisma.notification.create as jest.Mock;
const mockLeadFindFirst = prisma.lead.findFirst as jest.Mock;
const mockTransaction = prisma.$transaction as jest.Mock;

// ── Test data ─────────────────────────────────────────────────────────────────

const SEEKER_ID = "seeker-user-111";
const OWNER_ID  = "owner-user-222";
const LISTING_ID = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
const EVENT_ID   = "event-001";

const mockActiveListing = {
  id: LISTING_ID,
  status: "ACTIVE",
  ownerId: OWNER_ID,
  address: "123 Main St",
  city: "Mumbai",
  locality: "Andheri",
  owner: { id: OWNER_ID, name: "Test Owner", email: "owner@test.com", phone: "9876543210" },
};

const mockContactEvent = {
  id: EVENT_ID,
  seekerId: SEEKER_ID,
  listingId: LISTING_ID,
  type: "REVEAL",
  revealedAt: new Date("2026-04-27T00:00:00.000Z"),
};

const seekerAuth = makeAuthHeader(SEEKER_ID, "USER");
const ownerAuth  = makeAuthHeader(OWNER_ID, "OWNER");

function buildRequest(listingId: string, authHeader?: string): [NextRequest, { params: Promise<{ listingId: string }> }] {
  return [
    new NextRequest(`http://localhost/api/contact/reveal/${listingId}`, {
      method: "POST",
      headers: { ...(authHeader ? { authorization: authHeader } : {}) },
    }),
    { params: Promise.resolve({ listingId }) },
  ];
}

// ── Tests ─────────────────────────────────────────────────────────────────────

describe("POST /api/contact/reveal/{listingId}", () => {
  beforeEach(() => jest.clearAllMocks());

  // ── Authentication ─────────────────────────────────────────────────────────

  describe("Authentication", () => {
    it("returns 401 when authorization header is missing", async () => {
      const [req, ctx] = buildRequest(LISTING_ID);
      const res = await POST(req, ctx);
      expect(res.status).toBe(401);
      const body = await res.json();
      expect(body.success).toBe(false);
      expect(body.error).toBe("Authorization token required");
    });

    it("returns 401 for an invalid token", async () => {
      const [req, ctx] = buildRequest(LISTING_ID, "Bearer invalid.token.here");
      const res = await POST(req, ctx);
      expect(res.status).toBe(401);
      const body = await res.json();
      expect(body.error).toBe("Invalid or expired token");
    });
  });

  // ── Not found / status guards ──────────────────────────────────────────────

  describe("Listing validation", () => {
    it("returns 404 when listing does not exist", async () => {
      mockListingFindUnique.mockResolvedValue(null);
      const [req, ctx] = buildRequest(LISTING_ID, seekerAuth);
      const res = await POST(req, ctx);
      expect(res.status).toBe(404);
      expect((await res.json()).error).toBe("Listing not found");
    });

    it("returns 400 when listing is PENDING (not active)", async () => {
      mockListingFindUnique.mockResolvedValue({ ...mockActiveListing, status: "PENDING" });
      const [req, ctx] = buildRequest(LISTING_ID, seekerAuth);
      const res = await POST(req, ctx);
      expect(res.status).toBe(400);
      expect((await res.json()).error).toBe("Listing is not active");
    });

    it("returns 400 when listing is REJECTED", async () => {
      mockListingFindUnique.mockResolvedValue({ ...mockActiveListing, status: "REJECTED" });
      const [req, ctx] = buildRequest(LISTING_ID, seekerAuth);
      const res = await POST(req, ctx);
      expect(res.status).toBe(400);
      expect((await res.json()).error).toBe("Listing is not active");
    });

    it("returns 400 when the caller is the owner of the listing", async () => {
      mockListingFindUnique.mockResolvedValue(mockActiveListing);
      const [req, ctx] = buildRequest(LISTING_ID, ownerAuth);
      const res = await POST(req, ctx);
      expect(res.status).toBe(400);
      expect((await res.json()).error).toBe("You cannot reveal contact for your own listing");
    });
  });

  // ── Success ────────────────────────────────────────────────────────────────

  describe("Success cases", () => {
    it("creates ContactEvent + Notification on first reveal and returns owner contact", async () => {
      const mockLead = { id: "lead-001", listingId: LISTING_ID, buyerId: SEEKER_ID, status: "CONTACTED", score: "WARM" };
      mockListingFindUnique.mockResolvedValue(mockActiveListing);
      mockContactFindFirst.mockResolvedValue(null);
      mockLeadFindFirst.mockResolvedValue(null);
      mockContactCreate.mockResolvedValue(mockContactEvent);
      mockNotificationCreate.mockResolvedValue({});
      mockTransaction.mockResolvedValue([mockContactEvent, {}, mockLead]);

      const [req, ctx] = buildRequest(LISTING_ID, seekerAuth);
      const res = await POST(req, ctx);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.message).toBe("Owner contact revealed successfully");
      expect(body.data.owner).toEqual(mockActiveListing.owner);
      expect(mockTransaction).toHaveBeenCalledTimes(1);
    });

    it("skips duplicate ContactEvent when already revealed by same seeker", async () => {
      mockListingFindUnique.mockResolvedValue(mockActiveListing);
      mockContactFindFirst.mockResolvedValue(mockContactEvent);

      const [req, ctx] = buildRequest(LISTING_ID, seekerAuth);
      const res = await POST(req, ctx);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(mockTransaction).not.toHaveBeenCalled();
    });

    it("returns correct owner fields in response", async () => {
      const mockLead = { id: "lead-001", listingId: LISTING_ID, buyerId: SEEKER_ID, status: "CONTACTED", score: "WARM" };
      mockListingFindUnique.mockResolvedValue(mockActiveListing);
      mockContactFindFirst.mockResolvedValue(null);
      mockLeadFindFirst.mockResolvedValue(null);
      mockTransaction.mockResolvedValue([mockContactEvent, {}, mockLead]);

      const [req, ctx] = buildRequest(LISTING_ID, seekerAuth);
      const body = await (await POST(req, ctx)).json();

      expect(body.data.owner.id).toBe(OWNER_ID);
      expect(body.data.owner.name).toBe("Test Owner");
      expect(body.data.owner.email).toBe("owner@test.com");
      expect(body.data.owner.phone).toBe("9876543210");
    });
  });

  // ── Error handling ─────────────────────────────────────────────────────────

  describe("Error handling", () => {
    it("returns 500 when database throws on findUnique", async () => {
      mockListingFindUnique.mockRejectedValue(new Error("DB connection lost"));
      const [req, ctx] = buildRequest(LISTING_ID, seekerAuth);
      const res = await POST(req, ctx);
      expect(res.status).toBe(500);
      expect((await res.json()).error).toBe("Internal server error");
    });

    it("returns 500 when $transaction throws", async () => {
      mockListingFindUnique.mockResolvedValue(mockActiveListing);
      mockContactFindFirst.mockResolvedValue(null);
      mockTransaction.mockRejectedValue(new Error("Transaction failed"));
      const [req, ctx] = buildRequest(LISTING_ID, seekerAuth);
      const res = await POST(req, ctx);
      expect(res.status).toBe(500);
    });
  });
});
