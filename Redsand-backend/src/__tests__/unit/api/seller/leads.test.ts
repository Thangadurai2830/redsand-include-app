import { GET } from "@/app/api/seller/leads/route";
import { NextRequest } from "next/server";
import { prisma } from "@/lib/prisma";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: { findMany: jest.fn() },
    lead: { findMany: jest.fn() },
  },
}));

describe("GET /api/seller/leads", () => {
  beforeAll(() => {
    process.env.JWT_SECRET = "test-secret";
  });

  it("should return leads", async () => {
    (prisma.listing.findMany as jest.Mock).mockResolvedValue([{ id: "1" }]);
    (prisma.lead.findMany as jest.Mock).mockResolvedValue([]);

    const req = new NextRequest("http://localhost/api/seller/leads", {
      headers: {
        authorization: makeAuthHeader("seller-123"),
      },
    });

    const res = await GET(req);

    expect(res.status).toBe(200);
  });
});