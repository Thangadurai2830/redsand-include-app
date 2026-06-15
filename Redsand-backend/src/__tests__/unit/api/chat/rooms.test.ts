import { GET, POST } from "@/app/api/chat/rooms/route";
import { NextRequest } from "next/server";
import { prisma } from "@/lib/prisma";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";
import { CHAT_USER_ID, CHAT_OTHER_ID, CHAT_ROOM_ID, mockChatRoom, mockChatMessage, mockChatOtherUser } from "@/__tests__/helpers/mockChat";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    chatRoom: { findMany: jest.fn(), findUnique: jest.fn(), create: jest.fn() },
    user: { findUnique: jest.fn() },
    userBlock: { findUnique: jest.fn() },
  },
}));

const mockChatRoomFindMany = prisma.chatRoom.findMany as jest.Mock;
const mockChatRoomFindUnique = prisma.chatRoom.findUnique as jest.Mock;
const mockChatRoomCreate = prisma.chatRoom.create as jest.Mock;
const mockUserFindUnique = prisma.user.findUnique as jest.Mock;
const mockUserBlockFindUnique = prisma.userBlock.findUnique as jest.Mock;

beforeAll(() => {
  process.env.JWT_SECRET = "test-secret";
});

beforeEach(() => jest.clearAllMocks());

describe("GET /api/chat/rooms", () => {
  it("returns 401 without token", async () => {
    const req = new NextRequest("http://localhost/api/chat/rooms");
    const res = await GET(req);
    expect(res.status).toBe(401);
  });

  it("returns empty list when user has no rooms", async () => {
    mockChatRoomFindMany.mockResolvedValueOnce([]);
    const req = new NextRequest("http://localhost/api/chat/rooms", {
      headers: { authorization: makeAuthHeader(CHAT_USER_ID) },
    });
    const res = await GET(req);
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
    expect(json.data).toEqual([]);
  });

  it("returns rooms with last message and participants", async () => {
    mockChatRoomFindMany.mockResolvedValueOnce([
      {
        ...mockChatRoom,
        messages: [{ ...mockChatMessage, sender: { id: CHAT_USER_ID, name: "Test User" } }],
      },
    ]);
    const req = new NextRequest("http://localhost/api/chat/rooms", {
      headers: { authorization: makeAuthHeader(CHAT_USER_ID) },
    });
    const res = await GET(req);
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.data).toHaveLength(1);
    expect(json.data[0].lastMessage.content).toBe("hello");
    expect(json.data[0].participants[0].id).toBe(CHAT_OTHER_ID);
  });
});

describe("POST /api/chat/rooms", () => {
  it("returns 401 without token", async () => {
    const req = new NextRequest("http://localhost/api/chat/rooms", { method: "POST", body: "{}" });
    const res = await POST(req);
    expect(res.status).toBe(401);
  });

  it("returns 400 when participantId is missing", async () => {
    const req = new NextRequest("http://localhost/api/chat/rooms", {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({}),
    });
    const res = await POST(req);
    expect(res.status).toBe(400);
  });

  it("returns 400 when participantId equals own userId", async () => {
    const req = new NextRequest("http://localhost/api/chat/rooms", {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ participantId: CHAT_USER_ID }),
    });
    const res = await POST(req);
    expect(res.status).toBe(400);
  });

  it("returns 404 when participant user does not exist", async () => {
    mockUserFindUnique.mockResolvedValueOnce(null);
    const req = new NextRequest("http://localhost/api/chat/rooms", {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ participantId: CHAT_OTHER_ID }),
    });
    const res = await POST(req);
    expect(res.status).toBe(404);
  });

  it("returns 403 when participant has blocked the user", async () => {
    mockUserFindUnique.mockResolvedValueOnce(mockChatOtherUser);
    mockUserBlockFindUnique.mockResolvedValueOnce({ blockerId: CHAT_OTHER_ID, blockedId: CHAT_USER_ID });
    const req = new NextRequest("http://localhost/api/chat/rooms", {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ participantId: CHAT_OTHER_ID }),
    });
    const res = await POST(req);
    expect(res.status).toBe(403);
  });

  it("returns existing room if roomKey already exists", async () => {
    mockUserFindUnique.mockResolvedValueOnce(mockChatOtherUser);
    mockUserBlockFindUnique.mockResolvedValueOnce(null);
    mockChatRoomFindUnique.mockResolvedValueOnce(mockChatRoom);
    const req = new NextRequest("http://localhost/api/chat/rooms", {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ participantId: CHAT_OTHER_ID }),
    });
    const res = await POST(req);
    const json = await res.json();
    expect(res.status).toBe(201);
    expect(json.data.id).toBe(CHAT_ROOM_ID);
    expect(mockChatRoomCreate).not.toHaveBeenCalled();
  });

  it("creates a new room when none exists", async () => {
    mockUserFindUnique.mockResolvedValueOnce(mockChatOtherUser);
    mockUserBlockFindUnique.mockResolvedValueOnce(null);
    mockChatRoomFindUnique.mockResolvedValueOnce(null);
    mockChatRoomCreate.mockResolvedValueOnce({ ...mockChatRoom, id: "room-new" });
    const req = new NextRequest("http://localhost/api/chat/rooms", {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ participantId: CHAT_OTHER_ID }),
    });
    const res = await POST(req);
    const json = await res.json();
    expect(res.status).toBe(201);
    expect(json.data.id).toBe("room-new");
    expect(mockChatRoomCreate).toHaveBeenCalledTimes(1);
  });
});