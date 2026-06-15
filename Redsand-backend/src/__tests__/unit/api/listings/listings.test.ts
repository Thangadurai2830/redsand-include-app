/**
 * Unit tests for Listings API
 */

import { NextRequest } from "next/server";
import { makeAuthHeader } from "../../../helpers/jwt";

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
    user: {
      findUnique: jest.fn(),
    },
    listing: {
      findMany: jest.fn(),
      count: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
    },
    listingMedia: {
      findUnique: jest.fn(),
      delete: jest.fn(),
    },
  },
}));

jest.mock("fs/promises", () => ({
  unlink: jest.fn().mockResolvedValue(undefined),
}));

jest.mock("@/lib/socket", () => ({
  emitOwnerAnalyticsRefresh: jest.fn(),
  emitListingViewCount: jest.fn(),
}));

jest.mock("@/lib/elasticsearch", () => ({
  updateListingInIndex: jest.fn().mockResolvedValue(undefined),
  deleteListingFromIndex: jest.fn().mockResolvedValue(undefined),
}));

import { GET as getListings, POST as createListing } from "@/app/api/listings/route";
import {
  GET as getListing,
  PUT as updateListing,
  DELETE as deleteListing,
} from "@/app/api/listings/[id]/route";
import { PATCH as updateStatus } from "@/app/api/listings/[id]/status/route";
import { DELETE as deleteMedia } from "@/app/api/listings/media/[mediaId]/route";

import { prisma } from "@/lib/prisma";
import { unlink } from "fs/promises";

const mockUserFindUnique = prisma.user.findUnique as jest.Mock;
const mockFindMany = prisma.listing.findMany as jest.Mock;
const mockCount = prisma.listing.count as jest.Mock;
const mockFindUnique = prisma.listing.findUnique as jest.Mock;
const mockCreate = prisma.listing.create as jest.Mock;
const mockUpdate = prisma.listing.update as jest.Mock;
const mockDelete = prisma.listing.delete as jest.Mock;
const mockMediaFindUnique = prisma.listingMedia.findUnique as jest.Mock;
const mockMediaDelete = prisma.listingMedia.delete as jest.Mock;
const mockUnlink = unlink as jest.Mock;

const OWNER_ID = "owner-123";
const LISTING_ID = "listing-456";
const MEDIA_ID = "media-789";

const mockListing = {
  id: LISTING_ID,
  ownerId: OWNER_ID,
  purpose: "RENT",
  type: "APARTMENT",
  listingType: "DIRECT_RESALE",
  bhk: 2,
  area: 1200,
  rent: 25000,
  price: null,
  furnishing: "SEMI_FURNISHED",
  description: "Beautiful 2BHK apartment",
  amenities: ["Parking", "Gym"],
  address: "123 Main St",
  city: "Mumbai",
  locality: "Andheri",
  lat: 19.076,
  lng: 72.8777,
  status: "ACTIVE",
  viewCount: 0,
  reraId: null,
  isBoosted: false,
  boostExpiresAt: null,
  createdAt: new Date("2024-01-01"),
  updatedAt: new Date("2024-01-01"),
};

const mockMedia = {
  id: MEDIA_ID,
  listingId: LISTING_ID,
  listing: {
    ownerId: OWNER_ID,
  },
  filePath: `/uploads/${LISTING_ID}/test-image.jpg`,
  type: "IMAGE",
  order: 0,
  createdAt: new Date(),
};

