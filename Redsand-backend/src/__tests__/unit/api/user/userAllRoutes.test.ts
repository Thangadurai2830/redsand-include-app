/**
 * Unit tests for all user-related API routes.
 *
 * Covers every handler not already tested in user.test.ts:
 *   PATCH  /api/user/profile
 *   GET    /api/user/saved-listings
 *   POST   /api/user/saved-listings
 *   DELETE /api/user/saved-listings/:listingId
 *   GET    /api/user/site-visits
 *   POST   /api/user/site-visits
 *   PUT    /api/user/site-visits/:id
 *   DELETE /api/user/site-visits/:id
 *   DELETE /api/user/account
 *
 * Prisma client, S3, and socket helpers are fully mocked.
 */

import { NextRequest } from "next/server";
import { PATCH as patchProfile } from "@/app/api/user/profile/route";
import {
  GET as getSavedListings,
  POST as saveListing,
} from "@/app/api/user/saved-listings/route";
import { DELETE as removeSavedListing } from "@/app/api/user/saved-listings/[listingId]/route";
import {
  GET as getSiteVisits,
  POST as createSiteVisit,
} from "@/app/api/user/site-visits/route";
import {
  PUT as updateSiteVisit,
  DELETE as deleteSiteVisit,
} from "@/app/api/user/site-visits/[id]/route";
import { DELETE as deleteAccount } from "@/app/api/user/account/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { mockUser } from "../../../helpers/mockUser";

// ── Mocks ────────────────────────────────────────────────────────────────────

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: { findUnique: jest.fn(), update: jest.fn() },
    savedListing: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      delete: jest.fn(),
    },
    listing: { findUnique: jest.fn() },
    siteVisit: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
    },
  },
}));

jest.mock("@/lib/socket", () => ({
  emitProfileUpdate: jest.fn(),
  emitSiteVisitUpdate: jest.fn(),
  emitNotification: jest.fn(),
}));

jest.mock("@aws-sdk/client-s3", () => ({
  S3Client: jest.fn().mockImplementation(() => ({ send: jest.fn() })),
  PutObjectCommand: jest.fn(),
}));

jest.mock("fs/promises", () => ({
  writeFile: jest.fn().mockResolvedValue(undefined),
  mkdir: jest.fn().mockResolvedValue(undefined),
}));

import { prisma } from "@/lib/prisma";

const mockUserUpdate = prisma.user.update as jest.Mock;
const mockSavedFindMany = prisma.savedListing.findMany as jest.Mock;
const mockSavedFindUnique = prisma.savedListing.findUnique as jest.Mock;
const mockSavedCreate = prisma.savedListing.create as jest.Mock;
const mockSavedDelete = prisma.savedListing.delete as jest.Mock;
const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockVisitFindMany = prisma.siteVisit.findMany as jest.Mock;
const mockVisitFindUnique = prisma.siteVisit.findUnique as jest.Mock;
const mockVisitCreate = prisma.siteVisit.create as jest.Mock;
const mockVisitUpdate = prisma.siteVisit.update as jest.Mock;
const mockVisitDelete = prisma.siteVisit.delete as jest.Mock;

// ── Constants ────────────────────────────────────────────────────────────────

const LISTING_UUID = "550e8400-e29b-41d4-a716-446655440000";
const VISIT_UUID = "660e8400-e29b-41d4-a716-446655440001";

const mockListing = { id: LISTING_UUID, ownerId: "owner-1" };
const mockVisit = {
  id: VISIT_UUID,
  listingId: LISTING_UUID,
  seekerId: "user-123",
  scheduledAt: new Date("2027-08-01T09:00:00.000Z"),
  status: "SCHEDULED",
  createdAt: new Date("2024-01-01"),
  listing: { address: "123 Main St", city: "Mumbai", locality: "Bandra", type: "APARTMENT", ownerId: "owner-1" },
};

