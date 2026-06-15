import { GET as getRooms, POST as postRoom } from "@/app/api/chat/rooms/route";
import { GET as getMessages, POST as postMessage } from "@/app/api/chat/rooms/[roomId]/messages/route";
import { POST as markRead } from "@/app/api/chat/rooms/[roomId]/read/route";
import { GET as getConversations } from "@/app/api/chat/conversations/route";
import { POST as blockUser } from "@/app/api/chat/block/route";
import { DELETE as unblockUser } from "@/app/api/chat/block/[userId]/route";
import { NextRequest } from "next/server";
import { prisma } from "@/lib/prisma";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    chatRoom: { findMany: jest.fn(), findUnique: jest.fn(), create: jest.fn(), update: jest.fn() },
    chatParticipant: { findUnique: jest.fn(), findMany: jest.fn(), update: jest.fn() },
    chatMessage: { findMany: jest.fn(), count: jest.fn(), create: jest.fn() },
    user: { findUnique: jest.fn() },
    userBlock: { upsert: jest.fn(), findUnique: jest.fn(), delete: jest.fn() },
    $transaction: jest.fn(),
    // conversations route uses $queryRaw for per-room unread counts
    $queryRaw: jest.fn(),
  },
}));

const USER_ID = "user-111";
const OTHER_ID = "user-222";
const ROOM_ID = "room-abc";
const makeParams = (roomId: string) => Promise.resolve({ roomId });
const makeUserParams = (userId: string) => Promise.resolve({ userId });

beforeAll(() => {
  process.env.JWT_SECRET = "test-secret";
});

beforeEach(() => jest.clearAllMocks());

// ─── Rooms ────────────────────────────────────────────────────────────────────

describe("GET /api/chat/rooms (integration)", () => {
  it("401 without auth", async () => {
    const res = await getRooms(new NextRequest("http://localhost/api/chat/rooms"));
    expect(res.status).toBe(401);
  });

  it("200 with empty rooms", async () => {
    (prisma.chatRoom.findMany as jest.Mock).mockResolvedValueOnce([]);
    const req = new NextRequest("http://localhost/api/chat/rooms", {
      headers: { authorization: makeAuthHeader(USER_ID) },
    });
    const res = await getRooms(req);
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.data).toEqual([]);
  });
});

describe("POST /api/chat/rooms (integration)", () => {
  it("404 for non-existent participant", async () => {
    (prisma.user.findUnique as jest.Mock).mockResolvedValueOnce(null);
    const req = new NextRequest("http://localhost/api/chat/rooms", {
      method: "POST",
      headers: { authorization: makeAuthHeader(USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ participantId: OTHER_ID }),
    });
    const res = await postRoom(req);
    expect(res.status).toBe(404);
  });

  it("201 creates room between two valid users", async () => {
    const room = { id: ROOM_ID, roomKey: [USER_ID, OTHER_ID].sort().join("_"), participants: [], createdAt: new Date(), updatedAt: new Date() };
    (prisma.user.findUnique as jest.Mock).mockResolvedValueOnce({ id: OTHER_ID, isActive: true });
    (prisma.userBlock.findUnique as jest.Mock).mockResolvedValueOnce(null);
    (prisma.chatRoom.findUnique as jest.Mock).mockResolvedValueOnce(null);
    (prisma.chatRoom.create as jest.Mock).mockResolvedValueOnce(room);
    const req = new NextRequest("http://localhost/api/chat/rooms", {
      method: "POST",
      headers: { authorization: makeAuthHeader(USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ participantId: OTHER_ID }),
    });
    const res = await postRoom(req);
    const json = await res.json();
    expect(res.status).toBe(201);
    expect(json.data.id).toBe(ROOM_ID);
  });
});

// ─── Messages ─────────────────────────────────────────────────────────────────

describe("GET /api/chat/rooms/[roomId]/messages (integration)", () => {
  it("401 without auth", async () => {
    const res = await getMessages(
      new NextRequest(`http://localhost/api/chat/rooms/${ROOM_ID}/messages`),
      { params: makeParams(ROOM_ID) }
    );
    expect(res.status).toBe(401);
  });

  it("200 returns messages with pagination", async () => {
    const msg = { id: "m1", content: "hi", type: "TEXT", senderId: USER_ID, createdAt: new Date(), sender: { id: USER_ID, name: "A", avatar: null } };
    (prisma.chatParticipant.findUnique as jest.Mock).mockResolvedValueOnce({ roomId: ROOM_ID, userId: USER_ID });
    (prisma.chatMessage.findMany as jest.Mock).mockResolvedValueOnce([msg]);
    (prisma.chatMessage.count as jest.Mock).mockResolvedValueOnce(1);
    const req = new NextRequest(`http://localhost/api/chat/rooms/${ROOM_ID}/messages`, {
      headers: { authorization: makeAuthHeader(USER_ID) },
    });
    const res = await getMessages(req, { params: makeParams(ROOM_ID) });
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.data).toHaveLength(1);
    expect(json.pagination.total).toBe(1);
  });
});

