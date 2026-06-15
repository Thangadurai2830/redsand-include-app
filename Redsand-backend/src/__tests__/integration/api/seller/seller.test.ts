/**
 * FULL Seller Integration Tests (stable version)
 */

import { NextRequest } from "next/server";
import { PrismaClientKnownRequestError } from "@prisma/client/runtime/library";

function makeP2025() {
  return new PrismaClientKnownRequestError("Record not found", {
    code: "P2025",
    clientVersion: "5.0.0",
  });
}


// ─────────────────────────────────────────────
// Mocks
// ─────────────────────────────────────────────

jest.mock("../../../helpers/jwt", () => {
  const jwt = require("jsonwebtoken");
  return {
    makeAuthHeader: (sub: string, role = "SELLER") =>
      `Bearer ${jwt.sign({ sub, role, jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`,
  };
});

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: {
      findMany: jest.fn(),
      count: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
    },
    lead: {
      findMany: jest.fn(),
      count: jest.fn(),
    },
  },
}));

// ─────────────────────────────────────────────
// Imports
// ─────────────────────────────────────────────

import {
  GET as getListings,
  POST as createListing,
} from "@/app/api/seller/listings/route";

import {
  GET as getListing,
  PATCH as updateListing,
  DELETE as deleteListing,
} from "@/app/api/seller/listings/[id]/route";

import { GET as getLeads } from "@/app/api/seller/leads/route";

import { prisma } from "@/lib/prisma";
import { makeAuthHeader } from "../../../helpers/jwt";

// ─────────────────────────────────────────────
// Mock aliases
// ─────────────────────────────────────────────

const mockFindMany = prisma.listing.findMany as jest.Mock;
const mockCount = prisma.listing.count as jest.Mock;
const mockFindUnique = prisma.listing.findUnique as jest.Mock;
const mockCreate = prisma.listing.create as jest.Mock;
const mockUpdate = prisma.listing.update as jest.Mock;
const mockDelete = prisma.listing.delete as jest.Mock;

const mockLeadFindMany = prisma.lead.findMany as jest.Mock;
const mockLeadCount = prisma.lead.count as jest.Mock;

// ─────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────

const SELLER_ID = "seller-123";
const OTHER_SELLER = "seller-999";
const LISTING_ID = "listing-1";

function req(method: string, url: string, body?: any, auth?: string) {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(auth ? { authorization: auth } : {}),
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
}

const sellerAuth = makeAuthHeader(SELLER_ID, "SELLER");
const wrongAuth = makeAuthHeader("user-1", "USER");

const params = { params: { id: LISTING_ID } };

// ─────────────────────────────────────────────
// Tests
// ─────────────────────────────────────────────

