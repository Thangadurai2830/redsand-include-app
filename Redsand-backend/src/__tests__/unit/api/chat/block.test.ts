import { POST } from "@/app/api/chat/block/route";
import { DELETE } from "@/app/api/chat/block/[userId]/route";
import { NextRequest } from "next/server";
import { prisma } from "@/lib/prisma";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";
import { CHAT_USER_ID, CHAT_OTHER_ID } from "@/__tests__/helpers/mockChat";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    userBlock: { upsert: jest.fn(), findUnique: jest.fn(), delete: jest.fn() },
    user: { findUnique: jest.fn() },
  },
}));

const mockUpsert = prisma.userBlock.upsert as jest.Mock;
const mockBlockFindUnique = prisma.userBlock.findUnique as jest.Mock;
const mockDelete = prisma.userBlock.delete as jest.Mock;
const mockUserFindUnique = prisma.user.findUnique as jest.Mock;

const makeParams = (userId: string) => Promise.resolve({ userId });

beforeAll(() => {
  process.env.JWT_SECRET = "test-secret";
});

beforeEach(() => jest.clearAllMocks());

describe("POST /api/chat/block", () => {
  it("returns 401 without token", async () => {
    const req = new NextRequest("http://localhost/api/chat/block", { method: "POST", body: "{}" });
    const res = await POST(req);
    expect(res.status).toBe(401);
  });

  it("returns 400 when userId is missing", async () => {
    const req = new NextRequest("http://localhost/api/chat/block", {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({}),
    });
    const res = await POST(req);
    expect(res.status).toBe(400);
  });

  it("returns 400 when trying to block yourself", async () => {
    const req = new NextRequest("http://localhost/api/chat/block", {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ userId: CHAT_USER_ID }),
    });
    const res = await POST(req);
    expect(res.status).toBe(400);
  });

  it("returns 404 when target user does not exist", async () => {
    mockUserFindUnique.mockResolvedValueOnce(null);
    const req = new NextRequest("http://localhost/api/chat/block", {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ userId: CHAT_OTHER_ID }),
    });
    const res = await POST(req);
    expect(res.status).toBe(404);
  });

  it("blocks user successfully and returns 200", async () => {
    mockUserFindUnique.mockResolvedValueOnce({ id: CHAT_OTHER_ID });
    mockUpsert.mockResolvedValueOnce({ blockerId: CHAT_USER_ID, blockedId: CHAT_OTHER_ID });
    const req = new NextRequest("http://localhost/api/chat/block", {
      method: "POST",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID), "content-type": "application/json" },
      body: JSON.stringify({ userId: CHAT_OTHER_ID }),
    });
    const res = await POST(req);
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
  });
});

describe("DELETE /api/chat/block/[userId]", () => {
  it("returns 401 without token", async () => {
    const req = new NextRequest(`http://localhost/api/chat/block/${CHAT_OTHER_ID}`, { method: "DELETE" });
    const res = await DELETE(req, { params: makeParams(CHAT_OTHER_ID) });
    expect(res.status).toBe(401);
  });

  it("returns 404 when block does not exist", async () => {
    mockBlockFindUnique.mockResolvedValueOnce(null);
    const req = new NextRequest(`http://localhost/api/chat/block/${CHAT_OTHER_ID}`, {
      method: "DELETE",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID) },
    });
    const res = await DELETE(req, { params: makeParams(CHAT_OTHER_ID) });
    expect(res.status).toBe(404);
  });

  it("unblocks user successfully", async () => {
    mockBlockFindUnique.mockResolvedValueOnce({ blockerId: CHAT_USER_ID, blockedId: CHAT_OTHER_ID });
    mockDelete.mockResolvedValueOnce({});
    const req = new NextRequest(`http://localhost/api/chat/block/${CHAT_OTHER_ID}`, {
      method: "DELETE",
      headers: { authorization: makeAuthHeader(CHAT_USER_ID) },
    });
    const res = await DELETE(req, { params: makeParams(CHAT_OTHER_ID) });
    const json = await res.json();
    expect(res.status).toBe(200);
    expect(json.success).toBe(true);
  });
});