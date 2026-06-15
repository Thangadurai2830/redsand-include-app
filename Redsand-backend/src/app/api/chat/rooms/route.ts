import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";

// GET /api/chat/rooms — list all rooms the current user belongs to
export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const rooms = await prisma.chatRoom.findMany({
      where: { participants: { some: { userId } } },
      include: {
        participants: {
          include: {
            user: { select: { id: true, name: true, avatar: true } },
          },
        },
        messages: {
          orderBy: { createdAt: "desc" },
          take: 1,
          include: {
            sender: { select: { id: true, name: true } },
          },
        },
      },
      orderBy: { updatedAt: "desc" },
    });

    const data = rooms.map((room) => {
      const me = room.participants.find((p) => p.userId === userId);
      const others = room.participants
        .filter((p) => p.userId !== userId)
        .map((p) => ({ id: p.user.id, name: p.user.name, avatar: p.user.avatar }));
      const lastMsg = room.messages[0] ?? null;

      return {
        id: room.id,
        participants: others,
        lastMessage: lastMsg
          ? {
              id: lastMsg.id,
              content: lastMsg.content,
              type: lastMsg.type,
              senderId: lastMsg.senderId,
              senderName: lastMsg.sender.name,
              createdAt: lastMsg.createdAt,
            }
          : null,
        lastReadAt: me?.lastReadAt ?? null,
        createdAt: room.createdAt,
        updatedAt: room.updatedAt,
      };
    });

    return NextResponse.json({ success: true, data });
  } catch (error) {
    console.error("[chat/rooms GET]", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// POST /api/chat/rooms — create or open a 1:1 chat room
export async function POST(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const body = await req.json();
    const { participantId } = body;

    if (!participantId || typeof participantId !== "string") {
      return NextResponse.json({ success: false, error: "participantId is required" }, { status: 400 });
    }

    if (participantId === userId) {
      return NextResponse.json({ success: false, error: "Cannot create room with yourself" }, { status: 400 });
    }

    const participant = await prisma.user.findUnique({
      where: { id: participantId },
      select: { id: true, isActive: true },
    });

    if (!participant || !participant.isActive) {
      return NextResponse.json({ success: false, error: "User not found" }, { status: 404 });
    }

    const blocked = await prisma.userBlock.findUnique({
      where: { blockerId_blockedId: { blockerId: participantId, blockedId: userId } },
    });

    if (blocked) {
      return NextResponse.json({ success: false, error: "Cannot create room with this user" }, { status: 403 });
    }

    const roomKey = [userId, participantId].sort().join("_");

    let room = await prisma.chatRoom.findUnique({
      where: { roomKey },
      include: {
        participants: {
          include: { user: { select: { id: true, name: true, avatar: true } } },
        },
      },
    });

    if (!room) {
      room = await prisma.chatRoom.create({
        data: {
          roomKey,
          participants: {
            create: [{ userId }, { userId: participantId }],
          },
        },
        include: {
          participants: {
            include: { user: { select: { id: true, name: true, avatar: true } } },
          },
        },
      });
    }

    return NextResponse.json({ success: true, data: room }, { status: 201 });
  } catch (error) {
    console.error("[chat/rooms POST]", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
