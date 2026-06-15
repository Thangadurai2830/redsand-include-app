/**
 * Unit tests for POST /api/auth/refresh
 */

import { NextRequest } from "next/server";
import { POST } from "@/app/api/auth/refresh/route";

jest.mock("@/modules/auth/service", () => ({
  refreshTokens: jest.fn(),
}));

import { refreshTokens } from "@/modules/auth/service";
const mockRefreshTokens = refreshTokens as jest.Mock;

function buildRequest(body: unknown): NextRequest {
  return new NextRequest("http://localhost/api/auth/refresh", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
}

describe("POST /api/auth/refresh", () => {
  describe("Validation", () => {
    it("returns 422 when refreshToken is missing", async () => {
      const res = await POST(buildRequest({}));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.error).toBe("Validation failed");
    });

    it("returns 422 when refreshToken is empty string", async () => {
      const res = await POST(buildRequest({ refreshToken: "" }));
      expect(res.status).toBe(422);
    });
  });

  describe("Token failures", () => {
    it("returns 401 when refresh token is invalid", async () => {
      mockRefreshTokens.mockRejectedValueOnce(Object.assign(new Error("Invalid refresh token"), { status: 401 }));
      const res = await POST(buildRequest({ refreshToken: "not.a.valid.token" }));
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Invalid refresh token" });
    });

    it("returns 401 when refresh token is revoked", async () => {
      mockRefreshTokens.mockRejectedValueOnce(Object.assign(new Error("Refresh token revoked or expired"), { status: 401 }));
      const res = await POST(buildRequest({ refreshToken: "some-token" }));
      expect(res.status).toBe(401);
    });
  });

  describe("Success", () => {
    it("returns new accessToken and refreshToken for valid token", async () => {
      mockRefreshTokens.mockResolvedValueOnce({
        accessToken: "new-access-token",
        refreshToken: "new-refresh-token",
      });

      const res = await POST(buildRequest({ refreshToken: "valid-refresh-token" }));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.accessToken).toBeDefined();
      expect(json.refreshToken).toBeDefined();
    });
  });

  describe("Error handling", () => {
    it("returns 500 when service throws unexpected error", async () => {
      mockRefreshTokens.mockRejectedValueOnce(new Error("DB error"));
      const res = await POST(buildRequest({ refreshToken: "some-token" }));
      expect(res.status).toBe(500);
      expect((await res.json())).toEqual({ success: false, error: "Internal server error" });
    });
  });
});
