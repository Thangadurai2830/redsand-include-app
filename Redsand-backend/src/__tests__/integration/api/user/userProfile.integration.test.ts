/**
 * Integration tests for the User API routes:
 *   GET  /api/user
 *   PATCH /api/user/profile
 *
 * These tests exercise the full route handler pipeline (auth → validation →
 * business logic → response serialisation). Only the Prisma client is stubbed
 * so tests remain fast and deterministic without a real database.
 *
 * To run against a real database, remove the jest.mock('@/lib/prisma') block
 * and set DATABASE_URL in your environment.
 */

import { NextRequest } from "next/server";
import { GET } from "@/app/api/user/route";
import { PATCH } from "@/app/api/user/profile/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { mockUser } from "../../../helpers/mockUser";

// ── Mocks ────────────────────────────────────────────────────────────────────

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: {
      findUnique: jest.fn(),
      update: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockFindUnique = prisma.user.findUnique as jest.Mock;
const mockUpdate = prisma.user.update as jest.Mock;

// ── Helpers ──────────────────────────────────────────────────────────────────

function getRequest(authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/user", {
    method: "GET",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

function patchRequest(body: unknown, authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/user/profile", {
    method: "PATCH",
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    body: JSON.stringify(body),
  });
}

// ── Integration scenarios ────────────────────────────────────────────────────

describe("User API Integration", () => {
  describe("Full GET → PATCH flow for an authenticated user", () => {
    it("fetches user profile and then successfully updates name", async () => {
      // Step 1: GET returns the current profile
      mockFindUnique.mockResolvedValueOnce(mockUser);
      const getRes = await GET(getRequest(makeAuthHeader(mockUser.id)));

      expect(getRes.status).toBe(200);
      const getBody = await getRes.json();
      expect(getBody.success).toBe(true);
      expect(getBody.data.name).toBe("Test User");

      // Step 2: PATCH updates the name
      const updatedUser = { ...mockUser, name: "Updated Name" };
      mockUpdate.mockResolvedValueOnce(updatedUser);

      const patchRes = await PATCH(
        patchRequest({ name: "Updated Name" }, makeAuthHeader(mockUser.id))
      );

      expect(patchRes.status).toBe(200);
      const patchBody = await patchRes.json();
      expect(patchBody.success).toBe(true);
      expect(patchBody.data.name).toBe("Updated Name");
      expect(patchBody.message).toBe("Profile updated");
    });

    it("updates avatar and preferences in a single PATCH call", async () => {
      const updates = {
        avatar: "https://cdn.example.com/user-123.jpg",
        preferences: { notifications: true, theme: "light" },
      };
      const updatedUser = { ...mockUser, ...updates };
      mockUpdate.mockResolvedValueOnce(updatedUser);

      const res = await PATCH(patchRequest(updates, makeAuthHeader(mockUser.id)));

      expect(res.status).toBe(200);
      const body = await res.json();
      expect(body.data.avatar).toBe(updates.avatar);
      expect(body.data.preferences).toEqual(updates.preferences);
    });
  });

  describe("Authentication boundary — both routes", () => {
    it("GET returns 401 with no token", async () => {
      const res = await GET(getRequest());
      expect(res.status).toBe(401);
    });

    it("PATCH returns 401 with no token", async () => {
      const res = await PATCH(patchRequest({ name: "Hacker" }));
      expect(res.status).toBe(401);
    });

    it("GET and PATCH both reject a token signed with a different secret", async () => {
      // Sign with a secret that does not match JWT_SECRET set in setup.ts
      const badHeader = makeAuthHeader("user-123", "wrong-secret");

      const getRes = await GET(getRequest(badHeader));
      const patchRes = await PATCH(patchRequest({ name: "X" }, badHeader));

      expect(getRes.status).toBe(401);
      expect(patchRes.status).toBe(401);
    });
  });

  describe("Validation boundary — PATCH route", () => {
    it("rejects a request with an empty name", async () => {
      const res = await PATCH(patchRequest({ name: "" }, makeAuthHeader("user-123")));
      expect(res.status).toBe(422);
      const body = await res.json();
      expect(body.success).toBe(false);
      expect(body.details).toHaveProperty("name");
    });

    it("rejects extra unknown fields that violate the schema type constraints", async () => {
      // preferences must be a record (object) — sending an array should fail
      const res = await PATCH(
        patchRequest({ preferences: ["invalid"] }, makeAuthHeader("user-123"))
      );
      expect(res.status).toBe(422);
    });

    it("accepts all optional fields at once", async () => {
      const fullPayload = {
        name: "Full Update",
        avatar: "https://cdn.example.com/avatar2.png",
        preferences: { key: "value" },
      };
      mockUpdate.mockResolvedValueOnce({ ...mockUser, ...fullPayload });

      const res = await PATCH(patchRequest(fullPayload, makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
    });
  });

  describe("Database error handling — both routes", () => {
    it("GET returns 500 on prisma failure", async () => {
      mockFindUnique.mockRejectedValueOnce(new Error("DB unreachable"));
      const res = await GET(getRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(500);
      const body = await res.json();
      expect(body).toEqual({ success: false, error: "Internal server error" });
    });

    it("PATCH returns 500 on prisma failure", async () => {
      mockUpdate.mockRejectedValueOnce(new Error("DB unreachable"));
      const res = await PATCH(patchRequest({ name: "Valid" }, makeAuthHeader("user-123")));
      expect(res.status).toBe(500);
      const body = await res.json();
      expect(body).toEqual({ success: false, error: "Internal server error" });
    });
  });

  describe("User isolation — different user IDs", () => {
    it("GET uses the sub claim to scope the query to the correct user", async () => {
      mockFindUnique.mockResolvedValueOnce({ ...mockUser, id: "user-456" });

      await GET(getRequest(makeAuthHeader("user-456")));

      expect(mockFindUnique).toHaveBeenCalledWith(
        expect.objectContaining({ where: { id: "user-456" } })
      );
    });

    it("PATCH uses the sub claim to scope the update to the correct user", async () => {
      mockUpdate.mockResolvedValueOnce({ ...mockUser, id: "user-789", name: "Other" });

      await PATCH(patchRequest({ name: "Other" }, makeAuthHeader("user-789")));

      expect(mockUpdate).toHaveBeenCalledWith(
        expect.objectContaining({ where: { id: "user-789" } })
      );
    });
  });
});
