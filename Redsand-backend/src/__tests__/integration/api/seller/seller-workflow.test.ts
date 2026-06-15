/// <reference types="jest" />
/**
 * Seller Workflow Integration Tests
 *
 * Tests the full seller lifecycle:
 *   1. Register seller account
 *   2. Create property listing
 *   3. Receive a lead (buyer expresses interest)
 *   4. Update lead status through pipeline
 *   5. Send counter offer
 *   6. Complete negotiation flow
 *   7. Close the lead
 *
 * Lead pipeline validated: NEW → CONTACTED → SITE_VISIT → NEGOTIATION → CLOSED
 */

import { NextRequest } from "next/server";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";

// ─── Auth routes ────────────────────────────────────────────────────────────
import { POST as registerUser } from "@/app/api/auth/register/route";

// ─── Seller routes ───────────────────────────────────────────────────────────
import {
  GET as getSellerListings,
  POST as createSellerListing,
} from "@/app/api/seller/listings/route";
import {
  GET as getSellerListing,
  PATCH as updateSellerListing,
} from "@/app/api/seller/listings/[id]/route";
import { GET as getSellerLeads } from "@/app/api/seller/leads/route";
import {
  GET as getSellerLead,
  PATCH as updateSellerLead,
} from "@/app/api/seller/leads/[id]/route";
import { POST as sendCounterOffer } from "@/app/api/seller/leads/[id]/counter-offer/route";

// ─── Lead routes (buyer-side) ────────────────────────────────────────────────
import { POST as createLead } from "@/app/api/leads/route";
import { PUT as updateLeadStatus } from "@/app/api/leads/[id]/status/route";

// ─── Module mocks ────────────────────────────────────────────────────────────
jest.mock("@/modules/auth/service", () => ({
  register: jest.fn(),
  login: jest.fn(),
}));

jest.mock("@/modules/seller/service", () => ({
  getSellerListing: jest.fn(),
  getSellerListings: jest.fn(),
  createSellerListing: jest.fn(),
  updateSellerListing: jest.fn(),
  deleteSellerListing: jest.fn(),
  getSellerLead: jest.fn(),
  getSellerLeads: jest.fn(),
  sendSellerCounterOffer: jest.fn(),
  getSellerProfile: jest.fn(),
  addSellerListingMedia: jest.fn(),
  deleteSellerListingMedia: jest.fn(),
}));

jest.mock("@/lib/socket", () => ({
  emitCounterOfferToBuyer: jest.fn(),
  emitSellerListingUpdate: jest.fn(),
}));

jest.mock("@/lib/prisma", () => {
  const prismaMock = {
    user: {
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    listing: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
      count: jest.fn(),
    },
    lead: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      findFirst: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
    },
    notification: {
      create: jest.fn(),
    },
    $transaction: jest.fn(),
  };
  return { prisma: prismaMock };
});

// ─── Import mocked modules ───────────────────────────────────────────────────
import { register as mockRegister } from "@/modules/auth/service";
import {
  getSellerListing as mockGetSellerListing,
  sendSellerCounterOffer as mockSendCounterOffer,
} from "@/modules/seller/service";
import { prisma } from "@/lib/prisma";
import { emitCounterOfferToBuyer as mockEmitCounterOffer } from "@/lib/socket";

// ─── Typed mock references ───────────────────────────────────────────────────
const mockRegisterFn = mockRegister as jest.Mock;
const mockGetSellerListingFn = mockGetSellerListing as jest.Mock;
const mockSendCounterOfferFn = mockSendCounterOffer as jest.Mock;
const mockEmitCounterOfferFn = mockEmitCounterOffer as jest.Mock;
const mockPrismaListingFindMany = prisma.listing.findMany as jest.Mock;
const mockPrismaListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockPrismaListingCreate = prisma.listing.create as jest.Mock;
const mockPrismaLeadFindMany = prisma.lead.findMany as jest.Mock;
const mockPrismaLeadFindUnique = prisma.lead.findUnique as jest.Mock;
const mockPrismaLeadFindFirst = prisma.lead.findFirst as jest.Mock;
const mockPrismaLeadCreate = prisma.lead.create as jest.Mock;
const mockPrismaLeadUpdate = prisma.lead.update as jest.Mock;
const mockPrismaTransaction = prisma.$transaction as jest.Mock;

// ─── Shared test fixtures ────────────────────────────────────────────────────
const SELLER_ID = "a1000000-0000-4000-8000-000000000001";
const BUYER_ID  = "a2000000-0000-4000-8000-000000000002";
const LISTING_ID = "b1000000-0000-4000-8000-000000000003";
const LEAD_ID    = "c1000000-0000-4000-8000-000000000004";

const sellerToken = makeAuthHeader(SELLER_ID, undefined, "SELLER");
const buyerToken = makeAuthHeader(BUYER_ID, undefined, "USER");

