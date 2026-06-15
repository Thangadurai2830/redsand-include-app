/// <reference types="jest" />
import { NextRequest } from "next/server";
import { GET as getSellerProfile } from "@/app/api/seller/route";
import { GET as getSellerListings, POST as createListing } from "@/app/api/seller/listings/route";
import { GET as getSellerLeads } from "@/app/api/seller/leads/route";
import { POST as sendCounterOffer } from "@/app/api/seller/leads/[id]/counter-offer/route";
import { GET as getSellerAnalytics } from "@/app/api/seller/analytics/route";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";

jest.mock("@/modules/seller/service", () => ({
  getSellerAnalytics: jest.fn(),
  getSellerListings: jest.fn(),
  getSellerListing: jest.fn(),
  createSellerListing: jest.fn(),
  updateSellerListing: jest.fn(),
  deleteSellerListing: jest.fn(),
  addSellerListingMedia: jest.fn(),
  deleteSellerListingMedia: jest.fn(),
  getSellerLeads: jest.fn(),
  getSellerLead: jest.fn(),
  sendSellerCounterOffer: jest.fn(),
  getSellerProfile: jest.fn(),
}));

jest.mock("@/lib/socket", () => ({
  emitCounterOfferToBuyer: jest.fn(),
}));

import {
  getSellerAnalytics as mockGetSellerAnalytics,
  sendSellerCounterOffer as mockSendSellerCounterOffer,
} from "@/modules/seller/service";
const mockAnalyticsService = mockGetSellerAnalytics as jest.Mock;
const mockCounterOfferService = mockSendSellerCounterOffer as jest.Mock;

jest.mock("@/lib/prisma", () => {
  const m: any = {
    user: { findUnique: jest.fn() },
    listing: {
      findMany: jest.fn(),
      create: jest.fn(),
      count: jest.fn(),
      aggregate: jest.fn(),
      groupBy: jest.fn(),
    },
    lead: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      update: jest.fn(),
      count: jest.fn(),
    },
    savedListing: { count: jest.fn() },
    notification: { create: jest.fn() },
    $transaction: jest.fn().mockImplementation((cbOrArray: any) => {
      if (typeof cbOrArray === "function") return cbOrArray(m);
      return Promise.all(cbOrArray);
    }),
  };
  return { prisma: m };
});

import { prisma } from "@/lib/prisma";

const mockUserFindUnique = prisma.user.findUnique as jest.Mock;
const mockListingFindMany = prisma.listing.findMany as jest.Mock;
const mockListingCreate = prisma.listing.create as jest.Mock;
const mockListingCount = prisma.listing.count as jest.Mock;
const mockListingAggregate = prisma.listing.aggregate as jest.Mock;
const mockListingGroupBy = prisma.listing.groupBy as jest.Mock;
const mockLeadFindMany = prisma.lead.findMany as jest.Mock;
const mockLeadFindUnique = prisma.lead.findUnique as jest.Mock;
const mockLeadUpdate = prisma.lead.update as jest.Mock;
const mockLeadCount = prisma.lead.count as jest.Mock;
const mockSavedListingCount = prisma.savedListing.count as jest.Mock;
const mockNotificationCreate = prisma.notification.create as jest.Mock;

const SELLER_ID = "seller-123";
const BUYER_ID = "buyer-123";
const LISTING_ID = "listing-456";
const LEAD_ID = "lead-789";

const mockSellerUser = {
  id: SELLER_ID,
  name: "Test Seller",
  email: "seller@test.com",
  phone: "+919876543210",
  role: "SELLER",
  plan: "FREE",
  kycStatus: "UNVERIFIED",
  isVerified: false,
  isActive: true,
  avatar: null,
  preferences: {},
  createdAt: new Date("2024-01-01"),
  updatedAt: new Date("2024-01-01"),
};

const mockListing = {
  id: LISTING_ID,
  ownerId: SELLER_ID,
  purpose: "RENT",
  type: "APARTMENT",
  area: 1200,
  rent: 25000,
  price: null,
  description: "Beautiful test apartment",
  address: "123 Test Street",
  city: "Mumbai",
  locality: "Andheri",
  lat: 19.076,
  lng: 72.8777,
  status: "ACTIVE",
  viewCount: 0,
  media: [],
  createdAt: new Date("2024-01-01"),
  updatedAt: new Date("2024-01-01"),
};

const mockLead = {
  id: LEAD_ID,
  listingId: LISTING_ID,
  buyerId: BUYER_ID,
  status: "NEW",
  score: "WARM",
  assignedTo: null,
  createdAt: new Date("2024-01-01"),
  updatedAt: new Date("2024-01-01"),
  listing: {
    id: LISTING_ID,
    ownerId: SELLER_ID,
    address: "123 Test Street",
    city: "Mumbai",
    locality: "Andheri",
  },
  buyer: {
    id: BUYER_ID,
    name: "Test Buyer",
    email: "buyer@test.com",
    phone: "+919876543211",
    avatar: null,
  },
};

