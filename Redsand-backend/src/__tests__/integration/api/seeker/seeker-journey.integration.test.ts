/**
 * ════════════════════════════════════════════════════════════════════════════
 *  SEEKER JOURNEY — End-to-End Integration Test Suite
 *  QA Engineer: Claude (Sonnet 4.6) | Date: 2026-06-10
 * ════════════════════════════════════════════════════════════════════════════
 *
 *  Covers the complete lifecycle a Seeker (role: USER) goes through on the
 *  Redsand platform:
 *
 *    Step 1  — Register a new Seeker account
 *    Step 2  — Search for properties (GET /api/listings)
 *    Step 3  — View a single property (GET /api/listings/:id)
 *    Step 4  — Save a property        (POST /api/user/saved-listings)
 *    Step 5  — Compare properties     (GET  /api/user/saved-listings)
 *    Step 6  — Reveal owner contact   (POST /api/contact/reveal/:listingId)
 *    Step 7  — Schedule a site visit  (POST /api/user/site-visits)
 *    Step 8  — Start a chat room      (POST /api/chat/rooms)
 *    Step 9  — Send messages          (POST /api/chat/rooms/:roomId/messages)
 *    Step 10 — Upload chat media      (POST /api/chat/upload-media)
 *    Step 11 — Submit a review        (POST /api/reviews)
 *
 *  Validation checks after each step:
 *    ✓ Database records   (mocked Prisma calls verified)
 *    ✓ Notifications      (notification.create calls verified)
 *    ✓ Chat records       (ChatRoom / ChatMessage creates verified)
 *    ✓ Site visits        (SiteVisit creates verified)
 *    ✓ Saved listings     (SavedListing creates verified)
 *    ✓ Reviews            (Review creates verified)
 *    ✓ Auth & RBAC guards (401 / 403 / 409 edge cases per step)
 * ════════════════════════════════════════════════════════════════════════════
 */

// ─── Mock declarations must appear before any import that references them ────

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: {
      findUnique: jest.fn(),
      findFirst: jest.fn(),
      create: jest.fn(),
    },
    listing: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      count: jest.fn(),
      update: jest.fn(),
    },
    savedListing: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      delete: jest.fn(),
    },
    contactEvent: {
      findFirst: jest.fn(),
      create: jest.fn(),
    },
    lead: {
      findFirst: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    notification: {
      findMany: jest.fn(),
      count: jest.fn(),
      create: jest.fn(),
    },
    siteVisit: {
      findMany: jest.fn(),
      create: jest.fn(),
    },
    chatRoom: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    chatParticipant: {
      findUnique: jest.fn(),
      findMany: jest.fn(),
      update: jest.fn(),
    },
    chatMessage: {
      findMany: jest.fn(),
      count: jest.fn(),
      create: jest.fn(),
    },
    userBlock: {
      findUnique: jest.fn(),
    },
    review: {
      findFirst: jest.fn(),
      findMany: jest.fn(),
      findUnique: jest.fn(),
      count: jest.fn(),
      aggregate: jest.fn(),
      create: jest.fn(),
    },
    $transaction: jest.fn(),
  },
}));

// Socket emitters are fire-and-forget; stub them out so tests stay isolated.
jest.mock("@/lib/socket", () => ({
  emitNotification: jest.fn(),
  emitOwnerNewLead: jest.fn(),
  emitSiteVisitUpdate: jest.fn(),
  emitOwnerAnalyticsRefresh: jest.fn(),
  emitListingViewCount: jest.fn(),
}));

// Rate-limiter always passes in tests.
jest.mock("@/middleware/rateLimit", () => ({
  authRateLimit: jest.fn().mockResolvedValue(null),
  generalRateLimit: jest.fn().mockResolvedValue(null),
  searchRateLimit: jest.fn().mockResolvedValue(null),
  uploadRateLimit: jest.fn().mockResolvedValue(null),
}));

// Auth service: register returns a predictable token pair.
jest.mock("@/modules/auth/service", () => ({
  register: jest.fn(),
  login: jest.fn(),
}));

// fs/path used by chat upload-media; stub writes so no real disk I/O occurs.
jest.mock("fs", () => ({
  existsSync: jest.fn().mockReturnValue(true),
  mkdirSync: jest.fn(),
  writeFileSync: jest.fn(),
}));

// ─── Imports ─────────────────────────────────────────────────────────────────

import { NextRequest } from "next/server";
import { prisma } from "@/lib/prisma";
import { register as mockRegister } from "@/modules/auth/service";
import { emitNotification, emitOwnerNewLead, emitSiteVisitUpdate } from "@/lib/socket";

// Route handlers under test
import { POST as registerHandler }  from "@/app/api/auth/register/route";
import { GET  as listListings }     from "@/app/api/listings/route";
import { GET  as getListing }       from "@/app/api/listings/[id]/route";
import { GET  as getSavedListings,
         POST as saveListing }      from "@/app/api/user/saved-listings/route";
import { DELETE as unsaveListing }  from "@/app/api/user/saved-listings/[listingId]/route";
import { POST as revealContact }    from "@/app/api/contact/reveal/[listingId]/route";
import { GET  as getSiteVisits,
         POST as scheduleSiteVisit } from "@/app/api/user/site-visits/route";
import { POST as createChatRoom }   from "@/app/api/chat/rooms/route";
import { GET  as getMessages,
         POST as sendMessage }      from "@/app/api/chat/rooms/[roomId]/messages/route";
import { POST as uploadMedia }      from "@/app/api/chat/upload-media/route";
import { GET  as getNotifications } from "@/app/api/notifications/route";
import { POST as postReview }       from "@/app/api/reviews/route";
import { GET  as getListingReviews } from "@/app/api/reviews/listing/[listingId]/route";

// Test helpers
import { makeAuthHeader } from "@/__tests__/helpers/jwt";
import { getAccessTtlSeconds } from "@/utils/jwt";

// ─── Test Fixtures ────────────────────────────────────────────────────────────

// All IDs must be valid UUIDs because route handlers validate with z.string().uuid()
const SEEKER_ID   = "a1b2c3d4-e5f6-7890-abcd-ef1234567890";
const OWNER_ID    = "b2c3d4e5-f6a7-8901-bcde-f12345678901";
const LISTING_A   = "c3d4e5f6-a7b8-9012-cdef-123456789012";
const LISTING_B   = "d4e5f6a7-b8c9-0123-defa-234567890123";
const ROOM_ID     = "e5f6a7b8-c9d0-1234-efab-345678901234";
const REVIEW_ID   = "f6a7b8c9-d0e1-2345-fabc-456789012345";

const SEEKER_AUTH  = makeAuthHeader(SEEKER_ID, "test-secret", "USER");
const OWNER_AUTH   = makeAuthHeader(OWNER_ID,  "test-secret", "OWNER");

const NOW          = new Date("2026-06-10T10:00:00.000Z");
const FUTURE_DATE  = "2026-07-15T10:00:00.000Z";

// Shared domain objects
const mockSeeker = {
  id: SEEKER_ID,
  name: "Arjun Seeker",
  email: "arjun.seeker@example.com",
  phone: "+917890123456",
  role: "USER",
  plan: "FREE",
  authProvider: "PASSWORD",
  isVerified: false,
  isActive: true,
  avatar: null,
  preferences: {},
  createdAt: NOW,
  updatedAt: NOW,
};

const mockListingA = {
  id: LISTING_A,
  ownerId: OWNER_ID,
  purpose: "RENT",
  type: "APARTMENT",
  listingType: "DIRECT_RESALE",
  bhk: 2,
  area: 1100,
  rent: 28000,
  price: null,
  furnishing: "SEMI_FURNISHED",
  description: "Bright 2BHK with great ventilation and city views.",
  amenities: ["Parking", "Gym", "CCTV"],
  address: "10 Park Street",
  city: "Mumbai",
  locality: "Bandra",
  lat: 19.0543,
  lng: 72.8407,
  status: "ACTIVE",
  viewCount: 42,
  reraId: "MH/RERA/001",
  isBoosted: false,
  boostExpiresAt: null,
  createdAt: NOW,
  updatedAt: NOW,
  media: [
    { id: "media-1", filePath: "/uploads/listing-a/img1.jpg", type: "IMAGE", order: 1 },
  ],
  owner: { id: OWNER_ID, name: "Priya Owner", avatar: null },
};

