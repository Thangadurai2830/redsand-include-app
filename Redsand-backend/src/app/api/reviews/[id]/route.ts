import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { z } from "zod";
import { prisma } from "@/lib/prisma";

const UpdateSchema = z.object({
  rating: z.number().int().min(1).max(5).optional(),
  body: z.string().min(10).max(2000).optional(),
}).refine((d) => d.rating !== undefined || d.body !== undefined, {
  message: "At least one of rating or body must be provided",
});

export async function PUT(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const { userId } = auth;

    const { id } = await params;

    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return NextResponse.json(
        { success: false, error: "Invalid JSON body" },
        { status: 400 }
      );
    }

    const parsed = UpdateSchema.safeParse(body);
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

    const review = await prisma.review.findUnique({
      where: { id },
      select: { id: true, reviewerId: true },
    });

    if (!review) {
      return NextResponse.json(
        { success: false, error: "Review not found" },
        { status: 404 }
      );
    }

    if (review.reviewerId !== userId) {
      return NextResponse.json(
        { success: false, error: "Forbidden: you can only update your own reviews" },
        { status: 403 }
      );
    }

    const updated = await prisma.review.update({
      where: { id },
      data: {
        ...(parsed.data.rating !== undefined && { rating: parsed.data.rating }),
        ...(parsed.data.body   !== undefined && { body:   parsed.data.body }),
      },
      select: {
        id: true,
        rating: true,
        body: true,
        createdAt: true,
        listingId: true,
        reviewer: { select: { id: true, name: true } },
      },
    });

    return NextResponse.json({
      success: true,
      data: updated,
      message: "Review updated successfully",
    });
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}

export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const { userId } = auth;

    const { id } = await params;

    const review = await prisma.review.findUnique({
      where: { id },
      select: { id: true, reviewerId: true },
    });

    if (!review) {
      return NextResponse.json(
        { success: false, error: "Review not found" },
        { status: 404 }
      );
    }

    if (review.reviewerId !== userId) {
      return NextResponse.json(
        { success: false, error: "Forbidden: you can only delete your own reviews" },
        { status: 403 }
      );
    }

    await prisma.review.delete({ where: { id } });

    return NextResponse.json({
      success: true,
      message: "Review deleted successfully",
    });
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
