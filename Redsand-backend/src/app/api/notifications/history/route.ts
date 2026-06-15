import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { prisma } from "@/lib/prisma";

export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const { searchParams } = new URL(req.url);
    const page = parseInt(searchParams.get("page") || "1");
    const limit = parseInt(searchParams.get("limit") || "20");
    const skip = (page - 1) * limit;
    const days = parseInt(searchParams.get("days") || "30");

    const cutoffDate = new Date();
    cutoffDate.setDate(cutoffDate.getDate() - days);

    const [notifications, total] = await Promise.all([
      prisma.notification.findMany({
        where: {
          userId,
          readAt: { not: null },
          createdAt: { gte: cutoffDate },
        },
        orderBy: { readAt: "desc" },
        skip,
        take: Math.min(limit, 100),
      }),
      prisma.notification.count({
        where: {
          userId,
          readAt: { not: null },
          createdAt: { gte: cutoffDate },
        },
      }),
    ]);

    return NextResponse.json({
      success: true,
      data: notifications,
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
      filters: { days },
    });
  } catch (error) {
    console.error("Error fetching notification history:", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function DELETE(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const { searchParams } = new URL(req.url);
    const olderThan = parseInt(searchParams.get("olderThan") || "30");

    const cutoffDate = new Date();
    cutoffDate.setDate(cutoffDate.getDate() - olderThan);

    const { count } = await prisma.notification.deleteMany({
      where: {
        userId,
        readAt: { not: null },
        createdAt: { lt: cutoffDate },
      },
    });

    return NextResponse.json({
      success: true,
      message: `${count} notification(s) cleared from history`,
      data: { deletedCount: count },
    });
  } catch (error) {
    console.error("Error clearing notification history:", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