const visitParams = Promise.resolve({ id: VISIT_UUID });
const listingIdParams = Promise.resolve({ listingId: LISTING_UUID });

// ── Helpers ──────────────────────────────────────────────────────────────────

function jsonReq(method: string, url: string, body?: unknown, auth?: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(auth ? { authorization: auth } : {}),
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

function noAuthReq(method: string, url: string, body?: unknown): NextRequest {
  return jsonReq(method, url, body);
}

// ── PATCH /api/user/profile ───────────────────────────────────────────────────

describe("PATCH /api/user/profile", () => {
  const auth = makeAuthHeader("user-123");

  it("returns 401 without token", async () => {
    const res = await patchProfile(noAuthReq("PATCH", "/api/user/profile", { name: "X" }));
    expect(res.status).toBe(401);
  });

  it("returns 422 when name is empty string", async () => {
    const res = await patchProfile(jsonReq("PATCH", "/api/user/profile", { name: "" }, auth));
    expect(res.status).toBe(422);
    expect((await res.json()).details).toHaveProperty("name");
  });

  it("returns 422 when avatar is not a URL", async () => {
    const res = await patchProfile(
      jsonReq("PATCH", "/api/user/profile", { avatar: "not-a-url" }, auth)
    );
    expect(res.status).toBe(422);
  });

  it("returns 422 when preferences is an array", async () => {
    const res = await patchProfile(
      jsonReq("PATCH", "/api/user/profile", { preferences: ["bad"] }, auth)
    );
    expect(res.status).toBe(422);
  });

  it("returns 200 and updated user on valid name change", async () => {
    const updated = { ...mockUser, name: "New Name" };
    mockUserUpdate.mockResolvedValueOnce(updated);

    const res = await patchProfile(
      jsonReq("PATCH", "/api/user/profile", { name: "New Name" }, auth)
    );
    expect(res.status).toBe(200);
    const body = await res.json();
    expect(body.success).toBe(true);
    expect(body.data.name).toBe("New Name");
    expect(body.message).toBe("Profile updated");
  });

  it("updates avatar and preferences together", async () => {
    const payload = {
      avatar: "https://cdn.example.com/pic.jpg",
      preferences: { theme: "dark" },
    };
    mockUserUpdate.mockResolvedValueOnce({ ...mockUser, ...payload });

    const res = await patchProfile(jsonReq("PATCH", "/api/user/profile", payload, auth));
    expect(res.status).toBe(200);
  });

  it("scopes DB update to the JWT sub", async () => {
    mockUserUpdate.mockResolvedValueOnce({ ...mockUser, id: "user-456" });
    await patchProfile(
      jsonReq("PATCH", "/api/user/profile", { name: "X" }, makeAuthHeader("user-456"))
    );
    expect(mockUserUpdate).toHaveBeenCalledWith(
      expect.objectContaining({ where: { id: "user-456" } })
    );
  });

  it("returns 500 on prisma failure", async () => {
    mockUserUpdate.mockRejectedValueOnce(new Error("db down"));
    const res = await patchProfile(
      jsonReq("PATCH", "/api/user/profile", { name: "Valid" }, auth)
    );
    expect(res.status).toBe(500);
  });
});

// ── GET /api/user/saved-listings ──────────────────────────────────────────────

describe("GET /api/user/saved-listings", () => {
  const auth = makeAuthHeader("user-123");

  it("returns 401 without token", async () => {
    const res = await getSavedListings(noAuthReq("GET", "/api/user/saved-listings"));
    expect(res.status).toBe(401);
  });

  it("returns 200 with empty array when no listings saved", async () => {
    mockSavedFindMany.mockResolvedValueOnce([]);
    const res = await getSavedListings(jsonReq("GET", "/api/user/saved-listings", undefined, auth));
    expect(res.status).toBe(200);
    expect((await res.json()).data).toEqual([]);
  });

  it("returns flattened listing objects with savedAt field", async () => {
    const savedAt = new Date("2024-06-01");
    mockSavedFindMany.mockResolvedValueOnce([
      { userId: "user-123", listingId: LISTING_UUID, createdAt: savedAt, listing: mockListing },
    ]);
    const res = await getSavedListings(jsonReq("GET", "/api/user/saved-listings", undefined, auth));
    const body = await res.json();
    expect(body.data[0].id).toBe(LISTING_UUID);
    expect(body.data[0].savedAt).toBeDefined();
  });

  it("scopes query to authenticated userId", async () => {
    mockSavedFindMany.mockResolvedValueOnce([]);
    await getSavedListings(
      jsonReq("GET", "/api/user/saved-listings", undefined, makeAuthHeader("user-456"))
    );
    expect(mockSavedFindMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: { userId: "user-456" } })
    );
  });

  it("returns 500 on prisma failure", async () => {
    mockSavedFindMany.mockRejectedValueOnce(new Error("DB error"));
    const res = await getSavedListings(jsonReq("GET", "/api/user/saved-listings", undefined, auth));
    expect(res.status).toBe(500);
  });
});

