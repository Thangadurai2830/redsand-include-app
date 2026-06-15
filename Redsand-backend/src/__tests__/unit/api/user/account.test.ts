/**
 * Unit tests for DELETE /api/user/account
 */

import { NextRequest } from "next/server";
import { DELETE } from "@/app/api/user/account/route";
import { makeAuthHeader } from "../../../helpers/jwt";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: {
      update: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockUpdate = prisma.user.update as jest.Mock;

function buildRequest(authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/user/account", {
    method: "DELETE",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

describe("DELETE /api/user/account", () => {
  describe("Authentication", () => {
    it("returns 401 when Authorization header is missing", async () => {
      const res = await DELETE(buildRequest());
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Authorization token required" });
    });

    it("returns 401 when Authorization header does not start with Bearer", async () => {
      const res = await DELETE(buildRequest("Token abc123"));
      expect(res.status).toBe(401);
    });

    it("returns 401 when JWT is signed with wrong secret", async () => {
      const res = await DELETE(buildRequest(makeAuthHeader("user-123", "wrong-secret")));
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Invalid or expired token" });
    });

    it("returns 401 when JWT is malformed", async () => {
      const res = await DELETE(buildRequest("Bearer not.a.jwt"));
      expect(res.status).toBe(401);
    });
  });

  describe("Success", () => {
    it("returns 200 with account deleted message", async () => {
      mockUpdate.mockResolvedValueOnce({});
      const res = await DELETE(buildRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json).toEqual({ success: true, message: "Account deleted" });
    });

    it("soft deletes by setting isActive to false", async () => {
      mockUpdate.mockResolvedValueOnce({});
      await DELETE(buildRequest(makeAuthHeader("user-123")));
      expect(mockUpdate).toHaveBeenCalledWith({
        where: { id: "user-123" },
        data: { isActive: false },
      });
    });

    it("uses correct userId from JWT sub claim", async () => {
      mockUpdate.mockResolvedValueOnce({});
      await DELETE(buildRequest(makeAuthHeader("user-456")));
      expect(mockUpdate).toHaveBeenCalledWith(
        expect.objectContaining({ where: { id: "user-456" } })
      );
    });
  });

  describe("Error handling", () => {
    it("returns 500 when prisma throws", async () => {
      mockUpdate.mockRejectedValueOnce(new Error("DB error"));
      const res = await DELETE(buildRequest(makeAuthHeader("user-123")));
      expect(res.status).toBe(500);
      expect((await res.json())).toEqual({ success: false, error: "Internal server error" });
    });
  });
});
