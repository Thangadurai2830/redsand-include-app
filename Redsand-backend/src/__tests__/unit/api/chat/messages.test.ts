import { GET, POST } from "@/app/api/chat/rooms/[roomId]/messages/route";
import { NextRequest } from "next/server";
import { prisma } from "@/lib/prisma";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";
import { CHAT_USER_ID, CHAT_ROOM_ID, mockChatMessage, mockChatParticipant } from "@/__tests__/helpers/mockChat";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    chatParticipant: { findUnique: jest.fn(), findMany: jest.fn() },
    chatMessage: { findMany: jest.fn(), count: jest.fn(), create: jest.fn() },
    chatRoom: { update: jest.fn() },
    userBlock: { findUnique: jest.fn() },
    $transaction: jest.fn(),
  },
}));

const mockParticipantFindUnique = prisma.chatParticipant.findUnique as jest.Mock;
const mockParticipantFindMany = prisma.chatParticipant.findMany as jest.Mock;
const mockMessageFindMany = prisma.chatMessage.findMany as jest.Mock;
const mockMessageCount = prisma.chatMessage.count as jest.Mock;
const mockUserBlockFindUnique = prisma.userBlock.findUnique as jest.Mock;
const mockTransaction = prisma.$transaction as jest.Mock;

const makeParams = (roomId: string) => Promise.resolve({ roomId });

beforeAll(() => {
  process.env.JWT_SECRET = "test-secret";
});

beforeEach(() => jest.clearAllMocks());

describe("GET /api/chat/rooms/[roomId]/messages", () => {
  it("returns 401 without token", async () => {
    const req = new NextRequest(`http://localhost/api/chat/rooms/${CHAT_ROOM_ID}/messages`);
    const res = await GET(req, { params: makeParams(CHAT_ROOM_ID) });
    expect(res.status).toBe(401);
  });

  it("returns 404 when user is not a participant", async () => {
    mockParticipantFindUnique.mockResolvedValueOnce(null);
    const req = new NextRequest(`http://localhost/api/chat/rooms/${CHAT_ROOM_ID}/messages`, {
      headers: { authorization: makeAuthHeader(CHAT_USER_ID) },
    });
    const res = await GET(req, { params: makeParams(CHAT_ROOM_ID) });
    expect(res.status).toBe(404);
  });

  it("returns paginated messages in chronological order", async () => {
    const msg1 = { ...mockChatMessage, id: "m1", createdAt: new Date("2024-01-01T10:00:00Z") };
    const msg2 = { ...mockChatMessage, id: "m2", createdAt: new Date("2024-01-01T11:00:00Z") };
    mockParticipantFindUnique.mockResolvedValueOnce(mockChatParticipant);
    mockMessageFindMany.mockResolvedValueOnce([msg2, msg1]);
    mockMessageCount.mockResolvedValueOnce(2);
    const req = new NextRequest(`http://localhost/api/chat/rooms/${CHAT_ROOM_ID}/messages?page=1&limit=50`, {
      headers: { authorization: makeAuthHeader(CHAT_USER_ID) },
    });
    const res = await GET(req, { params: makeParams(CHAT_ROOM_ID) });
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
    expect(json.data).toHaveLength(2);
    expect(json.data[0].id).toBe("m1");
    expect(json.pagination.total).toBe(2);
  });
});

describe("POST /api/chat/rooms/[roomId]/messages", () => {
  it("returns 401 without token", async () => {
    const req = new NextRequest(`http://localhost/api/chat/rooms/${CHAT_ROOM_ID}/messages`, {
      method: "POST",
      body: "{}",
    });
    const res = await POST(req, { params: makeParams(CHAT_ROOM_ID) });
    expect(res.status).toBe(401);
  });

  it("returns 404 when user is not a participant", async () => {
    mockParticipantFindUnique.mockResolvedValueOnce(null);
    const req = new NextRequest(`http://localhost/api/chat/rooms/${CHAT_ROOM_ID}/messages`, {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ content: "hello" }),
    });
    const res = await POST(req, { params: makeParams(CHAT_ROOM_ID) });
    expect(res.status).toBe(404);
  });

  it("returns 400 when content is empty", async () => {
    mockParticipantFindUnique.mockResolvedValueOnce(mockChatParticipant);
    const req = new NextRequest(`http://localhost/api/chat/rooms/${CHAT_ROOM_ID}/messages`, {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ content: "   " }),
    });
    const res = await POST(req, { params: makeParams(CHAT_ROOM_ID) });
    expect(res.status).toBe(400);
  });

  it("returns 403 when sender is blocked by another participant", async () => {
    mockParticipantFindUnique.mockResolvedValueOnce(mockChatParticipant);
    mockParticipantFindMany.mockResolvedValueOnce([{ userId: "other-user" }]);
    mockUserBlockFindUnique.mockResolvedValueOnce({ blockerId: "other-user", blockedId: CHAT_USER_ID });
    const req = new NextRequest(`http://localhost/api/chat/rooms/${CHAT_ROOM_ID}/messages`, {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ content: "hello" }),
    });
    const res = await POST(req, { params: makeParams(CHAT_ROOM_ID) });
    expect(res.status).toBe(403);
  });

  it("creates message and returns 201", async () => {
    mockParticipantFindUnique.mockResolvedValueOnce(mockChatParticipant);
    mockParticipantFindMany.mockResolvedValueOnce([]);
    mockTransaction.mockResolvedValueOnce([mockChatMessage, {}]);
    const req = new NextRequest(`http://localhost/api/chat/rooms/${CHAT_ROOM_ID}/messages`, {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ content: "hello" }),
    });
    const res = await POST(req, { params: makeParams(CHAT_ROOM_ID) });
    const json = await res.json();
    expect(res.status).toBe(201);
    expect(json.success).toBe(true);
    expect(json.data.content).toBe("hello");
  });

  it("defaults type to TEXT when invalid type is provided", async () => {
    mockParticipantFindUnique.mockResolvedValueOnce(mockChatParticipant);
    mockParticipantFindMany.mockResolvedValueOnce([]);
    mockTransaction.mockResolvedValueOnce([{ ...mockChatMessage, type: "TEXT" }, {}]);
    const req = new NextRequest(`http://localhost/api/chat/rooms/${CHAT_ROOM_ID}/messages`, {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ content: "hi", type: "INVALID" }),
    });
    const res = await POST(req, { params: makeParams(CHAT_ROOM_ID) });
    expect(res.status).toBe(201);
  });
});