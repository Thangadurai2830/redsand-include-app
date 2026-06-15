/**
 * Unit tests for POST /api/auth/register
 */

import { NextRequest } from "next/server";
import { POST } from "@/app/api/auth/register/route";
import { mockUser } from "../../../helpers/mockUser";

jest.mock("@/modules/auth/service", () => ({
  register: jest.fn(),
}));

import { register } from "@/modules/auth/service";
const mockRegister = register as jest.Mock;

function buildRequest(body: unknown): NextRequest {
  return new NextRequest("http://localhost/api/auth/register", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
}

const validBody = {
  name: "Test User",
  email: "test@example.com",
  phone: "+911234567890",
  password: "password123",
};

describe("POST /api/auth/register", () => {
  describe("Validation", () => {
    it("returns 422 when name is too short", async () => {
      const res = await POST(buildRequest({ ...validBody, name: "A" }));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Validation failed");
      expect(json.details).toHaveProperty("name");
    });

    it("returns 422 when email is invalid", async () => {
      const res = await POST(buildRequest({ ...validBody, email: "not-an-email" }));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.details).toHaveProperty("email");
    });

    it("returns 422 when phone is too short", async () => {
      const res = await POST(buildRequest({ ...validBody, phone: "123" }));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.details).toHaveProperty("phone");
    });

    it("returns 422 when password is too short", async () => {
      const res = await POST(buildRequest({ ...validBody, password: "short" }));
      expect(res.status).toBe(422);
      const json = await res.json();
      expect(json.details).toHaveProperty("password");
    });

    it("returns 422 when required fields are missing", async () => {
      const res = await POST(buildRequest({}));
      expect(res.status).toBe(422);
    });
  });

  describe("Conflict", () => {
    it("returns 409 when email already exists", async () => {
      mockRegister.mockRejectedValueOnce(Object.assign(new Error("email already in use"), { status: 409 }));
      const res = await POST(buildRequest(validBody));
      expect(res.status).toBe(409);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toContain("email");
    });

    it("returns 409 when phone already exists", async () => {
      mockRegister.mockRejectedValueOnce(Object.assign(new Error("phone already in use"), { status: 409 }));
      const res = await POST(buildRequest(validBody));
      expect(res.status).toBe(409);
      const json = await res.json();
      expect(json.error).toContain("phone");
    });
  });

  describe("Success", () => {
    it("returns 201 with user and tokens on valid registration", async () => {
      mockRegister.mockResolvedValueOnce({
        user: mockUser,
        accessToken: "access-token",
        refreshToken: "refresh-token",
      });

      const res = await POST(buildRequest(validBody));
      expect(res.status).toBe(201);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toBeDefined();
      expect(json.accessToken).toBeDefined();
      expect(json.refreshToken).toBeDefined();
      expect(json.message).toBe("User registered successfully");
    });

    it("uses default role USER when role not provided", async () => {
      mockRegister.mockResolvedValueOnce({
        user: mockUser,
        accessToken: "access-token",
        refreshToken: "refresh-token",
      });

      await POST(buildRequest(validBody));

      expect(mockRegister).toHaveBeenCalledWith(
        expect.objectContaining({ role: "USER" })
      );
    });

    it("accepts a custom role", async () => {
      mockRegister.mockResolvedValueOnce({
        user: { ...mockUser, role: "OWNER" },
        accessToken: "access-token",
        refreshToken: "refresh-token",
      });

      const res = await POST(buildRequest({ ...validBody, role: "OWNER" }));
      expect(res.status).toBe(201);
    });
  });

  describe("Error handling", () => {
    it("returns 500 when service throws unexpected error", async () => {
      mockRegister.mockRejectedValueOnce(new Error("DB error"));
      const res = await POST(buildRequest(validBody));
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json).toEqual({ success: false, error: "Internal server error" });
    });
  });
});
