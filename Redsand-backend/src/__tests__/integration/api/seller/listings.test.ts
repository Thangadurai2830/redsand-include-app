import { GET } from "@/app/api/seller/listings/route";
import { NextRequest } from "next/server";
import { prisma } from "@/lib/prisma";
import { makeAuthHeader } from "../../../helpers/jwt";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: { findMany: jest.fn() },
  },
}));

const mockFindMany = prisma.listing.findMany as jest.Mock;

describe("Listings API (integration)", () => {
  it("should fail without auth", async () => {
    const req = new NextRequest("http://localhost/api/seller/listings");
    const res = await GET(req);
    expect(res.status).toBe(401);
  });

  it("should return listings", async () => {
    mockFindMany.mockResolvedValueOnce([{ id: "listing-1", ownerId: "seller-123" }]);

    const req = new NextRequest("http://localhost/api/seller/listings", {
      headers: { authorization: makeAuthHeader("seller-123") },
    });

    const res = await GET(req);
    const json = await res.json();

    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
    expect(Array.isArray(json.data)).toBe(true);
  });
});