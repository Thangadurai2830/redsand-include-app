/// <reference types="jest" />
import { GET } from "@/app/api/seller/analytics/route";
import { NextRequest } from "next/server";
import { makeAuthHeader } from "../../../helpers/jwt";

jest.mock("@/modules/seller/service", () => ({
  getSellerAnalytics: jest.fn(),
}));

import { getSellerAnalytics } from "@/modules/seller/service";

const mockGetSellerAnalytics = getSellerAnalytics as jest.Mock;

const SELLER_ID = "seller-123";

const mockAnalytics = {
  listings: {
    total: 5,
    byStatus: { ACTIVE: 3, PENDING: 2 },
    byPurpose: { RENT: 3, SALE: 2 },
  },
  totalViews: 100,
  totalSaved: 8,
  leads: {
    total: 10,
    recentCount: 2,
    byStatus: { OPEN: 7, NEGOTIATION: 2, CLOSED: 1 },
    byScore: { HOT: 3, WARM: 5, COLD: 2 },
  },
  activeBoosts: 1,
  totalMedia: 12,
  topListings: [],
  recentLeads: [],
};

describe("Seller Analytics API (integration)", () => {
  it("should fail without auth", async () => {
    const req = new NextRequest("http://localhost/api/seller/analytics");
    const res = await GET(req);
    expect(res.status).toBe(401);
  });

  it("should fail with invalid token", async () => {
    const req = new NextRequest("http://localhost/api/seller/analytics", {
      headers: { authorization: "Bearer invalid-token" },
    });
    const res = await GET(req);
    expect(res.status).toBe(401);
  });

  it("should return flat analytics shape for authenticated seller", async () => {
    mockGetSellerAnalytics.mockResolvedValueOnce(mockAnalytics);

    const req = new NextRequest("http://localhost/api/seller/analytics", {
      headers: { authorization: makeAuthHeader(SELLER_ID) },
    });

    const res = await GET(req);
    const json = await res.json();

    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
    expect(json.data.total_listings).toBe(5);
    expect(json.data.total_views).toBe(100);
    expect(json.data.total_leads).toBe(10);
    expect(json.data.recent_leads).toBe(2);
    expect(json.data.total_saved).toBe(8);
    expect(json.data.featured_listings).toBe(1);
    expect(json.data.status_breakdown).toEqual({ ACTIVE: 3, PENDING: 2 });
    expect(json.data.listings_by_purpose).toEqual({ RENT: 3, SALE: 2 });
    expect(json.data.leads_by_status).toEqual({ OPEN: 7, NEGOTIATION: 2, CLOSED: 1 });
    expect(json.data.top_listings).toEqual([]);
    expect(json.data.recent_activity).toEqual([]);
  });

  it("should return 500 on service error", async () => {
    mockGetSellerAnalytics.mockRejectedValueOnce(new Error("db error"));

    const req = new NextRequest("http://localhost/api/seller/analytics", {
      headers: { authorization: makeAuthHeader(SELLER_ID) },
    });

    const res = await GET(req);
    expect(res.status).toBe(500);
  });
});
