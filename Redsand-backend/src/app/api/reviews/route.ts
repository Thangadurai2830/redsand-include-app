import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { notifyReviewSubmitted } from "@/modules/notifications/service";

const ReviewSchema = z.object({
  listingId: z.string().uuid("listingId must be a valid UUID"),
  rating: z.number().int().min(1, "Rating must be at least 1").max(5, "Rating must be at most 5"),
  body: z.string().min(10, "Review body must be at least 10 characters").max(2000),
});

export async function POST(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const { userId } = auth;

    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return NextResponse.json(
        { success: false, error: "Invalid JSON body" },
        { status: 400 }
      );
    }

    const parsed = ReviewSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        {
          success: false,
          error: "Validation failed",
          details: parsed.error.flatten().fieldErrors,
        },
        { status: 422 }
      );
    }

    const { listingId, rating, body: reviewBody } = parsed.data;

    const listing = await prisma.listing.findUnique({
      where: { id: listingId },
      select: { id: true, ownerId: true, status: true },
    });

    if (!listing) {
      return NextResponse.json(
        { success: false, error: "Listing not found" },
        { status: 404 }
      );
    }

    if (listing.ownerId === userId) {
      return NextResponse.json(
        { success: false, error: "You cannot review your own listing" },
        { status: 400 }
      );
    }

    const existing = await prisma.review.findFirst({
      where: { reviewerId: userId, listingId },
    });
    if (existing) {
      return NextResponse.json(
        { success: false, error: "You have already reviewed this listing. Use PUT to update your review." },
        { status: 409 }
      );
    }

    const review = await prisma.review.create({
      data: {
        reviewerId: userId,
        revieweeId: listing.ownerId,
        listingId,
        rating,
        body: reviewBody,
      },
      select: {
        id: true,
        rating: true,
        body: true,
        createdAt: true,
        reviewer: { select: { id: true, name: true, avatar: true } },
        reviewee: { select: { id: true, name: true } },
        listingId: true,
      },
    });

    notifyReviewSubmitted(listing.ownerId, rating, listingId, review.id).catch(
      (err) => console.error("[POST /api/reviews] notify failed:", err),
    );

    return NextResponse.json(
      { success: true, data: review, message: "Review posted successfully" },
      { status: 201 }
    );
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
