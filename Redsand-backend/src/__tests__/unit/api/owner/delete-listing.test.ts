/**
 * Unit tests for DELETE /api/owner/listings/[id]
 */

import { NextRequest } from "next/server";
import { DELETE } from "@/app/api/owner/listings/[id]/route";
import { mockOwner } from "../../../helpers/mockOwner";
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
      delete: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockDelete = prisma.listing.delete as jest.Mock;

function buildRequest(authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/owner/listings/listing-123", {
    method: "DELETE",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

// Helper: simulate Prisma P2025 (record not found)
function makeP2025() {
  return new PrismaClientKnownRequestError("Record to delete not found.", {
    code: "P2025",
    clientVersion: "5.0.0",
  });
}

describe("DELETE /api/owner/listings/[id]", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("Authentication", () => {
    it("returns 401 when no authorization header", async () => {
      const res = await DELETE(buildRequest(), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Authorization token required");
    });

    it("returns 401 when invalid token", async () => {
      const res = await DELETE(buildRequest("Bearer invalid"), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid or expired token");
    });

    it("returns 403 when user is not owner or admin", async () => {
      const res = await DELETE(buildRequest(makeAuthHeader("user-123", "USER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: only owners can access this resource");
    });
  });

  describe("Ownership Checks", () => {
    it("returns 404 when listing not found", async () => {
      // New pattern: delete with { id, ownerId } WHERE clause throws P2025 when not found or not owned
      mockDelete.mockRejectedValue(makeP2025());

      const res = await DELETE(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "nonexistent" }) });
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Listing not found");
    });

    it("returns 404 when deleting another owner's listing (P2025 from ownerId mismatch)", async () => {
      // With the merged WHERE { id, ownerId }, a foreign listing also returns P2025
      mockDelete.mockRejectedValue(makeP2025());

      const res = await DELETE(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json.success).toBe(false);
    });
  });

  describe("Success Cases", () => {
    it("deletes listing successfully", async () => {
      mockDelete.mockResolvedValue({});

      const res = await DELETE(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.message).toBe("Listing deleted successfully");

      expect(mockDelete).toHaveBeenCalledWith({
        where: { id: "listing-123", ownerId: mockOwner.id },
      });
    });
  });

  describe("Error Handling", () => {
    it("returns 500 on unexpected database error", async () => {
      mockDelete.mockRejectedValue(new Error("Database error"));

      const res = await DELETE(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });
  });
});