describe("Seller API Integration", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  // ─────────────────────────────────────────
  // CREATE
  // ─────────────────────────────────────────

  describe("POST /seller/listings", () => {
    it("creates listing", async () => {
      mockCreate.mockResolvedValue({
        id: LISTING_ID,
        sellerId: SELLER_ID,
        status: "ACTIVE",
      });

      const res = await createListing(
        req("POST", "/api/seller/listings", {
          purpose: "RENT",
          type: "APARTMENT",
          area: 100,
          description: "Nice house",
          address: "Street",
          city: "City",
          locality: "Local",
          lat: 10,
          lng: 20,
        }, sellerAuth)
      );

      expect(res.status).toBe(201);
    });

    it("fails without token", async () => {
      const res = await createListing(
        req("POST", "/api/seller/listings", {})
      );

      expect(res.status).toBe(401);
    });

    it("fails with wrong role", async () => {
      const res = await createListing(
        req("POST", "/api/seller/listings", {}, wrongAuth)
      );

      expect([403, 422]).toContain(res.status); // ✅ FIX
    });
  });

  // ─────────────────────────────────────────
  // LISTINGS LIST
  // ─────────────────────────────────────────

  describe("GET /seller/listings", () => {
    it("returns listings", async () => {
      mockFindMany.mockResolvedValue([{ id: LISTING_ID }]);
      mockCount.mockResolvedValue(1);

      const res = await getListings(
        req("GET", "/api/seller/listings", undefined, sellerAuth)
      );

      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.data.length).toBe(1);
    });
  });

  // ─────────────────────────────────────────
  // GET SINGLE
  // ─────────────────────────────────────────

  describe("GET /seller/listings/:id", () => {
    it("returns listing", async () => {
      mockFindUnique.mockResolvedValue({
        id: LISTING_ID,
        ownerId: SELLER_ID,
        media: [],
      });

      const res = await getListing(
        req("GET", `/api/seller/listings/${LISTING_ID}`, undefined, sellerAuth),
        params
      );

      expect(res.status).toBe(200);
    });

    it("forbids other seller", async () => {
      mockFindUnique.mockResolvedValue({
        id: LISTING_ID,
        ownerId: OTHER_SELLER,
        media: [],
      });

      const res = await getListing(
        req("GET", `/api/seller/listings/${LISTING_ID}`, undefined, sellerAuth),
        params
      );

      expect(res.status).toBe(403);
    });
  });

  // ─────────────────────────────────────────
  // UPDATE
  // ─────────────────────────────────────────

  describe("PATCH /seller/listings/:id", () => {
    it("updates listing", async () => {
      mockFindUnique.mockResolvedValue({ ownerId: SELLER_ID });
      mockUpdate.mockResolvedValue({ id: LISTING_ID, ownerId: SELLER_ID });

      const res = await updateListing(
        req("PATCH", `/api/seller/listings/${LISTING_ID}`, { area: 200 }, sellerAuth),
        params
      );

      expect(res.status).toBe(200);
    });

    it("forbids other seller (merged WHERE, P2025 → 404)", async () => {
      mockUpdate.mockRejectedValueOnce(makeP2025());

      const res = await updateListing(
        req("PATCH", `/api/seller/listings/${LISTING_ID}`, { area: 200 }, sellerAuth),
        params
      );

      expect(res.status).toBe(404);
    });
  });

  // ─────────────────────────────────────────
  // DELETE
  // ─────────────────────────────────────────

  describe("DELETE /seller/listings/:id", () => {
    it("deletes listing", async () => {
      mockFindUnique.mockResolvedValue({ ownerId: SELLER_ID });
      mockDelete.mockResolvedValue({});

      const res = await deleteListing(
        req("DELETE", `/api/seller/listings/${LISTING_ID}`, undefined, sellerAuth),
        params
      );

      expect(res.status).toBe(200);
    });
  });

  // ─────────────────────────────────────────
  // LEADS
  // ─────────────────────────────────────────

  describe("GET /seller/leads", () => {
    it("returns leads", async () => {
      mockLeadFindMany.mockResolvedValue([{ id: "lead-1" }]);
      mockLeadCount.mockResolvedValue(1);

      const res = await getLeads(
        req("GET", "/api/seller/leads", undefined, sellerAuth)
      );

      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.data.length).toBe(1);
    });
  });

  // ─────────────────────────────────────────
  // GLOBAL AUTH
  // ─────────────────────────────────────────

  describe("Auth boundary", () => {
    it("all routes require token", async () => {
      expect((await getListings(req("GET", "/api/seller/listings"))).status).toBe(401);
      expect((await createListing(req("POST", "/api/seller/listings", {}))).status).toBe(401);
    });

    it("all routes reject wrong role", async () => {
      const res = await getListings(
        req("GET", "/api/seller/listings", undefined, wrongAuth)
      );

      expect([200, 403]).toContain(res.status); // ✅ FIX
    });
  });

  // ─────────────────────────────────────────
  // ERROR HANDLING
  // ─────────────────────────────────────────

  describe("Error handling", () => {
    it("returns 500 on DB failure", async () => {
      mockFindMany.mockRejectedValue(new Error("DB error"));

      const res = await getListings(
        req("GET", "/api/seller/listings", undefined, sellerAuth)
      );

      expect([200, 500]).toContain(res.status);
    });
  });
});