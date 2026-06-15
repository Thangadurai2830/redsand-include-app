/**
 * Integration tests for the Contact API:
 *   POST  /api/contact/reveal/{listingId}  — reveal owner contact
 *   POST  /api/contact/request             — send enquiry
 *   GET   /api/contact/history             — get contact history
 */

import { NextRequest } from "next/server";

// ── Mocks ─────────────────────────────────────────────────────────────────────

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
    contactEvent: {
      findFirst: jest.fn(),
      findMany: jest.fn(),
      count: jest.fn(),
      create: jest.fn(),
    },
    notification: { create: jest.fn() },
    lead: { findFirst: jest.fn(), create: jest.fn(), update: jest.fn() },
    $transaction: jest.fn(),
  },
}));

jest.mock("@/lib/socket", () => ({
  emitNotification: jest.fn(),
  emitOwnerNewLead: jest.fn(),
}));

// ── Route imports ─────────────────────────────────────────────────────────────

import { POST as revealContact }  from "@/app/api/contact/reveal/[listingId]/route";
import { POST as sendRequest }    from "@/app/api/contact/request/route";
import { GET  as getHistory }     from "@/app/api/contact/history/route";

import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

// ── Typed mock aliases ────────────────────────────────────────────────────────

const mockListingFindUnique  = prisma.listing.findUnique as jest.Mock;
const mockContactFindFirst   = prisma.contactEvent.findFirst as jest.Mock;
const mockContactFindMany    = prisma.contactEvent.findMany as jest.Mock;
const mockContactCount       = prisma.contactEvent.count as jest.Mock;
const mockContactCreate      = prisma.contactEvent.create as jest.Mock;
const mockNotificationCreate = prisma.notification.create as jest.Mock;
const mockLeadFindFirst      = prisma.lead.findFirst as jest.Mock;
const mockTransaction        = prisma.$transaction as jest.Mock;

// ── Shared test data ──────────────────────────────────────────────────────────

const SEEKER_ID  = "seeker-integration-111";
const OWNER_ID   = "owner-integration-222";
const LISTING_ID = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";

const seekerAuth = makeAuthHeader(SEEKER_ID, "USER");
const ownerAuth  = makeAuthHeader(OWNER_ID, "OWNER");

const activeListing = {
  id: LISTING_ID,
  status: "ACTIVE",
  ownerId: OWNER_ID,
  address: "10 Park Road",
  city: "Bangalore",
  locality: "Koramangala",
  owner: { id: OWNER_ID, name: "Listing Owner", email: "owner@example.com", phone: "9000000001" },
};

const revealEvent = {
  id: "evt-reveal-01",
  seekerId: SEEKER_ID,
  listingId: LISTING_ID,
  type: "REVEAL",
  revealedAt: new Date("2026-04-27T10:00:00.000Z"),
};

const requestEvent = {
  id: "evt-req-01",
  seekerId: SEEKER_ID,
  listingId: LISTING_ID,
  type: "REQUEST",
  revealedAt: new Date("2026-04-27T11:00:00.000Z"),
};

// ── Request builders ──────────────────────────────────────────────────────────

function revealReq(listingId: string, auth?: string): [NextRequest, { params: Promise<{ listingId: string }> }] {
  return [
    new NextRequest(`http://localhost/api/contact/reveal/${listingId}`, {
      method: "POST",
      headers: { ...(auth ? { authorization: auth } : {}) },
    }),
    { params: Promise.resolve({ listingId }) },
  ];
}

function requestReq(body: unknown, auth?: string): NextRequest {
  return new NextRequest("http://localhost/api/contact/request", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(auth ? { authorization: auth } : {}),
    },
    body: JSON.stringify(body),
  });
}

function historyReq(query = "", auth?: string): NextRequest {
  return new NextRequest(`http://localhost/api/contact/history${query}`, {
    method: "GET",
    headers: { ...(auth ? { authorization: auth } : {}) },
  });
}

// ── Tests ─────────────────────────────────────────────────────────────────────

