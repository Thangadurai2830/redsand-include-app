/**
 * Integration tests for Auth API routes.
 *
 * Exercises the full pipeline (validation → business logic → response).
 * Only Prisma and external services are stubbed.
 */

import { NextRequest } from "next/server";
import jwt from "jsonwebtoken";
import { POST as register } from "@/app/api/auth/register/route";
import { POST as login } from "@/app/api/auth/login/route";
import { POST as logout } from "@/app/api/auth/logout/route";
import { POST as refresh } from "@/app/api/auth/refresh/route";
import { GET as me } from "@/app/api/auth/me/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { mockUser } from "../../../helpers/mockUser";

jest.mock("@/lib/prisma", () => {
  const prismaMock = {
    user: {
      findFirst: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
    },
    company: {
      create: jest.fn(),
    },
    otpCode: {
      findFirst: jest.fn(),
      deleteMany: jest.fn(),
      create: jest.fn(),
    },
    $transaction: jest.fn(),
  };
  prismaMock.$transaction.mockImplementation((cb: (tx: typeof prismaMock) => unknown) => cb(prismaMock));
  return { prisma: prismaMock };
});

jest.mock("bcryptjs", () => ({
  hash: jest.fn().mockResolvedValue("hashed-password"),
  compare: jest.fn(),
}));

import { prisma } from "@/lib/prisma";
import bcrypt from "bcryptjs";
const mockUserFindFirst = prisma.user.findFirst as jest.Mock;
const mockUserFindUnique = prisma.user.findUnique as jest.Mock;
const mockUserCreate = prisma.user.create as jest.Mock;
const mockBcryptCompare = bcrypt.compare as jest.Mock;

const userWithHash = { ...mockUser, passwordHash: "hashed-password" };

function post(url: string, body: unknown, authHeader?: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    body: JSON.stringify(body),
  });
}

function get(url: string, authHeader?: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method: "GET",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

describe("Auth API Integration", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("Register → Login flow", () => {
    it("registers a user then logs them in", async () => {
      // Step 1: Register — no findFirst call; register catches P2002 on duplicate
      mockUserCreate.mockResolvedValueOnce(mockUser);

      const regRes = await register(post("/api/auth/register", {
        name: "Test User",
        email: "test@example.com",
        phone: "+911234567890",
        password: "password123",
      }));

      expect(regRes.status).toBe(201);
      const regBody = await regRes.json();
      expect(regBody.success).toBe(true);
      expect(regBody.accessToken).toBeDefined();

      // Step 2: Login with same credentials
      mockUserFindFirst.mockResolvedValueOnce(userWithHash);
      mockBcryptCompare.mockResolvedValueOnce(true);

      const loginRes = await login(post("/api/auth/login", {
        email: "test@example.com",
        password: "password123",
      }));

      expect(loginRes.status).toBe(200);
      const loginBody = await loginRes.json();
      expect(loginBody.success).toBe(true);
      expect(loginBody.accessToken).toBeDefined();
    });
  });

  describe("Login → Logout flow", () => {
    it("logs in and then successfully logs out with the token", async () => {
      // Step 1: Login
      mockUserFindFirst.mockResolvedValueOnce(userWithHash);
      mockBcryptCompare.mockResolvedValueOnce(true);

      const loginRes = await login(post("/api/auth/login", {
        email: "test@example.com",
        password: "password123",
      }));

      const { accessToken } = await loginRes.json();

      // Step 2: Logout using that token
      const logoutRes = await logout(post("/api/auth/logout", {}, `Bearer ${accessToken}`));
      expect(logoutRes.status).toBe(200);
      const logoutBody = await logoutRes.json();
      expect(logoutBody).toEqual({ success: true, message: "Logged out successfully" });
    });
  });

  describe("Token refresh flow", () => {
    it("issues new tokens from a valid refresh token", async () => {
      const refreshToken = jwt.sign({ sub: "user-123", role: "USER", jti: require("uuid").v4() }, "test-refresh-secret", { expiresIn: "7d" });
      mockUserFindUnique.mockResolvedValue({ id: "user-123", role: "USER", isActive: true });

      const res = await refresh(post("/api/auth/refresh", { refreshToken }));
      mockUserFindUnique.mockReset();
      expect(res.status).toBe(200);
      const body = await res.json();
      expect(body.success).toBe(true);
      expect(body.accessToken).toBeDefined();
      expect(body.refreshToken).toBeDefined();
    });

    it("rejects expired or invalid refresh token", async () => {
      const res = await refresh(post("/api/auth/refresh", { refreshToken: "invalid.token.here" }));
      expect(res.status).toBe(401);
    });
  });

  describe("GET /auth/me flow", () => {
    it("returns current user for valid token", async () => {
      mockUserFindUnique.mockResolvedValueOnce(mockUser);
      const res = await me(get("/api/auth/me", makeAuthHeader("user-123")));
      expect(res.status).toBe(200);
      const body = await res.json();
      expect(body.success).toBe(true);
      expect(body.data.id).toBe("user-123");
    });

    it("returns 403 for disabled user", async () => {
      mockUserFindUnique.mockResolvedValue({ ...mockUser, isActive: false });
      const res = await me(get("/api/auth/me", makeAuthHeader("user-123")));
      mockUserFindUnique.mockReset();
      expect(res.status).toBe(403);
    });

    it("returns 401 with no token", async () => {
      const res = await me(get("/api/auth/me"));
      expect(res.status).toBe(401);
    });
  });

  describe("Authentication boundary — all routes", () => {
    it("register does not require auth", async () => {
      mockUserCreate.mockResolvedValueOnce(mockUser);

      const res = await register(post("/api/auth/register", {
        name: "No Auth",
        email: "noauth@example.com",
        phone: "+910000000001",
        password: "password123",
      }));
      expect(res.status).toBe(201);
    });

    it("logout rejects request with no token", async () => {
      const res = await logout(post("/api/auth/logout", {}));
      expect(res.status).toBe(401);
    });

    it("me rejects request with bad token", async () => {
      const res = await me(get("/api/auth/me", "Bearer garbage.token.here"));
      expect(res.status).toBe(401);
    });
  });

  describe("Validation boundary", () => {
    it("register rejects short password", async () => {
      const res = await register(post("/api/auth/register", {
        name: "Test",
        email: "test@example.com",
        phone: "+911234567890",
        password: "short",
      }));
      expect(res.status).toBe(422);
    });

    it("login rejects missing credentials", async () => {
      const res = await login(post("/api/auth/login", {}));
      expect(res.status).toBe(422);
    });

    it("login rejects wrong password", async () => {
      mockUserFindFirst.mockResolvedValueOnce(userWithHash);
      mockBcryptCompare.mockResolvedValueOnce(false);

      const res = await login(post("/api/auth/login", {
        email: "test@example.com",
        password: "wrongpassword",
      }));
      expect(res.status).toBe(401);
    });
  });
});