describe("Seller API Integration Tests", () => {
  beforeEach(() => {
    jest.clearAllMocks();
    // Re-apply $transaction mock since clearAllMocks resets its implementation
    (prisma.$transaction as jest.Mock).mockImplementation((cbOrArray: any) => {
      if (typeof cbOrArray === "function") return cbOrArray(prisma);
      return Promise.all(cbOrArray);
    });
  });

  describe("GET /api/seller (Seller Profile)", () => {
    it("should return seller profile successfully", async () => {
      mockUserFindUnique.mockResolvedValueOnce(mockSellerUser);

      const req = new NextRequest("http://localhost:3000/api/seller", {
        headers: { authorization: makeAuthHeader(SELLER_ID) },
      });

      const response = await getSellerProfile(req);
      const result = await response.json();

      expect(response.status).toBe(200);
      expect(result.success).toBe(true);
      expect(result.data.id).toBe(SELLER_ID);
      expect(result.data.role).toBe("SELLER");
    });

    it("should reject non-seller users", async () => {
      mockUserFindUnique.mockResolvedValueOnce({ ...mockSellerUser, id: BUYER_ID, role: "USER" });

      const req = new NextRequest("http://localhost:3000/api/seller", {
        headers: { authorization: makeAuthHeader(BUYER_ID) },
      });

      const response = await getSellerProfile(req);
      const result = await response.json();

      expect(response.status).toBe(404);
      expect(result.success).toBe(false);
    });
  });

  describe("GET /api/seller/listings (Seller Listings)", () => {
    it("should return seller's listings", async () => {
      mockListingFindMany.mockResolvedValueOnce([mockListing]);

      const req = new NextRequest("http://localhost:3000/api/seller/listings", {
        headers: { authorization: makeAuthHeader(SELLER_ID) },
      });

      const response = await getSellerListings(req);
      const result = await response.json();

      expect(response.status).toBe(200);
      expect(result.success).toBe(true);
      expect(Array.isArray(result.data)).toBe(true);
      expect(result.data.length).toBeGreaterThan(0);
      expect(result.data[0].ownerId).toBe(SELLER_ID);
    });

    it("should return empty array for seller with no listings", async () => {
      mockListingFindMany.mockResolvedValueOnce([]);

      const req = new NextRequest("http://localhost:3000/api/seller/listings", {
        headers: { authorization: makeAuthHeader(SELLER_ID) },
      });

      const response = await getSellerListings(req);
      const result = await response.json();

      expect(response.status).toBe(200);
      expect(result.success).toBe(true);
      expect(result.data).toEqual([]);
    });
  });

  describe("POST /api/seller/listings (Create Listing)", () => {
    it("should create listing successfully", async () => {
      const createdListing = { ...mockListing, purpose: "SALE", type: "VILLA", price: 15000000 };
      mockListingCreate.mockResolvedValueOnce(createdListing);

      const req = new NextRequest("http://localhost:3000/api/seller/listings", {
        method: "POST",
        headers: {
          authorization: makeAuthHeader(SELLER_ID),
          "content-type": "application/json",
        },
        body: JSON.stringify({
          purpose: "SALE",
          type: "VILLA",
          area: 2500,
          price: 15000000,
          description: "Luxury villa for sale",
          address: "456 Villa Street",
          city: "Pune",
          locality: "Koregaon Park",
          lat: 18.5362,
          lng: 73.894,
        }),
      });

      const response = await createListing(req);
      const result = await response.json();

      expect(response.status).toBe(201);
      expect(result.success).toBe(true);
      expect(result.data.ownerId).toBe(SELLER_ID);
    });

    it("should return 422 for invalid listing data", async () => {
      const req = new NextRequest("http://localhost:3000/api/seller/listings", {
        method: "POST",
        headers: {
          authorization: makeAuthHeader(SELLER_ID),
          "content-type": "application/json",
        },
        body: JSON.stringify({ type: "APARTMENT" }),
      });

      const response = await createListing(req);
      const result = await response.json();

      expect(response.status).toBe(422);
      expect(result.success).toBe(false);
    });
  });

  describe("GET /api/seller/leads (Seller Leads)", () => {
    it("should return seller's leads", async () => {
      mockListingFindMany.mockResolvedValueOnce([{ id: LISTING_ID }]);
      mockLeadFindMany.mockResolvedValueOnce([mockLead]);

      const req = new NextRequest("http://localhost:3000/api/seller/leads", {
        headers: { authorization: makeAuthHeader(SELLER_ID) },
      });

      const response = await getSellerLeads(req);
      const result = await response.json();

      expect(response.status).toBe(200);
      expect(result.success).toBe(true);
      expect(Array.isArray(result.data)).toBe(true);
      expect(result.data.length).toBeGreaterThan(0);
      expect(result.data[0]).toHaveProperty("id");
      expect(result.data[0]).toHaveProperty("listing");
      expect(result.data[0]).toHaveProperty("buyer");
    });
  });

  describe("POST /api/seller/leads/[id]/counter-offer (Send Counter Offer)", () => {
    it("should send counter offer successfully", async () => {
      const updatedLead = {
        id: LEAD_ID,
        listingId: LISTING_ID,
        buyerId: BUYER_ID,
        status: "NEGOTIATION",
        score: "WARM",
        createdAt: new Date("2024-01-01"),
        updatedAt: new Date("2024-01-01"),
      };
      mockCounterOfferService.mockResolvedValueOnce({ data: { lead: updatedLead, notification: {} } });

      const req = new NextRequest(
        `http://localhost:3000/api/seller/leads/${LEAD_ID}/counter-offer`,
        {
          method: "POST",
          headers: {
            authorization: makeAuthHeader(SELLER_ID),
            "content-type": "application/json",
          },
          body: JSON.stringify({ price: 30000 }),
        }
      );

      const response = await sendCounterOffer(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const result = await response.json();

      expect(response.status).toBe(200);
      expect(result.success).toBe(true);
      expect(result.message).toBe("Counter offer sent successfully");
      expect(result.data.id).toBe(LEAD_ID);
    });

    it("should reject invalid lead ID", async () => {
      mockCounterOfferService.mockResolvedValueOnce({ error: "not_found" });

      const fakeLeadId = "00000000-0000-0000-0000-000000000000";
      const req = new NextRequest(
        `http://localhost:3000/api/seller/leads/${fakeLeadId}/counter-offer`,
        {
          method: "POST",
          headers: {
            authorization: makeAuthHeader(SELLER_ID),
            "content-type": "application/json",
          },
          body: JSON.stringify({ price: 30000 }),
        }
      );

      const response = await sendCounterOffer(req, { params: Promise.resolve({ id: fakeLeadId }) });
      const result = await response.json();

      expect(response.status).toBe(404);
      expect(result.success).toBe(false);
      expect(result.error).toBe("Lead not found");
    });

    it("should return 422 for invalid price", async () => {
      const req = new NextRequest(
        `http://localhost:3000/api/seller/leads/${LEAD_ID}/counter-offer`,
        {
          method: "POST",
          headers: {
            authorization: makeAuthHeader(SELLER_ID),
            "content-type": "application/json",
          },
          body: JSON.stringify({ price: -500 }),
        }
      );

      const response = await sendCounterOffer(req, { params: Promise.resolve({ id: LEAD_ID }) });
      const result = await response.json();

      expect(response.status).toBe(422);
      expect(result.success).toBe(false);
    });
  });

  describe("GET /api/seller/analytics (Seller Analytics)", () => {
    it("should return analytics data", async () => {
      mockAnalyticsService.mockResolvedValueOnce({
        listings: { total: 5, byStatus: { ACTIVE: 3, PENDING: 2 }, byPurpose: { RENT: 3, SALE: 2 } },
        totalViews: 150,
        totalSaved: 20,
        leads: { total: 10, recentCount: 2, byStatus: { OPEN: 8, CLOSED: 2 }, byScore: { HOT: 3, WARM: 7 } },
        activeBoosts: 0,
        totalMedia: 6,
        topListings: [],
        recentLeads: [],
      });

      const req = new NextRequest("http://localhost:3000/api/seller/analytics", {
        headers: { authorization: makeAuthHeader(SELLER_ID) },
      });

      const response = await getSellerAnalytics(req);
      const result = await response.json();

      expect(response.status).toBe(200);
      expect(result.success).toBe(true);
      expect(result.data.total_listings).toBe(5);
      expect(result.data.total_views).toBe(150);
      expect(result.data.total_leads).toBe(10);
      expect(result.data.total_saved).toBe(20);
      expect(result.data.recent_leads).toBe(2);
      expect(typeof result.data.total_listings).toBe("number");
      expect(typeof result.data.total_leads).toBe("number");
    });
  });

  describe("Authentication & Authorization", () => {
    it("should reject requests without authentication", async () => {
      const req = new NextRequest("http://localhost:3000/api/seller");

      const response = await getSellerProfile(req);
      const result = await response.json();

      expect(response.status).toBe(401);
      expect(result.success).toBe(false);
      expect(result.error).toMatch(/Unauthorized|Authorization token required/i);
    });

    it("should reject invalid JWT tokens", async () => {
      const req = new NextRequest("http://localhost:3000/api/seller", {
        headers: { authorization: "Bearer invalid-token" },
      });

      const response = await getSellerProfile(req);
      const result = await response.json();

      expect(response.status).toBe(401);
      expect(result.success).toBe(false);
    });

    it("should return 500 when analytics service throws", async () => {
      mockAnalyticsService.mockRejectedValueOnce(new Error("db error"));

      const req = new NextRequest("http://localhost:3000/api/seller/analytics", {
        headers: { authorization: makeAuthHeader(SELLER_ID) },
      });

      const response = await getSellerAnalytics(req);
      expect(response.status).toBe(500);
    });
  });
});