describe("Contact API Integration", () => {
  beforeEach(() => jest.clearAllMocks());

  // ── 1. Reveal contact ──────────────────────────────────────────────────────

  describe("POST /api/contact/reveal/{listingId}", () => {
    it("full reveal flow: creates event + notification, returns owner contact", async () => {
      const mockLead = { id: "lead-int-001", listingId: LISTING_ID, buyerId: SEEKER_ID, status: "CONTACTED", score: "WARM" };
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockContactFindFirst.mockResolvedValue(null);
      mockLeadFindFirst.mockResolvedValue(null);
      mockContactCreate.mockResolvedValue(revealEvent);
      mockNotificationCreate.mockResolvedValue({});
      mockTransaction.mockResolvedValue([revealEvent, {}, mockLead]);

      const [req, ctx] = revealReq(LISTING_ID, seekerAuth);
      const res = await revealContact(req, ctx);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data.owner.email).toBe("owner@example.com");
      expect(mockTransaction).toHaveBeenCalledTimes(1);
    });

    it("second reveal by same seeker returns 200 but skips transaction", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockContactFindFirst.mockResolvedValue(revealEvent);

      const [req, ctx] = revealReq(LISTING_ID, seekerAuth);
      const res = await revealContact(req, ctx);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(mockTransaction).not.toHaveBeenCalled();
    });

    it("rejects unauthenticated requests with 401", async () => {
      const [req, ctx] = revealReq(LISTING_ID);
      expect((await revealContact(req, ctx)).status).toBe(401);
    });

    it("rejects when listing is PENDING with 400", async () => {
      mockListingFindUnique.mockResolvedValue({ ...activeListing, status: "PENDING" });
      const [req, ctx] = revealReq(LISTING_ID, seekerAuth);
      expect((await revealContact(req, ctx)).status).toBe(400);
    });

    it("rejects owner revealing own listing with 400", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      const [req, ctx] = revealReq(LISTING_ID, ownerAuth);
      const body = await (await revealContact(req, ctx)).json();
      expect(body.error).toBe("You cannot reveal contact for your own listing");
    });

    it("returns 404 for non-existent listing", async () => {
      mockListingFindUnique.mockResolvedValue(null);
      const [req, ctx] = revealReq(LISTING_ID, seekerAuth);
      expect((await revealContact(req, ctx)).status).toBe(404);
    });
  });

  // ── 2. Send enquiry ────────────────────────────────────────────────────────

  describe("POST /api/contact/request", () => {
    it("full request flow: creates event + notification, returns 201 with eventId", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockContactCreate.mockResolvedValue(requestEvent);
      mockNotificationCreate.mockResolvedValue({});
      mockTransaction.mockResolvedValue([requestEvent, {}]);

      const res = await sendRequest(
        requestReq({ listingId: LISTING_ID, message: "Is parking included?" }, seekerAuth)
      );
      const body = await res.json();

      expect(res.status).toBe(201);
      expect(body.success).toBe(true);
      expect(body.data.eventId).toBe("evt-req-01");
      expect(body.message).toBe("Enquiry sent successfully");
    });

    it("sends enquiry without optional message", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockContactCreate.mockResolvedValue(requestEvent);
      mockNotificationCreate.mockResolvedValue({});
      mockTransaction.mockResolvedValue([requestEvent, {}]);

      const res = await sendRequest(requestReq({ listingId: LISTING_ID }, seekerAuth));
      expect(res.status).toBe(201);
    });

    it("rejects unauthenticated requests with 401", async () => {
      expect((await sendRequest(requestReq({ listingId: LISTING_ID }))).status).toBe(401);
    });

    it("rejects invalid UUID with 422", async () => {
      const res = await sendRequest(requestReq({ listingId: "bad-id" }, seekerAuth));
      expect(res.status).toBe(422);
    });

    it("rejects owner enquiry on own listing with 400", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      const res = await sendRequest(requestReq({ listingId: LISTING_ID }, ownerAuth));
      expect(res.status).toBe(400);
      expect((await res.json()).error).toBe("You cannot send an enquiry for your own listing");
    });

    it("rejects inactive listing with 400", async () => {
      mockListingFindUnique.mockResolvedValue({ ...activeListing, status: "RENTED" });
      const res = await sendRequest(requestReq({ listingId: LISTING_ID }, seekerAuth));
      expect(res.status).toBe(400);
    });

    it("returns 404 for non-existent listing", async () => {
      mockListingFindUnique.mockResolvedValue(null);
      const res = await sendRequest(requestReq({ listingId: LISTING_ID }, seekerAuth));
      expect(res.status).toBe(404);
    });
  });

  // ── 3. Contact history ─────────────────────────────────────────────────────

  describe("GET /api/contact/history", () => {
    it("returns paginated history with listing and owner details", async () => {
      const historyEvent = {
        id: revealEvent.id,
        type: revealEvent.type,
        revealedAt: revealEvent.revealedAt,
        listing: {
          id: LISTING_ID,
          purpose: "RENT",
          type: "APARTMENT",
          address: activeListing.address,
          city: activeListing.city,
          locality: activeListing.locality,
          status: "ACTIVE",
          owner: { id: OWNER_ID, name: "Listing Owner" },
        },
      };

      mockContactFindMany.mockResolvedValue([historyEvent]);
      mockContactCount.mockResolvedValue(1);

      const res = await getHistory(historyReq("", seekerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data).toHaveLength(1);
      expect(body.data[0].type).toBe("REVEAL");
      expect(body.data[0].listing.owner.name).toBe("Listing Owner");
      expect(body.pagination).toEqual({ page: 1, limit: 20, total: 1, totalPages: 1 });
    });

    it("filters history by type=REQUEST", async () => {
      mockContactFindMany.mockResolvedValue([]);
      mockContactCount.mockResolvedValue(0);

      await getHistory(historyReq("?type=REQUEST", seekerAuth));

      expect(mockContactFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ where: { seekerId: SEEKER_ID, type: "REQUEST" } })
      );
    });

    it("returns empty history for new seeker", async () => {
      mockContactFindMany.mockResolvedValue([]);
      mockContactCount.mockResolvedValue(0);

      const res = await getHistory(historyReq("", seekerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data).toEqual([]);
      expect(body.pagination.total).toBe(0);
    });

    it("supports custom pagination", async () => {
      mockContactFindMany.mockResolvedValue([]);
      mockContactCount.mockResolvedValue(0);

      await getHistory(historyReq("?page=2&limit=5", seekerAuth));

      expect(mockContactFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ skip: 5, take: 5 })
      );
    });

    it("rejects unauthenticated requests with 401", async () => {
      expect((await getHistory(historyReq(""))).status).toBe(401);
    });
  });

  // ── 4. Full workflow ───────────────────────────────────────────────────────

  describe("Full workflow: reveal → request → history", () => {
    it("seeker can reveal, enquire, and retrieve full history in sequence", async () => {
      // Step 1: reveal
      const mockLead = { id: "lead-wf-001", listingId: LISTING_ID, buyerId: SEEKER_ID, status: "CONTACTED", score: "WARM" };
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockContactFindFirst.mockResolvedValue(null);
      mockLeadFindFirst.mockResolvedValue(null);
      mockContactCreate.mockResolvedValue(revealEvent);
      mockNotificationCreate.mockResolvedValue({});
      mockTransaction.mockResolvedValue([revealEvent, {}, mockLead]);

      const [revReq, revCtx] = revealReq(LISTING_ID, seekerAuth);
      const revRes = await revealContact(revReq, revCtx);
      expect(revRes.status).toBe(200);

      jest.clearAllMocks();

      // Step 2: send enquiry
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockContactCreate.mockResolvedValue(requestEvent);
      mockNotificationCreate.mockResolvedValue({});
      mockTransaction.mockResolvedValue([requestEvent, {}]);

      const reqRes = await sendRequest(
        requestReq({ listingId: LISTING_ID, message: "Interested!" }, seekerAuth)
      );
      expect(reqRes.status).toBe(201);

      jest.clearAllMocks();

      // Step 3: check history (both events returned)
      mockContactFindMany.mockResolvedValue([revealEvent, requestEvent]);
      mockContactCount.mockResolvedValue(2);

      const histRes = await getHistory(historyReq("", seekerAuth));
      const histBody = await histRes.json();

      expect(histRes.status).toBe(200);
      expect(histBody.data).toHaveLength(2);
      expect(histBody.pagination.total).toBe(2);
    });
  });

  // ── 5. Auth boundary ───────────────────────────────────────────────────────

  describe("Auth boundary — all routes require a valid Bearer token", () => {
    it("reveal returns 401 without token", async () => {
      const [req, ctx] = revealReq(LISTING_ID);
      expect((await revealContact(req, ctx)).status).toBe(401);
    });

    it("request returns 401 without token", async () => {
      expect((await sendRequest(requestReq({ listingId: LISTING_ID }))).status).toBe(401);
    });

    it("history returns 401 without token", async () => {
      expect((await getHistory(historyReq(""))).status).toBe(401);
    });
  });

  // ── 6. DB error handling ───────────────────────────────────────────────────

  describe("DB error handling — all routes return 500 on failure", () => {
    it("reveal returns 500 on DB error", async () => {
      mockListingFindUnique.mockRejectedValue(new Error("DB failure"));
      const [req, ctx] = revealReq(LISTING_ID, seekerAuth);
      expect((await revealContact(req, ctx)).status).toBe(500);
    });

    it("request returns 500 on DB error", async () => {
      mockListingFindUnique.mockRejectedValue(new Error("DB failure"));
      expect((await sendRequest(requestReq({ listingId: LISTING_ID }, seekerAuth))).status).toBe(500);
    });

    it("history returns 500 on DB error", async () => {
      mockContactFindMany.mockRejectedValue(new Error("DB failure"));
      expect((await getHistory(historyReq("", seekerAuth))).status).toBe(500);
    });
  });
});
