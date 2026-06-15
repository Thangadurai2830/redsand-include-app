/**
 * Unit tests for POST /api/reviews
 */

import { NextRequest } from "next/server";

jest.mock("../../../helpers/jwt", () => {
  const jwt = require("jsonwebtoken");
  return {
    makeAuthHeader: (sub: string, role = "USER") =>
      `Bearer ${jwt.sign({ sub, role, jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`,
  };
});

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: { findUnique: jest.fn() },
    review:  { findFirst: jest.fn(), create: jest.fn() },
  },
}));

import { POST } from "@/app/api/reviews/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockReviewFindFirst   = prisma.review.findFirst as jest.Mock;
const mockReviewCreate      = prisma.review.create as jest.Mock;

const REVIEWER_ID = "reviewer-111";
const OWNER_ID    = "owner-222";
const LISTING_ID  = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";

const reviewerAuth = makeAuthHeader(REVIEWER_ID, "USER");
const ownerAuth    = makeAuthHeader(OWNER_ID, "OWNER");

const activeListing = { id: LISTING_ID, ownerId: OWNER_ID, status: "ACTIVE" };

const createdReview = {
  id: "review-001",
  rating: 4,
  body: "Great property, well maintained.",
  createdAt: new Date(),
  reviewer: { id: REVIEWER_ID, name: "Test Reviewer", avatar: null },
  reviewee: { id: OWNER_ID, name: "Test Owner" },
  listingId: LISTING_ID,
};

function buildRequest(body: unknown, auth?: string): NextRequest {
  return new NextRequest("http://localhost/api/reviews", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(auth ? { authorization: auth } : {}),
    },
    body: JSON.stringify(body),
  });
}

describe("POST /api/reviews", () => {
  beforeEach(() => jest.clearAllMocks());

  describe("Authentication", () => {
    it("returns 401 without auth header", async () => {
      const res = await POST(buildRequest({}));
      expect(res.status).toBe(401);
    });

    it("returns 401 for invalid token", async () => {
      const res = await POST(buildRequest({}, "Bearer bad.token"));
      expect(res.status).toBe(401);
    });
  });

  describe("Validation", () => {
    it("returns 400 for invalid JSON", async () => {
      const req = new NextRequest("http://localhost/api/reviews", {
        method: "POST",
        headers: { authorization: reviewerAuth },
        body: "not-json",
      });
      expect((await POST(req)).status).toBe(400);
    });

    it("returns 422 when listingId is missing", async () => {
      const res = await POST(buildRequest({ rating: 4, body: "Good place to stay." }, reviewerAuth));
      expect(res.status).toBe(422);
      expect((await res.json()).details.listingId).toBeDefined();
    });

    it("returns 422 for invalid UUID", async () => {
      const res = await POST(buildRequest({ listingId: "bad-id", rating: 4, body: "Good place." }, reviewerAuth));
      expect(res.status).toBe(422);
    });

    it("returns 422 when rating is 0 (below min)", async () => {
      const res = await POST(buildRequest({ listingId: LISTING_ID, rating: 0, body: "Bad listing review." }, reviewerAuth));
      expect(res.status).toBe(422);
    });

    it("returns 422 when rating is 6 (above max)", async () => {
      const res = await POST(buildRequest({ listingId: LISTING_ID, rating: 6, body: "Great listing review." }, reviewerAuth));
      expect(res.status).toBe(422);
    });

    it("returns 422 when body is less than 10 characters", async () => {
      const res = await POST(buildRequest({ listingId: LISTING_ID, rating: 4, body: "Short" }, reviewerAuth));
      expect(res.status).toBe(422);
    });
  });

  describe("Business logic", () => {
    it("returns 404 when listing not found", async () => {
      mockListingFindUnique.mockResolvedValue(null);
      const res = await POST(buildRequest({ listingId: LISTING_ID, rating: 4, body: "Great property location." }, reviewerAuth));
      expect(res.status).toBe(404);
      expect((await res.json()).error).toBe("Listing not found");
    });

    it("returns 400 when reviewer is the listing owner", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      const res = await POST(buildRequest({ listingId: LISTING_ID, rating: 4, body: "My own listing review." }, ownerAuth));
      expect(res.status).toBe(400);
      expect((await res.json()).error).toBe("You cannot review your own listing");
    });

    it("returns 409 when user already reviewed this listing", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockReviewFindFirst.mockResolvedValue({ id: "existing-review" });
      const res = await POST(buildRequest({ listingId: LISTING_ID, rating: 4, body: "Duplicate review here." }, reviewerAuth));
      expect(res.status).toBe(409);
      expect((await res.json()).error).toContain("already reviewed");
    });
  });

  describe("Success", () => {
    it("creates review and returns 201", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockReviewFindFirst.mockResolvedValue(null);
      mockReviewCreate.mockResolvedValue(createdReview);

      const res = await POST(buildRequest(
        { listingId: LISTING_ID, rating: 4, body: "Great property, well maintained." },
        reviewerAuth
      ));
      const body = await res.json();

      expect(res.status).toBe(201);
      expect(body.success).toBe(true);
      expect(body.data.id).toBe("review-001");
      expect(body.message).toBe("Review posted successfully");
    });

    it("auto-sets revieweeId from listing ownerId", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockReviewFindFirst.mockResolvedValue(null);
      mockReviewCreate.mockResolvedValue(createdReview);

      await POST(buildRequest({ listingId: LISTING_ID, rating: 5, body: "Excellent property location." }, reviewerAuth));

      expect(mockReviewCreate).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({ revieweeId: OWNER_ID, reviewerId: REVIEWER_ID }),
        })
      );
    });
  });

  describe("Error handling", () => {
    it("returns 500 on database error", async () => {
      mockListingFindUnique.mockRejectedValue(new Error("DB error"));
      const res = await POST(buildRequest({ listingId: LISTING_ID, rating: 4, body: "Good property location area." }, reviewerAuth));
      expect(res.status).toBe(500);
    });
  });
});