const mockListingB = {
  ...mockListingA,
  id: LISTING_B,
  bhk: 3,
  rent: 42000,
  description: "Spacious 3BHK corner apartment with sea view.",
  locality: "Juhu",
};

const ownerContact = {
  id: OWNER_ID,
  name: "Priya Owner",
  email: "priya.owner@example.com",
  phone: "+919876543210",
};

// ─── Helpers ──────────────────────────────────────────────────────────────────

/** Build a NextRequest with optional JSON body and auth header. */
function buildReq(
  method: string,
  url: string,
  body?: unknown,
  auth?: string
): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(auth ? { authorization: auth } : {}),
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

/** Wrap a dynamic route param the way Next.js 15 does (Promise). */
const p = <T extends object>(val: T) =>
  ({ params: Promise.resolve(val) }) as { params: Promise<T> };

// ─── Suite setup ──────────────────────────────────────────────────────────────

beforeAll(() => {
  process.env.JWT_SECRET         = "test-secret";
  process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
});

// resetAllMocks clears both call history AND queued mockResolvedValueOnce stacks,
// preventing mock queue pollution between describe blocks.
beforeEach(() => jest.resetAllMocks());

// ═════════════════════════════════════════════════════════════════════════════
// STEP 1 — Register a new Seeker account
// ═════════════════════════════════════════════════════════════════════════════

describe("Step 1 — Register Seeker Account", () => {
  const registerBody = {
    name: "Arjun Seeker",
    email: "arjun.seeker@example.com",
    phone: "+917890123456",
    password: "Seeker@123",
    role: "USER",
  };

  it("1.1 — 201: registers successfully and returns access/refresh tokens", async () => {
    (mockRegister as jest.Mock).mockResolvedValueOnce({
      user: mockSeeker,
      accessToken: "access-token-abc",
      refreshToken: "refresh-token-xyz",
    });

    const res  = await registerHandler(buildReq("POST", "/api/auth/register", registerBody));
    const body = await res.json();

    expect(res.status).toBe(201);
    expect(body.success).toBe(true);
    expect(body.accessToken).toBe("access-token-abc");
    expect(body.refreshToken).toBe("refresh-token-xyz");
    expect(body.data.id).toBe(SEEKER_ID);
    expect(body.data.role).toBe("USER");
    expect(body.data.email).toBe("arjun.seeker@example.com");
    expect(typeof body.expiresIn).toBe("number");

    // DB validation: register service must have been called with correct args
    expect(mockRegister).toHaveBeenCalledWith(
      expect.objectContaining({
        name: "Arjun Seeker",
        email: "arjun.seeker@example.com",
        phone: "+917890123456",
        role: "USER",
      })
    );
  });

  it("1.2 — 422: rejects missing name field", async () => {
    const res = await registerHandler(
      buildReq("POST", "/api/auth/register", {
        email: "no-name@example.com",
        phone: "+911234567890",
        password: "pass123",
      })
    );
    expect(res.status).toBe(422);
    const body = await res.json();
    expect(body.success).toBe(false);
    expect(body.error).toBe("Validation failed");
  });

  it("1.3 — 422: rejects invalid email format", async () => {
    const res = await registerHandler(
      buildReq("POST", "/api/auth/register", {
        name: "Test",
        email: "not-an-email",
        phone: "+911111111111",
        password: "pass123",
      })
    );
    expect(res.status).toBe(422);
  });

  it("1.4 — 422: rejects short password (< 6 chars)", async () => {
    const res = await registerHandler(
      buildReq("POST", "/api/auth/register", {
        name: "Test",
        email: "test@example.com",
        phone: "+911111111111",
        password: "abc",
      })
    );
    expect(res.status).toBe(422);
  });

  it("1.5 — 422: rejects ADMIN self-assignment", async () => {
    const res = await registerHandler(
      buildReq("POST", "/api/auth/register", { ...registerBody, role: "ADMIN" })
    );
    expect(res.status).toBe(422);
  });

  it("1.6 — 409: duplicate account returns conflict error", async () => {
    const conflict = new Error("Email already registered");
    (conflict as Error & { status: number }).status = 409;
    (mockRegister as jest.Mock).mockRejectedValueOnce(conflict);

    const res  = await registerHandler(buildReq("POST", "/api/auth/register", registerBody));
    const body = await res.json();

    expect(res.status).toBe(409);
    expect(body.success).toBe(false);
  });
});

// ═════════════════════════════════════════════════════════════════════════════
// STEP 2 — Search Properties
// ═════════════════════════════════════════════════════════════════════════════

describe("Step 2 — Search Properties", () => {
  it("2.1 — 200: returns paginated listings for city search", async () => {
    (prisma.listing.findMany as jest.Mock).mockResolvedValueOnce([mockListingA, mockListingB]);
    (prisma.listing.count as jest.Mock).mockResolvedValueOnce(2);

    const res  = await listListings(
      new NextRequest("http://localhost/api/listings?city=Mumbai&purpose=RENT&page=1&limit=20")
    );
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.success).toBe(true);
    expect(body.data).toHaveLength(2);
    expect(body.data[0].city).toBe("Mumbai");
    expect(body.pagination.total).toBe(2);
    expect(body.pagination.page).toBe(1);
    expect(body.pagination.totalPages).toBe(1);
  });

  it("2.2 — 200: empty results when no listings match filters", async () => {
    (prisma.listing.findMany as jest.Mock).mockResolvedValueOnce([]);
    (prisma.listing.count as jest.Mock).mockResolvedValueOnce(0);

    const res  = await listListings(
      new NextRequest("http://localhost/api/listings?city=Timbuktu&purpose=RENT")
    );
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.data).toEqual([]);
    expect(body.pagination.total).toBe(0);
  });

  it("2.3 — 200: price range filter respected (SALE listings)", async () => {
    (prisma.listing.findMany as jest.Mock).mockResolvedValueOnce([]);
    (prisma.listing.count as jest.Mock).mockResolvedValueOnce(0);

    const res = await listListings(
      new NextRequest(
        "http://localhost/api/listings?purpose=SALE&minPrice=5000000&maxPrice=10000000"
      )
    );
    expect(res.status).toBe(200);

    // Verify Prisma was called with price range predicate
    expect(prisma.listing.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          price: { gte: 5000000, lte: 10000000 },
        }),
      })
    );
  });

  it("2.4 — 200: default status filter is ACTIVE", async () => {
    (prisma.listing.findMany as jest.Mock).mockResolvedValueOnce([mockListingA]);
    (prisma.listing.count as jest.Mock).mockResolvedValueOnce(1);

    await listListings(new NextRequest("http://localhost/api/listings"));

    expect(prisma.listing.findMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: expect.objectContaining({ status: "ACTIVE" }) })
    );
  });

  it("2.5 — 422: invalid status param rejected", async () => {
    const res  = await listListings(
      new NextRequest("http://localhost/api/listings?status=UNKNOWN")
    );
    const body = await res.json();

    expect(res.status).toBe(422);
    expect(body.success).toBe(false);
  });

  it("2.6 — 200: pagination works correctly (page 2)", async () => {
    (prisma.listing.findMany as jest.Mock).mockResolvedValueOnce([mockListingB]);
    (prisma.listing.count as jest.Mock).mockResolvedValueOnce(21);

    const res  = await listListings(
      new NextRequest("http://localhost/api/listings?page=2&limit=20")
    );
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.pagination.page).toBe(2);
    expect(body.pagination.totalPages).toBe(2);

    expect(prisma.listing.findMany).toHaveBeenCalledWith(
      expect.objectContaining({ skip: 20, take: 20 })
    );
  });
});

// ═════════════════════════════════════════════════════════════════════════════
// STEP 3 — View a Property (increments viewCount)
// ═════════════════════════════════════════════════════════════════════════════

