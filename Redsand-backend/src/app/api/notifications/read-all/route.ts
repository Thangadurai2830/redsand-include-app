import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { prisma } from "@/lib/prisma";

export async function POST(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const { count } = await prisma.notification.updateMany({
      where: { userId, readAt: null },
      data: { readAt: new Date() },
    });

    return NextResponse.json({
      success: true,
      message: `${count} notification(s) marked as read successfully`,
      data: { count },
    });
  } catch (error) {
    console.error("Error marking all notifications as read:", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
