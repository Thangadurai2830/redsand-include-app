/**
 * Unit tests for GET /api/user
 *
 * Prisma and JWT are mocked — no database or network needed.
 */

import { NextRequest } from "next/server";
import { GET } from "@/app/api/user/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { mockUser } from "../../../helpers/mockUser";

// ── Mocks ────────────────────────────────────────────────────────────────────

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: {
      findUnique: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockFindUnique = prisma.user.findUnique as jest.Mock;

// ── Helpers ──────────────────────────────────────────────────────────────────

function buildRequest(authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/user", {
    method: "GET",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

// ── Tests ────────────────────────────────────────────────────────────────────

describe("GET /api/user", () => {
  describe("Authentication", () => {
    it("returns 401 when Authorization header is missing", async () => {
      const req = buildRequest();
      const res = await GET(req);

      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Authorization token required" });
    });

    it("returns 401 when Authorization header has wrong scheme", async () => {
      const req = buildRequest("Basic dXNlcjpwYXNz");
      const res = await GET(req);

      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Authorization token required" });
    });

    it("returns 401 when JWT token is signed with wrong secret", async () => {
      const req = buildRequest(makeAuthHeader("user-123", "wrong-secret"));
      const res = await GET(req);

      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Invalid or expired token" });
    });

    it("returns 401 when JWT token is malformed", async () => {
      const req = buildRequest("Bearer this.is.garbage");
      const res = await GET(req);

      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Invalid or expired token" });
    });
  });

  describe("Success", () => {
    it("returns 200 with user data for a valid token", async () => {
      mockFindUnique.mockResolvedValueOnce(mockUser);

      const req = buildRequest(makeAuthHeader("user-123"));
      const res = await GET(req);

      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json).toEqual({ success: true, data: expect.objectContaining({ id: "user-123" }) });
    });

    it("queries prisma with the correct user id from the JWT sub claim", async () => {
      mockFindUnique.mockResolvedValueOnce(mockUser);

      const req = buildRequest(makeAuthHeader("user-123"));
      await GET(req);

      expect(mockFindUnique).toHaveBeenCalledWith(
        expect.objectContaining({ where: { id: "user-123" } })
      );
    });

    it("returns selected fields only", async () => {
      mockFindUnique.mockResolvedValueOnce(mockUser);

      const req = buildRequest(makeAuthHeader("user-123"));
      const res = await GET(req);
      const json = await res.json();

      const expectedFields = [
        "id", "name", "email", "phone", "role", "plan",
        "kycStatus", "isVerified", "isActive", "avatar", "preferences",
        "createdAt", "updatedAt",
      ];
      expectedFields.forEach((field) => {
        expect(json.data).toHaveProperty(field);
      });
    });
  });

  describe("Not found", () => {
    it("returns 404 when user does not exist in the database", async () => {
      mockFindUnique.mockResolvedValueOnce(null);

      const req = buildRequest(makeAuthHeader("ghost-user"));
      const res = await GET(req);

      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "User not found" });
    });
  });

  describe("Error handling", () => {
    it("returns 500 when prisma throws an unexpected error", async () => {
      mockFindUnique.mockRejectedValueOnce(new Error("Connection timeout"));

      const req = buildRequest(makeAuthHeader("user-123"));
      const res = await GET(req);

      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Internal server error" });
    });
  });
});