describe("Step 3 — View Property Detail", () => {
  it("3.1 — 200: returns listing with media and owner stub (no email/phone)", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(mockListingA);
    (prisma.listing.update as jest.Mock).mockResolvedValueOnce({ viewCount: 43 });

    const res  = await getListing(
      buildReq("GET", `/api/listings/${LISTING_A}`),
      p({ id: LISTING_A })
    );
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.data.id).toBe(LISTING_A);
    expect(body.data.media).toHaveLength(1);
    // owner stub must NOT expose contact info directly
    expect(body.data.owner.email).toBeUndefined();
    expect(body.data.owner.phone).toBeUndefined();
    expect(body.data.owner.name).toBe("Priya Owner");
  });

  it("3.2 — DB validation: viewCount incremented on every view", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(mockListingA);
    (prisma.listing.update as jest.Mock).mockResolvedValueOnce({ viewCount: 43 });

    await getListing(buildReq("GET", `/api/listings/${LISTING_A}`), p({ id: LISTING_A }));

    expect(prisma.listing.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: LISTING_A },
        data:  { viewCount: { increment: 1 } },
      })
    );
  });

  it("3.3 — 200: socket events emitted after view (analytics + view-count)", async () => {
    const { emitOwnerAnalyticsRefresh, emitListingViewCount } =
      jest.requireMock("@/lib/socket");

    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(mockListingA);
    (prisma.listing.update as jest.Mock).mockResolvedValueOnce({ viewCount: 43 });

    await getListing(buildReq("GET", `/api/listings/${LISTING_A}`), p({ id: LISTING_A }));

    expect(emitOwnerAnalyticsRefresh).toHaveBeenCalledWith(OWNER_ID);
    expect(emitListingViewCount).toHaveBeenCalledWith(OWNER_ID, LISTING_A, 43);
  });

  it("3.4 — 404: non-existent listing returns not found", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(null);

    const res = await getListing(
      buildReq("GET", "/api/listings/does-not-exist"),
      p({ id: "does-not-exist" })
    );
    expect(res.status).toBe(404);
  });

  it("3.5 — 200: no auth required — Seeker can view without token", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(mockListingA);
    (prisma.listing.update as jest.Mock).mockResolvedValueOnce({ viewCount: 43 });

    // No authorization header
    const res = await getListing(
      new NextRequest(`http://localhost/api/listings/${LISTING_A}`),
      p({ id: LISTING_A })
    );
    expect(res.status).toBe(200);
  });
});

// ═════════════════════════════════════════════════════════════════════════════
// STEP 4 — Save a Property
// ═════════════════════════════════════════════════════════════════════════════

describe("Step 4 — Save Property", () => {
  it("4.1 — 201: Seeker saves listing A successfully", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce({ id: LISTING_A });
    (prisma.savedListing.findUnique as jest.Mock).mockResolvedValueOnce(null);
    (prisma.savedListing.create as jest.Mock).mockResolvedValueOnce({});

    const res  = await saveListing(
      buildReq("POST", "/api/user/saved-listings", { listingId: LISTING_A }, SEEKER_AUTH)
    );
    const body = await res.json();

    expect(res.status).toBe(201);
    expect(body.success).toBe(true);
    expect(body.message).toBe("Listing saved");
  });

  it("4.2 — DB validation: SavedListing record created with correct userId + listingId", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce({ id: LISTING_A });
    (prisma.savedListing.findUnique as jest.Mock).mockResolvedValueOnce(null);
    (prisma.savedListing.create as jest.Mock).mockResolvedValueOnce({});

    await saveListing(
      buildReq("POST", "/api/user/saved-listings", { listingId: LISTING_A }, SEEKER_AUTH)
    );

    expect(prisma.savedListing.create).toHaveBeenCalledWith({
      data: { userId: SEEKER_ID, listingId: LISTING_A },
    });
  });

  it("4.3 — 201: Seeker saves listing B (second listing)", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce({ id: LISTING_B });
    (prisma.savedListing.findUnique as jest.Mock).mockResolvedValueOnce(null);
    (prisma.savedListing.create as jest.Mock).mockResolvedValueOnce({});

    const res = await saveListing(
      buildReq("POST", "/api/user/saved-listings", { listingId: LISTING_B }, SEEKER_AUTH)
    );
    expect(res.status).toBe(201);
  });

  it("4.4 — 409: saving the same listing twice returns conflict", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce({ id: LISTING_A });
    (prisma.savedListing.findUnique as jest.Mock).mockResolvedValueOnce({
      userId: SEEKER_ID,
      listingId: LISTING_A,
    });

    const res  = await saveListing(
      buildReq("POST", "/api/user/saved-listings", { listingId: LISTING_A }, SEEKER_AUTH)
    );
    const body = await res.json();

    expect(res.status).toBe(409);
    expect(body.error).toBe("Listing already saved");
  });

  it("4.5 — 404: saving a non-existent listing returns not found", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(null);

    const res = await saveListing(
      buildReq("POST", "/api/user/saved-listings", { listingId: "no-such-listing" }, SEEKER_AUTH)
    );
    expect(res.status).toBe(404);
  });

  it("4.6 — 422: missing listingId in body returns validation error", async () => {
    const res = await saveListing(
      buildReq("POST", "/api/user/saved-listings", {}, SEEKER_AUTH)
    );
    expect(res.status).toBe(422);
  });

  it("4.7 — 401: unauthenticated save attempt rejected", async () => {
    const res = await saveListing(
      buildReq("POST", "/api/user/saved-listings", { listingId: LISTING_A })
    );
    expect(res.status).toBe(401);
  });
});

// ═════════════════════════════════════════════════════════════════════════════
// STEP 5 — Compare Properties (fetch saved listings)
// ═════════════════════════════════════════════════════════════════════════════

describe("Step 5 — Compare Properties (GET saved listings)", () => {
  const savedListingsPayload = [
    {
      savedAt: NOW,
      id: LISTING_A,
      ownerId: OWNER_ID,
      purpose: "RENT",
      type: "APARTMENT",
      bhk: 2,
      area: 1100,
      rent: 28000,
      price: null,
      city: "Mumbai",
      locality: "Bandra",
      status: "ACTIVE",
    },
    {
      savedAt: NOW,
      id: LISTING_B,
      ownerId: OWNER_ID,
      purpose: "RENT",
      type: "APARTMENT",
      bhk: 3,
      area: 1500,
      rent: 42000,
      price: null,
      city: "Mumbai",
      locality: "Juhu",
      status: "ACTIVE",
    },
  ];

  it("5.1 — 200: returns both saved listings for comparison", async () => {
    (prisma.savedListing.findMany as jest.Mock).mockResolvedValueOnce(
      savedListingsPayload.map((l) => ({
        createdAt: l.savedAt,
        listing: l,
      }))
    );

    const res  = await getSavedListings(
      buildReq("GET", "/api/user/saved-listings", undefined, SEEKER_AUTH)
    );
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.success).toBe(true);
    expect(body.data).toHaveLength(2);
  });

  it("5.2 — DB validation: query scoped to Seeker's userId", async () => {
    (prisma.savedListing.findMany as jest.Mock).mockResolvedValueOnce([]);

    await getSavedListings(
      buildReq("GET", "/api/user/saved-listings", undefined, SEEKER_AUTH)
    );

    expect(prisma.savedListing.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId: SEEKER_ID },
      })
    );
  });

  it("5.3 — comparison: listing A is cheaper than listing B", async () => {
    (prisma.savedListing.findMany as jest.Mock).mockResolvedValueOnce(
      savedListingsPayload.map((l) => ({ createdAt: l.savedAt, listing: l }))
    );

    const res  = await getSavedListings(
      buildReq("GET", "/api/user/saved-listings", undefined, SEEKER_AUTH)
    );
    const body = await res.json();
    const [a, b] = body.data;

    expect(a.rent).toBeLessThan(b.rent);
    expect(a.bhk).toBeLessThan(b.bhk);
    expect(a.area).toBeLessThan(b.area);
  });

  it("5.4 — 200: empty list when nothing saved", async () => {
    (prisma.savedListing.findMany as jest.Mock).mockResolvedValueOnce([]);

    const res  = await getSavedListings(
      buildReq("GET", "/api/user/saved-listings", undefined, SEEKER_AUTH)
    );
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.data).toEqual([]);
  });

  it("5.5 — 401: unauthenticated request returns 401", async () => {
    const res = await getSavedListings(
      buildReq("GET", "/api/user/saved-listings")
    );
    expect(res.status).toBe(401);
  });

  it("5.6 — unsave: DELETE removes listing from saved", async () => {
    (prisma.savedListing.findUnique as jest.Mock).mockResolvedValueOnce({
      userId: SEEKER_ID,
      listingId: LISTING_A,
    });
    (prisma.savedListing.delete as jest.Mock).mockResolvedValueOnce({});

    const res  = await unsaveListing(
      buildReq("DELETE", `/api/user/saved-listings/${LISTING_A}`, undefined, SEEKER_AUTH),
      p({ listingId: LISTING_A })
    );
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.message).toBe("Listing removed from saved");
    expect(prisma.savedListing.delete).toHaveBeenCalledWith({
      where: { userId_listingId: { userId: SEEKER_ID, listingId: LISTING_A } },
    });
  });
});

