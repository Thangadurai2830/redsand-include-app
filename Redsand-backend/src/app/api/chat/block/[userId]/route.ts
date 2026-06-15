import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";

// DELETE /api/chat/block/[userId] — unblock a user
export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ userId: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const currentUserId = auth.userId;

    const { userId: targetId } = await params;

    const block = await prisma.userBlock.findUnique({
      where: { blockerId_blockedId: { blockerId: currentUserId, blockedId: targetId } },
    });

    if (!block) {
      return NextResponse.json({ success: false, error: "Block not found" }, { status: 404 });
    }

    await prisma.userBlock.delete({
      where: { blockerId_blockedId: { blockerId: currentUserId, blockedId: targetId } },
    });

    return NextResponse.json({ success: true, message: "User unblocked successfully" });
  } catch (error) {
    console.error("[chat/block/[userId] DELETE]", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