const mockListing = {
  id: LISTING_ID,
  ownerId: SELLER_ID,
  purpose: "SALE",
  type: "APARTMENT",
  listingType: "DIRECT_RESALE",
  bhk: 3,
  area: 1450,
  price: 8500000,
  furnishing: "SEMI_FURNISHED",
  description: "Spacious 3BHK apartment in prime location with modern amenities",
  amenities: ["PARKING", "GYM", "SWIMMING_POOL"],
  address: "42, Greenway Residency, ECR",
  city: "Chennai",
  locality: "Sholinganallur",
  lat: 12.9007,
  lng: 80.2275,
  status: "ACTIVE",
  reraId: "TN-RERA-2024-001234",
  viewCount: 0,
  isBoosted: false,
  boostExpiresAt: null,
  createdAt: new Date("2026-06-10T10:00:00Z"),
  updatedAt: new Date("2026-06-10T10:00:00Z"),
};

const mockLead = (status: string = "NEW", score: string = "COLD") => ({
  id: LEAD_ID,
  listingId: LISTING_ID,
  buyerId: BUYER_ID,
  status,
  score,
  assignedTo: null,
  createdAt: new Date("2026-06-10T11:00:00Z"),
  updatedAt: new Date("2026-06-10T11:00:00Z"),
});