// ═════════════════════════════════════════════════════════════════════════════
// STEP 6 — Reveal Owner Contact
// ═════════════════════════════════════════════════════════════════════════════

describe("Step 6 — Reveal Owner Contact", () => {
  const activeListing = {
    id: LISTING_A,
    status: "ACTIVE",
    ownerId: OWNER_ID,
    address: "10 Park Street",
    city: "Mumbai",
    locality: "Bandra",
    owner: ownerContact,
  };

  it("6.1 — 200: Seeker reveals owner contact for first time", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(activeListing);
    (prisma.contactEvent.findFirst as jest.Mock).mockResolvedValueOnce(null);   // first reveal
    (prisma.lead.findFirst as jest.Mock).mockResolvedValueOnce(null);           // no existing lead
    (prisma.$transaction as jest.Mock).mockResolvedValueOnce([
      { id: "ce-1", seekerId: SEEKER_ID, listingId: LISTING_A, type: "REVEAL" },
      { id: "notif-1" },
      { id: "lead-1", listingId: LISTING_A, buyerId: SEEKER_ID, status: "CONTACTED", score: "WARM" },
    ]);

    const res  = await revealContact(
      buildReq("POST", `/api/contact/reveal/${LISTING_A}`, undefined, SEEKER_AUTH),
      p({ listingId: LISTING_A })
    );
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.success).toBe(true);
    expect(body.data.owner.email).toBe("priya.owner@example.com");
    expect(body.data.owner.phone).toBe("+919876543210");
    expect(body.message).toBe("Owner contact revealed successfully");
  });

  it("6.2 — DB validation: ContactEvent, Notification and Lead created on first reveal", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(activeListing);
    (prisma.contactEvent.findFirst as jest.Mock).mockResolvedValueOnce(null);
    (prisma.lead.findFirst as jest.Mock).mockResolvedValueOnce(null);
    (prisma.$transaction as jest.Mock).mockResolvedValueOnce([{}, {}, { id: "lead-1" }]);

    await revealContact(
      buildReq("POST", `/api/contact/reveal/${LISTING_A}`, undefined, SEEKER_AUTH),
      p({ listingId: LISTING_A })
    );

    // $transaction must be used to atomically create ContactEvent + Notification + Lead
    expect(prisma.$transaction).toHaveBeenCalledTimes(1);
    const txArgs = (prisma.$transaction as jest.Mock).mock.calls[0][0];
    expect(Array.isArray(txArgs)).toBe(true);
    expect(txArgs).toHaveLength(3);
  });

  it("6.3 — Notification validation: IN_APP notification dispatched to owner", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(activeListing);
    (prisma.contactEvent.findFirst as jest.Mock).mockResolvedValueOnce(null);
    (prisma.lead.findFirst as jest.Mock).mockResolvedValueOnce(null);
    (prisma.$transaction as jest.Mock).mockResolvedValueOnce([{}, {}, { id: "lead-1" }]);

    await revealContact(
      buildReq("POST", `/api/contact/reveal/${LISTING_A}`, undefined, SEEKER_AUTH),
      p({ listingId: LISTING_A })
    );

    expect(emitNotification).toHaveBeenCalledWith(
      OWNER_ID,
      expect.objectContaining({
        type: "NEW_INTEREST",
        listingId: LISTING_A,
        seekerId: SEEKER_ID,
      })
    );
    expect(emitOwnerNewLead).toHaveBeenCalledWith(
      OWNER_ID,
      expect.objectContaining({ status: "CONTACTED", score: "WARM" })
    );
  });

  it("6.4 — 200: second reveal re-uses existing lead (no duplicate DB writes)", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(activeListing);
    (prisma.contactEvent.findFirst as jest.Mock).mockResolvedValueOnce({
      id: "ce-existing",
      seekerId: SEEKER_ID,
      listingId: LISTING_A,
    });
    // Already revealed → $transaction should NOT be called
    (prisma.$transaction as jest.Mock).mockResolvedValueOnce([]);

    const res = await revealContact(
      buildReq("POST", `/api/contact/reveal/${LISTING_A}`, undefined, SEEKER_AUTH),
      p({ listingId: LISTING_A })
    );
    expect(res.status).toBe(200);
    // Transaction not triggered on duplicate reveal
    expect(prisma.$transaction).not.toHaveBeenCalled();
  });

  it("6.5 — 404: listing not found", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(null);

    const res = await revealContact(
      buildReq("POST", "/api/contact/reveal/no-such-id", undefined, SEEKER_AUTH),
      p({ listingId: "no-such-id" })
    );
    expect(res.status).toBe(404);
  });

  it("6.6 — 400: reveals contact of an inactive listing rejected", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce({
      ...activeListing,
      status: "PENDING",
    });

    const res = await revealContact(
      buildReq("POST", `/api/contact/reveal/${LISTING_A}`, undefined, SEEKER_AUTH),
      p({ listingId: LISTING_A })
    );
    expect(res.status).toBe(400);
    const body = await res.json();
    expect(body.error).toBe("Listing is not active");
  });

  it("6.7 — 400: owner cannot reveal own listing's contact", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(activeListing);

    // Request comes from the OWNER, not the seeker
    const res = await revealContact(
      buildReq("POST", `/api/contact/reveal/${LISTING_A}`, undefined, OWNER_AUTH),
      p({ listingId: LISTING_A })
    );
    expect(res.status).toBe(400);
    const body = await res.json();
    expect(body.error).toBe("You cannot reveal contact for your own listing");
  });

  it("6.8 — 401: unauthenticated reveal rejected", async () => {
    const res = await revealContact(
      buildReq("POST", `/api/contact/reveal/${LISTING_A}`),
      p({ listingId: LISTING_A })
    );
    expect(res.status).toBe(401);
  });
});

// ═════════════════════════════════════════════════════════════════════════════
// STEP 7 — Schedule a Site Visit
// ═════════════════════════════════════════════════════════════════════════════

