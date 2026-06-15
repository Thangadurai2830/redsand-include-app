/**
 * Unit tests for PATCH /api/user/profile
 *
 * Prisma and JWT are mocked — no database or network needed.
 */

import { NextRequest } from "next/server";
import { PATCH } from "@/app/api/user/profile/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { mockUser } from "../../../helpers/mockUser";

// ── Mocks ────────────────────────────────────────────────────────────────────

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: {
      update: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockUpdate = prisma.user.update as jest.Mock;

// ── Helpers ──────────────────────────────────────────────────────────────────

function buildRequest(body: unknown, authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/user/profile", {
    method: "PATCH",
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    body: JSON.stringify(body),
  });
}

// ── Tests ────────────────────────────────────────────────────────────────────

describe("PATCH /api/user/profile", () => {
  describe("Authentication", () => {
    it("returns 401 when Authorization header is missing", async () => {
      const req = buildRequest({ name: "New Name" });
      const res = await PATCH(req);

      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Authorization token required" });
    });

    it("returns 401 when Authorization header does not start with 'Bearer '", async () => {
      const req = buildRequest({ name: "New Name" }, "Token abc123");
      const res = await PATCH(req);

      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Authorization token required" });
    });

    it("returns 401 when JWT is signed with wrong secret", async () => {
      const req = buildRequest({ name: "New Name" }, makeAuthHeader("user-123", "wrong-secret"));
      const res = await PATCH(req);

      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Invalid or expired token" });
    });

    it("returns 401 when JWT is malformed", async () => {
      const req = buildRequest({ name: "New Name" }, "Bearer not.a.jwt");
      const res = await PATCH(req);

      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Invalid or expired token" });
    });
  });

  describe("Validation", () => {
    it("returns 422 when 'name' is an empty string", async () => {
      const req = buildRequest({ name: "" }, makeAuthHeader("user-123"));
      const res = await PATCH(req);

      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Validation failed");
      expect(json.details).toHaveProperty("name");
    });

    it("returns 422 when 'preferences' is a non-object value", async () => {
      const req = buildRequest({ preferences: "invalid" }, makeAuthHeader("user-123"));
      const res = await PATCH(req);

      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Validation failed");
    });

    it("accepts an empty body (all fields are optional)", async () => {
      mockUpdate.mockResolvedValueOnce(mockUser);
      const req = buildRequest({}, makeAuthHeader("user-123"));
      const res = await PATCH(req);

      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
    });
  });

  describe("Success", () => {
    it("returns 200 with updated user when name is valid", async () => {
      const updatedUser = { ...mockUser, name: "Updated Name" };
      mockUpdate.mockResolvedValueOnce(updatedUser);

      const req = buildRequest({ name: "Updated Name" }, makeAuthHeader("user-123"));
      const res = await PATCH(req);

      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json).toEqual({
        success: true,
        data: expect.objectContaining({ name: "Updated Name" }),
        message: "Profile updated",
      });
    });

    it("calls prisma.user.update with the correct userId from JWT sub", async () => {
      mockUpdate.mockResolvedValueOnce(mockUser);

      const req = buildRequest({ name: "Any Name" }, makeAuthHeader("user-123"));
      await PATCH(req);

      expect(mockUpdate).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { id: "user-123" },
        })
      );
    });

    it("updates avatar and preferences correctly", async () => {
      const payload = {
        avatar: "https://cdn.example.com/avatar.png",
        preferences: { theme: "dark", language: "en" },
      };
      const updatedUser = { ...mockUser, ...payload };
      mockUpdate.mockResolvedValueOnce(updatedUser);

      const req = buildRequest(payload, makeAuthHeader("user-123"));
      const res = await PATCH(req);

      expect(res.status).toBe(200);
      expect(mockUpdate).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            avatar: payload.avatar,
            preferences: payload.preferences,
          }),
        })
      );
    });

    it("does not include 'preferences' key in prisma data when not provided", async () => {
      mockUpdate.mockResolvedValueOnce(mockUser);

      const req = buildRequest({ name: "Only Name" }, makeAuthHeader("user-123"));
      await PATCH(req);

      const callData = mockUpdate.mock.calls[0][0].data;
      expect(callData).not.toHaveProperty("preferences");
    });
  });

  describe("Error handling", () => {
    it("returns 500 when prisma throws an unexpected error", async () => {
      mockUpdate.mockRejectedValueOnce(new Error("DB connection lost"));

      const req = buildRequest({ name: "Valid Name" }, makeAuthHeader("user-123"));
      const res = await PATCH(req);

      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Internal server error" });
    });
  });
});