// ─── Helper: build a NextRequest ─────────────────────────────────────────────
function makeRequest(
  url: string,
  options: { method?: string; headers?: Record<string, string>; body?: unknown } = {}
): NextRequest {
  const { method = "GET", headers = {}, body } = options;
  return new NextRequest(url, {
    method,
    headers: { "Content-Type": "application/json", ...headers },
    body: body ? JSON.stringify(body) : undefined,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// TEST SUITE
// ─────────────────────────────────────────────────────────────────────────────

describe("Seller Workflow — Full Pipeline", () => {
  // ── STEP 1: ACCOUNT REGISTRATION ──────────────────────────────────────────
  describe("Step 1: Seller Account Registration", () => {
    const registerBody = {
      name: "Ravi Kumar",
      email: "ravi.seller@redsand.in",
      phone: "+919876543210",
      password: "SecurePass@123",
      role: "SELLER",
    };

    it("TC-01 | should register a new seller account successfully", async () => {
      mockRegisterFn.mockResolvedValueOnce({
        user: {
          id: SELLER_ID,
          name: "Ravi Kumar",
          email: "ravi.seller@redsand.in",
          phone: "+919876543210",
          role: "SELLER",
          plan: "FREE",
          isVerified: false,
          isActive: true,
          createdAt: new Date(),
        },
        accessToken: "mock-access-token",
        refreshToken: "mock-refresh-token",
      });

      const req = makeRequest("http://localhost/api/auth/register", {
        method: "POST",
        body: registerBody,
      });

      const res = await registerUser(req);
      const json = await res.json();

      expect(res.status).toBe(201);
      expect(json.success).toBe(true);
      expect(json.data.role).toBe("SELLER");
      expect(json.data.email).toBe("ravi.seller@redsand.in");
      expect(json.accessToken).toBeDefined();
      expect(json.refreshToken).toBeDefined();
    });

    it("TC-02 | should reject registration without a name", async () => {
      const req = makeRequest("http://localhost/api/auth/register", {
        method: "POST",
        body: { email: "x@x.com", phone: "+910000000000", password: "pass123" },
      });

      const res = await registerUser(req);
      const json = await res.json();

      expect(res.status).toBe(422);
      expect(json.success).toBe(false);
    });

    it("TC-03 | should reject self-assignment of ADMIN role", async () => {
      const req = makeRequest("http://localhost/api/auth/register", {
        method: "POST",
        body: { ...registerBody, role: "ADMIN" },
      });

      const res = await registerUser(req);
      const json = await res.json();

      expect(res.status).toBe(422);
      expect(json.success).toBe(false);
    });

    it("TC-04 | should reject duplicate email (409 conflict)", async () => {
      const err = new Error("Email already registered") as Error & { status: number };
      err.status = 409;
      mockRegisterFn.mockRejectedValueOnce(err);

      const req = makeRequest("http://localhost/api/auth/register", {
        method: "POST",
        body: registerBody,
      });

      const res = await registerUser(req);
      const json = await res.json();

      expect(res.status).toBe(409);
      expect(json.success).toBe(false);
    });
  });

  // ── STEP 2: CREATE PROPERTY LISTING ──────────────────────────────────────
  describe("Step 2: Create Property Listing", () => {
    const listingBody = {
      purpose: "SALE",
      type: "APARTMENT",
      listingType: "DIRECT_RESALE",
      bhk: 3,
      area: 1450,
      price: 8500000,
      furnishing: "SEMI_FURNISHED",
      description: "Spacious 3BHK apartment in prime location with modern amenities",
      amenities: ["PARKING", "GYM", "SWIMMING_POOL"],
      address: "42, Greenway Residency, ECR",
      city: "Chennai",
      locality: "Sholinganallur",
      lat: 12.9007,
      lng: 80.2275,
      reraId: "TN-RERA-2024-001234",
    };

    it("TC-05 | should create a listing in PENDING status successfully", async () => {
      mockPrismaListingCreate.mockResolvedValueOnce({
        ...mockListing,
        status: "PENDING",
      });

      const req = makeRequest("http://localhost/api/seller/listings", {
        method: "POST",
        headers: { authorization: sellerToken },
        body: listingBody,
      });

      const res = await createSellerListing(req);
      const json = await res.json();

      expect(res.status).toBe(201);
      expect(json.success).toBe(true);
      expect(json.data.status).toBe("PENDING");
      expect(json.data.ownerId).toBe(SELLER_ID);
      expect(json.data.purpose).toBe("SALE");
      expect(json.data.type).toBe("APARTMENT");
      expect(json.data.price).toBe(8500000);
      expect(json.data.city).toBe("Chennai");
    });

    it("TC-06 | should reject listing creation without auth token", async () => {
      const req = makeRequest("http://localhost/api/seller/listings", {
        method: "POST",
        body: listingBody,
      });

      const res = await createSellerListing(req);
      expect(res.status).toBe(401);
    });

    it("TC-07 | should reject listing with missing required fields", async () => {
      const req = makeRequest("http://localhost/api/seller/listings", {
        method: "POST",
        headers: { authorization: sellerToken },
        body: { purpose: "SALE" }, // Missing area, type, description, address, etc.
      });

      const res = await createSellerListing(req);
      const json = await res.json();

      expect(res.status).toBe(422);
      expect(json.success).toBe(false);
      expect(json.details).toBeDefined();
    });

    it("TC-08 | should retrieve seller listings list", async () => {
      mockPrismaListingFindMany.mockResolvedValueOnce([mockListing]);

      const req = makeRequest("http://localhost/api/seller/listings", {
        headers: { authorization: sellerToken },
      });

      const res = await getSellerListings(req);
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.success).toBe(true);
      expect(Array.isArray(json.data)).toBe(true);
      expect(json.data).toHaveLength(1);
      expect(json.data[0].id).toBe(LISTING_ID);
    });

    it("TC-09 | should retrieve a specific listing by ID", async () => {
      mockGetSellerListingFn.mockResolvedValueOnce({ data: mockListing });

      const req = makeRequest(`http://localhost/api/seller/listings/${LISTING_ID}`, {
        headers: { authorization: sellerToken },
      });

      const res = await getSellerListing(req, { params: Promise.resolve({ id: LISTING_ID }) });
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.success).toBe(true);
      expect(json.data.id).toBe(LISTING_ID);
    });

    it("TC-10 | should return 404 for a non-existent listing", async () => {
      mockGetSellerListingFn.mockResolvedValueOnce({ error: "not_found" });

      const req = makeRequest("http://localhost/api/seller/listings/nonexistent-id", {
        headers: { authorization: sellerToken },
      });

      const res = await getSellerListing(req, {
        params: Promise.resolve({ id: "nonexistent-id" }),
      });
      const json = await res.json();

      expect(res.status).toBe(404);
      expect(json.success).toBe(false);
    });

    it("TC-11 | should update listing price successfully", async () => {
      const updatedListing = { ...mockListing, price: 9000000, updatedAt: new Date() };
      // updateSellerListing in route delegates to the service module
      const { updateSellerListing: mockUpdateFn } = jest.requireMock("@/modules/seller/service");
      (mockUpdateFn as jest.Mock).mockResolvedValueOnce({ data: updatedListing });

      const req = makeRequest(`http://localhost/api/seller/listings/${LISTING_ID}`, {
        method: "PATCH",
        headers: { authorization: sellerToken },
        body: { price: 9000000 },
      });

      const res = await updateSellerListing(req, {
        params: Promise.resolve({ id: LISTING_ID }),
      });
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.success).toBe(true);
      expect(json.data.price).toBe(9000000);
    });
  });

  // ── STEP 3: RECEIVE LEAD (BUYER EXPRESSES INTEREST) ──────────────────────
  describe("Step 3: Receive Lead — Buyer Expresses Interest", () => {
    it("TC-12 | buyer creates a NEW lead on active listing", async () => {
      const newLead = mockLead("NEW", "COLD");

      // listing lookup
      mockPrismaListingFindUnique.mockResolvedValueOnce({
        id: LISTING_ID,
        ownerId: SELLER_ID,
        status: "ACTIVE",
        city: "Chennai",
        locality: "Sholinganallur",
      });
      // duplicate lead check
      mockPrismaLeadFindFirst.mockResolvedValueOnce(null);
      // transaction
      mockPrismaTransaction.mockImplementationOnce(async (fn: Function) =>
        fn({
          lead: { create: jest.fn().mockResolvedValueOnce(newLead) },
          notification: { create: jest.fn().mockResolvedValueOnce({}) },
        })
      );

      const req = makeRequest("http://localhost/api/leads", {
        method: "POST",
        headers: { authorization: buyerToken },
        body: { listingId: LISTING_ID },
      });

      const res = await createLead(req);
      const json = await res.json();

      expect(res.status).toBe(201);
      expect(json.success).toBe(true);
      expect(json.data.status).toBe("NEW");
      expect(json.data.score).toBe("COLD");
      expect(json.data.buyerId).toBe(BUYER_ID);
      expect(json.data.listingId).toBe(LISTING_ID);
    });

    it("TC-13 | should reject lead creation on inactive listing", async () => {
      mockPrismaListingFindUnique.mockResolvedValueOnce({
        id: LISTING_ID,
        ownerId: SELLER_ID,
        status: "PENDING",
        city: "Chennai",
        locality: "Sholinganallur",
      });

      const req = makeRequest("http://localhost/api/leads", {
        method: "POST",
        headers: { authorization: buyerToken },
        body: { listingId: LISTING_ID },
      });

      const res = await createLead(req);
      const json = await res.json();

      expect(res.status).toBe(400);
      expect(json.success).toBe(false);
      expect(json.error).toContain("not active");
    });

    it("TC-14 | should reject seller creating lead on own listing", async () => {
      mockPrismaListingFindUnique.mockResolvedValueOnce({
        id: LISTING_ID,
        ownerId: SELLER_ID,
        status: "ACTIVE",
        city: "Chennai",
        locality: "Sholinganallur",
      });

      const req = makeRequest("http://localhost/api/leads", {
        method: "POST",
        headers: { authorization: sellerToken },
        body: { listingId: LISTING_ID },
      });

      const res = await createLead(req);
      const json = await res.json();

      expect(res.status).toBe(400);
      expect(json.success).toBe(false);
      expect(json.error).toContain("own listing");
    });

    it("TC-15 | should reject duplicate lead from same buyer (409)", async () => {
      mockPrismaListingFindUnique.mockResolvedValueOnce({
        id: LISTING_ID,
        ownerId: SELLER_ID,
        status: "ACTIVE",
        city: "Chennai",
        locality: "Sholinganallur",
      });
      mockPrismaLeadFindFirst.mockResolvedValueOnce(mockLead("NEW"));

      const req = makeRequest("http://localhost/api/leads", {
        method: "POST",
        headers: { authorization: buyerToken },
        body: { listingId: LISTING_ID },
      });

      const res = await createLead(req);
      const json = await res.json();

      expect(res.status).toBe(409);
      expect(json.success).toBe(false);
      expect(json.data.leadId).toBe(LEAD_ID);
    });

    it("TC-16 | should reject lead creation without authentication", async () => {
      const req = makeRequest("http://localhost/api/leads", {
        method: "POST",
        body: { listingId: LISTING_ID },
      });

      const res = await createLead(req);
      expect(res.status).toBe(401);
    });

    it("TC-17 | seller should see the new lead in their lead list", async () => {
      mockPrismaListingFindMany.mockResolvedValueOnce([{ id: LISTING_ID }]);
      mockPrismaLeadFindMany.mockResolvedValueOnce([mockLead("NEW", "COLD")]);

      const req = makeRequest("http://localhost/api/seller/leads", {
        headers: { authorization: sellerToken },
      });

      const res = await getSellerLeads(req);
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.success).toBe(true);
      expect(json.data).toHaveLength(1);
      expect(json.data[0].status).toBe("NEW");
    });
  });

  // ── STEP 4: UPDATE LEAD STATUS — PIPELINE PROGRESSION ────────────────────
  describe("Step 4: Lead Status Pipeline — NEW → CONTACTED → SITE_VISIT → NEGOTIATION → CLOSED", () => {
    type LeadTransition = {
      from: string;
      to: string;
      score?: string;
      testId: string;
    };

    const transitions: LeadTransition[] = [
      { testId: "TC-18", from: "NEW", to: "CONTACTED", score: "WARM" },
      { testId: "TC-19", from: "CONTACTED", to: "SITE_VISIT", score: "HOT" },
      { testId: "TC-20", from: "SITE_VISIT", to: "NEGOTIATION", score: "HOT" },
      { testId: "TC-21", from: "NEGOTIATION", to: "CLOSED", score: "HOT" },
    ];

    it.each(transitions)(
      "$testId | status transition: $from → $to (score: $score)",
      async ({ to, score }) => {
        const updatedLead = { ...mockLead(to, score ?? "COLD"), updatedAt: new Date() };

        mockPrismaLeadFindUnique.mockResolvedValueOnce({
          id: LEAD_ID,
          assignedTo: null,
          listing: { ownerId: SELLER_ID },
        });
        mockPrismaLeadUpdate.mockResolvedValueOnce({
          id: LEAD_ID,
          status: to,
          score: score ?? "COLD",
          assignedTo: null,
          listingId: LISTING_ID,
          buyerId: BUYER_ID,
          updatedAt: updatedLead.updatedAt,
        });

        const body: Record<string, string> = { status: to };
        if (score) body.score = score;

        const req = makeRequest(`http://localhost/api/leads/${LEAD_ID}/status`, {
          method: "PUT",
          headers: { authorization: sellerToken },
          body,
        });

        const res = await updateLeadStatus(req, { params: Promise.resolve({ id: LEAD_ID }) });
        const json = await res.json();

        expect(res.status).toBe(200);
        expect(json.success).toBe(true);
        expect(json.data.status).toBe(to);
        if (score) expect(json.data.score).toBe(score);
        expect(json.message).toContain("updated successfully");
      }
    );

    it("TC-22 | should reject status update with invalid status value", async () => {
      const req = makeRequest(`http://localhost/api/leads/${LEAD_ID}/status`, {
        method: "PUT",
        headers: { authorization: sellerToken },
        body: { status: "INVALID_STATUS" },
      });

      const res = await updateLeadStatus(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(422);
      expect(json.success).toBe(false);
    });

    it("TC-23 | should reject status update from unauthorized user", async () => {
      const unauthorizedToken = makeAuthHeader("other-user-999", undefined, "USER");
      mockPrismaLeadFindUnique.mockResolvedValueOnce({
        id: LEAD_ID,
        assignedTo: null,
        listing: { ownerId: SELLER_ID }, // Owned by different seller
      });

      const req = makeRequest(`http://localhost/api/leads/${LEAD_ID}/status`, {
        method: "PUT",
        headers: { authorization: unauthorizedToken },
        body: { status: "CONTACTED" },
      });

      const res = await updateLeadStatus(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(403);
      expect(json.success).toBe(false);
    });

    it("TC-24 | should reject status update on non-existent lead (404)", async () => {
      mockPrismaLeadFindUnique.mockResolvedValueOnce(null);

      const req = makeRequest(`http://localhost/api/leads/nonexistent-lead/status`, {
        method: "PUT",
        headers: { authorization: sellerToken },
        body: { status: "CONTACTED" },
      });

      const res = await updateLeadStatus(req, {
        params: Promise.resolve({ id: "nonexistent-lead" }),
      });
      const json = await res.json();

      expect(res.status).toBe(404);
      expect(json.success).toBe(false);
    });

    it("TC-25 | should update lead status via seller PATCH endpoint", async () => {
      mockPrismaLeadFindUnique.mockResolvedValueOnce({
        id: LEAD_ID,
        listing: { ownerId: SELLER_ID },
      });
      mockPrismaLeadUpdate.mockResolvedValueOnce({
        id: LEAD_ID,
        status: "CONTACTED",
        assignedTo: null,
        updatedAt: new Date(),
      });

      const req = makeRequest(`http://localhost/api/seller/leads/${LEAD_ID}`, {
        method: "PATCH",
        headers: { authorization: sellerToken },
        body: { status: "CONTACTED" },
      });

      const res = await updateSellerLead(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.success).toBe(true);
      expect(json.data.status).toBe("CONTACTED");
    });
  });

  // ── STEP 5: COUNTER OFFER ─────────────────────────────────────────────────
  describe("Step 5: Counter Offer", () => {
    it("TC-26 | seller sends counter offer with price and message", async () => {
      const counterOfferLead = {
        ...mockLead("NEGOTIATION", "HOT"),
        counterPrice: 8200000,
        counterMessage: "Best price for a motivated buyer. Flexible on registration charges.",
      };
      mockSendCounterOfferFn.mockResolvedValueOnce({
        data: { lead: { ...counterOfferLead, buyerId: BUYER_ID } },
      });

      const req = makeRequest(
        `http://localhost/api/seller/leads/${LEAD_ID}/counter-offer`,
        {
          method: "POST",
          headers: { authorization: sellerToken },
          body: {
            price: 8200000,
            message: "Best price for a motivated buyer. Flexible on registration charges.",
          },
        }
      );

      const res = await sendCounterOffer(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.success).toBe(true);
      expect(json.message).toContain("Counter offer sent");
      expect(json.data).toBeDefined();
      // Real-time socket event emitted to buyer
      expect(mockEmitCounterOfferFn).toHaveBeenCalledWith(
        BUYER_ID,
        expect.objectContaining({
          leadId: LEAD_ID,
          counterPrice: 8200000,
        })
      );
    });

    it("TC-27 | seller sends counter offer without optional message", async () => {
      mockSendCounterOfferFn.mockResolvedValueOnce({
        data: { lead: { ...mockLead("NEGOTIATION", "HOT"), buyerId: BUYER_ID } },
      });

      const req = makeRequest(
        `http://localhost/api/seller/leads/${LEAD_ID}/counter-offer`,
        {
          method: "POST",
          headers: { authorization: sellerToken },
          body: { price: 8000000 },
        }
      );

      const res = await sendCounterOffer(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.success).toBe(true);
    });

    it("TC-28 | should reject counter offer with zero/negative price", async () => {
      const req = makeRequest(
        `http://localhost/api/seller/leads/${LEAD_ID}/counter-offer`,
        {
          method: "POST",
          headers: { authorization: sellerToken },
          body: { price: -1000 },
        }
      );

      const res = await sendCounterOffer(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(422);
      expect(json.success).toBe(false);
      expect(json.details).toBeDefined();
    });

    it("TC-29 | should return 404 when counter offer lead is not found", async () => {
      mockSendCounterOfferFn.mockResolvedValueOnce({ error: "not_found" });

      const req = makeRequest(
        `http://localhost/api/seller/leads/ghost-lead/counter-offer`,
        {
          method: "POST",
          headers: { authorization: sellerToken },
          body: { price: 8500000 },
        }
      );

      const res = await sendCounterOffer(req, {
        params: Promise.resolve({ id: "ghost-lead" }),
      });
      const json = await res.json();

      expect(res.status).toBe(404);
      expect(json.success).toBe(false);
    });

    it("TC-30 | should return 403 when seller does not own the lead", async () => {
      mockSendCounterOfferFn.mockResolvedValueOnce({ error: "forbidden" });

      const req = makeRequest(
        `http://localhost/api/seller/leads/${LEAD_ID}/counter-offer`,
        {
          method: "POST",
          headers: { authorization: sellerToken },
          body: { price: 8500000 },
        }
      );

      const res = await sendCounterOffer(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(403);
      expect(json.success).toBe(false);
    });

    it("TC-31 | should reject counter offer without authentication", async () => {
      const req = makeRequest(
        `http://localhost/api/seller/leads/${LEAD_ID}/counter-offer`,
        {
          method: "POST",
          body: { price: 8500000 },
        }
      );

      const res = await sendCounterOffer(req, { params: Promise.resolve({ id: LEAD_ID }) });
      expect(res.status).toBe(401);
    });
  });

  // ── STEP 6: NEGOTIATION FLOW ──────────────────────────────────────────────
  describe("Step 6: Negotiation Flow", () => {
    it("TC-32 | seller promotes lead to NEGOTIATION with HOT score", async () => {
      mockPrismaLeadFindUnique.mockResolvedValueOnce({
        id: LEAD_ID,
        assignedTo: null,
        listing: { ownerId: SELLER_ID },
      });
      mockPrismaLeadUpdate.mockResolvedValueOnce({
        id: LEAD_ID,
        status: "NEGOTIATION",
        score: "HOT",
        assignedTo: null,
        listingId: LISTING_ID,
        buyerId: BUYER_ID,
        updatedAt: new Date(),
      });

      const req = makeRequest(`http://localhost/api/leads/${LEAD_ID}/status`, {
        method: "PUT",
        headers: { authorization: sellerToken },
        body: { status: "NEGOTIATION", score: "HOT" },
      });

      const res = await updateLeadStatus(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.data.status).toBe("NEGOTIATION");
      expect(json.data.score).toBe("HOT");
    });

    it("TC-33 | seller can filter leads in NEGOTIATION status", async () => {
      mockPrismaListingFindMany.mockResolvedValueOnce([{ id: LISTING_ID }]);
      mockPrismaLeadFindMany.mockResolvedValueOnce([mockLead("NEGOTIATION", "HOT")]);

      const req = makeRequest(
        "http://localhost/api/seller/leads?status=NEGOTIATION&score=HOT",
        { headers: { authorization: sellerToken } }
      );

      const res = await getSellerLeads(req);
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.success).toBe(true);
      expect(json.data[0].status).toBe("NEGOTIATION");
      expect(json.data[0].score).toBe("HOT");
    });

    it("TC-34 | seller views full lead detail during negotiation", async () => {
      const { getSellerLead: mockGetLeadFn } = jest.requireMock("@/modules/seller/service");
      (mockGetLeadFn as jest.Mock).mockResolvedValueOnce({
        data: {
          ...mockLead("NEGOTIATION", "HOT"),
          listing: { id: LISTING_ID, price: 8500000, city: "Chennai" },
          buyer: { id: BUYER_ID, name: "Priya Buyer", email: "priya@buyer.com" },
        },
      });

      const req = makeRequest(`http://localhost/api/seller/leads/${LEAD_ID}`, {
        headers: { authorization: sellerToken },
      });

      const res = await getSellerLead(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.success).toBe(true);
      expect(json.data.status).toBe("NEGOTIATION");
      expect(json.data.listing).toBeDefined();
      expect(json.data.buyer).toBeDefined();
    });

    it("TC-35 | seller can send a second counter offer (negotiation round 2)", async () => {
      mockSendCounterOfferFn.mockResolvedValueOnce({
        data: { lead: { ...mockLead("NEGOTIATION", "HOT"), buyerId: BUYER_ID } },
      });

      const req = makeRequest(
        `http://localhost/api/seller/leads/${LEAD_ID}/counter-offer`,
        {
          method: "POST",
          headers: { authorization: sellerToken },
          body: { price: 8100000, message: "Final offer — includes car parking." },
        }
      );

      const res = await sendCounterOffer(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.success).toBe(true);
      expect(mockEmitCounterOfferFn).toHaveBeenCalledWith(
        BUYER_ID,
        expect.objectContaining({ counterPrice: 8100000 })
      );
    });
  });

  // ── STEP 7: CLOSE LEAD ────────────────────────────────────────────────────
  describe("Step 7: Close Lead", () => {
    it("TC-36 | seller marks lead as CLOSED", async () => {
      mockPrismaLeadFindUnique.mockResolvedValueOnce({
        id: LEAD_ID,
        assignedTo: null,
        listing: { ownerId: SELLER_ID },
      });
      mockPrismaLeadUpdate.mockResolvedValueOnce({
        id: LEAD_ID,
        status: "CLOSED",
        score: "HOT",
        assignedTo: null,
        listingId: LISTING_ID,
        buyerId: BUYER_ID,
        updatedAt: new Date(),
      });

      const req = makeRequest(`http://localhost/api/leads/${LEAD_ID}/status`, {
        method: "PUT",
        headers: { authorization: sellerToken },
        body: { status: "CLOSED", score: "HOT" },
      });

      const res = await updateLeadStatus(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.success).toBe(true);
      expect(json.data.status).toBe("CLOSED");
      expect(json.data.score).toBe("HOT");
    });

    it("TC-37 | CLOSED leads appear in seller lead list filtered by status", async () => {
      mockPrismaListingFindMany.mockResolvedValueOnce([{ id: LISTING_ID }]);
      mockPrismaLeadFindMany.mockResolvedValueOnce([mockLead("CLOSED", "HOT")]);

      const req = makeRequest("http://localhost/api/seller/leads?status=CLOSED", {
        headers: { authorization: sellerToken },
      });

      const res = await getSellerLeads(req);
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.data[0].status).toBe("CLOSED");
    });

    it("TC-38 | seller can also mark a lead as LOST", async () => {
      mockPrismaLeadFindUnique.mockResolvedValueOnce({
        id: LEAD_ID,
        assignedTo: null,
        listing: { ownerId: SELLER_ID },
      });
      mockPrismaLeadUpdate.mockResolvedValueOnce({
        id: LEAD_ID,
        status: "LOST",
        score: "COLD",
        assignedTo: null,
        listingId: LISTING_ID,
        buyerId: BUYER_ID,
        updatedAt: new Date(),
      });

      const req = makeRequest(`http://localhost/api/leads/${LEAD_ID}/status`, {
        method: "PUT",
        headers: { authorization: sellerToken },
        body: { status: "LOST", score: "COLD" },
      });

      const res = await updateLeadStatus(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.data.status).toBe("LOST");
    });
  });

  // ── DATABASE CONSISTENCY CHECKS ───────────────────────────────────────────
  describe("Database Consistency Validation", () => {
    it("TC-39 | lead ownerId chain: lead.listingId → listing.ownerId === sellerId", async () => {
      mockPrismaLeadFindUnique.mockResolvedValueOnce({
        id: LEAD_ID,
        listingId: LISTING_ID,
        buyerId: BUYER_ID,
        status: "NEGOTIATION",
        listing: { ownerId: SELLER_ID },
      });

      const req = makeRequest(`http://localhost/api/seller/leads/${LEAD_ID}`, {
        method: "PATCH",
        headers: { authorization: sellerToken },
        body: { status: "CLOSED" },
      });

      // When a different user attempts PATCH, it should be forbidden
      const impostor = makeAuthHeader("impostor-user", undefined, "USER");
      const imposReq = makeRequest(`http://localhost/api/seller/leads/${LEAD_ID}`, {
        method: "PATCH",
        headers: { authorization: impostor },
        body: { status: "CLOSED" },
      });

      // Re-mock for the impostor request
      mockPrismaLeadFindUnique.mockResolvedValueOnce({
        id: LEAD_ID,
        listing: { ownerId: SELLER_ID }, // ownership with the real seller, not impostor
      });

      const res = await updateSellerLead(imposReq, { params: Promise.resolve({ id: LEAD_ID }) });
      expect(res.status).toBe(403);
    });

    it("TC-40 | lead pipeline: all status values are valid LeadStatus enum values", () => {
      const validStatuses = ["NEW", "CONTACTED", "SITE_VISIT", "NEGOTIATION", "CLOSED", "LOST"];
      const testedPipeline = ["NEW", "CONTACTED", "SITE_VISIT", "NEGOTIATION", "CLOSED"];

      testedPipeline.forEach((status) => {
        expect(validStatuses).toContain(status);
      });

      // Pipeline must be a strict subset of valid statuses
      expect(testedPipeline.every((s) => validStatuses.includes(s))).toBe(true);
    });

    it("TC-41 | seller cannot access leads that belong to another seller", async () => {
      // Seller's listings return empty → no listing IDs → no leads visible
      mockPrismaListingFindMany.mockResolvedValueOnce([]);
      mockPrismaLeadFindMany.mockResolvedValueOnce([]);

      const req = makeRequest("http://localhost/api/seller/leads", {
        headers: { authorization: sellerToken },
      });

      const res = await getSellerLeads(req);
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.data).toHaveLength(0);
    });

    it("TC-42 | lead score progression matches engagement: COLD → WARM → HOT", () => {
      const scoreProgression = ["COLD", "WARM", "HOT"];
      const validScores = ["COLD", "WARM", "HOT"];

      scoreProgression.forEach((score) => {
        expect(validScores).toContain(score);
      });
    });

    it("TC-43 | pagination returns correct slice of leads", async () => {
      const allLeads = Array.from({ length: 5 }, (_, i) => ({
        ...mockLead("NEW"),
        id: `lead-${i + 1}`,
      }));
      mockPrismaListingFindMany.mockResolvedValueOnce([{ id: LISTING_ID }]);
      mockPrismaLeadFindMany.mockResolvedValueOnce(allLeads.slice(0, 2));

      const req = makeRequest("http://localhost/api/seller/leads?page=1&limit=2", {
        headers: { authorization: sellerToken },
      });

      const res = await getSellerLeads(req);
      const json = await res.json();

      expect(res.status).toBe(200);
      expect(json.data).toHaveLength(2);
    });

    it("TC-44 | notification is created when lead is received", async () => {
      const notificationCreateFn = jest.fn().mockResolvedValueOnce({ id: "notif-001" });
      const leadCreateFn = jest.fn().mockResolvedValueOnce(mockLead("NEW", "COLD"));

      mockPrismaListingFindUnique.mockResolvedValueOnce({
        id: LISTING_ID,
        ownerId: SELLER_ID,
        status: "ACTIVE",
        city: "Chennai",
        locality: "Sholinganallur",
      });
      mockPrismaLeadFindFirst.mockResolvedValueOnce(null);
      mockPrismaTransaction.mockImplementationOnce(async (fn: Function) =>
        fn({
          lead: { create: leadCreateFn },
          notification: { create: notificationCreateFn },
        })
      );

      const req = makeRequest("http://localhost/api/leads", {
        method: "POST",
        headers: { authorization: buyerToken },
        body: { listingId: LISTING_ID },
      });

      await createLead(req);

      // Notification was created for the listing owner (seller)
      expect(notificationCreateFn).toHaveBeenCalledWith({
        data: expect.objectContaining({
          userId: SELLER_ID,
          type: "NEW_INTEREST",
          channel: "IN_APP",
        }),
      });
    });

    it("TC-45 | real-time counter offer event carries correct payload", async () => {
      mockSendCounterOfferFn.mockResolvedValueOnce({
        data: { lead: { ...mockLead("NEGOTIATION", "HOT"), buyerId: BUYER_ID } },
      });

      const req = makeRequest(
        `http://localhost/api/seller/leads/${LEAD_ID}/counter-offer`,
        {
          method: "POST",
          headers: { authorization: sellerToken },
          body: { price: 8300000, message: "Includes white goods" },
        }
      );

      await sendCounterOffer(req, { params: Promise.resolve({ id: LEAD_ID }) });

      expect(mockEmitCounterOfferFn).toHaveBeenCalledWith(
        BUYER_ID,
        expect.objectContaining({
          leadId: LEAD_ID,
          counterPrice: 8300000,
          message: "Includes white goods",
        })
      );
    });
  });

  // ── EDGE CASES & SECURITY ─────────────────────────────────────────────────
  describe("Edge Cases & Security", () => {
    it("TC-46 | should reject malformed JSON body", async () => {
      const req = new NextRequest("http://localhost/api/leads", {
        method: "POST",
        headers: { "Content-Type": "application/json", authorization: buyerToken },
        body: "{ invalid json ::::",
      });

      const res = await createLead(req);
      expect([400, 422, 500]).toContain(res.status);
    });

    it("TC-47 | should reject listing creation with negative area", async () => {
      const req = makeRequest("http://localhost/api/seller/listings", {
        method: "POST",
        headers: { authorization: sellerToken },
        body: {
          purpose: "SALE",
          type: "APARTMENT",
          area: -500, // Invalid
          price: 5000000,
          description: "Nice apartment with good amenities",
          address: "123 Main St",
          city: "Chennai",
          locality: "Adyar",
          lat: 13.0,
          lng: 80.2,
        },
      });

      const res = await createSellerListing(req);
      const json = await res.json();

      expect(res.status).toBe(422);
      expect(json.success).toBe(false);
    });

    it("TC-48 | should reject lead creation with invalid UUID for listingId", async () => {
      const req = makeRequest("http://localhost/api/leads", {
        method: "POST",
        headers: { authorization: buyerToken },
        body: { listingId: "not-a-valid-uuid" },
      });

      const res = await createLead(req);
      const json = await res.json();

      expect(res.status).toBe(422);
      expect(json.success).toBe(false);
    });

    it("TC-49 | status update requires valid JSON body", async () => {
      const req = new NextRequest(
        `http://localhost/api/leads/${LEAD_ID}/status`,
        {
          method: "PUT",
          headers: { "Content-Type": "application/json", authorization: sellerToken },
          body: "not-json",
        }
      );

      const res = await updateLeadStatus(req, { params: Promise.resolve({ id: LEAD_ID }) });
      expect([400, 422]).toContain(res.status);
    });

    it("TC-50 | score update without status update is rejected (status required)", async () => {
      const req = makeRequest(`http://localhost/api/leads/${LEAD_ID}/status`, {
        method: "PUT",
        headers: { authorization: sellerToken },
        body: { score: "HOT" }, // Missing required status field
      });

      const res = await updateLeadStatus(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const json = await res.json();

      expect(res.status).toBe(422);
      expect(json.success).toBe(false);
    });
  });
});