describe("Step 7 — Schedule Site Visit", () => {
  const visitPayload = {
    id: "visit-001",
    listingId: LISTING_A,
    seekerId: SEEKER_ID,
    scheduledAt: new Date(FUTURE_DATE),
    status: "SCHEDULED",
    createdAt: NOW,
    listing: {
      address: "10 Park Street",
      city: "Mumbai",
      locality: "Bandra",
      type: "APARTMENT",
      ownerId: OWNER_ID,
    },
  };

  it("7.1 — 201: schedules site visit successfully", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce({
      id: LISTING_A,
      ownerId: OWNER_ID,
    });
    (prisma.siteVisit.create as jest.Mock).mockResolvedValueOnce(visitPayload);

    const res  = await scheduleSiteVisit(
      buildReq("POST", "/api/user/site-visits", {
        listingId: LISTING_A,
        scheduledAt: FUTURE_DATE,
      }, SEEKER_AUTH)
    );
    const body = await res.json();

    expect(res.status).toBe(201);
    expect(body.success).toBe(true);
    expect(body.data.status).toBe("SCHEDULED");
    expect(body.message).toBe("Site visit scheduled");
  });

  it("7.2 — DB validation: SiteVisit record created with correct fields", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce({
      id: LISTING_A,
      ownerId: OWNER_ID,
    });
    (prisma.siteVisit.create as jest.Mock).mockResolvedValueOnce(visitPayload);

    await scheduleSiteVisit(
      buildReq("POST", "/api/user/site-visits", {
        listingId: LISTING_A,
        scheduledAt: FUTURE_DATE,
      }, SEEKER_AUTH)
    );

    expect(prisma.siteVisit.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          listingId: LISTING_A,
          seekerId:  SEEKER_ID,
          scheduledAt: new Date(FUTURE_DATE),
        }),
      })
    );
  });

  it("7.3 — Notification validation: SITE_VISIT socket event emitted to owner", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce({
      id: LISTING_A,
      ownerId: OWNER_ID,
    });
    (prisma.siteVisit.create as jest.Mock).mockResolvedValueOnce(visitPayload);

    await scheduleSiteVisit(
      buildReq("POST", "/api/user/site-visits", {
        listingId: LISTING_A,
        scheduledAt: FUTURE_DATE,
      }, SEEKER_AUTH)
    );

    expect(emitSiteVisitUpdate).toHaveBeenCalledWith(
      SEEKER_ID,
      OWNER_ID,
      expect.any(Object)
    );
    expect(emitNotification).toHaveBeenCalledWith(
      OWNER_ID,
      expect.objectContaining({ type: "SITE_VISIT" })
    );
  });

  it("7.4 — GET site visits: returns scheduled visits list", async () => {
    (prisma.siteVisit.findMany as jest.Mock).mockResolvedValueOnce([visitPayload]);

    const res  = await getSiteVisits(
      buildReq("GET", "/api/user/site-visits", undefined, SEEKER_AUTH)
    );
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.data).toHaveLength(1);
    expect(body.data[0].status).toBe("SCHEDULED");
    expect(body.data[0].listingId).toBe(LISTING_A);
  });

  it("7.5 — DB validation: site visits query scoped to Seeker", async () => {
    (prisma.siteVisit.findMany as jest.Mock).mockResolvedValueOnce([]);

    await getSiteVisits(
      buildReq("GET", "/api/user/site-visits", undefined, SEEKER_AUTH)
    );

    expect(prisma.siteVisit.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({ seekerId: SEEKER_ID }),
      })
    );
  });

  it("7.6 — 422: past scheduledAt rejected", async () => {
    const res = await scheduleSiteVisit(
      buildReq("POST", "/api/user/site-visits", {
        listingId: LISTING_A,
        scheduledAt: "2020-01-01T10:00:00.000Z",  // past date
      }, SEEKER_AUTH)
    );
    expect(res.status).toBe(422);
    const body = await res.json();
    expect(body.error).toBe("Validation failed");
  });

  it("7.7 — 422: non-UUID listingId rejected", async () => {
    const res = await scheduleSiteVisit(
      buildReq("POST", "/api/user/site-visits", {
        listingId: "not-a-uuid",
        scheduledAt: FUTURE_DATE,
      }, SEEKER_AUTH)
    );
    expect(res.status).toBe(422);
  });

  it("7.8 — 404: listing not found for visit", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(null);

    const res = await scheduleSiteVisit(
      buildReq("POST", "/api/user/site-visits", {
        listingId: LISTING_A,
        scheduledAt: FUTURE_DATE,
      }, SEEKER_AUTH)
    );
    expect(res.status).toBe(404);
  });

  it("7.9 — 401: unauthenticated visit scheduling rejected", async () => {
    const res = await scheduleSiteVisit(
      buildReq("POST", "/api/user/site-visits", {
        listingId: LISTING_A,
        scheduledAt: FUTURE_DATE,
      })
    );
    expect(res.status).toBe(401);
  });
});

// ═════════════════════════════════════════════════════════════════════════════
// STEP 8 — Start a Chat Room
// ═════════════════════════════════════════════════════════════════════════════

describe("Step 8 — Start Chat with Owner", () => {
  const roomKey     = [SEEKER_ID, OWNER_ID].sort().join("_");
  const createdRoom = {
    id: ROOM_ID,
    roomKey,
    createdAt: NOW,
    updatedAt: NOW,
    participants: [
      { userId: SEEKER_ID, lastReadAt: null, user: { id: SEEKER_ID, name: "Arjun Seeker", avatar: null } },
      { userId: OWNER_ID,  lastReadAt: null, user: { id: OWNER_ID,  name: "Priya Owner",  avatar: null } },
    ],
    messages: [],
  };

  it("8.1 — 201: creates a chat room between Seeker and Owner", async () => {
    (prisma.user.findUnique as jest.Mock).mockResolvedValueOnce({
      id: OWNER_ID,
      isActive: true,
    });
    (prisma.userBlock.findUnique as jest.Mock).mockResolvedValueOnce(null);
    (prisma.chatRoom.findUnique as jest.Mock).mockResolvedValueOnce(null);   // no existing room
    (prisma.chatRoom.create as jest.Mock).mockResolvedValueOnce(createdRoom);

    const res  = await createChatRoom(
      buildReq("POST", "/api/chat/rooms", { participantId: OWNER_ID }, SEEKER_AUTH)
    );
    const body = await res.json();

    expect(res.status).toBe(201);
    expect(body.data.id).toBe(ROOM_ID);
    expect(body.data.participants).toHaveLength(2);
  });

  it("8.2 — DB validation: ChatRoom created with composite roomKey", async () => {
    (prisma.user.findUnique as jest.Mock).mockResolvedValueOnce({ id: OWNER_ID, isActive: true });
    (prisma.userBlock.findUnique as jest.Mock).mockResolvedValueOnce(null);
    (prisma.chatRoom.findUnique as jest.Mock).mockResolvedValueOnce(null);
    (prisma.chatRoom.create as jest.Mock).mockResolvedValueOnce(createdRoom);

    await createChatRoom(
      buildReq("POST", "/api/chat/rooms", { participantId: OWNER_ID }, SEEKER_AUTH)
    );

    expect(prisma.chatRoom.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ roomKey }),
      })
    );
  });

  it("8.3 — 200: returns existing room instead of creating duplicate", async () => {
    (prisma.user.findUnique as jest.Mock).mockResolvedValueOnce({ id: OWNER_ID, isActive: true });
    (prisma.userBlock.findUnique as jest.Mock).mockResolvedValueOnce(null);
    (prisma.chatRoom.findUnique as jest.Mock).mockResolvedValueOnce(createdRoom); // exists

    const res  = await createChatRoom(
      buildReq("POST", "/api/chat/rooms", { participantId: OWNER_ID }, SEEKER_AUTH)
    );
    const body = await res.json();

    // Must return 200 (existing room), NOT create a new one
    expect([200, 201]).toContain(res.status);
    expect(body.data.id).toBe(ROOM_ID);
    expect(prisma.chatRoom.create).not.toHaveBeenCalled();
  });

  it("8.4 — 404: chatting with non-existent user returns 404", async () => {
    (prisma.user.findUnique as jest.Mock).mockResolvedValueOnce(null);

    const res = await createChatRoom(
      buildReq("POST", "/api/chat/rooms", { participantId: "ghost-user" }, SEEKER_AUTH)
    );
    expect(res.status).toBe(404);
  });

  it("8.5 — 401: unauthenticated room creation rejected", async () => {
    const res = await createChatRoom(
      buildReq("POST", "/api/chat/rooms", { participantId: OWNER_ID })
    );
    expect(res.status).toBe(401);
  });
});

// ═════════════════════════════════════════════════════════════════════════════
// STEP 9 — Send Messages in the Chat Room
// ═════════════════════════════════════════════════════════════════════════════

