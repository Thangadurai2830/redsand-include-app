/**
 * Integration tests for User API routes:
 *   GET    /api/user
 *   GET    /api/user/saved-listings
 *   POST   /api/user/saved-listings
 *   GET    /api/user/site-visits
 *   POST   /api/user/site-visits
 *   PUT    /api/user/site-visits/[id]
 *   DELETE /api/user/site-visits/[id]
 *   DELETE /api/user/account
 */

import { NextRequest } from "next/server";
import { GET as getUser } from "@/app/api/user/route";
import { PATCH as patchProfile } from "@/app/api/user/profile/route";
import { GET as getSavedListings, POST as saveListing } from "@/app/api/user/saved-listings/route";
import { GET as getSiteVisits, POST as createSiteVisit } from "@/app/api/user/site-visits/route";
import { PUT as updateSiteVisit, DELETE as deleteSiteVisit } from "@/app/api/user/site-visits/[id]/route";
import { DELETE as deleteAccount } from "@/app/api/user/account/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { mockUser } from "../../../helpers/mockUser";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: {
      findUnique: jest.fn(),
      update: jest.fn(),
    },
    savedListing: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
    },
    listing: {
      findUnique: jest.fn(),
    },
    siteVisit: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
    },
  },
}));

jest.mock("fs/promises", () => ({
  writeFile: jest.fn().mockResolvedValue(undefined),
  mkdir: jest.fn().mockResolvedValue(undefined),
}));

import { prisma } from "@/lib/prisma";
const mockUserFindUnique = prisma.user.findUnique as jest.Mock;
const mockUserUpdate = prisma.user.update as jest.Mock;
const mockSavedFindMany = prisma.savedListing.findMany as jest.Mock;
const mockSavedFindUnique = prisma.savedListing.findUnique as jest.Mock;
const mockSavedCreate = prisma.savedListing.create as jest.Mock;
const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockVisitFindMany = prisma.siteVisit.findMany as jest.Mock;
const mockVisitFindUnique = prisma.siteVisit.findUnique as jest.Mock;
const mockVisitCreate = prisma.siteVisit.create as jest.Mock;
const mockVisitUpdate = prisma.siteVisit.update as jest.Mock;
const mockVisitDelete = prisma.siteVisit.delete as jest.Mock;

const LISTING_UUID = "550e8400-e29b-41d4-a716-446655440000";

const mockListing = {
  id: LISTING_UUID,
  ownerId: "owner-1",
  purpose: "RENT",
  type: "APARTMENT",
  listingType: "OWNER",
  bhk: 2,
  area: 1000,
  rent: 15000,
  price: null,
  furnishing: "SEMI_FURNISHED",
  description: "Nice apartment",
  amenities: [],
  address: "123 Main St",
  city: "Mumbai",
  locality: "Bandra",
  lat: 19.0,
  lng: 72.8,
  status: "ACTIVE",
  viewCount: 0,
  reraId: null,
  isBoosted: false,
  boostExpiresAt: null,
  createdAt: new Date("2024-01-01"),
  updatedAt: new Date("2024-01-01"),
};

