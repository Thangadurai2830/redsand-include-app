import { GET } from "@/app/api/chat/conversations/route";
import { NextRequest } from "next/server";
import { prisma } from "@/lib/prisma";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";
import { CHAT_USER_ID, CHAT_OTHER_ID, mockChatRoom, mockChatMessage } from "@/__tests__/helpers/mockChat";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    chatRoom: { findMany: jest.fn() },
    chatMessage: { count: jest.fn() },
    // route uses $queryRaw for unread count per room
    $queryRaw: jest.fn(),
  },
}));

const mockChatRoomFindMany = prisma.chatRoom.findMany as jest.Mock;
const mockQueryRaw = prisma.$queryRaw as jest.Mock;

beforeAll(() => {
  process.env.JWT_SECRET = "test-secret";
});

beforeEach(() => jest.clearAllMocks());

describe("GET /api/chat/conversations", () => {
  it("returns 401 without token", async () => {
    const req = new NextRequest("http://localhost/api/chat/conversations");
    const res = await GET(req);
    expect(res.status).toBe(401);
  });

  it("returns empty list when user has no rooms", async () => {
    mockChatRoomFindMany.mockResolvedValueOnce([]);
    const req = new NextRequest("http://localhost/api/chat/conversations", {
      headers: { authorization: makeAuthHeader(CHAT_USER_ID) },
    });
    const res = await GET(req);
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
    expect(json.data).toEqual([]);
  });

  it("returns conversations with unread count", async () => {
    mockChatRoomFindMany.mockResolvedValueOnce([
      {
        ...mockChatRoom,
        messages: [{ ...mockChatMessage, senderId: CHAT_OTHER_ID, sender: { id: CHAT_OTHER_ID, name: "Other User" } }],
      },
    ]);
    // Route uses $queryRaw → returns UnreadRow[]: { roomId, count: bigint }
    mockQueryRaw.mockResolvedValueOnce([{ roomId: mockChatRoom.id, count: BigInt(3) }]);
    const req = new NextRequest("http://localhost/api/chat/conversations", {
      headers: { authorization: makeAuthHeader(CHAT_USER_ID) },
    });
    const res = await GET(req);
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.data).toHaveLength(1);
    expect(json.data[0].unreadCount).toBe(3);
    expect(json.data[0].lastMessage.content).toBe("hello");
  });

  it("returns null lastMessage when room has no messages", async () => {
    mockChatRoomFindMany.mockResolvedValueOnce([{ ...mockChatRoom, messages: [] }]);
    // No unread messages → empty $queryRaw result
    mockQueryRaw.mockResolvedValueOnce([]);
    const req = new NextRequest("http://localhost/api/chat/conversations", {
      headers: { authorization: makeAuthHeader(CHAT_USER_ID) },
    });
    const res = await GET(req);
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.data[0].lastMessage).toBeNull();
    expect(json.data[0].unreadCount).toBe(0);
  });
});