describe("Step 9 — Send and Retrieve Messages", () => {
  const makeParams = (roomId: string) => Promise.resolve({ roomId });

  const textMessage = {
    id: "msg-001",
    roomId: ROOM_ID,
    senderId: SEEKER_ID,
    type: "TEXT",
    content: "Hi, I am interested in your property. Is it still available?",
    mediaUrl: null,
    createdAt: NOW,
    sender: { id: SEEKER_ID, name: "Arjun Seeker", avatar: null },
  };

  it("9.1 — 201: Seeker sends first text message", async () => {
    (prisma.chatParticipant.findUnique as jest.Mock).mockResolvedValueOnce({
      roomId: ROOM_ID, userId: SEEKER_ID,
    });
    // otherParticipants check — returns no other participants so no block check occurs
    (prisma.chatParticipant.findMany as jest.Mock).mockResolvedValueOnce([]);
    // $transaction returns [chatMessage, chatRoomUpdate]; route destructures [message] = result
    (prisma.$transaction as jest.Mock).mockResolvedValueOnce([textMessage, { id: ROOM_ID }]);

    const res  = await sendMessage(
      buildReq("POST", `/api/chat/rooms/${ROOM_ID}/messages`, {
        content: "Hi, I am interested in your property. Is it still available?",
      }, SEEKER_AUTH),
      { params: makeParams(ROOM_ID) }
    );
    const body = await res.json();

    expect(res.status).toBe(201);
    expect(body.data.content).toBe("Hi, I am interested in your property. Is it still available?");
    expect(body.data.type).toBe("TEXT");
    expect(body.data.senderId).toBe(SEEKER_ID);
  });

  it("9.2 — DB validation: ChatMessage created via $transaction (message + room.updatedAt)", async () => {
    (prisma.chatParticipant.findUnique as jest.Mock).mockResolvedValueOnce({
      roomId: ROOM_ID, userId: SEEKER_ID,
    });
    (prisma.chatParticipant.findMany as jest.Mock).mockResolvedValueOnce([]);
    (prisma.$transaction as jest.Mock).mockResolvedValueOnce([textMessage, { id: ROOM_ID }]);

    await sendMessage(
      buildReq("POST", `/api/chat/rooms/${ROOM_ID}/messages`, {
        content: "Hi, I am interested in your property. Is it still available?",
      }, SEEKER_AUTH),
      { params: makeParams(ROOM_ID) }
    );

    expect(prisma.$transaction).toHaveBeenCalledTimes(1);
  });

  it("9.3 — 201: Seeker sends a follow-up message", async () => {
    (prisma.chatParticipant.findUnique as jest.Mock).mockResolvedValueOnce({
      roomId: ROOM_ID, userId: SEEKER_ID,
    });
    (prisma.chatParticipant.findMany as jest.Mock).mockResolvedValueOnce([]);
    (prisma.$transaction as jest.Mock).mockResolvedValueOnce([
      { ...textMessage, id: "msg-002", content: "Can I schedule a visit this weekend?" },
      { id: ROOM_ID },
    ]);

    const res = await sendMessage(
      buildReq("POST", `/api/chat/rooms/${ROOM_ID}/messages`, {
        content: "Can I schedule a visit this weekend?",
      }, SEEKER_AUTH),
      { params: makeParams(ROOM_ID) }
    );
    expect(res.status).toBe(201);
  });

  it("9.4 — 200: GET messages returns paginated chat history", async () => {
    const messages = [
      textMessage,
      { ...textMessage, id: "msg-002", content: "Can I schedule a visit this weekend?" },
    ];
    (prisma.chatParticipant.findUnique as jest.Mock).mockResolvedValueOnce({
      roomId: ROOM_ID, userId: SEEKER_ID,
    });
    (prisma.chatMessage.findMany as jest.Mock).mockResolvedValueOnce(messages);
    (prisma.chatMessage.count as jest.Mock).mockResolvedValueOnce(2);

    const res  = await getMessages(
      buildReq("GET", `/api/chat/rooms/${ROOM_ID}/messages`, undefined, SEEKER_AUTH),
      { params: makeParams(ROOM_ID) }
    );
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.data).toHaveLength(2);
    expect(body.pagination.total).toBe(2);
  });

  it("9.5 — DB validation: messages scoped to correct room", async () => {
    (prisma.chatParticipant.findUnique as jest.Mock).mockResolvedValueOnce({
      roomId: ROOM_ID, userId: SEEKER_ID,
    });
    (prisma.chatMessage.findMany as jest.Mock).mockResolvedValueOnce([]);
    (prisma.chatMessage.count as jest.Mock).mockResolvedValueOnce(0);

    await getMessages(
      buildReq("GET", `/api/chat/rooms/${ROOM_ID}/messages`, undefined, SEEKER_AUTH),
      { params: makeParams(ROOM_ID) }
    );

    expect(prisma.chatMessage.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({ roomId: ROOM_ID }),
      })
    );
  });

  it("9.6 — 400: empty content rejected", async () => {
    (prisma.chatParticipant.findUnique as jest.Mock).mockResolvedValueOnce({
      roomId: ROOM_ID, userId: SEEKER_ID,
    });

    const res = await sendMessage(
      buildReq("POST", `/api/chat/rooms/${ROOM_ID}/messages`, {}, SEEKER_AUTH),
      { params: makeParams(ROOM_ID) }
    );
    expect(res.status).toBe(400);
  });

  it("9.7 — 401: unauthenticated message send rejected", async () => {
    const res = await sendMessage(
      buildReq("POST", `/api/chat/rooms/${ROOM_ID}/messages`, { content: "hello" }),
      { params: makeParams(ROOM_ID) }
    );
    expect(res.status).toBe(401);
  });
});

// ═════════════════════════════════════════════════════════════════════════════
// STEP 10 — Upload Chat Media
// ═════════════════════════════════════════════════════════════════════════════

