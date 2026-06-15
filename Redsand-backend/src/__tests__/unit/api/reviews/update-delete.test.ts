/**
 * Unit tests for PUT /api/reviews/{id} and DELETE /api/reviews/{id}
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
    review: { findUnique: jest.fn(), update: jest.fn(), delete: jest.fn() },
  },
}));

import { PUT, DELETE } from "@/app/api/reviews/[id]/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

const mockFindUnique = prisma.review.findUnique as jest.Mock;
const mockUpdate     = prisma.review.update as jest.Mock;
const mockDelete     = prisma.review.delete as jest.Mock;

const REVIEWER_ID = "reviewer-111";
const OTHER_ID    = "other-user-999";
const REVIEW_ID   = "review-001";

const reviewerAuth = makeAuthHeader(REVIEWER_ID, "USER");
const otherAuth    = makeAuthHeader(OTHER_ID, "USER");

const existingReview = { id: REVIEW_ID, reviewerId: REVIEWER_ID };

function buildRequest(method: string, id: string, body?: unknown, auth?: string): [NextRequest, { params: Promise<{ id: string }> }] {
  return [
    new NextRequest(`http://localhost/api/reviews/${id}`, {
      method,
      headers: {
        "Content-Type": "application/json",
        ...(auth ? { authorization: auth } : {}),
      },
      ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
    }),
    { params: Promise.resolve({ id }) },
  ];
}

describe("PUT /api/reviews/{id}", () => {
  beforeEach(() => jest.clearAllMocks());

  it("returns 401 without auth", async () => {
    const [req, ctx] = buildRequest("PUT", REVIEW_ID, { rating: 4 });
    expect((await PUT(req, ctx)).status).toBe(401);
  });

  it("returns 400 for invalid JSON", async () => {
    const req = new NextRequest(`http://localhost/api/reviews/${REVIEW_ID}`, {
      method: "PUT",
      headers: { authorization: reviewerAuth },
      body: "not-json",
    });
    expect((await PUT(req, { params: Promise.resolve({ id: REVIEW_ID }) })).status).toBe(400);
  });

  it("returns 422 when no fields provided", async () => {
    const [req, ctx] = buildRequest("PUT", REVIEW_ID, {}, reviewerAuth);
    const res = await PUT(req, ctx);
    expect(res.status).toBe(422);
  });

  it("returns 404 when review not found", async () => {
    mockFindUnique.mockResolvedValue(null);
    const [req, ctx] = buildRequest("PUT", REVIEW_ID, { rating: 5 }, reviewerAuth);
    expect((await PUT(req, ctx)).status).toBe(404);
    expect((await (await PUT(buildRequest("PUT", REVIEW_ID, { rating: 5 }, reviewerAuth)[0], ctx)).json()).error).toBe("Review not found");
  });

  it("returns 403 when not own review", async () => {
    mockFindUnique.mockResolvedValue(existingReview);
    const [req, ctx] = buildRequest("PUT", REVIEW_ID, { rating: 3 }, otherAuth);
    const res = await PUT(req, ctx);
    expect(res.status).toBe(403);
    expect((await res.json()).error).toContain("own reviews");
  });

  it("updates rating only and returns 200", async () => {
    mockFindUnique.mockResolvedValue(existingReview);
    mockUpdate.mockResolvedValue({ ...existingReview, rating: 5, body: "Great property." });

    const [req, ctx] = buildRequest("PUT", REVIEW_ID, { rating: 5 }, reviewerAuth);
    const res = await PUT(req, ctx);
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.success).toBe(true);
    expect(body.message).toBe("Review updated successfully");
  });

  it("updates body only and returns 200", async () => {
    mockFindUnique.mockResolvedValue(existingReview);
    mockUpdate.mockResolvedValue({ ...existingReview, body: "Updated review body text here." });

    const [req, ctx] = buildRequest("PUT", REVIEW_ID, { body: "Updated review body text here." }, reviewerAuth);
    expect((await PUT(req, ctx)).status).toBe(200);
  });

  it("returns 500 on database error", async () => {
    mockFindUnique.mockRejectedValue(new Error("DB error"));
    const [req, ctx] = buildRequest("PUT", REVIEW_ID, { rating: 4 }, reviewerAuth);
    expect((await PUT(req, ctx)).status).toBe(500);
  });
});

describe("DELETE /api/reviews/{id}", () => {
  beforeEach(() => jest.clearAllMocks());

  it("returns 401 without auth", async () => {
    const [req, ctx] = buildRequest("DELETE", REVIEW_ID);
    expect((await DELETE(req, ctx)).status).toBe(401);
  });

  it("returns 404 when review not found", async () => {
    mockFindUnique.mockResolvedValue(null);
    const [req, ctx] = buildRequest("DELETE", REVIEW_ID, undefined, reviewerAuth);
    expect((await DELETE(req, ctx)).status).toBe(404);
  });

  it("returns 403 when not own review", async () => {
    mockFindUnique.mockResolvedValue(existingReview);
    const [req, ctx] = buildRequest("DELETE", REVIEW_ID, undefined, otherAuth);
    const res = await DELETE(req, ctx);
    expect(res.status).toBe(403);
    expect((await res.json()).error).toContain("own reviews");
  });

  it("deletes review and returns 200", async () => {
    mockFindUnique.mockResolvedValue(existingReview);
    mockDelete.mockResolvedValue({});

    const [req, ctx] = buildRequest("DELETE", REVIEW_ID, undefined, reviewerAuth);
    const res = await DELETE(req, ctx);
    const body = await res.json();

    expect(res.status).toBe(200);
    expect(body.success).toBe(true);
    expect(body.message).toBe("Review deleted successfully");
    expect(mockDelete).toHaveBeenCalledWith({ where: { id: REVIEW_ID } });
  });

  it("returns 500 on database error", async () => {
    mockFindUnique.mockRejectedValue(new Error("DB error"));
    const [req, ctx] = buildRequest("DELETE", REVIEW_ID, undefined, reviewerAuth);
    expect((await DELETE(req, ctx)).status).toBe(500);
  });
});
