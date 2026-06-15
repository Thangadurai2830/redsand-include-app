import { NextRequest, NextResponse } from "next/server";
import { Prisma } from "@prisma/client";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";

// GET /api/chat/conversations — all conversations with unread counts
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

    const roomIds = rooms.map((r) => r.id);

    // Single query: count unread messages per room for this user.
    type UnreadRow = { roomId: string; count: bigint };
    const unreadRows = roomIds.length > 0
      ? await prisma.$queryRaw<UnreadRow[]>`
          SELECT cm."roomId", COUNT(*) AS count
          FROM "ChatMessage" cm
          JOIN "ChatParticipant" cp
            ON cm."roomId" = cp."roomId" AND cp."userId" = ${userId}
          WHERE cm."roomId" IN (${Prisma.join(roomIds)})
            AND cm."senderId" != ${userId}
            AND (cp."lastReadAt" IS NULL OR cm."createdAt" > cp."lastReadAt")
          GROUP BY cm."roomId"
        `
      : [];

    const unreadByRoom = new Map<string, number>(
      unreadRows.map((r) => [r.roomId, Number(r.count)])
    );

    const conversations = rooms.map((room) => {
      const me = room.participants.find((p) => p.userId === userId)!;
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
        unreadCount: unreadByRoom.get(room.id) ?? 0,
        lastReadAt: me.lastReadAt ?? null,
        createdAt: room.createdAt,
        updatedAt: room.updatedAt,
      };
    });

    return NextResponse.json({ success: true, data: conversations });
  } catch (error) {
    console.error("[chat/conversations GET]", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
