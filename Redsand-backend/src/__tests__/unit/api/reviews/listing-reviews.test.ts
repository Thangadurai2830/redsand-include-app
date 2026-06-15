/**
 * Unit tests for GET /api/reviews/listing/{listingId}
 */

import { NextRequest } from "next/server";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: { findUnique: jest.fn() },
    review:  { findMany: jest.fn(), count: jest.fn(), aggregate: jest.fn() },
  },
}));

import { GET } from "@/app/api/reviews/listing/[listingId]/route";
import { prisma } from "@/lib/prisma";

const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockReviewFindMany    = prisma.review.findMany as jest.Mock;
const mockReviewCount       = prisma.review.count as jest.Mock;
const mockReviewAggregate   = prisma.review.aggregate as jest.Mock;

const LISTING_ID = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";

const mockReview = {
  id: "review-001",
  rating: 4,
  body: "Great property.",
  createdAt: new Date("2026-04-01T00:00:00.000Z"),
  reviewer: { id: "user-111", name: "Test User", avatar: null },
};

function buildRequest(listingId: string, query = ""): [NextRequest, { params: Promise<{ listingId: string }> }] {
  return [
    new NextRequest(`http://localhost/api/reviews/listing/${listingId}${query}`, { method: "GET" }),
    { params: Promise.resolve({ listingId }) },
  ];
}

describe("GET /api/reviews/listing/{listingId}", () => {
  beforeEach(() => jest.clearAllMocks());

  it("returns 404 when listing does not exist", async () => {
    mockListingFindUnique.mockResolvedValue(null);
    const [req, ctx] = buildRequest(LISTING_ID);
    const res = await GET(req, ctx);
    expect(res.status).toBe(404);
    expect((await res.json()).error).toBe("Listing not found");
  });

  it("returns 200 with paginated reviews", async () => {
    mockListingFindUnique.mockResolvedValue({ id: LISTING_ID });
    mockReviewFindMany.mockResolvedValue([mockReview]);
    mockReviewCount.mockResolvedValue(1);
    mockReviewAggregate.mockResolvedValue({ _avg: { rating: 4 } });

    const [req, ctx] = buildRequest(LISTING_ID);
    const res = await GET(req, ctx);
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.success).toBe(true);
    expect(body.data).toHaveLength(1);
    expect(body.pagination).toEqual({ page: 1, limit: 20, total: 1, totalPages: 1 });
  });

  it("returns averageRating in meta", async () => {
    mockListingFindUnique.mockResolvedValue({ id: LISTING_ID });
    mockReviewFindMany.mockResolvedValue([
      { ...mockReview, rating: 4 },
      { ...mockReview, id: "review-002", rating: 5 },
    ]);
    mockReviewCount.mockResolvedValue(2);
    mockReviewAggregate.mockResolvedValue({ _avg: { rating: 4.5 } });

    const [req, ctx] = buildRequest(LISTING_ID);
    const body = await (await GET(req, ctx)).json();

    expect(body.meta.averageRating).toBe(4.5);
  });

  it("returns null averageRating when no reviews", async () => {
    mockListingFindUnique.mockResolvedValue({ id: LISTING_ID });
    mockReviewFindMany.mockResolvedValue([]);
    mockReviewCount.mockResolvedValue(0);
    mockReviewAggregate.mockResolvedValue({ _avg: { rating: null } });

    const [req, ctx] = buildRequest(LISTING_ID);
    const body = await (await GET(req, ctx)).json();

    expect(body.meta.averageRating).toBeNull();
    expect(body.data).toEqual([]);
  });

  it("applies pagination correctly", async () => {
    mockListingFindUnique.mockResolvedValue({ id: LISTING_ID });
    mockReviewFindMany.mockResolvedValue([]);
    mockReviewCount.mockResolvedValue(0);
    mockReviewAggregate.mockResolvedValue({ _avg: { rating: null } });

    const [req, ctx] = buildRequest(LISTING_ID, "?page=2&limit=5");
    await GET(req, ctx);

    expect(mockReviewFindMany).toHaveBeenCalledWith(
      expect.objectContaining({ skip: 5, take: 5 })
    );
  });

  it("returns 500 on database error", async () => {
    mockListingFindUnique.mockRejectedValue(new Error("DB error"));
    const [req, ctx] = buildRequest(LISTING_ID);
    expect((await GET(req, ctx)).status).toBe(500);
  });
});