// ── POST /api/user/saved-listings ─────────────────────────────────────────────

describe("POST /api/user/saved-listings", () => {
  const auth = makeAuthHeader("user-123");

  it("returns 401 without token", async () => {
    const res = await saveListing(
      noAuthReq("POST", "/api/user/saved-listings", { listingId: LISTING_UUID })
    );
    expect(res.status).toBe(401);
  });

  it("returns 422 when listingId is missing", async () => {
    const res = await saveListing(jsonReq("POST", "/api/user/saved-listings", {}, auth));
    expect(res.status).toBe(422);
  });

  it("returns 422 when listingId is not a string", async () => {
    const res = await saveListing(
      jsonReq("POST", "/api/user/saved-listings", { listingId: 42 }, auth)
    );
    expect(res.status).toBe(422);
  });

  it("returns 404 when listing does not exist", async () => {
    mockListingFindUnique.mockResolvedValueOnce(null);
    const res = await saveListing(
      jsonReq("POST", "/api/user/saved-listings", { listingId: LISTING_UUID }, auth)
    );
    expect(res.status).toBe(404);
  });

  it("returns 409 when listing is already saved", async () => {
    mockListingFindUnique.mockResolvedValueOnce({ id: LISTING_UUID });
    mockSavedFindUnique.mockResolvedValueOnce({ userId: "user-123", listingId: LISTING_UUID });
    const res = await saveListing(
      jsonReq("POST", "/api/user/saved-listings", { listingId: LISTING_UUID }, auth)
    );
    expect(res.status).toBe(409);
  });

  it("returns 201 on successful save", async () => {
    mockListingFindUnique.mockResolvedValueOnce({ id: LISTING_UUID });
    mockSavedFindUnique.mockResolvedValueOnce(null);
    mockSavedCreate.mockResolvedValueOnce({});
    const res = await saveListing(
      jsonReq("POST", "/api/user/saved-listings", { listingId: LISTING_UUID }, auth)
    );
    expect(res.status).toBe(201);
    expect((await res.json()).message).toBe("Listing saved");
  });
});

// ── DELETE /api/user/saved-listings/:listingId ────────────────────────────────

