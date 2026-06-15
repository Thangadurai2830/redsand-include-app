/**
 * Unit tests for GET /api/owner
 */

import { NextRequest } from "next/server";
import { GET } from "@/app/api/owner/route";
import { mockOwner } from "../../../helpers/mockOwner";
import { makeAuthHeader } from "../../../helpers/jwt";

jest.mock("../../../helpers/jwt", () => {
  const jwt = require("jsonwebtoken");
  return {
    makeAuthHeader: (sub: string, role = "USER") =>
      `Bearer ${jwt.sign({ sub, role, jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`,
    TEST_JWT_SECRET: "test-secret",
  };
});

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: {
      findUnique: jest.fn(),
    },
  },
}));

import { prisma } from "@/lib/prisma";
const mockFindUnique = prisma.user.findUnique as jest.Mock;

function buildRequest(authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/owner", {
    method: "GET",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

describe("GET /api/owner", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("Authentication", () => {
    it("returns 401 when no authorization header", async () => {
      const res = await GET(buildRequest());
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Authorization token required");
    });

    it("returns 401 when invalid token", async () => {
      const res = await GET(buildRequest("Bearer invalid"));
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid or expired token");
    });

    it("returns 403 when user is not owner or admin", async () => {
      const res = await GET(buildRequest(makeAuthHeader("user-123", "USER")));
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: only owners can access this resource");
    });
  });

  describe("Success Cases", () => {
    it("returns owner profile for authenticated owner", async () => {
      const ownerProfile = {
        ...mockOwner,
        _count: { listings: 5 },
      };
      mockFindUnique.mockResolvedValue(ownerProfile);

      const res = await GET(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toEqual(JSON.parse(JSON.stringify(ownerProfile)));

      expect(mockFindUnique).toHaveBeenCalledWith({
        where: { id: mockOwner.id },
        select: expect.any(Object),
      });
    });
  });

  describe("Error Cases", () => {
    it("returns 404 when user not found", async () => {
      mockFindUnique.mockResolvedValue(null);

      const res = await GET(buildRequest(makeAuthHeader("nonexistent-user", "OWNER")));
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("User not found");
    });

    it("returns 403 when account is disabled", async () => {
      const disabledOwner = { ...mockOwner, isActive: false };
      mockFindUnique.mockResolvedValue(disabledOwner);

      const res = await GET(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Account is disabled");
    });
  });

  describe("Error Handling", () => {
    it("returns 500 on database error", async () => {
      mockFindUnique.mockRejectedValue(new Error("Database error"));

      const res = await GET(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")));
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });
  });
});
