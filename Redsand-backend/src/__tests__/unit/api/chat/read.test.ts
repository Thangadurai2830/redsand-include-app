import { POST } from "@/app/api/chat/rooms/[roomId]/read/route";
import { NextRequest } from "next/server";
import { prisma } from "@/lib/prisma";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";
import { CHAT_USER_ID, CHAT_ROOM_ID, mockChatParticipant } from "@/__tests__/helpers/mockChat";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    chatParticipant: { findUnique: jest.fn(), update: jest.fn() },
  },
}));

const mockFindUnique = prisma.chatParticipant.findUnique as jest.Mock;
const mockUpdate = prisma.chatParticipant.update as jest.Mock;

const makeParams = (roomId: string) => Promise.resolve({ roomId });

beforeAll(() => {
  process.env.JWT_SECRET = "test-secret";
});

beforeEach(() => jest.clearAllMocks());

describe("POST /api/chat/rooms/[roomId]/read", () => {
  it("returns 401 without token", async () => {
    const req = new NextRequest(`http://localhost/api/chat/rooms/${CHAT_ROOM_ID}/read`, { method: "POST" });
    const res = await POST(req, { params: makeParams(CHAT_ROOM_ID) });
    expect(res.status).toBe(401);
  });

  it("returns 404 when user is not a participant", async () => {
    mockFindUnique.mockResolvedValueOnce(null);
    const req = new NextRequest(`http://localhost/api/chat/rooms/${CHAT_ROOM_ID}/read`, {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID) },
    });
    const res = await POST(req, { params: makeParams(CHAT_ROOM_ID) });
    expect(res.status).toBe(404);
  });

  it("marks messages as read and returns 200", async () => {
    mockFindUnique.mockResolvedValueOnce(mockChatParticipant);
    mockUpdate.mockResolvedValueOnce({ ...mockChatParticipant, lastReadAt: new Date() });
    const req = new NextRequest(`http://localhost/api/chat/rooms/${CHAT_ROOM_ID}/read`, {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID) },
    });
    const res = await POST(req, { params: makeParams(CHAT_ROOM_ID) });
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
    expect(mockUpdate).toHaveBeenCalledTimes(1);
  });
});