describe("DELETE /api/user/saved-listings/:listingId", () => {
  const auth = makeAuthHeader("user-123");

  it("returns 401 without token", async () => {
    const res = await removeSavedListing(
      noAuthReq("DELETE", `/api/user/saved-listings/${LISTING_UUID}`),
      { params: listingIdParams }
    );
    expect(res.status).toBe(401);
  });

  it("returns 404 when saved listing does not exist", async () => {
    mockSavedFindUnique.mockResolvedValueOnce(null);
    const res = await removeSavedListing(
      jsonReq("DELETE", `/api/user/saved-listings/${LISTING_UUID}`, undefined, auth),
      { params: listingIdParams }
    );
    expect(res.status).toBe(404);
  });

  it("returns 200 and removes the saved listing", async () => {
    mockSavedFindUnique.mockResolvedValueOnce({ userId: "user-123", listingId: LISTING_UUID });
    mockSavedDelete.mockResolvedValueOnce({});
    const res = await removeSavedListing(
      jsonReq("DELETE", `/api/user/saved-listings/${LISTING_UUID}`, undefined, auth),
      { params: listingIdParams }
    );
    expect(res.status).toBe(200);
    expect((await res.json()).message).toBe("Listing removed from saved");
  });

  it("calls delete with correct composite key", async () => {
    mockSavedFindUnique.mockResolvedValueOnce({ userId: "user-123", listingId: LISTING_UUID });
    mockSavedDelete.mockResolvedValueOnce({});
    await removeSavedListing(
      jsonReq("DELETE", `/api/user/saved-listings/${LISTING_UUID}`, undefined, auth),
      { params: listingIdParams }
    );
    expect(mockSavedDelete).toHaveBeenCalledWith({
      where: { userId_listingId: { userId: "user-123", listingId: LISTING_UUID } },
    });
  });
});

// ── GET /api/user/site-visits ─────────────────────────────────────────────────

describe("GET /api/user/site-visits", () => {
  const auth = makeAuthHeader("user-123");

  it("returns 401 without token", async () => {
    const res = await getSiteVisits(noAuthReq("GET", "/api/user/site-visits"));
    expect(res.status).toBe(401);
  });

  it("returns 200 with empty array", async () => {
    mockVisitFindMany.mockResolvedValueOnce([]);
    const res = await getSiteVisits(jsonReq("GET", "/api/user/site-visits", undefined, auth));
    expect(res.status).toBe(200);
    expect((await res.json()).data).toEqual([]);
  });

  it("applies status filter from query string", async () => {
    mockVisitFindMany.mockResolvedValueOnce([]);
    const req = new NextRequest(
      "http://localhost/api/user/site-visits?status=SCHEDULED",
      { method: "GET", headers: { authorization: auth } }
    );
    await getSiteVisits(req);
    expect(mockVisitFindMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: { seekerId: "user-123", status: "SCHEDULED" } })
    );
  });

  it("scopes query to authenticated seekerId", async () => {
    mockVisitFindMany.mockResolvedValueOnce([]);
    await getSiteVisits(
      jsonReq("GET", "/api/user/site-visits", undefined, makeAuthHeader("user-789"))
    );
    expect(mockVisitFindMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: { seekerId: "user-789" } })
    );
  });
});

// ── POST /api/user/site-visits ────────────────────────────────────────────────

describe("POST /api/user/site-visits", () => {
  const auth = makeAuthHeader("user-123");
  const validBody = {
    listingId: LISTING_UUID,
    scheduledAt: "2027-08-01T09:00:00.000Z",
  };

  it("returns 401 without token", async () => {
    const res = await createSiteVisit(
      noAuthReq("POST", "/api/user/site-visits", validBody)
    );
    expect(res.status).toBe(401);
  });

  it("returns 422 when listingId is not a UUID", async () => {
    const res = await createSiteVisit(
      jsonReq("POST", "/api/user/site-visits", { listingId: "not-uuid", scheduledAt: "2027-08-01T09:00:00.000Z" }, auth)
    );
    expect(res.status).toBe(422);
  });

  it("returns 422 when scheduledAt is not ISO-8601", async () => {
    const res = await createSiteVisit(
      jsonReq("POST", "/api/user/site-visits", { listingId: LISTING_UUID, scheduledAt: "01-08-2025" }, auth)
    );
    expect(res.status).toBe(422);
  });

  it("returns 404 when listing does not exist", async () => {
    mockListingFindUnique.mockResolvedValueOnce(null);
    const res = await createSiteVisit(
      jsonReq("POST", "/api/user/site-visits", validBody, auth)
    );
    expect(res.status).toBe(404);
  });

  it("returns 201 and creates a visit", async () => {
    mockListingFindUnique.mockResolvedValueOnce(mockListing);
    mockVisitCreate.mockResolvedValueOnce(mockVisit);
    const res = await createSiteVisit(
      jsonReq("POST", "/api/user/site-visits", validBody, auth)
    );
    expect(res.status).toBe(201);
    expect((await res.json()).message).toBe("Site visit scheduled");
  });

  it("associates the visit with the authenticated seeker", async () => {
    mockListingFindUnique.mockResolvedValueOnce(mockListing);
    mockVisitCreate.mockResolvedValueOnce(mockVisit);
    await createSiteVisit(
      jsonReq("POST", "/api/user/site-visits", validBody, makeAuthHeader("user-555"))
    );
    expect(mockVisitCreate).toHaveBeenCalledWith(
      expect.objectContaining({ data: expect.objectContaining({ seekerId: "user-555" }) })
    );
  });
});

