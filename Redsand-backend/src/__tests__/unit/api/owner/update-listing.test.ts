/**
 * Unit tests for PATCH /api/owner/listings/[id]
 */

import { NextRequest } from "next/server";
import { PATCH } from "@/app/api/owner/listings/[id]/route";
import { mockOwner } from "../../../helpers/mockOwner";
import { mockListing } from "../../../helpers/mockListing";
import { makeAuthHeader } from "../../../helpers/jwt";
import { PrismaClientKnownRequestError } from "@prisma/client/runtime/library";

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
    listing: {
      update: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockUpdate = prisma.listing.update as jest.Mock;

function makeP2025() {
  return new PrismaClientKnownRequestError("Record not found", {
    code: "P2025",
    clientVersion: "5.0.0",
  });
}

function buildRequest(body: unknown, authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/owner/listings/listing-123", {
    method: "PATCH",
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    body: JSON.stringify(body),
  });
}

describe("PATCH /api/owner/listings/[id]", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("Authentication", () => {
    it("returns 401 when no authorization header", async () => {
      const res = await PATCH(buildRequest({}), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Authorization token required");
    });

    it("returns 401 when invalid token", async () => {
      const res = await PATCH(buildRequest({}, "Bearer invalid"), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid or expired token");
    });

    it("returns 403 when user is not owner or admin", async () => {
      const res = await PATCH(buildRequest({}, makeAuthHeader("user-123", "USER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: only owners can access this resource");
    });
  });

  describe("Validation", () => {
    it("returns 400 for invalid JSON", async () => {
      const req = new NextRequest("http://localhost/api/owner/listings/listing-123", {
        method: "PATCH",
        headers: { authorization: makeAuthHeader(mockOwner.id, "OWNER") },
        body: "invalid json",
      });
      const res = await PATCH(req, { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(400);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid JSON body");
    });

    it("returns 400 when no fields provided to update", async () => {
      const res = await PATCH(buildRequest({}, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(400);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("No fields provided to update");
    });

    it("returns 422 for invalid update fields", async () => {
      const res = await PATCH(buildRequest({
        description: "Too short",
        lat: 91, // Invalid latitude
      }, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Validation failed");
    });
  });

  describe("Ownership Checks", () => {
    it("returns 404 when listing not found or not owned (merged WHERE, P2025)", async () => {
      mockUpdate.mockRejectedValueOnce(makeP2025());

      const res = await PATCH(buildRequest({ description: "Updated description" }, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "nonexistent" }) });
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Listing not found");
    });
  });

  describe("Success Cases", () => {
    it("updates listing successfully", async () => {
      const updatedListing = { ...mockListing, description: "Updated description", rent: 28000 };
      mockUpdate.mockResolvedValueOnce(updatedListing);

      const updateData = {
        description: "Updated description",
        rent: 28000,
      };

      const res = await PATCH(buildRequest(updateData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toEqual(updatedListing);
      expect(json.message).toBe("Listing updated successfully");

      expect(mockUpdate).toHaveBeenCalledWith({
        where: { id: "listing-123", ownerId: mockOwner.id },
        data: updateData,
        select: expect.any(Object),
      });
    });

    it("updates partial fields successfully", async () => {
      const updatedListing = { ...mockListing, rent: 30000 };
      mockUpdate.mockResolvedValueOnce(updatedListing);

      const updateData = { rent: 30000 };

      const res = await PATCH(buildRequest(updateData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data.rent).toBe(30000);
    });

    it("updates amenities array", async () => {
      const updatedListing = { ...mockListing, amenities: ["Parking", "Gym", "Garden"] };
      mockUpdate.mockResolvedValueOnce(updatedListing);

      const updateData = { amenities: ["Parking", "Gym", "Garden"] };

      const res = await PATCH(buildRequest(updateData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data.amenities).toEqual(["Parking", "Gym", "Garden"]);
    });
  });

  describe("Error Handling", () => {
    it("returns 500 on unexpected database error", async () => {
      mockUpdate.mockRejectedValueOnce(new Error("Database error"));

      const res = await PATCH(buildRequest({ description: "Updated" }, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });
  });
});
