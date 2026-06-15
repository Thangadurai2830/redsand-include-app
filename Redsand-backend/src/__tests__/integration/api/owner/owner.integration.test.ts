/**
 * Integration tests for Owner API routes:
 *   GET    /api/owner                               — owner profile
 *   GET    /api/owner/listings                      — list listings (paginated)
 *   POST   /api/owner/listings                      — create listing
 *   GET    /api/owner/listings/[id]                 — listing detail
 *   PATCH  /api/owner/listings/[id]                 — update listing
 *   DELETE /api/owner/listings/[id]                 — delete listing
 *   POST   /api/owner/listings/[id]/boost           — boost listing
 *   POST   /api/owner/listings/[id]/media           — upload media
 *   DELETE /api/owner/listings/[id]/media/[mediaId] — delete media
 *   GET    /api/owner/analytics                     — analytics dashboard
 *   GET    /api/owner/interests                     — buyer leads
 */

import { NextRequest } from "next/server";
import path from "path";
import { PrismaClientKnownRequestError } from "@prisma/client/runtime/library";

function makeP2025() {
  return new PrismaClientKnownRequestError("Record not found", {
    code: "P2025",
    clientVersion: "5.0.0",
  });
}

// ── Mocks (Jest hoists these above imports) ───────────────────────────────────

jest.mock("../../../helpers/jwt", () => {
  const jwt = require("jsonwebtoken");
  return {
    makeAuthHeader: (sub: string, role = "USER") =>
      `Bearer ${jwt.sign({ sub, role, jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`,
    TEST_JWT_SECRET: "test-secret",
  };
});

