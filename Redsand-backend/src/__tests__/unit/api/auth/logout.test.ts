/**
 * Unit tests for POST /api/auth/logout
 */

import { NextRequest } from "next/server";
import { POST } from "@/app/api/auth/logout/route";
import { makeAuthHeader } from "../../../helpers/jwt";

jest.mock("@/modules/auth/service", () => ({
  logout: jest.fn().mockResolvedValue(undefined),
}));

jest.mock("@/lib/redis", () => ({
  isTokenBlocked: jest.fn().mockResolvedValue(false),
  blockToken: jest.fn().mockResolvedValue(undefined),
  revokeAllUserTokens: jest.fn().mockResolvedValue(undefined),
}));

function buildRequest(authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/auth/logout", {
    method: "POST",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

describe("POST /api/auth/logout", () => {
  describe("Authentication", () => {
    it("returns 401 when Authorization header is missing", async () => {
      const res = await POST(buildRequest());
      expect(res.status).toBe(401);
    });

    it("returns 401 when Authorization header does not start with Bearer", async () => {
      const res = await POST(buildRequest("Token abc123"));
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
    });

    it("returns 401 when JWT is malformed", async () => {
      const res = await POST(buildRequest("Bearer not.a.jwt"));
      expect(res.status).toBe(401);
    });
  });

  describe("Success", () => {
    it("returns 200 with logged out message for valid token", async () => {
      const res = await POST(buildRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json).toEqual({ success: true, message: "Logged out successfully" });
    });
  });
});
