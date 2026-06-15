/**
 * Unit tests for POST /api/auth/google
 */

import { NextRequest } from "next/server";
import { POST } from "@/app/api/auth/google/route";
import { mockUser } from "../../../helpers/mockUser";

jest.mock("@/modules/auth/service", () => ({
  googleAuth: jest.fn(),
}));

jest.mock("@/lib/firebase", () => ({
  admin: {
    auth: jest.fn().mockReturnValue({
      verifyIdToken: jest.fn(),
    }),
  },
}));

import { googleAuth } from "@/modules/auth/service";
import { admin } from "@/lib/firebase";
const mockGoogleAuth = googleAuth as jest.Mock;
const mockVerifyIdToken = admin.auth().verifyIdToken as jest.Mock;

const decodedToken = {
  uid: "google-uid-123",
  email: "google@example.com",
  name: "Google User",
  picture: "https://example.com/photo.jpg",
};

function buildRequest(body: unknown): NextRequest {
  return new NextRequest("http://localhost/api/auth/google", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
}

describe("POST /api/auth/google", () => {
  describe("Validation", () => {
    it("returns 422 when idToken is missing", async () => {
      const res = await POST(buildRequest({}));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.error).toBe("Validation failed");
      expect(json.details).toHaveProperty("idToken");
    });

    it("returns 422 when idToken is empty string", async () => {
      const res = await POST(buildRequest({ idToken: "" }));
      expect(res.status).toBe(422);
    });
  });

  describe("Token failures", () => {
    it("returns 401 when Google ID token is invalid", async () => {
      mockVerifyIdToken.mockRejectedValueOnce(new Error("Invalid token"));
      const res = await POST(buildRequest({ idToken: "invalid-token" }));
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Invalid or expired Google ID token" });
    });

    it("returns 400 when Google account has no email", async () => {
      mockVerifyIdToken.mockResolvedValueOnce({ uid: "uid-123", email: undefined, name: "No Email User" });
      const res = await POST(buildRequest({ idToken: "valid-token" }));
      expect(res.status).toBe(400);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Google account has no email address" });
    });
  });

  describe("Success", () => {
    it("returns 200 with tokens for successful google auth", async () => {
      mockVerifyIdToken.mockResolvedValueOnce(decodedToken);
      mockGoogleAuth.mockResolvedValueOnce({
        user: mockUser,
        accessToken: "access-token",
        refreshToken: "refresh-token",
      });

      const res = await POST(buildRequest({ idToken: "valid-token" }));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.accessToken).toBeDefined();
      expect(json.refreshToken).toBeDefined();
      expect(json.message).toBe("Authenticated successfully");
    });

    it("returns 403 when account is disabled", async () => {
      mockVerifyIdToken.mockResolvedValueOnce(decodedToken);
      mockGoogleAuth.mockRejectedValueOnce(Object.assign(new Error("Account is disabled"), { status: 403 }));

      const res = await POST(buildRequest({ idToken: "valid-token" }));
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Account is disabled" });
    });
  });

  describe("Error handling", () => {
    it("returns 500 when service throws unexpected error", async () => {
      mockVerifyIdToken.mockResolvedValueOnce(decodedToken);
      mockGoogleAuth.mockRejectedValueOnce(new Error("DB error"));
      const res = await POST(buildRequest({ idToken: "valid-token" }));
      expect(res.status).toBe(500);
      expect((await res.json())).toEqual({ success: false, error: "Internal server error" });
    });
  });
});