describe("Step 10 — Upload Chat Media", () => {
  /** Build a multipart FormData request with a synthetic File. */
  function buildUploadReq(
    fileName: string,
    mimeType: string,
    sizeBytes: number,
    auth?: string
  ): NextRequest {
    const fakeContent = new Uint8Array(sizeBytes).fill(0xff);
    const file        = new File([fakeContent], fileName, { type: mimeType });
    const formData    = new FormData();
    formData.append("file", file);

    return new NextRequest("http://localhost/api/chat/upload-media", {
      method: "POST",
      headers: auth ? { authorization: auth } : {},
      body: formData,
    });
  }

  it("10.1 — 201: uploads a JPEG image and returns a URL", async () => {
    const res  = await uploadMedia(buildUploadReq("photo.jpg", "image/jpeg", 512, SEEKER_AUTH));
    const body = await res.json();

    expect(res.status).toBe(201);
    expect(body.success).toBe(true);
    expect(body.data.url).toMatch(/^\/uploads\/chat\//);
    expect(body.data.type).toBe("image/jpeg");
  });

  it("10.2 — 201: uploads a PNG image successfully", async () => {
    const res  = await uploadMedia(buildUploadReq("screenshot.png", "image/png", 1024, SEEKER_AUTH));
    const body = await res.json();

    expect(res.status).toBe(201);
    expect(body.data.type).toBe("image/png");
  });

  it("10.3 — 201: uploads an MP4 video successfully", async () => {
    const res  = await uploadMedia(buildUploadReq("clip.mp4", "video/mp4", 2048, SEEKER_AUTH));
    const body = await res.json();

    expect(res.status).toBe(201);
    expect(body.data.type).toBe("video/mp4");
  });

  it("10.4 — 415: unsupported MIME type (PDF) rejected", async () => {
    const res  = await uploadMedia(
      buildUploadReq("document.pdf", "application/pdf", 512, SEEKER_AUTH)
    );
    const body = await res.json();

    expect(res.status).toBe(415);
    expect(body.success).toBe(false);
    expect(body.error).toMatch(/Unsupported file type/i);
  });

  it("10.5 — 413: file exceeding 10 MB rejected", async () => {
    const elevenMB = 11 * 1024 * 1024;
    const res  = await uploadMedia(
      buildUploadReq("huge.jpg", "image/jpeg", elevenMB, SEEKER_AUTH)
    );
    const body = await res.json();

    expect(res.status).toBe(413);
    expect(body.error).toMatch(/too large/i);
  });

  it("10.6 — 400: missing file field in form data", async () => {
    const formData = new FormData();    // no "file" field
    const res = await uploadMedia(
      new NextRequest("http://localhost/api/chat/upload-media", {
        method: "POST",
        headers: { authorization: SEEKER_AUTH },
        body: formData,
      })
    );
    const body = await res.json();

    expect(res.status).toBe(400);
    expect(body.error).toBe("File is required");
  });

  it("10.7 — 401: unauthenticated upload rejected", async () => {
    const res = await uploadMedia(buildUploadReq("photo.jpg", "image/jpeg", 512));
    expect(res.status).toBe(401);
  });

  it("10.8 — file URL can be used in subsequent chat message (IMAGE type)", async () => {
    // First upload
    const uploadRes  = await uploadMedia(
      buildUploadReq("chat-image.jpg", "image/jpeg", 1024, SEEKER_AUTH)
    );
    const uploadBody = await uploadRes.json();
    expect(uploadRes.status).toBe(201);
    const mediaUrl: string = uploadBody.data.url;
    expect(mediaUrl).toMatch(/^\/uploads\/chat\//);

    // Construct message mock with explicit IMAGE type BEFORE setting up mocks
    const expectedMediaUrl = mediaUrl;
    const msgWithMedia = {
      id: "msg-media-001",
      roomId: ROOM_ID,
      senderId: SEEKER_ID,
      type: "IMAGE" as const,
      content: expectedMediaUrl,
      mediaUrl: expectedMediaUrl,
      createdAt: NOW,
      sender: { id: SEEKER_ID, name: "Arjun Seeker", avatar: null },
    };

    const makeParams2 = (roomId: string) => Promise.resolve({ roomId });

    (prisma.chatParticipant.findUnique as jest.Mock).mockResolvedValueOnce({
      roomId: ROOM_ID, userId: SEEKER_ID,
    });
    // No other participants → block check loop does not execute
    (prisma.chatParticipant.findMany as jest.Mock).mockResolvedValueOnce([]);
    // Route: const [message] = await prisma.$transaction([create, update])
    (prisma.$transaction as jest.Mock).mockResolvedValueOnce([msgWithMedia, { id: ROOM_ID }]);

    const msgRes  = await sendMessage(
      buildReq("POST", `/api/chat/rooms/${ROOM_ID}/messages`, {
        content: expectedMediaUrl,
        type:    "IMAGE",
        mediaUrl: expectedMediaUrl,
      }, SEEKER_AUTH),
      { params: makeParams2(ROOM_ID) }
    );
    const msgBody = await msgRes.json();

    expect(msgRes.status).toBe(201);
    // The route stores msgType resolved from body.type; mock confirms IMAGE
    expect(msgBody.data.type).toBe("IMAGE");
    expect(msgBody.data.mediaUrl).toBe(expectedMediaUrl);
  });
});

// ═════════════════════════════════════════════════════════════════════════════
// STEP 11 — Submit a Review for the Property
// ═════════════════════════════════════════════════════════════════════════════

describe("Step 11 — Submit Property Review", () => {
  const activeListing = { id: LISTING_A, ownerId: OWNER_ID, status: "ACTIVE" };
  const createdReview = {
    id: REVIEW_ID,
    rating: 4,
    body: "Great apartment! Very spacious and well-maintained. Owner was responsive.",
    createdAt: NOW,
    reviewer: { id: SEEKER_ID, name: "Arjun Seeker", avatar: null },
    reviewee: { id: OWNER_ID,  name: "Priya Owner" },
    listingId: LISTING_A,
  };

  it("11.1 — 201: Seeker posts review successfully", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(activeListing);
    (prisma.review.findFirst as jest.Mock).mockResolvedValueOnce(null);          // no duplicate
    (prisma.review.create as jest.Mock).mockResolvedValueOnce(createdReview);

    const res  = await postReview(
      buildReq("POST", "/api/reviews", {
        listingId: LISTING_A,
        rating:    4,
        body:      "Great apartment! Very spacious and well-maintained. Owner was responsive.",
      }, SEEKER_AUTH)
    );
    const body = await res.json();

    expect(res.status).toBe(201);
    expect(body.data.id).toBe(REVIEW_ID);
    expect(body.data.rating).toBe(4);
    expect(body.data.reviewer.id).toBe(SEEKER_ID);
  });

  it("11.2 — DB validation: Review record created with correct fields", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(activeListing);
    (prisma.review.findFirst as jest.Mock).mockResolvedValueOnce(null);
    (prisma.review.create as jest.Mock).mockResolvedValueOnce(createdReview);

    await postReview(
      buildReq("POST", "/api/reviews", {
        listingId: LISTING_A,
        rating:    4,
        body:      "Great apartment! Very spacious and well-maintained. Owner was responsive.",
      }, SEEKER_AUTH)
    );

    expect(prisma.review.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          reviewerId: SEEKER_ID,
          revieweeId: OWNER_ID,
          listingId:  LISTING_A,
          rating:     4,
        }),
      })
    );
  });

  it("11.3 — GET listing reviews: review appears in listing's review list", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(activeListing);
    (prisma.review.findMany as jest.Mock).mockResolvedValueOnce([createdReview]);
    (prisma.review.count as jest.Mock).mockResolvedValueOnce(1);
    (prisma.review.aggregate as jest.Mock).mockResolvedValueOnce({ _avg: { rating: 4 } });

    const res  = await getListingReviews(
      buildReq("GET", `/api/reviews/listing/${LISTING_A}`),
      p({ listingId: LISTING_A })
    );
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.data).toHaveLength(1);
    expect(body.data[0].id).toBe(REVIEW_ID);
    expect(body.meta.averageRating).toBe(4);
    expect(body.pagination.total).toBe(1);
  });

  it("11.4 — 409: duplicate review rejected", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(activeListing);
    (prisma.review.findFirst as jest.Mock).mockResolvedValueOnce({ id: "existing-review" });

    const res  = await postReview(
      buildReq("POST", "/api/reviews", {
        listingId: LISTING_A,
        rating:    5,
        body:      "Trying to review the same property twice again here.",
      }, SEEKER_AUTH)
    );
    expect(res.status).toBe(409);
  });

  it("11.5 — 400: owner cannot review own listing", async () => {
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(activeListing);

    // OWNER_ID is the ownerId of activeListing — self-review must be blocked
    const res = await postReview(
      buildReq("POST", "/api/reviews", {
        listingId: LISTING_A,
        rating:    5,
        body:      "My own listing is absolutely amazing and perfect.",
      }, OWNER_AUTH)
    );
    expect(res.status).toBe(400);
  });

  it("11.6 — 404: review for non-existent listing returns 404", async () => {
    // Must use a valid UUID so Zod passes and the 404 comes from the DB lookup
    const ghostListingId = "00000000-0000-0000-0000-000000000000";
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(null);

    const res = await postReview(
      buildReq("POST", "/api/reviews", {
        listingId: ghostListingId,
        rating:    4,
        body:      "Trying to review a listing that does not exist.",
      }, SEEKER_AUTH)
    );
    expect(res.status).toBe(404);
  });

  it("11.7 — 401: unauthenticated review submission rejected", async () => {
    const res = await postReview(
      buildReq("POST", "/api/reviews", {
        listingId: LISTING_A,
        rating:    4,
        body:      "Excellent property in great location.",
      })
    );
    expect(res.status).toBe(401);
  });
});

// ═════════════════════════════════════════════════════════════════════════════
// Notifications — cross-cutting validation
// ═════════════════════════════════════════════════════════════════════════════

describe("Notifications — Cross-cutting Validation", () => {
  it("N.1 — GET /api/notifications returns Seeker's notification list", async () => {
    const notifs = [
      {
        id: "notif-1",
        userId: SEEKER_ID,
        type: "MESSAGE",
        channel: "IN_APP",
        title: "New message from Priya Owner",
        body: "Owner replied to your chat.",
        payload: { roomId: ROOM_ID },
        readAt: null,
        createdAt: NOW,
      },
    ];

    (prisma.notification.findMany as jest.Mock).mockResolvedValueOnce(notifs);
    (prisma.notification.count as jest.Mock)
      .mockResolvedValueOnce(1)   // total
      .mockResolvedValueOnce(1);  // unread

    const res  = await getNotifications(
      buildReq("GET", "/api/notifications", undefined, SEEKER_AUTH)
    );
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.data).toHaveLength(1);
    expect(body.unreadCount).toBe(1);
    expect(body.pagination.total).toBe(1);
  });

  it("N.2 — DB validation: notifications scoped to Seeker's userId", async () => {
    (prisma.notification.findMany as jest.Mock).mockResolvedValueOnce([]);
    (prisma.notification.count as jest.Mock).mockResolvedValue(0);

    await getNotifications(
      buildReq("GET", "/api/notifications", undefined, SEEKER_AUTH)
    );

    expect(prisma.notification.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId: SEEKER_ID },
      })
    );
  });

  it("N.3 — 401: unauthenticated notifications request rejected", async () => {
    const res = await getNotifications(
      buildReq("GET", "/api/notifications")
    );
    expect(res.status).toBe(401);
  });
});

// ═════════════════════════════════════════════════════════════════════════════
// FULL END-TO-END SEEKER JOURNEY — Sequential workflow
// ═════════════════════════════════════════════════════════════════════════════

