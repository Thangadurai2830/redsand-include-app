import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";

// GET /api/chat/rooms/[roomId]/messages — get paginated messages
export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ roomId: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const { roomId } = await params;
    const { searchParams } = new URL(req.url);
    const page = Math.max(1, parseInt(searchParams.get("page") ?? "1"));
    const limit = Math.min(100, Math.max(1, parseInt(searchParams.get("limit") ?? "50")));

    const participant = await prisma.chatParticipant.findUnique({
      where: { roomId_userId: { roomId, userId } },
    });

    if (!participant) {
      return NextResponse.json({ success: false, error: "Room not found or access denied" }, { status: 404 });
    }

    const [messages, total] = await Promise.all([
      prisma.chatMessage.findMany({
        where: { roomId },
        include: {
          sender: { select: { id: true, name: true, avatar: true } },
        },
        orderBy: { createdAt: "desc" },
        skip: (page - 1) * limit,
        take: limit,
      }),
      prisma.chatMessage.count({ where: { roomId } }),
    ]);

    return NextResponse.json({
      success: true,
      data: messages.reverse(),
      pagination: { page, limit, total, pages: Math.ceil(total / limit) },
    });
  } catch (error) {
    console.error("[chat/rooms/[roomId]/messages GET]", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// POST /api/chat/rooms/[roomId]/messages — send a message
export async function POST(
  req: NextRequest,
  { params }: { params: Promise<{ roomId: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const { roomId } = await params;

    const participant = await prisma.chatParticipant.findUnique({
      where: { roomId_userId: { roomId, userId } },
    });

    if (!participant) {
      return NextResponse.json({ success: false, error: "Room not found or access denied" }, { status: 404 });
    }

    const body = await req.json();
    const { content, type, mediaUrl } = body;

    if (!content || typeof content !== "string" || content.trim() === "") {
      return NextResponse.json({ success: false, error: "Message content is required" }, { status: 400 });
    }

    if (content.length > 4000) {
      return NextResponse.json({ success: false, error: "Message content must not exceed 4000 characters" }, { status: 422 });
    }

    const validTypes = ["TEXT", "IMAGE", "DOC"];
    const msgType: "TEXT" | "IMAGE" | "DOC" =
      type && validTypes.includes(type) ? (type as "TEXT" | "IMAGE" | "DOC") : "TEXT";

    // Check if any room participant has blocked the sender
    const otherParticipants = await prisma.chatParticipant.findMany({
      where: { roomId, userId: { not: userId } },
      select: { userId: true },
    });

    for (const other of otherParticipants) {
      const isBlocked = await prisma.userBlock.findUnique({
        where: { blockerId_blockedId: { blockerId: other.userId, blockedId: userId } },
      });
      if (isBlocked) {
        return NextResponse.json({ success: false, error: "You are blocked by a participant" }, { status: 403 });
      }
    }

    const [message] = await prisma.$transaction([
      prisma.chatMessage.create({
        data: {
          roomId,
          senderId: userId,
          type: msgType,
          content: content.trim(),
          mediaUrl: mediaUrl ?? null,
        },
        include: {
          sender: { select: { id: true, name: true, avatar: true } },
        },
      }),
      prisma.chatRoom.update({
        where: { id: roomId },
        data: { updatedAt: new Date() },
      }),
    ]);

    return NextResponse.json({ success: true, data: message }, { status: 201 });
  } catch (error) {
    console.error("[chat/rooms/[roomId]/messages POST]", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
