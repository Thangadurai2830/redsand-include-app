/**
 * Unit tests for POST /api/contact/request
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
    contactEvent: { create: jest.fn() },
    notification: { create: jest.fn() },
    $transaction: jest.fn(),
  },
}));

import { POST } from "@/app/api/contact/request/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockContactCreate     = prisma.contactEvent.create as jest.Mock;
const mockNotificationCreate = prisma.notification.create as jest.Mock;
const mockTransaction        = prisma.$transaction as jest.Mock;

// ── Test data ─────────────────────────────────────────────────────────────────

const SEEKER_ID  = "seeker-user-111";
const OWNER_ID   = "owner-user-222";
const LISTING_ID = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
const EVENT_ID   = "event-req-001";

const mockActiveListing = {
  id: LISTING_ID,
  status: "ACTIVE",
  ownerId: OWNER_ID,
  locality: "Andheri",
  city: "Mumbai",
};

const mockCreatedEvent = {
  id: EVENT_ID,
  seekerId: SEEKER_ID,
  listingId: LISTING_ID,
  type: "REQUEST",
  revealedAt: new Date("2026-04-27T00:00:00.000Z"),
};

const seekerAuth = makeAuthHeader(SEEKER_ID, "USER");
const ownerAuth  = makeAuthHeader(OWNER_ID, "OWNER");

function buildRequest(body: unknown, authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/contact/request", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    body: JSON.stringify(body),
  });
}

// ── Tests ─────────────────────────────────────────────────────────────────────

describe("POST /api/contact/request", () => {
  beforeEach(() => jest.clearAllMocks());

  // ── Authentication ─────────────────────────────────────────────────────────

  describe("Authentication", () => {
    it("returns 401 when authorization header is missing", async () => {
      const res = await POST(buildRequest({}));
      expect(res.status).toBe(401);
      expect((await res.json()).error).toBe("Authorization token required");
    });

    it("returns 401 for an invalid token", async () => {
      const res = await POST(buildRequest({}, "Bearer bad.token"));
      expect(res.status).toBe(401);
      expect((await res.json()).error).toBe("Invalid or expired token");
    });
  });

  // ── Validation ─────────────────────────────────────────────────────────────

  describe("Validation", () => {
    it("returns 400 for malformed JSON body", async () => {
      const req = new NextRequest("http://localhost/api/contact/request", {
        method: "POST",
        headers: { authorization: seekerAuth },
        body: "not-json",
      });
      const res = await POST(req);
      expect(res.status).toBe(400);
      expect((await res.json()).error).toBe("Invalid JSON body");
    });

    it("returns 422 when listingId is missing", async () => {
      const res = await POST(buildRequest({}, seekerAuth));
      expect(res.status).toBe(422);
      const body = await res.json();
      expect(body.success).toBe(false);
      expect(body.error).toBe("Validation failed");
      expect(body.details.listingId).toBeDefined();
    });

    it("returns 422 when listingId is not a valid UUID", async () => {
      const res = await POST(buildRequest({ listingId: "not-a-uuid" }, seekerAuth));
      expect(res.status).toBe(422);
      expect((await res.json()).error).toBe("Validation failed");
    });

    it("returns 422 when message exceeds 1000 characters", async () => {
      const res = await POST(
        buildRequest({ listingId: LISTING_ID, message: "x".repeat(1001) }, seekerAuth)
      );
      expect(res.status).toBe(422);
      expect((await res.json()).error).toBe("Validation failed");
    });

    it("returns 422 when message is an empty string", async () => {
      const res = await POST(
        buildRequest({ listingId: LISTING_ID, message: "" }, seekerAuth)
      );
      expect(res.status).toBe(422);
      expect((await res.json()).error).toBe("Validation failed");
    });
  });

  // ── Listing guards ─────────────────────────────────────────────────────────

  describe("Listing validation", () => {
    it("returns 404 when listing does not exist", async () => {
      mockListingFindUnique.mockResolvedValue(null);
      const res = await POST(buildRequest({ listingId: LISTING_ID }, seekerAuth));
      expect(res.status).toBe(404);
      expect((await res.json()).error).toBe("Listing not found");
    });

    it("returns 400 when listing is not ACTIVE", async () => {
      mockListingFindUnique.mockResolvedValue({ ...mockActiveListing, status: "PENDING" });
      const res = await POST(buildRequest({ listingId: LISTING_ID }, seekerAuth));
      expect(res.status).toBe(400);
      expect((await res.json()).error).toBe("Listing is not active");
    });

    it("returns 400 when the caller is the owner of the listing", async () => {
      mockListingFindUnique.mockResolvedValue(mockActiveListing);
      const res = await POST(buildRequest({ listingId: LISTING_ID }, ownerAuth));
      expect(res.status).toBe(400);
      expect((await res.json()).error).toBe("You cannot send an enquiry for your own listing");
    });
  });

  // ── Success ────────────────────────────────────────────────────────────────

  describe("Success cases", () => {
    it("creates enquiry without message and returns 201 with eventId", async () => {
      mockListingFindUnique.mockResolvedValue(mockActiveListing);
      mockContactCreate.mockResolvedValue(mockCreatedEvent);
      mockNotificationCreate.mockResolvedValue({});
      mockTransaction.mockResolvedValue([mockCreatedEvent, {}]);

      const res = await POST(buildRequest({ listingId: LISTING_ID }, seekerAuth));
      const body = await res.json();

      expect(res.status).toBe(201);
      expect(body.success).toBe(true);
      expect(body.message).toBe("Enquiry sent successfully");
      expect(body.data.eventId).toBe(EVENT_ID);
      expect(mockTransaction).toHaveBeenCalledTimes(1);
    });

    it("creates enquiry with message and returns 201", async () => {
      mockListingFindUnique.mockResolvedValue(mockActiveListing);
      mockContactCreate.mockResolvedValue(mockCreatedEvent);
      mockNotificationCreate.mockResolvedValue({});
      mockTransaction.mockResolvedValue([mockCreatedEvent, {}]);

      const res = await POST(
        buildRequest({ listingId: LISTING_ID, message: "Is this still available?" }, seekerAuth)
      );
      const body = await res.json();

      expect(res.status).toBe(201);
      expect(body.data.eventId).toBe(EVENT_ID);
    });

    it("passes correct data to $transaction for request without message", async () => {
      mockListingFindUnique.mockResolvedValue(mockActiveListing);
      mockContactCreate.mockResolvedValue(mockCreatedEvent);
      mockNotificationCreate.mockResolvedValue({});
      mockTransaction.mockResolvedValue([mockCreatedEvent, {}]);

      await POST(buildRequest({ listingId: LISTING_ID }, seekerAuth));

      expect(mockContactCreate).toHaveBeenCalledWith({
        data: { seekerId: SEEKER_ID, listingId: LISTING_ID, type: "REQUEST" },
      });
      expect(mockNotificationCreate).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            userId: OWNER_ID,
            type: "NEW_INTEREST",
            channel: "IN_APP",
          }),
        })
      );
    });
  });

  // ── Error handling ─────────────────────────────────────────────────────────

  describe("Error handling", () => {
    it("returns 500 when database throws on findUnique", async () => {
      mockListingFindUnique.mockRejectedValue(new Error("DB error"));
      const res = await POST(buildRequest({ listingId: LISTING_ID }, seekerAuth));
      expect(res.status).toBe(500);
      expect((await res.json()).error).toBe("Internal server error");
    });

    it("returns 500 when $transaction throws", async () => {
      mockListingFindUnique.mockResolvedValue(mockActiveListing);
      mockTransaction.mockRejectedValue(new Error("Transaction failed"));
      const res = await POST(buildRequest({ listingId: LISTING_ID }, seekerAuth));
      expect(res.status).toBe(500);
    });
  });
});
