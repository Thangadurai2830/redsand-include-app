import { GET } from "@/app/api/seller/listings/route";
import { NextRequest } from "next/server";
import { prisma } from "@/lib/prisma";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: {
      findMany: jest.fn(),
    },
  },
}));

describe("GET /api/seller/listings", () => {
  beforeAll(() => {
    process.env.JWT_SECRET = "test-secret";
  });

  it("should return listings", async () => {
    (prisma.listing.findMany as jest.Mock).mockResolvedValue([]);

    const req = new NextRequest("http://localhost/api/seller/listings", {
      headers: {
        authorization: makeAuthHeader("seller-123"),
      },
    });

    const res = await GET(req);

    expect(res.status).toBe(200);
  });

  it("should return 401 if no token", async () => {
    const req = new NextRequest("http://localhost/api/seller/listings");

    const res = await GET(req);

    expect(res.status).toBe(401);
  });
});