// ── PUT /api/user/site-visits/:id ─────────────────────────────────────────────

describe("PUT /api/user/site-visits/:id", () => {
  const auth = makeAuthHeader("user-123");

  it("returns 401 without token", async () => {
    const res = await updateSiteVisit(
      noAuthReq("PUT", `/api/user/site-visits/${VISIT_UUID}`, { status: "COMPLETED" }),
      { params: visitParams }
    );
    expect(res.status).toBe(401);
  });

  it("returns 422 for invalid status value", async () => {
    const res = await updateSiteVisit(
      jsonReq("PUT", `/api/user/site-visits/${VISIT_UUID}`, { status: "IN_PROGRESS" }, auth),
      { params: visitParams }
    );
    expect(res.status).toBe(422);
  });

  it("returns 404 when visit does not exist", async () => {
    mockVisitFindUnique.mockResolvedValueOnce(null);
    const res = await updateSiteVisit(
      jsonReq("PUT", `/api/user/site-visits/${VISIT_UUID}`, { status: "COMPLETED" }, auth),
      { params: visitParams }
    );
    expect(res.status).toBe(404);
  });

  it("returns 403 when visit belongs to another user", async () => {
    mockVisitFindUnique.mockResolvedValueOnce({ seekerId: "other-user", status: "SCHEDULED", listing: {} });
    const res = await updateSiteVisit(
      jsonReq("PUT", `/api/user/site-visits/${VISIT_UUID}`, { status: "COMPLETED" }, auth),
      { params: visitParams }
    );
    expect(res.status).toBe(403);
  });

  it("returns 409 when visit is already COMPLETED", async () => {
    mockVisitFindUnique.mockResolvedValueOnce({ seekerId: "user-123", status: "COMPLETED", listing: {} });
    const res = await updateSiteVisit(
      jsonReq("PUT", `/api/user/site-visits/${VISIT_UUID}`, { status: "CANCELLED" }, auth),
      { params: visitParams }
    );
    expect(res.status).toBe(409);
  });

  it("returns 409 when visit is already CANCELLED", async () => {
    mockVisitFindUnique.mockResolvedValueOnce({ seekerId: "user-123", status: "CANCELLED", listing: {} });
    const res = await updateSiteVisit(
      jsonReq("PUT", `/api/user/site-visits/${VISIT_UUID}`, { status: "SCHEDULED" }, auth),
      { params: visitParams }
    );
    expect(res.status).toBe(409);
  });

  it("returns 200 with updated visit on valid status change", async () => {
    mockVisitFindUnique.mockResolvedValueOnce({ seekerId: "user-123", status: "SCHEDULED", listing: { ownerId: "owner-1" } });
    mockVisitUpdate.mockResolvedValueOnce({ ...mockVisit, status: "COMPLETED" });
    const res = await updateSiteVisit(
      jsonReq("PUT", `/api/user/site-visits/${VISIT_UUID}`, { status: "COMPLETED" }, auth),
      { params: visitParams }
    );
    expect(res.status).toBe(200);
    expect((await res.json()).data.status).toBe("COMPLETED");
  });
});