describe("POST /api/chat/rooms/[roomId]/messages (integration)", () => {
  it("400 when content is missing", async () => {
    (prisma.chatParticipant.findUnique as jest.Mock).mockResolvedValueOnce({ roomId: ROOM_ID, userId: USER_ID });
    const req = new NextRequest(`http://localhost/api/chat/rooms/${ROOM_ID}/messages`, {
      method: "POST",
      headers: { authorization: makeAuthHeader(USER_ID), "content-type": "application/json" },
      body: JSON.stringify({}),
    });
    const res = await postMessage(req, { params: makeParams(ROOM_ID) });
    expect(res.status).toBe(400);
  });

  it("201 sends message successfully", async () => {
    const newMsg = { id: "m-new", content: "hello", type: "TEXT", senderId: USER_ID, createdAt: new Date(), sender: { id: USER_ID, name: "A", avatar: null } };
    (prisma.chatParticipant.findUnique as jest.Mock).mockResolvedValueOnce({ roomId: ROOM_ID, userId: USER_ID });
    (prisma.chatParticipant.findMany as jest.Mock).mockResolvedValueOnce([]);
    (prisma.$transaction as jest.Mock).mockResolvedValueOnce([newMsg, {}]);
    const req = new NextRequest(`http://localhost/api/chat/rooms/${ROOM_ID}/messages`, {
      method: "POST",
      headers: { authorization: makeAuthHeader(USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ content: "hello" }),
    });
    const res = await postMessage(req, { params: makeParams(ROOM_ID) });
    const json = await res.json();
    expect(res.status).toBe(201);
    expect(json.data.content).toBe("hello");
  });
});

// ─── Read ─────────────────────────────────────────────────────────────────────

describe("POST /api/chat/rooms/[roomId]/read (integration)", () => {
  it("401 without auth", async () => {
    const res = await markRead(
      new NextRequest(`http://localhost/api/chat/rooms/${ROOM_ID}/read`, { method: "POST" }),
      { params: makeParams(ROOM_ID) }
    );
    expect(res.status).toBe(401);
  });

  it("200 marks as read", async () => {
    (prisma.chatParticipant.findUnique as jest.Mock).mockResolvedValueOnce({ roomId: ROOM_ID, userId: USER_ID });
    (prisma.chatParticipant.update as jest.Mock).mockResolvedValueOnce({});
    const req = new NextRequest(`http://localhost/api/chat/rooms/${ROOM_ID}/read`, {
      method: "POST",
      headers: { authorization: makeAuthHeader(USER_ID) },
    });
    const res = await markRead(req, { params: makeParams(ROOM_ID) });
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
  });
});

// ─── Conversations ────────────────────────────────────────────────────────────

describe("GET /api/chat/conversations (integration)", () => {
  it("401 without auth", async () => {
    const res = await getConversations(new NextRequest("http://localhost/api/chat/conversations"));
    expect(res.status).toBe(401);
  });

  it("200 returns conversations with unread counts", async () => {
    (prisma.chatRoom.findMany as jest.Mock).mockResolvedValueOnce([
      {
        id: ROOM_ID,
        createdAt: new Date(),
        updatedAt: new Date(),
        participants: [
          { userId: USER_ID, lastReadAt: null, user: { id: USER_ID, name: "A", avatar: null } },
          { userId: OTHER_ID, lastReadAt: null, user: { id: OTHER_ID, name: "B", avatar: null } },
        ],
        messages: [{ id: "m1", content: "hey", type: "TEXT", senderId: OTHER_ID, sender: { id: OTHER_ID, name: "B" }, createdAt: new Date() }],
      },
    ]);
    // Route uses $queryRaw → returns UnreadRow[]: { roomId, count: bigint }
    (prisma.$queryRaw as jest.Mock).mockResolvedValueOnce([{ roomId: ROOM_ID, count: BigInt(2) }]);
    const req = new NextRequest("http://localhost/api/chat/conversations", {
      headers: { authorization: makeAuthHeader(USER_ID) },
    });
    const res = await getConversations(req);
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.data[0].unreadCount).toBe(2);
  });
});

// ─── Block / Unblock ──────────────────────────────────────────────────────────

describe("POST /api/chat/block (integration)", () => {
  it("401 without auth", async () => {
    const res = await blockUser(new NextRequest("http://localhost/api/chat/block", { method: "POST", body: "{}" }));
    expect(res.status).toBe(401);
  });

  it("200 blocks user", async () => {
    (prisma.user.findUnique as jest.Mock).mockResolvedValueOnce({ id: OTHER_ID });
    (prisma.userBlock.upsert as jest.Mock).mockResolvedValueOnce({});
    const req = new NextRequest("http://localhost/api/chat/block", {
      method: "POST",
      headers: { authorization: makeAuthHeader(USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ userId: OTHER_ID }),
    });
    const res = await blockUser(req);
    expect(res.status).toBe(200);
  });
});

describe("DELETE /api/chat/block/[userId] (integration)", () => {
  it("404 when block not found", async () => {
    (prisma.userBlock.findUnique as jest.Mock).mockResolvedValueOnce(null);
    const req = new NextRequest(`http://localhost/api/chat/block/${OTHER_ID}`, {
      method: "DELETE",
      headers: { authorization: makeAuthHeader(USER_ID) },
    });
    const res = await unblockUser(req, { params: makeUserParams(OTHER_ID) });
    expect(res.status).toBe(404);
  });

  it("200 unblocks user", async () => {
    (prisma.userBlock.findUnique as jest.Mock).mockResolvedValueOnce({ blockerId: USER_ID, blockedId: OTHER_ID });
    (prisma.userBlock.delete as jest.Mock).mockResolvedValueOnce({});
    const req = new NextRequest(`http://localhost/api/chat/block/${OTHER_ID}`, {
      method: "DELETE",
      headers: { authorization: makeAuthHeader(USER_ID) },
    });
    const res = await unblockUser(req, { params: makeUserParams(OTHER_ID) });
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
  });
});