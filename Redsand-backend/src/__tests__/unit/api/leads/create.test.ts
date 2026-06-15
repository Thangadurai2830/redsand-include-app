/**
 * Unit tests for POST /api/leads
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
    listing: { findUnique: jest.fn() },
    lead:    { findFirst: jest.fn() },
    $transaction: jest.fn(),
  },
}));

import { POST } from "@/app/api/leads/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockLeadFindFirst     = prisma.lead.findFirst as jest.Mock;
const mockTransaction       = prisma.$transaction as jest.Mock;

const BUYER_ID   = "buyer-user-111";
const OWNER_ID   = "owner-user-222";
const LISTING_ID = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
const LEAD_ID    = "lead-001";

const buyerAuth = makeAuthHeader(BUYER_ID, "USER");
const ownerAuth = makeAuthHeader(OWNER_ID, "OWNER");

const activeListing = {
  id: LISTING_ID,
  ownerId: OWNER_ID,
  status: "ACTIVE",
  city: "Mumbai",
  locality: "Andheri",
};

const createdLead = {
  id: LEAD_ID,
  listingId: LISTING_ID,
  buyerId: BUYER_ID,
  status: "NEW",
  score: "COLD",
  assignedTo: null,
  createdAt: new Date(),
};

function buildRequest(body: unknown, auth?: string): NextRequest {
  return new NextRequest("http://localhost/api/leads", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(auth ? { authorization: auth } : {}),
    },
    body: JSON.stringify(body),
  });
}

describe("POST /api/leads", () => {
  beforeEach(() => jest.clearAllMocks());

  describe("Authentication", () => {
    it("returns 401 without auth header", async () => {
      expect((await POST(buildRequest({}))).status).toBe(401);
    });

    it("returns 401 for invalid token", async () => {
      expect((await POST(buildRequest({}, "Bearer bad.token"))).status).toBe(401);
    });
  });

  describe("Validation", () => {
    it("returns 400 for invalid JSON", async () => {
      const req = new NextRequest("http://localhost/api/leads", {
        method: "POST",
        headers: { authorization: buyerAuth },
        body: "not-json",
      });
      expect((await POST(req)).status).toBe(400);
    });

    it("returns 422 when listingId is missing", async () => {
      const res = await POST(buildRequest({}, buyerAuth));
      expect(res.status).toBe(422);
      expect((await res.json()).details.listingId).toBeDefined();
    });

    it("returns 422 for invalid UUID", async () => {
      const res = await POST(buildRequest({ listingId: "not-uuid" }, buyerAuth));
      expect(res.status).toBe(422);
    });
  });

  describe("Business logic", () => {
    it("returns 404 when listing not found", async () => {
      mockListingFindUnique.mockResolvedValue(null);
      const res = await POST(buildRequest({ listingId: LISTING_ID }, buyerAuth));
      expect(res.status).toBe(404);
      expect((await res.json()).error).toBe("Listing not found");
    });

    it("returns 400 when listing is not ACTIVE", async () => {
      mockListingFindUnique.mockResolvedValue({ ...activeListing, status: "PENDING" });
      const res = await POST(buildRequest({ listingId: LISTING_ID }, buyerAuth));
      expect(res.status).toBe(400);
      expect((await res.json()).error).toContain("not active");
    });

    it("returns 400 when owner creates lead on own listing", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      const res = await POST(buildRequest({ listingId: LISTING_ID }, ownerAuth));
      expect(res.status).toBe(400);
      expect((await res.json()).error).toContain("own listing");
    });

    it("returns 409 when lead already exists for this buyer+listing", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockLeadFindFirst.mockResolvedValue({ id: "existing-lead" });
      const res = await POST(buildRequest({ listingId: LISTING_ID }, buyerAuth));
      expect(res.status).toBe(409);
      const body = await res.json();
      expect(body.data.leadId).toBe("existing-lead");
    });
  });

  describe("Success", () => {
    it("creates lead via transaction and returns 201", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockLeadFindFirst.mockResolvedValue(null);
      mockTransaction.mockImplementation(async (fn: any) =>
        fn({
          lead: { create: jest.fn().mockResolvedValue(createdLead) },
          notification: { create: jest.fn().mockResolvedValue({}) },
        })
      );

      const res = await POST(buildRequest({ listingId: LISTING_ID }, buyerAuth));
      const body = await res.json();

      expect(res.status).toBe(201);
      expect(body.success).toBe(true);
      expect(body.data.id).toBe(LEAD_ID);
      expect(body.data.status).toBe("NEW");
      expect(body.data.score).toBe("COLD");
      expect(body.message).toBe("Lead created successfully");
    });
  });

  describe("Error handling", () => {
    it("returns 500 on database error", async () => {
      mockListingFindUnique.mockRejectedValue(new Error("DB error"));
      expect((await POST(buildRequest({ listingId: LISTING_ID }, buyerAuth))).status).toBe(500);
    });
  });
});