const mockVisit = {
  id: "visit-1",
  listingId: LISTING_UUID,
  seekerId: "user-123",
  scheduledAt: new Date("2027-06-01T10:00:00.000Z"),
  status: "SCHEDULED",
  createdAt: new Date("2024-01-01"),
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

const visitParams = Promise.resolve({ id: "visit-1" });

describe("User API Integration", () => {
  describe("GET /api/user profile flow", () => {
    it("returns full profile for authenticated user", async () => {
      mockUserFindUnique.mockResolvedValueOnce(mockUser);
      const res = await getUser(req("GET", "/api/user", undefined, makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
      const body = await res.json();
      expect(body.success).toBe(true);
      expect(body.data.id).toBe("user-123");
    });

    it("returns 404 when user does not exist", async () => {
      mockUserFindUnique.mockResolvedValueOnce(null);
      const res = await getUser(req("GET", "/api/user", undefined, makeAuthHeader("ghost")));
      expect(res.status).toBe(404);
    });
  });

  describe("GET /api/user → PATCH /api/user/profile flow", () => {
    it("fetches profile then updates name", async () => {
      mockUserFindUnique.mockResolvedValueOnce(mockUser);
      const getRes = await getUser(req("GET", "/api/user", undefined, makeAuthHeader("user-123")));
      expect(getRes.status).toBe(200);

      const updatedUser = { ...mockUser, name: "New Name" };
      mockUserUpdate.mockResolvedValueOnce(updatedUser);

      const patchRes = await patchProfile(req("PATCH", "/api/user/profile", { name: "New Name" }, makeAuthHeader("user-123")));
      expect(patchRes.status).toBe(200);
      const patchBody = await patchRes.json();
      expect(patchBody.data.name).toBe("New Name");
      expect(patchBody.message).toBe("Profile updated");
    });
  });

  describe("Saved listings flow", () => {
    it("returns empty list when no listings saved", async () => {
      mockSavedFindMany.mockResolvedValueOnce([]);
      const res = await getSavedListings(req("GET", "/api/user/saved-listings", undefined, makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
      const body = await res.json();
      expect(body.data).toEqual([]);
    });

    it("saves a listing and then retrieves it", async () => {
      // Save listing
      mockListingFindUnique.mockResolvedValueOnce({ id: LISTING_UUID });
      mockSavedFindUnique.mockResolvedValueOnce(null);
      mockSavedCreate.mockResolvedValueOnce({});

      const saveRes = await saveListing(req("POST", "/api/user/saved-listings", { listingId: LISTING_UUID }, makeAuthHeader("user-123")));
      expect(saveRes.status).toBe(201);
      expect((await saveRes.json()).message).toBe("Listing saved");

      // Retrieve saved listings
      mockSavedFindMany.mockResolvedValueOnce([{ userId: "user-123", listingId: LISTING_UUID, listing: mockListing }]);
      const getRes = await getSavedListings(req("GET", "/api/user/saved-listings", undefined, makeAuthHeader("user-123")));
      expect(getRes.status).toBe(200);
      const body = await getRes.json();
      expect(body.data).toHaveLength(1);
      expect(body.data[0].id).toBe(LISTING_UUID);
    });

    it("returns 409 when saving a listing already saved", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ id: LISTING_UUID });
      mockSavedFindUnique.mockResolvedValueOnce({ userId: "user-123", listingId: LISTING_UUID });

      const res = await saveListing(req("POST", "/api/user/saved-listings", { listingId: LISTING_UUID }, makeAuthHeader("user-123")));
      expect(res.status).toBe(409);
    });
  });

  describe("Site visits flow", () => {
    it("returns empty visits list", async () => {
      mockVisitFindMany.mockResolvedValueOnce([]);
      const res = await getSiteVisits(req("GET", "/api/user/site-visits", undefined, makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
      expect((await res.json()).data).toEqual([]);
    });

    it("schedules a visit and retrieves it", async () => {
      // Schedule
      mockListingFindUnique.mockResolvedValueOnce({ id: LISTING_UUID });
      mockVisitCreate.mockResolvedValueOnce(mockVisit);

      const createRes = await createSiteVisit(req("POST", "/api/user/site-visits", {
        listingId: LISTING_UUID,
        scheduledAt: "2027-06-01T10:00:00.000Z",
      }, makeAuthHeader("user-123")));

      expect(createRes.status).toBe(201);
      expect((await createRes.json()).message).toBe("Site visit scheduled");

      // Retrieve
      mockVisitFindMany.mockResolvedValueOnce([mockVisit]);
      const getRes = await getSiteVisits(req("GET", "/api/user/site-visits", undefined, makeAuthHeader("user-123")));
      expect(getRes.status).toBe(200);
      expect((await getRes.json()).data).toHaveLength(1);
    });

    it("updates site visit status", async () => {
      mockVisitFindUnique.mockResolvedValueOnce({ seekerId: "user-123" });
      mockVisitUpdate.mockResolvedValueOnce({ ...mockVisit, status: "COMPLETED" });

      const res = await updateSiteVisit(
        req("PUT", "/api/user/site-visits/visit-1", { status: "COMPLETED" }, makeAuthHeader("user-123")),
        { params: visitParams }
      );
      expect(res.status).toBe(200);
      const body = await res.json();
      expect(body.data.status).toBe("COMPLETED");
    });

    it("cancels (deletes) a site visit", async () => {
      mockVisitFindUnique.mockResolvedValueOnce({ seekerId: "user-123" });
      mockVisitDelete.mockResolvedValueOnce({});

      const res = await deleteSiteVisit(
        req("DELETE", "/api/user/site-visits/visit-1", undefined, makeAuthHeader("user-123")),
        { params: visitParams }
      );
      expect(res.status).toBe(200);
      expect((await res.json()).message).toBe("Site visit cancelled");
    });

    it("returns 403 when trying to update another user's visit", async () => {
      mockVisitFindUnique.mockResolvedValueOnce({ seekerId: "other-user" });
      const res = await updateSiteVisit(
        req("PUT", "/api/user/site-visits/visit-1", { status: "COMPLETED" }, makeAuthHeader("user-123")),
        { params: visitParams }
      );
      expect(res.status).toBe(403);
    });
  });

  describe("Account deletion flow", () => {
    it("soft deletes the account", async () => {
      mockUserUpdate.mockResolvedValueOnce({});
      const res = await deleteAccount(req("DELETE", "/api/user/account", undefined, makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
      expect((await res.json())).toEqual({ success: true, message: "Account deleted" });
      expect(mockUserUpdate).toHaveBeenCalledWith({ where: { id: "user-123" }, data: { isActive: false } });
    });
  });

  describe("Authentication boundary — all user routes", () => {
    it("GET /api/user returns 401 with no token", async () => {
      const res = await getUser(req("GET", "/api/user"));
      expect(res.status).toBe(401);
    });

    it("PATCH /api/user/profile returns 401 with no token", async () => {
      const res = await patchProfile(req("PATCH", "/api/user/profile", { name: "X" }));
      expect(res.status).toBe(401);
    });

    it("GET /api/user/saved-listings returns 401 with no token", async () => {
      const res = await getSavedListings(req("GET", "/api/user/saved-listings"));
      expect(res.status).toBe(401);
    });

    it("GET /api/user/site-visits returns 401 with no token", async () => {
      const res = await getSiteVisits(req("GET", "/api/user/site-visits"));
      expect(res.status).toBe(401);
    });

    it("DELETE /api/user/account returns 401 with no token", async () => {
      const res = await deleteAccount(req("DELETE", "/api/user/account"));
      expect(res.status).toBe(401);
    });
  });

  describe("User isolation", () => {
    it("site visit GET scopes to correct seekerId", async () => {
      mockVisitFindMany.mockResolvedValueOnce([]);
      await getSiteVisits(req("GET", "/api/user/site-visits", undefined, makeAuthHeader("user-456")));
      expect(mockVisitFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ where: { seekerId: "user-456" } })
      );
    });

    it("saved listings GET scopes to correct userId", async () => {
      mockSavedFindMany.mockResolvedValueOnce([]);
      await getSavedListings(req("GET", "/api/user/saved-listings", undefined, makeAuthHeader("user-789")));
      expect(mockSavedFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ where: { userId: "user-789" } })
      );
    });
  });
});
