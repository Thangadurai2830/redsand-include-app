import { prisma } from "@/lib/prisma";
import { MessageType } from "@prisma/client";

// ─── Rooms ────────────────────────────────────────────────────────────────────

export async function getOrCreateRoom(userAId: string, userBId: string, listingId?: string) {
  const roomKey = [userAId, userBId, listingId].filter(Boolean).sort().join("_");

  const existing = await prisma.chatRoom.findUnique({ where: { roomKey } });
  if (existing) return existing;

  const room = await prisma.chatRoom.create({
    data: {
      roomKey,
      participants: {
        create: [{ userId: userAId }, { userId: userBId }],
      },
    },
    include: { participants: true },
  });

  return room;
}

export async function getUserRooms(userId: string, page = 1, limit = 20) {
  const skip = (page - 1) * limit;

  const [rooms, total] = await Promise.all([
    prisma.chatRoom.findMany({
      where: { participants: { some: { userId } } },
      skip,
      take: limit,
      orderBy: { updatedAt: "desc" },
      include: {
        participants: {
          include: {
            user: { select: { id: true, name: true, avatar: true } },
          },
        },
        messages: {
          orderBy: { createdAt: "desc" },
          take: 1,
          select: { content: true, type: true, createdAt: true, senderId: true },
        },
      },
    }),
    prisma.chatRoom.count({
      where: { participants: { some: { userId } } },
    }),
  ]);

  return { rooms, total, page, limit, totalPages: Math.ceil(total / limit) };
}

export async function getRoomById(roomId: string, userId: string) {
  const room = await prisma.chatRoom.findFirst({
    where: { id: roomId, participants: { some: { userId } } },
    include: {
      participants: {
        include: { user: { select: { id: true, name: true, avatar: true } } },
      },
    },
  });
  if (!room) throw Object.assign(new Error("Room not found or access denied"), { status: 404 });
  return room;
}

// ─── Messages ─────────────────────────────────────────────────────────────────

export async function getRoomMessages(
  roomId: string,
  userId: string,
  page = 1,
  limit = 50,
) {
  const participant = await prisma.chatParticipant.findUnique({
    where: { roomId_userId: { roomId, userId } },
  });
  if (!participant) throw Object.assign(new Error("Access denied"), { status: 403 });

  const skip = (page - 1) * limit;

  const [messages, total] = await Promise.all([
    prisma.chatMessage.findMany({
      where: { roomId },
      orderBy: { createdAt: "desc" },
      skip,
      take: limit,
      include: {
        sender: { select: { id: true, name: true, avatar: true } },
      },
    }),
    prisma.chatMessage.count({ where: { roomId } }),
  ]);

  return {
    messages: messages.reverse(),
    total,
    page,
    limit,
    totalPages: Math.ceil(total / limit),
  };
}

export async function sendMessage(
  roomId: string,
  senderId: string,
  content: string,
  type: MessageType = MessageType.TEXT,
  mediaUrl?: string,
) {
  const participant = await prisma.chatParticipant.findUnique({
    where: { roomId_userId: { roomId, userId: senderId } },
  });
  if (!participant) throw Object.assign(new Error("Access denied"), { status: 403 });

  // Issue #12: fetch all other participant IDs in one query, then run a single block check
  const otherParticipants = await prisma.chatParticipant.findMany({
    where: { roomId, NOT: { userId: senderId } },
    select: { userId: true },
  });
  const otherIds = otherParticipants.map((p) => p.userId);

  if (otherIds.length > 0) {
    const blocked = await prisma.userBlock.findFirst({
      where: {
        OR: [
          { blockerId: { in: otherIds }, blockedId: senderId },
          { blockerId: senderId, blockedId: { in: otherIds } },
        ],
      },
    });
    if (blocked) throw Object.assign(new Error("Message blocked"), { status: 403 });
  }

  const message = await prisma.chatMessage.create({
    data: { roomId, senderId, content, type, mediaUrl },
    include: { sender: { select: { id: true, name: true, avatar: true } } },
  });

  await prisma.chatRoom.update({ where: { id: roomId }, data: { updatedAt: new Date() } });

  return message;
}

export async function markRoomRead(roomId: string, userId: string): Promise<void> {
  await prisma.chatParticipant.update({
    where: { roomId_userId: { roomId, userId } },
    data: { lastReadAt: new Date() },
  });
}

// ─── Block / unblock ──────────────────────────────────────────────────────────

export async function blockUser(blockerId: string, blockedId: string): Promise<void> {
  if (blockerId === blockedId) throw Object.assign(new Error("Cannot block yourself"), { status: 400 });

  await prisma.userBlock.upsert({
    where: { blockerId_blockedId: { blockerId, blockedId } },
    create: { blockerId, blockedId },
    update: {},
  });
}

export async function unblockUser(blockerId: string, blockedId: string): Promise<void> {
  await prisma.userBlock.deleteMany({ where: { blockerId, blockedId } });
}

export async function getBlockedUsers(userId: string) {
  return prisma.userBlock.findMany({
    where: { blockerId: userId },
    include: {
      blocked: { select: { id: true, name: true, avatar: true } },
    },
    orderBy: { createdAt: "desc" },
  });
}

export async function isBlocked(blockerId: string, blockedId: string): Promise<boolean> {
  const record = await prisma.userBlock.findFirst({
    where: {
      OR: [
        { blockerId, blockedId },
        { blockerId: blockedId, blockedId: blockerId },
      ],
    },
  });
  return !!record;
}

// ─── Unread count ─────────────────────────────────────────────────────────────

export async function getUnreadCount(userId: string): Promise<number> {
  // Issue #11: replaced serial N+1 loop (1 query per room) with a single aggregation query
  const result = await prisma.$queryRaw<[{ count: bigint }]>`
    SELECT COUNT(*) AS count
    FROM "ChatMessage" cm
    JOIN "ChatParticipant" cp ON cm."roomId" = cp."roomId"
    WHERE cp."userId" = ${userId}
      AND cm."senderId" != ${userId}
      AND (cp."lastReadAt" IS NULL OR cm."createdAt" > cp."lastReadAt")
  `;
  return Number(result[0]?.count ?? 0);
}
