import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";

// GET /api/chat/rooms/[roomId] — get room details
export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ roomId: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const { roomId } = await params;

    const room = await prisma.chatRoom.findUnique({
      where: { id: roomId },
      include: {
        participants: {
          include: {
            user: { select: { id: true, name: true, avatar: true, email: true } },
          },
        },
        _count: { select: { messages: true } },
      },
    });

    if (!room) {
      return NextResponse.json({ success: false, error: "Room not found" }, { status: 404 });
    }

    const isMember = room.participants.some((p) => p.userId === userId);
    if (!isMember) {
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    return NextResponse.json({ success: true, data: room });
  } catch (error) {
    console.error("[chat/rooms/[roomId] GET]", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
