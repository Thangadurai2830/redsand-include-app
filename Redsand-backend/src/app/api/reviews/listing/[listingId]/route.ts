import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ listingId: string }> }
) {
  try {
    const { listingId } = await params;

    const listing = await prisma.listing.findUnique({
      where: { id: listingId },
      select: { id: true },
    });

    if (!listing) {
      return NextResponse.json(
        { success: false, error: "Listing not found" },
        { status: 404 }
      );
    }

    const { searchParams } = new URL(req.url);
    const page  = Math.max(1, parseInt(searchParams.get("page")  || "1"));
    const limit = Math.min(100, Math.max(1, parseInt(searchParams.get("limit") || "20")));
    const skip  = (page - 1) * limit;

    const [reviews, total, aggregate] = await Promise.all([
      prisma.review.findMany({
        where: { listingId },
        orderBy: { createdAt: "desc" },
        skip,
        take: limit,
        select: {
          id: true,
          rating: true,
          body: true,
          createdAt: true,
          reviewer: { select: { id: true, name: true, avatar: true } },
        },
      }),
      prisma.review.count({ where: { listingId } }),
      prisma.review.aggregate({ where: { listingId }, _avg: { rating: true } }),
    ]);

    const avgRating = aggregate._avg.rating
      ? parseFloat(aggregate._avg.rating.toFixed(1))
      : null;

    return NextResponse.json({
      success: true,
      data: reviews,
      meta: { averageRating: avgRating },
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    });
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
