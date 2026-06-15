import { GET } from "@/app/api/seller/route";
import { NextRequest } from "next/server";
import { prisma } from "@/lib/prisma";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: {
      findUnique: jest.fn(),
    },
  },
}));

describe("GET /api/seller", () => {
  beforeAll(() => {
    process.env.JWT_SECRET = "test-secret";
  });

  it("should return seller profile", async () => {
    (prisma.user.findUnique as jest.Mock).mockResolvedValue({
      id: "seller-123",
      role: "SELLER",
    });

    const req = new NextRequest("http://localhost/api/seller", {
      headers: {
        authorization: makeAuthHeader("seller-123"),
      },
    });

    const res = await GET(req);
    const json = await res.json();

    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
  });

  it("should return 401 without token", async () => {
    const req = new NextRequest("http://localhost/api/seller");

    const res = await GET(req);
    expect(res.status).toBe(401);
  });
});