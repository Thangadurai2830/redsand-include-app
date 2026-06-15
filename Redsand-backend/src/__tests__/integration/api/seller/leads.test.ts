import { GET } from "@/app/api/seller/leads/route";
import { NextRequest } from "next/server";
import { prisma } from "@/lib/prisma";
import { makeAuthHeader } from "../../../helpers/jwt";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: { findMany: jest.fn() },
    lead: { findMany: jest.fn() },
  },
}));

const mockListingFindMany = prisma.listing.findMany as jest.Mock;
const mockLeadFindMany = prisma.lead.findMany as jest.Mock;

describe("Leads API (integration)", () => {
  it("should fail without auth", async () => {
    const req = new NextRequest("http://localhost/api/seller/leads");
    const res = await GET(req);
    expect(res.status).toBe(401);
  });

  it("should return leads", async () => {
    mockListingFindMany.mockResolvedValueOnce([{ id: "listing-1" }]);
    mockLeadFindMany.mockResolvedValueOnce([{ id: "lead-1", listingId: "listing-1" }]);

    const req = new NextRequest("http://localhost/api/seller/leads", {
      headers: { authorization: makeAuthHeader("seller-123") },
    });

    const res = await GET(req);
    const json = await res.json();

    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
    expect(Array.isArray(json.data)).toBe(true);
  });
});