jest.mock("@/lib/prisma", () => {
  const m: any = {
    user: {
      findUnique: jest.fn(),
    },
    listing: {
      findMany:   jest.fn(),
      count:      jest.fn(),
      findUnique: jest.fn(),
      create:     jest.fn(),
      update:     jest.fn(),
      delete:     jest.fn(),
      groupBy:    jest.fn(),
      aggregate:  jest.fn(),
    },
    listingBoost: {
      count:  jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    listingMedia: {
      count:     jest.fn(),
      create:    jest.fn(),
      findFirst: jest.fn(),
      delete:    jest.fn(),
      findUnique: jest.fn(),
    },
    lead: {
      findMany: jest.fn(),
      count:    jest.fn(),
      groupBy:  jest.fn(),
    },
    // Issue #4: interactive transaction — execute the callback with the mock as tx
    $transaction: jest.fn().mockImplementation((cbOrArray: any) => {
      if (typeof cbOrArray === "function") return cbOrArray(m);
      return Promise.all(cbOrArray);
    }),
    $queryRaw: jest.fn(),
  };
  return { prisma: m };
});

jest.mock("fs/promises", () => ({
  writeFile: jest.fn().mockResolvedValue(undefined),
  mkdir:     jest.fn().mockResolvedValue(undefined),
  unlink:    jest.fn().mockResolvedValue(undefined),
}));

jest.mock("crypto", () => ({
  ...jest.requireActual("crypto"),
  randomUUID: jest.fn().mockReturnValue("test-uuid"),
}));

// ── Route imports ─────────────────────────────────────────────────────────────

import { GET as getOwnerProfile }                       from "@/app/api/owner/route";
import { GET as getListings, POST as createListing }    from "@/app/api/owner/listings/route";
import {
  GET    as getListing,
  PATCH  as updateListing,
  DELETE as deleteListing,
} from "@/app/api/owner/listings/[id]/route";
import { POST as boostListing }  from "@/app/api/owner/listings/[id]/boost/route";
import { POST as uploadMedia }   from "@/app/api/owner/listings/[id]/media/route";
import { DELETE as deleteMedia } from "@/app/api/owner/listings/[id]/media/[mediaId]/route";
import { GET as getAnalytics }   from "@/app/api/owner/analytics/route";
import { GET as getInterests }   from "@/app/api/owner/interests/route";

import { makeAuthHeader }  from "../../../helpers/jwt";
import { prisma }          from "@/lib/prisma";
import { unlink }          from "fs/promises";

// ── Typed mock aliases ────────────────────────────────────────────────────────

const mockUserFindUnique    = prisma.user.findUnique       as jest.Mock;
const mockListingFindMany   = prisma.listing.findMany      as jest.Mock;
const mockListingCount      = prisma.listing.count         as jest.Mock;
const mockListingFindUnique = prisma.listing.findUnique    as jest.Mock;
const mockListingCreate     = prisma.listing.create        as jest.Mock;
const mockListingUpdate     = prisma.listing.update        as jest.Mock;
const mockListingDelete     = prisma.listing.delete        as jest.Mock;
const mockListingGroupBy    = prisma.listing.groupBy       as jest.Mock;
const mockListingAggregate  = prisma.listing.aggregate     as jest.Mock;
const mockBoostCount        = prisma.listingBoost.count    as jest.Mock;
const mockMediaCount        = prisma.listingMedia.count    as jest.Mock;
const mockMediaCreate       = prisma.listingMedia.create   as jest.Mock;
const mockMediaFindFirst    = prisma.listingMedia.findFirst as jest.Mock;
const mockMediaDelete       = prisma.listingMedia.delete   as jest.Mock;
const mockLeadFindMany      = prisma.lead.findMany         as jest.Mock;
const mockLeadCount         = prisma.lead.count            as jest.Mock;
const mockLeadGroupBy       = prisma.lead.groupBy          as jest.Mock;
const mockTransaction       = prisma.$transaction          as jest.Mock;
const mockQueryRaw          = prisma.$queryRaw             as jest.Mock;
const mockUnlink            = unlink                       as jest.Mock;

// ── Shared test data ──────────────────────────────────────────────────────────

const OWNER_ID       = "owner-123";
const OTHER_OWNER_ID = "other-owner-456";
const LISTING_ID     = "listing-abc";
const MEDIA_ID       = "media-xyz";

const ownerUser = {
  id:          OWNER_ID,
  name:        "Test Owner",
  email:       "owner@test.com",
  phone:       "+919876543210",
  role:        "OWNER",
  plan:        "PREMIUM",
  kycStatus:   "VERIFIED",
  isVerified:  true,
  isActive:    true,
  company:     "Test Realty",
  avatar:      null,
  preferences: { notifications: true, language: "en" },
  createdAt:   new Date("2024-01-01"),
  updatedAt:   new Date("2024-01-01"),
  _count:      { listings: 3 },
};

const baseListing = {
  id:            LISTING_ID,
  ownerId:       OWNER_ID,
  purpose:       "RENT",
  type:          "APARTMENT",
  listingType:   "DIRECT_RESALE",
  bhk:           2,
  area:          1200,
  rent:          25000,
  price:         null,
  furnishing:    "SEMI_FURNISHED",
  description:   "Beautiful 2BHK apartment in prime location",
  amenities:     ["Parking", "Gym"],
  address:       "123 Main Street",
  city:          "Mumbai",
  locality:      "Andheri",
  lat:           19.076,
  lng:           72.8777,
  status:        "PENDING",
  viewCount:     0,
  reraId:        null,
  isBoosted:     false,
  boostExpiresAt: null,
  createdAt:     new Date("2024-01-15"),
  updatedAt:     new Date("2024-01-15"),
  media:         [],
};

const mockBoost = {
  id:        "boost-111",
  listingId: LISTING_ID,
  boostType: "FEATURED",
  duration:  7,
  startedAt: new Date(),
  expiresAt: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
};

const mockMedia = {
  id:        MEDIA_ID,
  listingId: LISTING_ID,
  filePath:  `/uploads/${LISTING_ID}/test-uuid.jpg`,
  type:      "IMAGE",
  order:     0,
  createdAt: new Date(),
};

const mockLead = {
  id:        "lead-001",
  status:    "NEW",
  score:     "HOT",
  createdAt: new Date("2024-02-01"),
  updatedAt: new Date("2024-02-01"),
  listing: {
    id:       LISTING_ID,
    purpose:  "RENT",
    type:     "APARTMENT",
    address:  "123 Main Street",
    city:     "Mumbai",
    locality: "Andheri",
    rent:     25000,
    price:    null,
  },
  buyer: {
    id:    "buyer-001",
    name:  "John Buyer",
    email: "john@example.com",
    phone: "+911234567890",
  },
  assignee: null,
};

// ── Request builder helpers ───────────────────────────────────────────────────

function req(
  method: string,
  url: string,
  body?: unknown,
  authHeader?: string
): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

function formReq(url: string, formData: FormData, authHeader?: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method: "POST",
    headers: authHeader ? { authorization: authHeader } : {},
    body: formData,
  });
}

const ownerAuth      = makeAuthHeader(OWNER_ID, "OWNER");
const otherOwnerAuth = makeAuthHeader(OTHER_OWNER_ID, "OWNER");
const userAuth       = makeAuthHeader("user-123", "USER");

const listingParams      = { params: Promise.resolve({ id: LISTING_ID }) };
const notFoundParams     = { params: Promise.resolve({ id: "nonexistent" }) };
const mediaParams        = { params: Promise.resolve({ id: LISTING_ID, mediaId: MEDIA_ID }) };

// ── Tests ─────────────────────────────────────────────────────────────────────

