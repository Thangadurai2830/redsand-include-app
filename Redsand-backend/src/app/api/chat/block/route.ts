import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";

// POST /api/chat/block — block a user
export async function POST(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const body = await req.json();
    const { userId: targetId } = body;

    if (!targetId || typeof targetId !== "string") {
      return NextResponse.json({ success: false, error: "userId is required" }, { status: 400 });
    }

    if (targetId === userId) {
      return NextResponse.json({ success: false, error: "Cannot block yourself" }, { status: 400 });
    }

    const target = await prisma.user.findUnique({
      where: { id: targetId },
      select: { id: true },
    });

    if (!target) {
      return NextResponse.json({ success: false, error: "User not found" }, { status: 404 });
    }

    await prisma.userBlock.upsert({
      where: { blockerId_blockedId: { blockerId: userId, blockedId: targetId } },
      create: { blockerId: userId, blockedId: targetId },
      update: {},
    });

    return NextResponse.json({ success: true, message: "User blocked successfully" });
  } catch (error) {
    console.error("[chat/block POST]", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