// ── DELETE /api/user/site-visits/:id ─────────────────────────────────────────

describe("DELETE /api/user/site-visits/:id", () => {
  const auth = makeAuthHeader("user-123");

  it("returns 401 without token", async () => {
    const res = await deleteSiteVisit(
      noAuthReq("DELETE", `/api/user/site-visits/${VISIT_UUID}`),
      { params: visitParams }
    );
    expect(res.status).toBe(401);
  });

  it("returns 404 when visit does not exist", async () => {
    mockVisitFindUnique.mockResolvedValueOnce(null);
    const res = await deleteSiteVisit(
      jsonReq("DELETE", `/api/user/site-visits/${VISIT_UUID}`, undefined, auth),
      { params: visitParams }
    );
    expect(res.status).toBe(404);
  });

  it("returns 403 when visit belongs to another user", async () => {
    mockVisitFindUnique.mockResolvedValueOnce({ seekerId: "other-user", status: "SCHEDULED", listing: {} });
    const res = await deleteSiteVisit(
      jsonReq("DELETE", `/api/user/site-visits/${VISIT_UUID}`, undefined, auth),
      { params: visitParams }
    );
    expect(res.status).toBe(403);
  });

  it("returns 409 when trying to cancel a COMPLETED visit", async () => {
    mockVisitFindUnique.mockResolvedValueOnce({ seekerId: "user-123", status: "COMPLETED", listing: {} });
    const res = await deleteSiteVisit(
      jsonReq("DELETE", `/api/user/site-visits/${VISIT_UUID}`, undefined, auth),
      { params: visitParams }
    );
    expect(res.status).toBe(409);
  });

  it("returns 200 and cancels a SCHEDULED visit", async () => {
    mockVisitFindUnique.mockResolvedValueOnce({ seekerId: "user-123", status: "SCHEDULED", listing: { ownerId: "owner-1" } });
    mockVisitDelete.mockResolvedValueOnce({});
    const res = await deleteSiteVisit(
      jsonReq("DELETE", `/api/user/site-visits/${VISIT_UUID}`, undefined, auth),
      { params: visitParams }
    );
    expect(res.status).toBe(200);
    expect((await res.json()).message).toBe("Site visit cancelled");
  });
});

// ── DELETE /api/user/account ──────────────────────────────────────────────────

describe("DELETE /api/user/account", () => {
  const auth = makeAuthHeader("user-123");

  it("returns 401 without token", async () => {
    const res = await deleteAccount(noAuthReq("DELETE", "/api/user/account"));
    expect(res.status).toBe(401);
  });

  it("returns 200 and soft-deletes the account", async () => {
    mockUserUpdate.mockResolvedValueOnce({});
    const res = await deleteAccount(
      jsonReq("DELETE", "/api/user/account", undefined, auth)
    );
    expect(res.status).toBe(200);
    expect((await res.json())).toEqual({ success: true, message: "Account deleted" });
  });

  it("sets isActive=false for the correct user", async () => {
    mockUserUpdate.mockResolvedValueOnce({});
    await deleteAccount(
      jsonReq("DELETE", "/api/user/account", undefined, makeAuthHeader("user-888"))
    );
    expect(mockUserUpdate).toHaveBeenCalledWith({
      where: { id: "user-888" },
      data: { isActive: false },
    });
  });

  it("returns 500 on prisma failure", async () => {
    mockUserUpdate.mockRejectedValueOnce(new Error("DB error"));
    const res = await deleteAccount(
      jsonReq("DELETE", "/api/user/account", undefined, auth)
    );
    expect(res.status).toBe(500);
  });
});
