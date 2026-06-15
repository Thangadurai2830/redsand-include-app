/**
 * Unit tests for POST /api/auth/login
 */

import { NextRequest } from "next/server";
import { POST } from "@/app/api/auth/login/route";
import { mockUser } from "../../../helpers/mockUser";

jest.mock("@/modules/auth/service", () => ({
  login: jest.fn(),
}));

import { login } from "@/modules/auth/service";
const mockLogin = login as jest.Mock;

function buildRequest(body: unknown): NextRequest {
  return new NextRequest("http://localhost/api/auth/login", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
}

describe("POST /api/auth/login", () => {
  describe("Validation", () => {
    it("returns 422 when neither email nor phone provided", async () => {
      const res = await POST(buildRequest({ password: "password123" }));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Validation failed");
    });

    it("returns 422 when password is empty", async () => {
      const res = await POST(buildRequest({ email: "test@example.com", password: "" }));
      expect(res.status).toBe(422);
    });

    it("returns 422 when email is invalid format", async () => {
      const res = await POST(buildRequest({ email: "not-email", password: "password123" }));
      expect(res.status).toBe(422);
    });
  });

  describe("Authentication failures", () => {
    it("returns 401 when user not found", async () => {
      mockLogin.mockRejectedValueOnce(Object.assign(new Error("Invalid credentials"), { status: 401 }));
      const res = await POST(buildRequest({ email: "ghost@example.com", password: "pass1234" }));
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Invalid credentials" });
    });

    it("returns 403 when account is disabled", async () => {
      mockLogin.mockRejectedValueOnce(Object.assign(new Error("Account is disabled"), { status: 403 }));
      const res = await POST(buildRequest({ email: "test@example.com", password: "password123" }));
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Account is disabled" });
    });

    it("returns 401 when password does not match", async () => {
      mockLogin.mockRejectedValueOnce(Object.assign(new Error("Invalid credentials"), { status: 401 }));
      const res = await POST(buildRequest({ email: "test@example.com", password: "wrongpass" }));
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Invalid credentials" });
    });
  });

  describe("Success", () => {
    it("returns 200 with user and tokens when credentials valid", async () => {
      mockLogin.mockResolvedValueOnce({
        user: mockUser,
        accessToken: "access-token",
        refreshToken: "refresh-token",
      });

      const res = await POST(buildRequest({ email: "test@example.com", password: "password123" }));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.accessToken).toBeDefined();
      expect(json.refreshToken).toBeDefined();
      expect(json.message).toBe("Login successful");
    });

    it("does not include passwordHash in response", async () => {
      mockLogin.mockResolvedValueOnce({
        user: mockUser,
        accessToken: "access-token",
        refreshToken: "refresh-token",
      });

      const res = await POST(buildRequest({ email: "test@example.com", password: "password123" }));
      const json = await res.json();
      expect(json.data).not.toHaveProperty("passwordHash");
    });

    it("can login with phone instead of email", async () => {
      mockLogin.mockResolvedValueOnce({
        user: mockUser,
        accessToken: "access-token",
        refreshToken: "refresh-token",
      });

      const res = await POST(buildRequest({ phone: "+911234567890", password: "password123" }));
      expect(res.status).toBe(200);
    });
  });

  describe("Error handling", () => {
    it("returns 500 when service throws unexpected error", async () => {
      mockLogin.mockRejectedValueOnce(new Error("DB error"));
      const res = await POST(buildRequest({ email: "test@example.com", password: "pass1234" }));
      expect(res.status).toBe(500);
      expect((await res.json())).toEqual({ success: false, error: "Internal server error" });
    });
  });
});