function req(method: string, url: string, body?: unknown, authHeader?: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

const ownerAuth = makeAuthHeader(OWNER_ID, "OWNER");
const adminAuth = makeAuthHeader("admin-001", "ADMIN");
const userAuth = makeAuthHeader("user-789", "USER");
const listingParams = { params: Promise.resolve({ id: LISTING_ID }) };
const notFoundParams = { params: Promise.resolve({ id: "nonexistent" }) };
const mediaParams = { params: Promise.resolve({ mediaId: MEDIA_ID }) };

describe("Listings API (Unit)", () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockUserFindUnique.mockResolvedValue({
      id: OWNER_ID,
      role: "OWNER",
      isActive: true,
    });
  });

  // GET /api/listings (Public)
  describe("GET /api/listings — browse listings", () => {
    it("returns paginated listings", async () => {
      mockFindMany.mockResolvedValue([mockListing]);
      mockCount.mockResolvedValue(1);

      const res = await getListings(req("GET", "/api/listings"));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data).toHaveLength(1);
      expect(body.pagination).toEqual({ page: 1, limit: 20, total: 1, totalPages: 1 });
    });

    it("filters by city", async () => {
      mockFindMany.mockResolvedValue([]);
      mockCount.mockResolvedValue(0);

      await getListings(req("GET", "/api/listings?city=Mumbai"));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({ city: { contains: "Mumbai", mode: "insensitive" } }),
        })
      );
    });
  });

  // POST /api/listings
  describe("POST /api/listings — create listing", () => {
    const newListingData = {
      purpose: "RENT",
      type: "APARTMENT",
      area: 1200,
      description: "New listing",
      address: "123 Test St",
      city: "Mumbai",
      locality: "Andheri",
      rent: 25000,
    };

    it("returns 401 without auth", async () => {
      const res = await createListing(req("POST", "/api/listings", newListingData));
      expect(res.status).toBe(401);
    });

    it("creates listing with valid data", async () => {
      mockCreate.mockResolvedValue({ ...mockListing, ...newListingData });

      const res = await createListing(req("POST", "/api/listings", newListingData, ownerAuth));
      const body = await res.json();

      expect(res.status).toBe(201);
      expect(body.success).toBe(true);
    });
  });

  // GET /api/listings/[id]
  describe("GET /api/listings/[id] — listing detail", () => {
    it("returns listing by id", async () => {
      mockFindUnique.mockResolvedValue(mockListing);
      mockUpdate.mockResolvedValue({ viewCount: 1 });

      const res = await getListing(req("GET", `/api/listings/${LISTING_ID}`), listingParams);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data.id).toBe(LISTING_ID);
    });
  });

  // PUT /api/listings/[id]
  describe("PUT /api/listings/[id] — update listing", () => {
    const updateData = { rent: 35000 };

    it("returns 401 without auth", async () => {
      const res = await updateListing(req("PUT", `/api/listings/${LISTING_ID}`, updateData), listingParams);
      expect(res.status).toBe(401);
    });

    it("updates listing when owner", async () => {
      mockFindUnique.mockResolvedValue(mockListing);
      mockUpdate.mockResolvedValue({ ...mockListing, ...updateData });

      const res = await updateListing(req("PUT", `/api/listings/${LISTING_ID}`, updateData, ownerAuth), listingParams);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
    });

    it("returns 403 for non-owner", async () => {
      mockFindUnique.mockResolvedValue(mockListing);
      mockUserFindUnique.mockResolvedValue({
        id: "user-789",
        role: "USER",
        isActive: true,
      });

      const res = await updateListing(req("PUT", `/api/listings/${LISTING_ID}`, updateData, userAuth), listingParams);
      expect(res.status).toBe(403);
    });
  });

  // DELETE /api/listings/[id]
  describe("DELETE /api/listings/[id] — delete listing", () => {
    it("returns 401 without auth", async () => {
      const res = await deleteListing(req("DELETE", `/api/listings/${LISTING_ID}`), listingParams);
      expect(res.status).toBe(401);
    });

    it("deletes listing when owner", async () => {
      mockFindUnique.mockResolvedValue(mockListing);
      mockDelete.mockResolvedValue({});

      const res = await deleteListing(req("DELETE", `/api/listings/${LISTING_ID}`, undefined, ownerAuth), listingParams);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
    });
  });

  // PATCH /api/listings/[id]/status
  describe("PATCH /api/listings/[id]/status — update status", () => {
    it("updates status to ACTIVE", async () => {
      mockFindUnique.mockResolvedValue(mockListing);
      mockUpdate.mockResolvedValue({ ...mockListing, status: "ACTIVE" });

      const res = await updateStatus(req("PATCH", `/api/listings/${LISTING_ID}/status`, { status: "ACTIVE" }, adminAuth), listingParams);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.message).toBe("Listing activated successfully");
    });
  });

  // DELETE /api/listings/media/[mediaId]
  describe("DELETE /api/listings/media/[mediaId] — delete media", () => {
    it("returns 401 without auth", async () => {
      const res = await deleteMedia(req("DELETE", `/api/listings/media/${MEDIA_ID}`), mediaParams);
      expect(res.status).toBe(401);
    });

    it("returns 404 when media not found", async () => {
      mockMediaFindUnique.mockResolvedValue(null);

      const res = await deleteMedia(req("DELETE", `/api/listings/media/${MEDIA_ID}`, undefined, ownerAuth), mediaParams);
      expect(res.status).toBe(404);
    });

    it("deletes media when owner", async () => {
      // Mock media with listing relation
      mockMediaFindUnique.mockResolvedValue({
        id: MEDIA_ID,
        listingId: LISTING_ID,
        listing: {
          ownerId: OWNER_ID,
        },
        filePath: `/uploads/${LISTING_ID}/test-image.jpg`,
        type: "IMAGE",
        order: 0,
      });
      mockMediaDelete.mockResolvedValue({ id: MEDIA_ID });
      mockUnlink.mockResolvedValue(undefined);

      const res = await deleteMedia(req("DELETE", `/api/listings/media/${MEDIA_ID}`, undefined, ownerAuth), mediaParams);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.message).toBe("Media deleted successfully");
    });
  });
});