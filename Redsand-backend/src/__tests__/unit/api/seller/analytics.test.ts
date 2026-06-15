/// <reference types="jest" />
import { GET } from "@/app/api/seller/analytics/route";
import { NextRequest } from "next/server";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";

jest.mock("@/modules/seller/service", () => ({
  getSellerAnalytics: jest.fn(),
}));

import { getSellerAnalytics } from "@/modules/seller/service";

const mockGetSellerAnalytics = getSellerAnalytics as jest.Mock;

const SELLER_ID = "seller-123";

const mockAnalytics = {
  listings: {
    total: 4,
    byStatus: { ACTIVE: 2, PENDING: 1, SOLD: 1 },
    byPurpose: { SALE: 3, RENT: 1 },
  },
  totalViews: 50,
  totalSaved: 3,
  leads: {
    total: 6,
    recentCount: 1,
    byStatus: { OPEN: 4, NEGOTIATION: 1, CLOSED: 1 },
    byScore: { HOT: 2, WARM: 3, COLD: 1 },
  },
  activeBoosts: 0,
  totalMedia: 8,
  topListings: [],
  recentLeads: [],
};

describe("GET /api/seller/analytics", () => {
  it("should return 401 without token", async () => {
    const req = new NextRequest("http://localhost/api/seller/analytics");
    const res = await GET(req);
    expect(res.status).toBe(401);
  });

  it("should return analytics with flat shape matching Flutter model", async () => {
    mockGetSellerAnalytics.mockResolvedValueOnce(mockAnalytics);

    const req = new NextRequest("http://localhost/api/seller/analytics", {
      headers: { authorization: makeAuthHeader(SELLER_ID) },
    });
    const res = await GET(req);
    const json = await res.json();

    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
    expect(json.data.total_listings).toBe(4);
    expect(json.data.total_views).toBe(50);
    expect(json.data.total_leads).toBe(6);
    expect(json.data.recent_leads).toBe(1);
    expect(json.data.total_saved).toBe(3);
    expect(json.data.featured_listings).toBe(0);
    expect(json.data.lead_conversion_rate).toBeCloseTo(1 / 6);
    expect(json.data.status_breakdown).toEqual({ ACTIVE: 2, PENDING: 1, SOLD: 1 });
    expect(json.data.listings_by_purpose).toEqual({ SALE: 3, RENT: 1 });
    expect(json.data.leads_by_status).toEqual({ OPEN: 4, NEGOTIATION: 1, CLOSED: 1 });
  });

  it("should return 0 conversion rate when no leads", async () => {
    mockGetSellerAnalytics.mockResolvedValueOnce({
      ...mockAnalytics,
      leads: { ...mockAnalytics.leads, total: 0, byStatus: {} },
    });

    const req = new NextRequest("http://localhost/api/seller/analytics", {
      headers: { authorization: makeAuthHeader(SELLER_ID) },
    });
    const res = await GET(req);
    const json = await res.json();

    expect(res.status).toBe(200);
    expect(json.data.lead_conversion_rate).toBe(0);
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