describe("Owner API Integration", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  // ── 1. Owner Profile ────────────────────────────────────────────────────────

  describe("GET /api/owner — owner profile", () => {
    it("returns full profile with listing count for authenticated owner", async () => {
      mockUserFindUnique.mockResolvedValueOnce(ownerUser);

      const res  = await getOwnerProfile(req("GET", "/api/owner", undefined, ownerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data.id).toBe(OWNER_ID);
      expect(body.data.role).toBe("OWNER");
      expect(body.data._count.listings).toBe(3);
    });

    it("returns 404 when owner account does not exist", async () => {
      mockUserFindUnique.mockResolvedValueOnce(null);

      const res = await getOwnerProfile(req("GET", "/api/owner", undefined, ownerAuth));
      expect(res.status).toBe(404);
      expect((await res.json()).error).toBe("User not found");
    });

    it("returns 403 when account is disabled", async () => {
      mockUserFindUnique.mockResolvedValueOnce({ ...ownerUser, isActive: false });

      const res = await getOwnerProfile(req("GET", "/api/owner", undefined, ownerAuth));
      expect(res.status).toBe(403);
      expect((await res.json()).error).toBe("Account is disabled");
    });
  });

  // ── 2. Listing CRUD Lifecycle ───────────────────────────────────────────────

  describe("Listing CRUD lifecycle flow", () => {
    const createBody = {
      purpose:     "RENT",
      type:        "APARTMENT",
      listingType: "DIRECT_RESALE",
      bhk:         2,
      area:        1200,
      rent:        25000,
      furnishing:  "SEMI_FURNISHED",
      description: "Beautiful 2BHK apartment in prime location",
      amenities:   ["Parking", "Gym"],
      address:     "123 Main Street",
      city:        "Mumbai",
      locality:    "Andheri",
      lat:         19.076,
      lng:         72.8777,
    };

    it("creates a listing → retrieves it → updates it → deletes it", async () => {
      // Step 1: Create listing
      mockListingCreate.mockResolvedValueOnce(baseListing);

      const createRes  = await createListing(req("POST", "/api/owner/listings", createBody, ownerAuth));
      const createBody2 = await createRes.json();

      expect(createRes.status).toBe(201);
      expect(createBody2.success).toBe(true);
      expect(createBody2.data.id).toBe(LISTING_ID);
      expect(createBody2.data.status).toBe("PENDING");
      expect(createBody2.message).toBe("Listing created successfully");
      expect(mockListingCreate).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({ ownerId: OWNER_ID, status: "PENDING" }),
        })
      );

      // Step 2: Retrieve the listing
      mockListingFindUnique.mockResolvedValueOnce(baseListing);

      const getRes  = await getListing(req("GET", `/api/owner/listings/${LISTING_ID}`, undefined, ownerAuth), listingParams);
      const getBody = await getRes.json();

      expect(getRes.status).toBe(200);
      expect(getBody.data.id).toBe(LISTING_ID);
      expect(getBody.data.rent).toBe(25000);

      // Step 3: Update listing rent — merged WHERE, no findUnique needed
      const updatedListing = { ...baseListing, rent: 30000, updatedAt: new Date() };
      mockListingUpdate.mockResolvedValueOnce(updatedListing);

      const patchRes  = await updateListing(req("PATCH", `/api/owner/listings/${LISTING_ID}`, { rent: 30000 }, ownerAuth), listingParams);
      const patchBody = await patchRes.json();

      expect(patchRes.status).toBe(200);
      expect(patchBody.data.rent).toBe(30000);
      expect(patchBody.message).toBe("Listing updated successfully");
      expect(mockListingUpdate).toHaveBeenCalledWith(
        expect.objectContaining({ where: { id: LISTING_ID, ownerId: OWNER_ID }, data: { rent: 30000 } })
      );

      // Step 4: Delete listing — merged WHERE, no findUnique needed
      mockListingDelete.mockResolvedValueOnce({});

      const deleteRes  = await deleteListing(req("DELETE", `/api/owner/listings/${LISTING_ID}`, undefined, ownerAuth), listingParams);
      const deleteBody = await deleteRes.json();

      expect(deleteRes.status).toBe(200);
      expect(deleteBody.success).toBe(true);
      expect(deleteBody.message).toBe("Listing deleted successfully");
      expect(mockListingDelete).toHaveBeenCalledWith({ where: { id: LISTING_ID, ownerId: OWNER_ID } });
    });

    it("listing create assigns PENDING status regardless of caller input", async () => {
      mockListingCreate.mockResolvedValueOnce({ ...baseListing, status: "PENDING" });

      await createListing(req("POST", "/api/owner/listings", createBody, ownerAuth));

      expect(mockListingCreate).toHaveBeenCalledWith(
        expect.objectContaining({ data: expect.objectContaining({ status: "PENDING" }) })
      );
    });

    it("listing create sets ownerId from JWT, not request body", async () => {
      mockListingCreate.mockResolvedValueOnce(baseListing);

      await createListing(req("POST", "/api/owner/listings", createBody, ownerAuth));

      expect(mockListingCreate).toHaveBeenCalledWith(
        expect.objectContaining({ data: expect.objectContaining({ ownerId: OWNER_ID }) })
      );
    });

    it("returns 422 when creating RENT listing without rent field", async () => {
      const { rent, ...withoutRent } = createBody;

      const res  = await createListing(req("POST", "/api/owner/listings", withoutRent, ownerAuth));
      expect(res.status).toBe(422);
      expect((await res.json()).error).toBe("rent is required for RENT listings");
    });

    it("returns 422 when creating SALE listing without price field", async () => {
      const saleBody = { ...createBody, purpose: "SALE", rent: undefined };

      const res = await createListing(req("POST", "/api/owner/listings", saleBody, ownerAuth));
      expect(res.status).toBe(422);
      expect((await res.json()).error).toBe("price is required for SALE listings");
    });
  });

  // ── 3. Listing List + Pagination ────────────────────────────────────────────

  describe("GET /api/owner/listings — list and pagination flow", () => {
    it("returns paginated listings with correct metadata", async () => {
      mockListingFindMany.mockResolvedValueOnce([baseListing]);
      mockListingCount.mockResolvedValueOnce(1);

      const res  = await getListings(req("GET", "/api/owner/listings", undefined, ownerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data).toHaveLength(1);
      expect(body.pagination).toEqual({ page: 1, limit: 10, total: 1, totalPages: 1 });
      expect(mockListingFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ where: { ownerId: OWNER_ID }, skip: 0, take: 10 })
      );
    });

    it("scopes listings to authenticated owner's ID", async () => {
      mockListingFindMany.mockResolvedValueOnce([]);
      mockListingCount.mockResolvedValueOnce(0);

      await getListings(req("GET", "/api/owner/listings", undefined, otherOwnerAuth));

      expect(mockListingFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ where: { ownerId: OTHER_OWNER_ID } })
      );
    });

    it("filters by status when provided", async () => {
      mockListingFindMany.mockResolvedValueOnce([baseListing]);
      mockListingCount.mockResolvedValueOnce(1);

      const res = await getListings(req("GET", "/api/owner/listings?status=PENDING", undefined, ownerAuth));
      await res.json();

      expect(res.status).toBe(200);
      expect(mockListingFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ where: { ownerId: OWNER_ID, status: "PENDING" } })
      );
    });

    it("applies pagination correctly for page 2", async () => {
      mockListingFindMany.mockResolvedValueOnce([baseListing]);
      mockListingCount.mockResolvedValueOnce(15);

      const res  = await getListings(req("GET", "/api/owner/listings?page=2&limit=5", undefined, ownerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.pagination).toEqual({ page: 2, limit: 5, total: 15, totalPages: 3 });
      expect(mockListingFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ skip: 5, take: 5 })
      );
    });

    it("returns empty array and zero total when owner has no listings", async () => {
      mockListingFindMany.mockResolvedValueOnce([]);
      mockListingCount.mockResolvedValueOnce(0);

      const res  = await getListings(req("GET", "/api/owner/listings", undefined, ownerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data).toEqual([]);
      expect(body.pagination.total).toBe(0);
      expect(body.pagination.totalPages).toBe(0);
    });

    it("returns 422 for invalid pagination parameters", async () => {
      const res = await getListings(req("GET", "/api/owner/listings?page=0", undefined, ownerAuth));
      expect(res.status).toBe(422);
      expect((await res.json()).error).toBe("Invalid query parameters");
    });
  });

  // ── 4. Listing Detail Ownership ─────────────────────────────────────────────

  describe("Listing detail ownership enforcement", () => {
    it("returns listing details for the owner", async () => {
      mockListingFindUnique.mockResolvedValueOnce(baseListing);

      const res  = await getListing(req("GET", `/api/owner/listings/${LISTING_ID}`, undefined, ownerAuth), listingParams);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data.id).toBe(LISTING_ID);
    });

    it("returns 403 when accessing another owner's listing", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ ...baseListing, ownerId: OTHER_OWNER_ID });

      const res = await getListing(req("GET", `/api/owner/listings/${LISTING_ID}`, undefined, ownerAuth), listingParams);
      expect(res.status).toBe(403);
      expect((await res.json()).error).toBe("Forbidden: you do not own this listing");
    });

    it("returns 404 when listing does not exist", async () => {
      mockListingFindUnique.mockResolvedValueOnce(null);

      const res = await getListing(req("GET", "/api/owner/listings/nonexistent", undefined, ownerAuth), notFoundParams);
      expect(res.status).toBe(404);
    });

    it("returns 404 when patching another owner's listing (merged WHERE, P2025)", async () => {
      mockListingUpdate.mockRejectedValueOnce(makeP2025());

      const res = await updateListing(req("PATCH", `/api/owner/listings/${LISTING_ID}`, { rent: 20000 }, ownerAuth), listingParams);
      expect(res.status).toBe(404);
    });

    it("returns 404 when deleting another owner's listing (merged WHERE, P2025)", async () => {
      mockListingDelete.mockRejectedValueOnce(makeP2025());

      const res = await deleteListing(req("DELETE", `/api/owner/listings/${LISTING_ID}`, undefined, ownerAuth), listingParams);
      expect(res.status).toBe(404);
    });

    it("returns 400 when updating with no fields", async () => {
      const res = await updateListing(req("PATCH", `/api/owner/listings/${LISTING_ID}`, {}, ownerAuth), listingParams);
      expect(res.status).toBe(400);
      expect((await res.json()).error).toBe("No fields provided to update");
    });
  });

  // ── 5. Boost Flow ───────────────────────────────────────────────────────────

  describe("POST /api/owner/listings/[id]/boost — boost lifecycle", () => {
    it("boosts a listing and returns 201 with boost details", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ ownerId: OWNER_ID, isBoosted: false });
      mockTransaction.mockResolvedValueOnce([mockBoost, {}]);

      const res  = await boostListing(
        req("POST", `/api/owner/listings/${LISTING_ID}/boost`, { boostType: "FEATURED", duration: 7 }, ownerAuth),
        listingParams
      );
      const body = await res.json();

      expect(res.status).toBe(201);
      expect(body.success).toBe(true);
      expect(body.data.boostType).toBe("FEATURED");
      expect(body.message).toBe("Listing boosted successfully");
    });

    it("returns 409 when listing is already actively boosted", async () => {
      const futureDate = new Date(Date.now() + 10 * 24 * 60 * 60 * 1000);
      mockListingFindUnique.mockResolvedValueOnce({ ownerId: OWNER_ID, isBoosted: true, boostExpiresAt: futureDate });

      const res = await boostListing(
        req("POST", `/api/owner/listings/${LISTING_ID}/boost`, { boostType: "FEATURED", duration: 7 }, ownerAuth),
        listingParams
      );
      expect(res.status).toBe(409);
      expect((await res.json()).error).toContain("Listing is already boosted");
    });

    it("returns 403 when boosting another owner's listing", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ ownerId: OTHER_OWNER_ID, isBoosted: false });

      const res = await boostListing(
        req("POST", `/api/owner/listings/${LISTING_ID}/boost`, { boostType: "FEATURED", duration: 7 }, ownerAuth),
        listingParams
      );
      expect(res.status).toBe(403);
    });

    it("returns 404 when listing does not exist", async () => {
      mockListingFindUnique.mockResolvedValueOnce(null);

      const res = await boostListing(
        req("POST", "/api/owner/listings/nonexistent/boost", { boostType: "FEATURED", duration: 7 }, ownerAuth),
        notFoundParams
      );
      expect(res.status).toBe(404);
    });

    it("returns 422 for invalid boost type", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ ownerId: OWNER_ID, isBoosted: false });

      const res = await boostListing(
        req("POST", `/api/owner/listings/${LISTING_ID}/boost`, { boostType: "INVALID", duration: 7 }, ownerAuth),
        listingParams
      );
      expect(res.status).toBe(422);
    });

    it("returns 422 when duration is out of range", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ ownerId: OWNER_ID, isBoosted: false });

      const res = await boostListing(
        req("POST", `/api/owner/listings/${LISTING_ID}/boost`, { boostType: "FEATURED", duration: 0 }, ownerAuth),
        listingParams
      );
      expect(res.status).toBe(422);
    });
  });

  // ── 6. Media Upload / Delete Flow ──────────────────────────────────────────

  describe("Media upload → delete flow", () => {
    it("uploads an image and returns 201 with media metadata", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ ownerId: OWNER_ID });
      mockMediaCreate.mockResolvedValueOnce(mockMedia);

      const formData = new FormData();
      formData.append("file", new File([new Uint8Array(1024)], "photo.jpg", { type: "image/jpeg" }));

      const res  = await uploadMedia(formReq(`/api/owner/listings/${LISTING_ID}/media`, formData, ownerAuth), listingParams);
      const body = await res.json();

      expect(res.status).toBe(201);
      expect(body.success).toBe(true);
      expect(body.data.type).toBe("IMAGE");
      expect(body.message).toBe("Media uploaded successfully");
      expect(mockMediaCreate).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({ listingId: LISTING_ID, type: "IMAGE" }),
        })
      );
    });

    it("deletes the uploaded media and removes the file", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ ownerId: OWNER_ID });
      mockMediaFindFirst.mockResolvedValueOnce({ id: MEDIA_ID, filePath: `/uploads/${LISTING_ID}/test-uuid.jpg` });
      mockMediaDelete.mockResolvedValueOnce({});

      const res  = await deleteMedia(req("DELETE", `/api/owner/listings/${LISTING_ID}/media/${MEDIA_ID}`, undefined, ownerAuth), mediaParams);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.message).toBe("Media deleted successfully");
      expect(mockUnlink).toHaveBeenCalledWith(
        path.join(process.cwd(), "public", "uploads", LISTING_ID, "test-uuid.jpg")
      );
      expect(mockMediaDelete).toHaveBeenCalledWith({ where: { id: MEDIA_ID } });
    });

    it("media delete continues even when physical file is missing", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ ownerId: OWNER_ID });
      mockMediaFindFirst.mockResolvedValueOnce({ id: MEDIA_ID, filePath: `/uploads/${LISTING_ID}/test-uuid.jpg` });
      mockUnlink.mockRejectedValueOnce(new Error("ENOENT: file not found"));
      mockMediaDelete.mockResolvedValueOnce({});

      const res = await deleteMedia(req("DELETE", `/api/owner/listings/${LISTING_ID}/media/${MEDIA_ID}`, undefined, ownerAuth), mediaParams);
      expect(res.status).toBe(200);
      expect(mockMediaDelete).toHaveBeenCalled();
    });

    it("returns 403 when uploading to another owner's listing", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ ownerId: OTHER_OWNER_ID });

      const formData = new FormData();
      formData.append("file", new File([new Uint8Array(1024)], "photo.jpg", { type: "image/jpeg" }));

      const res = await uploadMedia(formReq(`/api/owner/listings/${LISTING_ID}/media`, formData, ownerAuth), listingParams);
      expect(res.status).toBe(403);
    });

    it("returns 415 for unsupported file type", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ ownerId: OWNER_ID });

      const formData = new FormData();
      formData.append("file", new File([new Uint8Array(512)], "script.exe", { type: "application/x-msdownload" }));

      const res = await uploadMedia(formReq(`/api/owner/listings/${LISTING_ID}/media`, formData, ownerAuth), listingParams);
      expect(res.status).toBe(415);
    });

    it("returns 413 when file exceeds 10 MB", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ ownerId: OWNER_ID });

      const formData = new FormData();
      formData.append("file", new File([new Uint8Array(11 * 1024 * 1024)], "large.jpg", { type: "image/jpeg" }));

      const res = await uploadMedia(formReq(`/api/owner/listings/${LISTING_ID}/media`, formData, ownerAuth), listingParams);
      expect(res.status).toBe(413);
    });
  });

  // ── 7. Analytics Flow ───────────────────────────────────────────────────────

  describe("GET /api/owner/analytics — analytics dashboard", () => {
    it("returns all analytics metrics for authenticated owner", async () => {
      mockListingGroupBy.mockResolvedValueOnce([
        { status: "ACTIVE",  _count: { id: 4 } },
        { status: "PENDING", _count: { id: 1 } },
      ]);
      mockListingAggregate.mockResolvedValueOnce({ _sum: { viewCount: 320 } });
      mockLeadGroupBy
        .mockResolvedValueOnce([
          { status: "NEW",       _count: { id: 8 } },
          { status: "CONTACTED", _count: { id: 4 } },
        ])
        .mockResolvedValueOnce([
          { score: "HOT",  _count: { id: 7 } },
          { score: "WARM", _count: { id: 5 } },
        ]);
      mockBoostCount.mockResolvedValueOnce(2);
      mockListingFindMany.mockResolvedValueOnce([baseListing]);
      mockLeadFindMany.mockResolvedValueOnce([mockLead]);
      mockMediaCount.mockResolvedValueOnce(10);

      const res  = await getAnalytics(req("GET", "/api/owner/analytics", undefined, ownerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data.listings.total).toBe(5);
      expect(body.data.listings.byStatus).toEqual({ ACTIVE: 4, PENDING: 1 });
      expect(body.data.totalViews).toBe(320);
      expect(body.data.leads.total).toBe(12);
      expect(body.data.leads.byStatus).toEqual({ NEW: 8, CONTACTED: 4 });
      expect(body.data.leads.byScore).toEqual({ HOT: 7, WARM: 5 });
      expect(body.data.activeBoosts).toBe(2);
      expect(body.data.topListings).toHaveLength(1);
      expect(body.data.recentLeads).toHaveLength(1);
      expect(body.data.totalMedia).toBe(10);
    });

    it("handles owner with no data — returns zero counts and empty arrays", async () => {
      mockListingGroupBy.mockResolvedValueOnce([]);
      mockListingAggregate.mockResolvedValueOnce({ _sum: { viewCount: null } });
      mockLeadGroupBy
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([]);
      mockBoostCount.mockResolvedValueOnce(0);
      mockListingFindMany.mockResolvedValueOnce([]);
      mockLeadFindMany.mockResolvedValueOnce([]);
      mockMediaCount.mockResolvedValueOnce(0);

      const res  = await getAnalytics(req("GET", "/api/owner/analytics", undefined, ownerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data.listings.total).toBe(0);
      expect(body.data.totalViews).toBe(0);
      expect(body.data.leads.total).toBe(0);
      expect(body.data.activeBoosts).toBe(0);
      expect(body.data.topListings).toEqual([]);
      expect(body.data.recentLeads).toEqual([]);
      expect(body.data.totalMedia).toBe(0);
    });

    it("scopes all analytics queries to the authenticated owner", async () => {
      mockListingGroupBy.mockResolvedValueOnce([]);
      mockListingAggregate.mockResolvedValueOnce({ _sum: { viewCount: null } });
      mockLeadGroupBy.mockResolvedValueOnce([]).mockResolvedValueOnce([]);
      mockBoostCount.mockResolvedValueOnce(0);
      mockListingFindMany.mockResolvedValueOnce([]);
      mockLeadFindMany.mockResolvedValueOnce([]);
      mockMediaCount.mockResolvedValueOnce(0);

      await getAnalytics(req("GET", "/api/owner/analytics", undefined, ownerAuth));

      expect(mockListingGroupBy).toHaveBeenCalledWith(
        expect.objectContaining({ where: { ownerId: OWNER_ID } })
      );
      expect(mockListingAggregate).toHaveBeenCalledWith(
        expect.objectContaining({ where: { ownerId: OWNER_ID } })
      );
    });
  });

  // ── 8. Interests / Leads Flow ───────────────────────────────────────────────

  describe("GET /api/owner/interests — buyer leads flow", () => {
    it("returns paginated leads with buyer and listing details", async () => {
      mockLeadFindMany.mockResolvedValueOnce([mockLead]);
      mockLeadCount.mockResolvedValueOnce(1);

      const res  = await getInterests(req("GET", "/api/owner/interests", undefined, ownerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data).toHaveLength(1);
      expect(body.data[0].id).toBe("lead-001");
      expect(body.data[0].buyer.name).toBe("John Buyer");
      expect(body.pagination).toEqual({ page: 1, limit: 10, total: 1, totalPages: 1 });
    });

    it("filters leads by status", async () => {
      mockLeadFindMany.mockResolvedValueOnce([mockLead]);
      mockLeadCount.mockResolvedValueOnce(1);

      const res = await getInterests(req("GET", "/api/owner/interests?status=NEW", undefined, ownerAuth));
      expect(res.status).toBe(200);
      expect(mockLeadFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ where: expect.objectContaining({ status: "NEW" }) })
      );
    });

    it("filters leads by score", async () => {
      mockLeadFindMany.mockResolvedValueOnce([mockLead]);
      mockLeadCount.mockResolvedValueOnce(1);

      const res = await getInterests(req("GET", "/api/owner/interests?score=HOT", undefined, ownerAuth));
      expect(res.status).toBe(200);
      expect(mockLeadFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ where: expect.objectContaining({ score: "HOT" }) })
      );
    });

    it("scopes leads to listings owned by the authenticated owner", async () => {
      mockLeadFindMany.mockResolvedValueOnce([]);
      mockLeadCount.mockResolvedValueOnce(0);

      await getInterests(req("GET", "/api/owner/interests", undefined, ownerAuth));

      expect(mockLeadFindMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({ listing: { ownerId: OWNER_ID } }),
        })
      );
    });

    it("returns empty list when owner has no leads", async () => {
      mockLeadFindMany.mockResolvedValueOnce([]);
      mockLeadCount.mockResolvedValueOnce(0);

      const res  = await getInterests(req("GET", "/api/owner/interests", undefined, ownerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data).toEqual([]);
      expect(body.pagination.total).toBe(0);
    });

    it("returns 422 for invalid query parameters", async () => {
      const res = await getInterests(req("GET", "/api/owner/interests?status=INVALID", undefined, ownerAuth));
      expect(res.status).toBe(422);
    });
  });

  // ── 9. Auth Boundary — all owner routes require valid OWNER token ────────────

  describe("Authentication boundary — all routes require valid OWNER token", () => {
    it("GET /api/owner returns 401 without token", async () => {
      expect((await getOwnerProfile(req("GET", "/api/owner"))).status).toBe(401);
    });

    it("GET /api/owner/listings returns 401 without token", async () => {
      expect((await getListings(req("GET", "/api/owner/listings"))).status).toBe(401);
    });

    it("POST /api/owner/listings returns 401 without token", async () => {
      expect((await createListing(req("POST", "/api/owner/listings", {}))).status).toBe(401);
    });

    it("GET /api/owner/listings/[id] returns 401 without token", async () => {
      expect((await getListing(req("GET", `/api/owner/listings/${LISTING_ID}`), listingParams)).status).toBe(401);
    });

    it("PATCH /api/owner/listings/[id] returns 401 without token", async () => {
      expect((await updateListing(req("PATCH", `/api/owner/listings/${LISTING_ID}`, {}), listingParams)).status).toBe(401);
    });

    it("DELETE /api/owner/listings/[id] returns 401 without token", async () => {
      expect((await deleteListing(req("DELETE", `/api/owner/listings/${LISTING_ID}`), listingParams)).status).toBe(401);
    });

    it("POST /api/owner/listings/[id]/boost returns 401 without token", async () => {
      expect((await boostListing(req("POST", `/api/owner/listings/${LISTING_ID}/boost`, {}), listingParams)).status).toBe(401);
    });

    it("GET /api/owner/analytics returns 401 without token", async () => {
      expect((await getAnalytics(req("GET", "/api/owner/analytics"))).status).toBe(401);
    });

    it("GET /api/owner/interests returns 401 without token", async () => {
      expect((await getInterests(req("GET", "/api/owner/interests"))).status).toBe(401);
    });

    it("all routes return 403 when token has USER role instead of OWNER", async () => {
      const results = await Promise.all([
        getOwnerProfile(req("GET", "/api/owner", undefined, userAuth)),
        getListings(req("GET", "/api/owner/listings", undefined, userAuth)),
        createListing(req("POST", "/api/owner/listings", {}, userAuth)),
        getListing(req("GET", `/api/owner/listings/${LISTING_ID}`, undefined, userAuth), listingParams),
        getAnalytics(req("GET", "/api/owner/analytics", undefined, userAuth)),
        getInterests(req("GET", "/api/owner/interests", undefined, userAuth)),
      ]);

      for (const res of results) {
        expect(res.status).toBe(403);
      }
    });
  });

  // ── 10. Error handling ──────────────────────────────────────────────────────

  describe("Error handling — database failures return 500", () => {
    it("GET /api/owner returns 500 on DB error", async () => {
      mockUserFindUnique.mockRejectedValueOnce(new Error("DB error"));
      const res = await getOwnerProfile(req("GET", "/api/owner", undefined, ownerAuth));
      expect(res.status).toBe(500);
      expect((await res.json()).error).toBe("Internal server error");
    });

    it("GET /api/owner/listings returns 500 on DB error", async () => {
      mockListingFindMany.mockRejectedValueOnce(new Error("DB error"));
      const res = await getListings(req("GET", "/api/owner/listings", undefined, ownerAuth));
      expect(res.status).toBe(500);
    });

    it("POST /api/owner/listings returns 500 on DB error", async () => {
      mockListingCreate.mockRejectedValueOnce(new Error("DB error"));
      const res = await createListing(req("POST", "/api/owner/listings", {
        purpose: "RENT", type: "APARTMENT", area: 1200, rent: 25000,
        description: "Test description here", address: "123 Main St",
        city: "Mumbai", locality: "Andheri", lat: 19.076, lng: 72.877,
      }, ownerAuth));
      expect(res.status).toBe(500);
    });

    it("GET /api/owner/analytics returns 500 on DB error", async () => {
      mockListingGroupBy.mockRejectedValueOnce(new Error("DB error"));
      const res = await getAnalytics(req("GET", "/api/owner/analytics", undefined, ownerAuth));
      expect(res.status).toBe(500);
    });

    it("GET /api/owner/interests returns 500 on DB error", async () => {
      mockLeadFindMany.mockRejectedValueOnce(new Error("DB error"));
      const res = await getInterests(req("GET", "/api/owner/interests", undefined, ownerAuth));
      expect(res.status).toBe(500);
    });
  });
});
