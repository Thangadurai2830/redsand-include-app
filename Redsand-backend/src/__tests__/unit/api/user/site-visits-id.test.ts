/**
 * Unit tests for PUT and DELETE /api/user/site-visits/[id]
 */

import { NextRequest } from "next/server";
import { PUT, DELETE } from "@/app/api/user/site-visits/[id]/route";
import { makeAuthHeader } from "../../../helpers/jwt";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    siteVisit: {
      findUnique: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockFindUnique = prisma.siteVisit.findUnique as jest.Mock;
const mockUpdate = prisma.siteVisit.update as jest.Mock;
const mockDelete = prisma.siteVisit.delete as jest.Mock;

const mockVisit = {
  id: "visit-1",
  listingId: "listing-1",
  seekerId: "user-123",
  scheduledAt: new Date("2025-06-01T10:00:00.000Z"),
  status: "SCHEDULED",
  createdAt: new Date("2024-01-01"),
};

function buildPutRequest(body: unknown, authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/user/site-visits/visit-1", {
    method: "PUT",
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    body: JSON.stringify(body),
  });
}

function buildDeleteRequest(authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/user/site-visits/visit-1", {
    method: "DELETE",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

const params = Promise.resolve({ id: "visit-1" });

describe("PUT /api/user/site-visits/[id]", () => {
  describe("Authentication", () => {
    it("returns 401 when Authorization header is missing", async () => {
      const res = await PUT(buildPutRequest({ status: "COMPLETED" }), { params });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Authorization token required" });
    });

    it("returns 401 when JWT is invalid", async () => {
      const res = await PUT(buildPutRequest({ status: "COMPLETED" }, "Bearer bad.jwt"), { params });
      expect(res.status).toBe(401);
    });

    it("returns 401 when JWT signed with wrong secret", async () => {
      const res = await PUT(buildPutRequest({ status: "COMPLETED" }, makeAuthHeader("user-123", "wrong")), { params });
      expect(res.status).toBe(401);
    });
  });

  describe("Validation", () => {
    it("returns 422 when status is missing", async () => {
      const res = await PUT(buildPutRequest({}, makeAuthHeader("user-123")), { params });
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.error).toBe("Validation failed");
    });

    it("returns 422 when status is invalid value", async () => {
      const res = await PUT(buildPutRequest({ status: "INVALID_STATUS" }, makeAuthHeader("user-123")), { params });
      expect(res.status).toBe(422);
    });
  });

  describe("Authorization", () => {
    it("returns 404 when visit does not exist", async () => {
      mockFindUnique.mockResolvedValueOnce(null);
      const res = await PUT(buildPutRequest({ status: "COMPLETED" }, makeAuthHeader("user-123")), { params });
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Site visit not found" });
    });

    it("returns 403 when visit belongs to another user", async () => {
      mockFindUnique.mockResolvedValueOnce({ seekerId: "other-user" });
      const res = await PUT(buildPutRequest({ status: "COMPLETED" }, makeAuthHeader("user-123")), { params });
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Forbidden" });
    });
  });

  describe("Success", () => {
    it("returns 200 with updated visit", async () => {
      mockFindUnique.mockResolvedValueOnce({ seekerId: "user-123" });
      mockUpdate.mockResolvedValueOnce({ ...mockVisit, status: "COMPLETED" });

      const res = await PUT(buildPutRequest({ status: "COMPLETED" }, makeAuthHeader("user-123")), { params });
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toBeDefined();
    });

    it("updates with correct status value", async () => {
      mockFindUnique.mockResolvedValueOnce({ seekerId: "user-123" });
      mockUpdate.mockResolvedValueOnce({ ...mockVisit, status: "CANCELLED" });

      await PUT(buildPutRequest({ status: "CANCELLED" }, makeAuthHeader("user-123")), { params });

      expect(mockUpdate).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { id: "visit-1" },
          data: { status: "CANCELLED" },
        })
      );
    });

    it("accepts all valid status values", async () => {
      for (const status of ["SCHEDULED", "COMPLETED", "CANCELLED"]) {
        mockFindUnique.mockResolvedValueOnce({ seekerId: "user-123" });
        mockUpdate.mockResolvedValueOnce({ ...mockVisit, status });
        const res = await PUT(buildPutRequest({ status }, makeAuthHeader("user-123")), { params });
        expect(res.status).toBe(200);
      }
    });
  });

  describe("Error handling", () => {
    it("returns 500 when prisma throws", async () => {
      mockFindUnique.mockRejectedValueOnce(new Error("DB error"));
      const res = await PUT(buildPutRequest({ status: "COMPLETED" }, makeAuthHeader("user-123")), { params });
      expect(res.status).toBe(500);
      expect((await res.json())).toEqual({ success: false, error: "Internal server error" });
    });
  });
});

describe("DELETE /api/user/site-visits/[id]", () => {
  describe("Authentication", () => {
    it("returns 401 when Authorization header is missing", async () => {
      const res = await DELETE(buildDeleteRequest(), { params });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Authorization token required" });
    });

    it("returns 401 when JWT is invalid", async () => {
      const res = await DELETE(buildDeleteRequest("Bearer bad.jwt"), { params });
      expect(res.status).toBe(401);
    });
  });

  describe("Authorization", () => {
    it("returns 404 when visit does not exist", async () => {
      mockFindUnique.mockResolvedValueOnce(null);
      const res = await DELETE(buildDeleteRequest(makeAuthHeader("user-123")), { params });
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Site visit not found" });
    });

    it("returns 403 when visit belongs to another user", async () => {
      mockFindUnique.mockResolvedValueOnce({ seekerId: "other-user" });
      const res = await DELETE(buildDeleteRequest(makeAuthHeader("user-123")), { params });
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Forbidden" });
    });
  });

  describe("Success", () => {
    it("returns 200 with cancelled message", async () => {
      mockFindUnique.mockResolvedValueOnce({ seekerId: "user-123" });
      mockDelete.mockResolvedValueOnce({});

      const res = await DELETE(buildDeleteRequest(makeAuthHeader("user-123")), { params });
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json).toEqual({ success: true, message: "Site visit cancelled" });
    });

    it("deletes the correct visit by id", async () => {
      mockFindUnique.mockResolvedValueOnce({ seekerId: "user-123" });
      mockDelete.mockResolvedValueOnce({});

      await DELETE(buildDeleteRequest(makeAuthHeader("user-123")), { params });

      expect(mockDelete).toHaveBeenCalledWith({ where: { id: "visit-1" } });
    });
  });

  describe("Error handling", () => {
    it("returns 500 when prisma throws", async () => {
      mockFindUnique.mockRejectedValueOnce(new Error("DB error"));
      const res = await DELETE(buildDeleteRequest(makeAuthHeader("user-123")), { params });
      expect(res.status).toBe(500);
      expect((await res.json())).toEqual({ success: false, error: "Internal server error" });
    });
  });
});