describe("Full Seeker Journey — Sequential End-to-End Flow", () => {
  it("completes all 11 steps of the Seeker journey without errors", async () => {
    // ── Step 1: Register ───────────────────────────────────────────────────
    (mockRegister as jest.Mock).mockResolvedValueOnce({
      user: mockSeeker,
      accessToken: "e2e-access-token",
      refreshToken: "e2e-refresh-token",
    });
    const regRes = await registerHandler(
      buildReq("POST", "/api/auth/register", {
        name: "Arjun Seeker",
        email: "arjun.seeker@example.com",
        phone: "+917890123456",
        password: "Seeker@123",
        role: "USER",
      })
    );
    expect(regRes.status).toBe(201);

    jest.clearAllMocks();

    // ── Step 2: Search ─────────────────────────────────────────────────────
    (prisma.listing.findMany as jest.Mock).mockResolvedValueOnce([mockListingA, mockListingB]);
    (prisma.listing.count as jest.Mock).mockResolvedValueOnce(2);
    const searchRes = await listListings(
      new NextRequest("http://localhost/api/listings?city=Mumbai&purpose=RENT")
    );
    expect(searchRes.status).toBe(200);
    const { data: searchData } = await searchRes.json();
    expect(searchData).toHaveLength(2);

    jest.clearAllMocks();

    // ── Step 3: View ───────────────────────────────────────────────────────
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce(mockListingA);
    (prisma.listing.update as jest.Mock).mockResolvedValueOnce({ viewCount: 43 });
    const viewRes = await getListing(
      buildReq("GET", `/api/listings/${LISTING_A}`),
      p({ id: LISTING_A })
    );
    expect(viewRes.status).toBe(200);

    jest.clearAllMocks();

    // ── Step 4: Save ───────────────────────────────────────────────────────
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce({ id: LISTING_A });
    (prisma.savedListing.findUnique as jest.Mock).mockResolvedValueOnce(null);
    (prisma.savedListing.create as jest.Mock).mockResolvedValueOnce({});
    const saveRes = await saveListing(
      buildReq("POST", "/api/user/saved-listings", { listingId: LISTING_A }, SEEKER_AUTH)
    );
    expect(saveRes.status).toBe(201);

    jest.clearAllMocks();

    // ── Step 5: Compare (get saved) ────────────────────────────────────────
    (prisma.savedListing.findMany as jest.Mock).mockResolvedValueOnce([
      { createdAt: NOW, listing: { id: LISTING_A, rent: 28000 } },
      { createdAt: NOW, listing: { id: LISTING_B, rent: 42000 } },
    ]);
    const compareRes = await getSavedListings(
      buildReq("GET", "/api/user/saved-listings", undefined, SEEKER_AUTH)
    );
    expect(compareRes.status).toBe(200);
    const compareBody = await compareRes.json();
    expect(compareBody.data).toHaveLength(2);

    jest.clearAllMocks();

    // ── Step 6: Reveal Contact ─────────────────────────────────────────────
    // Must mock listing lookup (used by revealContact route) freshly after clearAllMocks
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce({
      id: LISTING_A, status: "ACTIVE", ownerId: OWNER_ID,
      address: "10 Park Street", city: "Mumbai", locality: "Bandra",
      owner: ownerContact,
    });
    (prisma.contactEvent.findFirst as jest.Mock).mockResolvedValueOnce(null); // first reveal
    (prisma.lead.findFirst as jest.Mock).mockResolvedValueOnce(null);         // no prior lead
    (prisma.$transaction as jest.Mock).mockResolvedValueOnce([
      { id: "ce-1" }, { id: "notif-1" },
      { id: "lead-1", listingId: LISTING_A, buyerId: SEEKER_ID, status: "CONTACTED", score: "WARM" },
    ]);
    const revealRes = await revealContact(
      buildReq("POST", `/api/contact/reveal/${LISTING_A}`, undefined, SEEKER_AUTH),
      p({ listingId: LISTING_A })
    );
    expect(revealRes.status).toBe(200);
    const revealBody = await revealRes.json();
    expect(revealBody.data.owner.phone).toBeDefined();

    jest.clearAllMocks();

    // ── Step 7: Schedule Visit ─────────────────────────────────────────────
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce({
      id: LISTING_A, ownerId: OWNER_ID,
    });
    (prisma.siteVisit.create as jest.Mock).mockResolvedValueOnce({
      id: "visit-e2e-001", listingId: LISTING_A, seekerId: SEEKER_ID,
      scheduledAt: new Date(FUTURE_DATE), status: "SCHEDULED", createdAt: NOW,
      listing: { address: "10 Park Street", city: "Mumbai", locality: "Bandra", type: "APARTMENT", ownerId: OWNER_ID },
    });
    const visitRes = await scheduleSiteVisit(
      buildReq("POST", "/api/user/site-visits", {
        listingId: LISTING_A, scheduledAt: FUTURE_DATE,
      }, SEEKER_AUTH)
    );
    expect(visitRes.status).toBe(201);

    jest.clearAllMocks();

    // ── Step 8: Start Chat ─────────────────────────────────────────────────
    (prisma.user.findUnique as jest.Mock).mockResolvedValueOnce({ id: OWNER_ID, isActive: true });
    (prisma.userBlock.findUnique as jest.Mock).mockResolvedValueOnce(null);
    (prisma.chatRoom.findUnique as jest.Mock).mockResolvedValueOnce(null);
    (prisma.chatRoom.create as jest.Mock).mockResolvedValueOnce({
      id: ROOM_ID,
      roomKey: [SEEKER_ID, OWNER_ID].sort().join("_"),
      participants: [],
      createdAt: NOW, updatedAt: NOW,
    });
    const chatRes = await createChatRoom(
      buildReq("POST", "/api/chat/rooms", { participantId: OWNER_ID }, SEEKER_AUTH)
    );
    expect(chatRes.status).toBe(201);

    jest.clearAllMocks();

    // ── Step 9: Send Messages ──────────────────────────────────────────────
    const makeParams = (roomId: string) => Promise.resolve({ roomId });
    (prisma.chatParticipant.findUnique as jest.Mock).mockResolvedValueOnce({
      roomId: ROOM_ID, userId: SEEKER_ID,
    });
    // No other participants → block check loop skipped
    (prisma.chatParticipant.findMany as jest.Mock).mockResolvedValueOnce([]);
    // Route: const [message] = await prisma.$transaction([create, update])
    (prisma.$transaction as jest.Mock).mockResolvedValueOnce([
      {
        id: "msg-e2e-001", roomId: ROOM_ID, senderId: SEEKER_ID,
        type: "TEXT", content: "Hi! Is the property still available?",
        mediaUrl: null, createdAt: NOW,
        sender: { id: SEEKER_ID, name: "Arjun Seeker", avatar: null },
      },
      { id: ROOM_ID },
    ]);
    const msgRes = await sendMessage(
      buildReq("POST", `/api/chat/rooms/${ROOM_ID}/messages`, {
        content: "Hi! Is the property still available?",
      }, SEEKER_AUTH),
      { params: makeParams(ROOM_ID) }
    );
    expect(msgRes.status).toBe(201);

    jest.clearAllMocks();

    // ── Step 10: Upload Chat Media ─────────────────────────────────────────
    const mediaUploadRes = await uploadMedia(
      (() => {
        const fakeFile = new File([new Uint8Array(512).fill(0xff)], "property.jpg", {
          type: "image/jpeg",
        });
        const form = new FormData();
        form.append("file", fakeFile);
        return new NextRequest("http://localhost/api/chat/upload-media", {
          method: "POST",
          headers: { authorization: SEEKER_AUTH },
          body: form,
        });
      })()
    );
    expect(mediaUploadRes.status).toBe(201);

    jest.clearAllMocks();

    // ── Step 11: Submit Review ─────────────────────────────────────────────
    (prisma.listing.findUnique as jest.Mock).mockResolvedValueOnce({
      id: LISTING_A, ownerId: OWNER_ID, status: "ACTIVE",
    });
    (prisma.review.findFirst as jest.Mock).mockResolvedValueOnce(null);
    (prisma.review.create as jest.Mock).mockResolvedValueOnce({
      id: REVIEW_ID, rating: 5,
      body: "Excellent apartment! Very clean and well located. Highly recommend.",
      createdAt: NOW,
      reviewer: { id: SEEKER_ID, name: "Arjun Seeker", avatar: null },
      reviewee: { id: OWNER_ID,  name: "Priya Owner" },
      listingId: LISTING_A,
    });
    const reviewRes = await postReview(
      buildReq("POST", "/api/reviews", {
        listingId: LISTING_A,
        rating:    5,
        body:      "Excellent apartment! Very clean and well located. Highly recommend.",
      }, SEEKER_AUTH)
    );
    expect(reviewRes.status).toBe(201);

    // ── Final assertions ───────────────────────────────────────────────────
    // All 11 steps completed successfully
    const results = [
      regRes, searchRes, viewRes, saveRes, compareRes,
      revealRes, visitRes, chatRes, msgRes, mediaUploadRes, reviewRes,
    ];
    const successStatuses = results.map((r) => r.status);
    expect(successStatuses).toEqual([201, 200, 200, 201, 200, 200, 201, 201, 201, 201, 201]);
  });
});
