/**
 * Integration tests for Reviews API:
 *   POST   /api/reviews                        — post a review
 *   GET    /api/reviews/listing/{listingId}    — get reviews for a listing
 *   PUT    /api/reviews/{id}                   — update a review
 *   DELETE /api/reviews/{id}                   — delete a review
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
    review:  { findUnique: jest.fn(), findFirst: jest.fn(), findMany: jest.fn(), count: jest.fn(), aggregate: jest.fn(), create: jest.fn(), update: jest.fn(), delete: jest.fn() },
  },
}));

import { POST   as postReview }    from "@/app/api/reviews/route";
import { GET    as listingReviews } from "@/app/api/reviews/listing/[listingId]/route";
import { PUT    as updateReview,
         DELETE as deleteReview }  from "@/app/api/reviews/[id]/route";
import { makeAuthHeader }           from "../../../helpers/jwt";
import { prisma }                   from "@/lib/prisma";

const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockReviewFindUnique  = prisma.review.findUnique as jest.Mock;
const mockReviewFindFirst   = prisma.review.findFirst as jest.Mock;
const mockReviewFindMany    = prisma.review.findMany as jest.Mock;
const mockReviewCount       = prisma.review.count as jest.Mock;
const mockReviewCreate      = prisma.review.create as jest.Mock;
const mockReviewUpdate      = prisma.review.update as jest.Mock;
const mockReviewDelete      = prisma.review.delete as jest.Mock;
const mockReviewAggregate   = prisma.review.aggregate as jest.Mock;

const REVIEWER_ID = "reviewer-integration-001";
const OWNER_ID    = "owner-integration-002";
const OTHER_ID    = "other-user-003";
const LISTING_ID  = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
const REVIEW_ID   = "review-integration-001";

const reviewerAuth = makeAuthHeader(REVIEWER_ID, "USER");
const ownerAuth    = makeAuthHeader(OWNER_ID, "OWNER");
const otherAuth    = makeAuthHeader(OTHER_ID, "USER");

const activeListing = { id: LISTING_ID, ownerId: OWNER_ID, status: "ACTIVE" };
const createdReview = {
  id: REVIEW_ID,
  rating: 4,
  body: "Great property, highly recommended to everyone.",
  createdAt: new Date(),
  reviewer: { id: REVIEWER_ID, name: "Test Reviewer", avatar: null },
  reviewee: { id: OWNER_ID, name: "Test Owner" },
  listingId: LISTING_ID,
};

function req(method: string, url: string, body?: unknown, auth?: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(auth ? { authorization: auth } : {}),
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

const idParams    = (id: string) => ({ params: Promise.resolve({ id }) });
const listingParams = (listingId: string) => ({ params: Promise.resolve({ listingId }) });

describe("Reviews API Integration", () => {
  beforeEach(() => jest.clearAllMocks());

  // ── 1. Post review ─────────────────────────────────────────────────────────

  describe("POST /api/reviews", () => {
    it("creates review and returns 201", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockReviewFindFirst.mockResolvedValue(null);
      mockReviewCreate.mockResolvedValue(createdReview);

      const res = await postReview(req("POST", "/api/reviews",
        { listingId: LISTING_ID, rating: 4, body: "Great property, highly recommended." },
        reviewerAuth
      ));
      const body = await res.json();

      expect(res.status).toBe(201);
      expect(body.data.id).toBe(REVIEW_ID);
      expect(body.data.reviewer.id).toBe(REVIEWER_ID);
    });

    it("returns 400 when owner reviews own listing", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      const res = await postReview(req("POST", "/api/reviews",
        { listingId: LISTING_ID, rating: 5, body: "My own listing is great!" },
        ownerAuth
      ));
      expect(res.status).toBe(400);
    });

    it("returns 409 on duplicate review", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockReviewFindFirst.mockResolvedValue({ id: "existing" });
      const res = await postReview(req("POST", "/api/reviews",
        { listingId: LISTING_ID, rating: 3, body: "Trying to review again here." },
        reviewerAuth
      ));
      expect(res.status).toBe(409);
    });

    it("returns 401 without token", async () => {
      expect((await postReview(req("POST", "/api/reviews", { listingId: LISTING_ID }))).status).toBe(401);
    });
  });

  // ── 2. Get listing reviews ─────────────────────────────────────────────────

  describe("GET /api/reviews/listing/{listingId}", () => {
    it("returns reviews with averageRating for a listing", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockReviewFindMany.mockResolvedValue([
        { ...createdReview, rating: 4 },
        { ...createdReview, id: "review-002", rating: 5 },
      ]);
      mockReviewCount.mockResolvedValue(2);
      mockReviewAggregate.mockResolvedValue({ _avg: { rating: 4.5 } });

      const res = await listingReviews(
        req("GET", `/api/reviews/listing/${LISTING_ID}`),
        listingParams(LISTING_ID)
      );
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data).toHaveLength(2);
      expect(body.meta.averageRating).toBe(4.5);
      expect(body.pagination.total).toBe(2);
    });

    it("returns 404 for non-existent listing", async () => {
      mockListingFindUnique.mockResolvedValue(null);
      expect((await listingReviews(
        req("GET", `/api/reviews/listing/${LISTING_ID}`),
        listingParams(LISTING_ID)
      )).status).toBe(404);
    });

    it("returns empty reviews for new listing", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockReviewFindMany.mockResolvedValue([]);
      mockReviewCount.mockResolvedValue(0);
      mockReviewAggregate.mockResolvedValue({ _avg: { rating: null } });

      const body = await (await listingReviews(
        req("GET", `/api/reviews/listing/${LISTING_ID}`),
        listingParams(LISTING_ID)
      )).json();
      expect(body.data).toEqual([]);
      expect(body.meta.averageRating).toBeNull();
    });
  });

  // ── 3. Update review ───────────────────────────────────────────────────────

  describe("PUT /api/reviews/{id}", () => {
    it("updates review and returns 200", async () => {
      mockReviewFindUnique.mockResolvedValue({ id: REVIEW_ID, reviewerId: REVIEWER_ID });
      mockReviewUpdate.mockResolvedValue({ ...createdReview, rating: 5, body: "Updated: even better!" });

      const res = await updateReview(
        req("PUT", `/api/reviews/${REVIEW_ID}`, { rating: 5, body: "Updated review text is here." }, reviewerAuth),
        idParams(REVIEW_ID)
      );
      expect(res.status).toBe(200);
      expect((await res.json()).message).toBe("Review updated successfully");
    });

    it("returns 403 when non-owner tries to update", async () => {
      mockReviewFindUnique.mockResolvedValue({ id: REVIEW_ID, reviewerId: REVIEWER_ID });
      const res = await updateReview(
        req("PUT", `/api/reviews/${REVIEW_ID}`, { rating: 1, body: "Trying to update someone review." }, otherAuth),
        idParams(REVIEW_ID)
      );
      expect(res.status).toBe(403);
    });
  });

  // ── 4. Delete review ───────────────────────────────────────────────────────

  describe("DELETE /api/reviews/{id}", () => {
    it("deletes review and returns 200", async () => {
      mockReviewFindUnique.mockResolvedValue({ id: REVIEW_ID, reviewerId: REVIEWER_ID });
      mockReviewDelete.mockResolvedValue({});

      const res = await deleteReview(
        req("DELETE", `/api/reviews/${REVIEW_ID}`, undefined, reviewerAuth),
        idParams(REVIEW_ID)
      );
      expect(res.status).toBe(200);
      expect((await res.json()).message).toBe("Review deleted successfully");
    });

    it("returns 403 when non-owner tries to delete", async () => {
      mockReviewFindUnique.mockResolvedValue({ id: REVIEW_ID, reviewerId: REVIEWER_ID });
      const res = await deleteReview(
        req("DELETE", `/api/reviews/${REVIEW_ID}`, undefined, otherAuth),
        idParams(REVIEW_ID)
      );
      expect(res.status).toBe(403);
    });
  });

  // ── 5. Full workflow ───────────────────────────────────────────────────────

  describe("Full workflow: post → view → update → delete", () => {
    it("completes full review lifecycle", async () => {
      // Post
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockReviewFindFirst.mockResolvedValue(null);
      mockReviewCreate.mockResolvedValue(createdReview);
      const postRes = await postReview(req("POST", "/api/reviews",
        { listingId: LISTING_ID, rating: 4, body: "Initial review of the property." },
        reviewerAuth
      ));
      expect(postRes.status).toBe(201);

      jest.clearAllMocks();

      // View
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockReviewFindMany.mockResolvedValue([createdReview]);
      mockReviewCount.mockResolvedValue(1);
      mockReviewAggregate.mockResolvedValue({ _avg: { rating: 4 } });
      const getRes = await listingReviews(
        req("GET", `/api/reviews/listing/${LISTING_ID}`),
        listingParams(LISTING_ID)
      );
      expect(getRes.status).toBe(200);

      jest.clearAllMocks();

      // Update
      mockReviewFindUnique.mockResolvedValue({ id: REVIEW_ID, reviewerId: REVIEWER_ID });
      mockReviewUpdate.mockResolvedValue({ ...createdReview, rating: 5 });
      const putRes = await updateReview(
        req("PUT", `/api/reviews/${REVIEW_ID}`, { rating: 5 }, reviewerAuth),
        idParams(REVIEW_ID)
      );
      expect(putRes.status).toBe(200);

      jest.clearAllMocks();

      // Delete
      mockReviewFindUnique.mockResolvedValue({ id: REVIEW_ID, reviewerId: REVIEWER_ID });
      mockReviewDelete.mockResolvedValue({});
      const delRes = await deleteReview(
        req("DELETE", `/api/reviews/${REVIEW_ID}`, undefined, reviewerAuth),
        idParams(REVIEW_ID)
      );
      expect(delRes.status).toBe(200);
    });
  });

  // ── 6. Auth boundary ───────────────────────────────────────────────────────

  describe("Auth boundary", () => {
    it("POST returns 401 without token", async () => {
      expect((await postReview(req("POST", "/api/reviews", {}))).status).toBe(401);
    });
    it("PUT returns 401 without token", async () => {
      expect((await updateReview(req("PUT", `/api/reviews/${REVIEW_ID}`, { rating: 4 }), idParams(REVIEW_ID))).status).toBe(401);
    });
    it("DELETE returns 401 without token", async () => {
      expect((await deleteReview(req("DELETE", `/api/reviews/${REVIEW_ID}`), idParams(REVIEW_ID))).status).toBe(401);
    });
  });
});
