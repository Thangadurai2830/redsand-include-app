/**
 * Unit tests for GET /api/auth/me
 */

import { NextRequest } from "next/server";
import { GET } from "@/app/api/auth/me/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { mockUser } from "../../../helpers/mockUser";

jest.mock("@/modules/auth/service", () => ({
  getMe: jest.fn(),
}));

jest.mock("@/lib/redis", () => ({
  isTokenBlocked: jest.fn().mockResolvedValue(false),
}));

import { getMe } from "@/modules/auth/service";
const mockGetMe = getMe as jest.Mock;

function buildRequest(authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/auth/me", {
    method: "GET",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

describe("GET /api/auth/me", () => {
  describe("Authentication", () => {
    it("returns 401 when Authorization header is missing", async () => {
      const res = await GET(buildRequest());
      expect(res.status).toBe(401);
    });

    it("returns 401 when Authorization header has wrong scheme", async () => {
      const res = await GET(buildRequest("Basic dXNlcjpwYXNz"));
      expect(res.status).toBe(401);
    });

    it("returns 401 when JWT is malformed", async () => {
      const res = await GET(buildRequest("Bearer not.a.jwt"));
      expect(res.status).toBe(401);
    });
  });

  describe("User lookup", () => {
    it("returns 404 when user not found", async () => {
      mockGetMe.mockRejectedValueOnce(Object.assign(new Error("User not found"), { status: 404 }));
      const res = await GET(buildRequest(makeAuthHeader("ghost-user")));
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "User not found" });
    });

    it("returns 403 when user account is disabled", async () => {
      mockGetMe.mockResolvedValueOnce({ ...mockUser, isActive: false });
      const res = await GET(buildRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Account is disabled" });
    });
  });

  describe("Success", () => {
    it("returns 200 with user data for valid token and active user", async () => {
      mockGetMe.mockResolvedValueOnce(mockUser);
      const res = await GET(buildRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json).toEqual({ success: true, data: expect.objectContaining({ id: "user-123" }) });
    });
  });

  describe("Error handling", () => {
    it("returns 500 when service throws unexpected error", async () => {
      mockGetMe.mockRejectedValueOnce(new Error("DB error"));
      const res = await GET(buildRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(500);
      expect((await res.json())).toEqual({ success: false, error: "Internal server error" });
    });
  });
});
