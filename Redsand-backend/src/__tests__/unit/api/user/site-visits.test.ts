/**
 * Unit tests for GET and POST /api/user/site-visits
 */

import { NextRequest } from "next/server";
import { GET, POST } from "@/app/api/user/site-visits/route";
import { makeAuthHeader } from "../../../helpers/jwt";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    siteVisit: {
      findMany: jest.fn(),
      create: jest.fn(),
    },
    listing: {
      findUnique: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockVisitFindMany = prisma.siteVisit.findMany as jest.Mock;
const mockVisitCreate = prisma.siteVisit.create as jest.Mock;
const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;

const mockVisit = {
  id: "visit-1",
  listingId: "550e8400-e29b-41d4-a716-446655440000",
  seekerId: "user-123",
  scheduledAt: new Date("2027-06-01T10:00:00.000Z"),
  status: "SCHEDULED",
  createdAt: new Date("2024-01-01"),
};

function buildGetRequest(authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/user/site-visits", {
    method: "GET",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

function buildPostRequest(body: unknown, authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/user/site-visits", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    body: JSON.stringify(body),
  });
}

describe("GET /api/user/site-visits", () => {
  describe("Authentication", () => {
    it("returns 401 when Authorization header is missing", async () => {
      const res = await GET(buildGetRequest());
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Authorization token required" });
    });

    it("returns 401 when JWT is invalid", async () => {
      const res = await GET(buildGetRequest("Bearer bad.jwt"));
      expect(res.status).toBe(401);
    });

    it("returns 401 when JWT signed with wrong secret", async () => {
      const res = await GET(buildGetRequest(makeAuthHeader("user-123", "wrong")));
      expect(res.status).toBe(401);
    });
  });

  describe("Success", () => {
    it("returns 200 with empty array when no visits", async () => {
      mockVisitFindMany.mockResolvedValueOnce([]);
      const res = await GET(buildGetRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json).toEqual({ success: true, data: [] });
    });

    it("returns 200 with site visits", async () => {
      mockVisitFindMany.mockResolvedValueOnce([mockVisit]);
      const res = await GET(buildGetRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toHaveLength(1);
    });

    it("queries with correct seekerId", async () => {
      mockVisitFindMany.mockResolvedValueOnce([]);
      await GET(buildGetRequest(makeAuthHeader("user-123")));
      expect(mockVisitFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ where: { seekerId: "user-123" } })
      );
    });
  });

  describe("Error handling", () => {
    it("returns 500 when prisma throws", async () => {
      mockVisitFindMany.mockRejectedValueOnce(new Error("DB error"));
      const res = await GET(buildGetRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(500);
      expect((await res.json())).toEqual({ success: false, error: "Internal server error" });
    });
  });
});

describe("POST /api/user/site-visits", () => {
  const validBody = {
    listingId: "550e8400-e29b-41d4-a716-446655440000",
    scheduledAt: "2027-06-01T10:00:00.000Z",
  };

  describe("Authentication", () => {
    it("returns 401 when Authorization header is missing", async () => {
      const res = await POST(buildPostRequest(validBody));
      expect(res.status).toBe(401);
    });

    it("returns 401 when JWT is invalid", async () => {
      const res = await POST(buildPostRequest(validBody, "Bearer bad.jwt"));
      expect(res.status).toBe(401);
    });
  });

  describe("Validation", () => {
    it("returns 422 when listingId is missing", async () => {
      const res = await POST(buildPostRequest({ scheduledAt: "2027-06-01T10:00:00.000Z" }, makeAuthHeader("user-123")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.error).toBe("Validation failed");
      expect(json.details).toHaveProperty("listingId");
    });

    it("returns 422 when listingId is not a UUID", async () => {
      const res = await POST(buildPostRequest({ listingId: "not-a-uuid", scheduledAt: "2027-06-01T10:00:00.000Z" }, makeAuthHeader("user-123")));
      expect(res.status).toBe(422);
    });

    it("returns 422 when scheduledAt is missing", async () => {
      const res = await POST(buildPostRequest({ listingId: "550e8400-e29b-41d4-a716-446655440000" }, makeAuthHeader("user-123")));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.details).toHaveProperty("scheduledAt");
    });

    it("returns 422 when scheduledAt is not a valid datetime", async () => {
      const res = await POST(buildPostRequest({ ...validBody, scheduledAt: "not-a-date" }, makeAuthHeader("user-123")));
      expect(res.status).toBe(422);
    });
  });

  describe("Not found", () => {
    it("returns 404 when listing does not exist", async () => {
      mockListingFindUnique.mockResolvedValueOnce(null);
      const res = await POST(buildPostRequest(validBody, makeAuthHeader("user-123")));
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Listing not found" });
    });
  });

  describe("Success", () => {
    it("returns 201 with visit and message on success", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ id: validBody.listingId });
      mockVisitCreate.mockResolvedValueOnce(mockVisit);

      const res = await POST(buildPostRequest(validBody, makeAuthHeader("user-123")));
      expect(res.status).toBe(201);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.message).toBe("Site visit scheduled");
      expect(json.data).toBeDefined();
    });

    it("creates visit with correct seekerId from JWT", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ id: validBody.listingId });
      mockVisitCreate.mockResolvedValueOnce(mockVisit);

      await POST(buildPostRequest(validBody, makeAuthHeader("user-123")));

      expect(mockVisitCreate).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({ seekerId: "user-123" }),
        })
      );
    });
  });

  describe("Error handling", () => {
    it("returns 500 when prisma throws", async () => {
      mockListingFindUnique.mockRejectedValueOnce(new Error("DB error"));
      const res = await POST(buildPostRequest(validBody, makeAuthHeader("user-123")));
      expect(res.status).toBe(500);
      expect((await res.json())).toEqual({ success: false, error: "Internal server error" });
    });
  });
});
