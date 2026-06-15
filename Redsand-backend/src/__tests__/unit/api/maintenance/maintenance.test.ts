import { NextRequest } from "next/server";

jest.mock("../../../helpers/jwt", () => {
  const jwt = require("jsonwebtoken");
  return {
    makeAuthHeader: (sub: string, role = "USER") =>
      `Bearer ${jwt.sign({ sub, role, jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`,
  };
});

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: { findUnique: jest.fn() },
    maintenanceTicket: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
    },
  },
}));

jest.mock("@/lib/socket", () => ({
  emitNotification: jest.fn(),
}));

import { GET, POST } from "@/app/api/maintenance/route";
import {
  GET as GET_ONE,
  PATCH,
  DELETE as DELETE_ONE,
} from "@/app/api/maintenance/[id]/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";
import { emitNotification } from "@/lib/socket";

const mockFindMany    = prisma.maintenanceTicket.findMany as jest.Mock;
const mockFindUnique  = prisma.maintenanceTicket.findUnique as jest.Mock;
const mockCreate      = prisma.maintenanceTicket.create as jest.Mock;
const mockUpdate      = prisma.maintenanceTicket.update as jest.Mock;
const mockDelete      = prisma.maintenanceTicket.delete as jest.Mock;
const mockListingFind = prisma.listing.findUnique as jest.Mock;
const mockEmit        = emitNotification as jest.Mock;

const USER_ID    = "user-aaa-111";
const OWNER_ID   = "owner-bbb-222";
const LISTING_ID = "a1b2c3d4-e5f6-7890-abcd-ef1234567890";
const TICKET_ID  = "b2c3d4e5-f6a7-8901-bcde-f12345678901";

const userAuth  = makeAuthHeader(USER_ID, "USER");
const ownerAuth = makeAuthHeader(OWNER_ID, "OWNER");
const adminAuth = makeAuthHeader("admin-000", "ADMIN");

const activeListing = { id: LISTING_ID, ownerId: OWNER_ID, status: "ACTIVE" };

const ticket = {
  id: TICKET_ID,
  listingId: LISTING_ID,
  raisedBy: USER_ID,
  title: "Leaking tap in bathroom",
  description: "The tap has been dripping for a week.",
  status: "OPEN",
  resolvedAt: null,
  createdAt: new Date(),
  updatedAt: new Date(),
  listing: { address: "12 Main St", city: "Mumbai", locality: "Andheri", type: "FLAT", ownerId: OWNER_ID },
  user: { id: USER_ID, name: "Alice", email: "alice@example.com" },
};

function buildCollectionReq(method: "GET" | "POST", body?: unknown, auth?: string): NextRequest {
  return new NextRequest("http://localhost/api/maintenance", {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(auth ? { authorization: auth } : {}),
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

function buildDetailReq(method: string, id: string, body?: unknown, auth?: string): NextRequest {
  return new NextRequest(`http://localhost/api/maintenance/${id}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(auth ? { authorization: auth } : {}),
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

const detailParams = (id = TICKET_ID) =>
  ({ params: Promise.resolve({ id }) } as { params: Promise<{ id: string }> });

beforeEach(() => jest.clearAllMocks());

// ---------------------------------------------------------------------------
// GET /api/maintenance
// ---------------------------------------------------------------------------
describe("GET /api/maintenance", () => {
  it("returns 401 without auth", async () => {
    expect((await GET(buildCollectionReq("GET"))).status).toBe(401);
  });

  it("returns only the caller's tickets for non-admin", async () => {
    mockFindMany.mockResolvedValue([ticket]);
    const res = await GET(buildCollectionReq("GET", undefined, userAuth));
    expect(res.status).toBe(200);
    expect((await res.json()).data).toHaveLength(1);
    expect(mockFindMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: expect.objectContaining({ raisedBy: USER_ID }) })
    );
  });

  it("returns all tickets for admin", async () => {
    mockFindMany.mockResolvedValue([ticket]);
    const res = await GET(buildCollectionReq("GET", undefined, adminAuth));
    expect(res.status).toBe(200);
    // admin query must NOT filter by raisedBy
    const whereArg = mockFindMany.mock.calls[0][0].where;
    expect(whereArg.raisedBy).toBeUndefined();
  });

  it("returns 500 on DB error", async () => {
    mockFindMany.mockRejectedValue(new Error("DB fail"));
    expect((await GET(buildCollectionReq("GET", undefined, userAuth))).status).toBe(500);
  });
});

// ---------------------------------------------------------------------------
// POST /api/maintenance
// ---------------------------------------------------------------------------
describe("POST /api/maintenance", () => {
  const validBody = { listingId: LISTING_ID, title: "Leaking tap in bathroom", description: "Dripping" };

  it("returns 401 without auth", async () => {
    expect((await POST(buildCollectionReq("POST", validBody))).status).toBe(401);
  });

  it("returns 400 for invalid JSON", async () => {
    const req = new NextRequest("http://localhost/api/maintenance", {
      method: "POST",
      headers: { authorization: userAuth },
      body: "not-json",
    });
    expect((await POST(req)).status).toBe(400);
  });

  it("returns 422 when listingId is missing", async () => {
    const res = await POST(buildCollectionReq("POST", { title: "Fix ceiling" }, userAuth));
    expect(res.status).toBe(422);
    expect((await res.json()).details.listingId).toBeDefined();
  });

  it("returns 422 when title is too short", async () => {
    const res = await POST(buildCollectionReq("POST", { listingId: LISTING_ID, title: "Fix" }, userAuth));
    expect(res.status).toBe(422);
  });

  it("returns 404 when listing not found", async () => {
    mockListingFind.mockResolvedValue(null);
    const res = await POST(buildCollectionReq("POST", validBody, userAuth));
    expect(res.status).toBe(404);
  });

  it("creates ticket and emits notification on success", async () => {
    mockListingFind.mockResolvedValue(activeListing);
    mockCreate.mockResolvedValue(ticket);

    const res = await POST(buildCollectionReq("POST", validBody, userAuth));
    const body = await res.json();

    expect(res.status).toBe(201);
    expect(body.success).toBe(true);
    expect(body.data.id).toBe(TICKET_ID);
    expect(mockEmit).toHaveBeenCalledWith(
      OWNER_ID,
      expect.objectContaining({ type: "MAINTENANCE", ticketId: TICKET_ID })
    );
  });

  it("returns 500 on DB error", async () => {
    mockListingFind.mockRejectedValue(new Error("DB fail"));
    expect((await POST(buildCollectionReq("POST", validBody, userAuth))).status).toBe(500);
  });
});

// ---------------------------------------------------------------------------
// GET /api/maintenance/:id
// ---------------------------------------------------------------------------
describe("GET /api/maintenance/:id", () => {
  it("returns 401 without auth", async () => {
    expect((await GET_ONE(buildDetailReq("GET", TICKET_ID), detailParams())).status).toBe(401);
  });

  it("returns 404 for missing ticket", async () => {
    mockFindUnique.mockResolvedValue(null);
    const res = await GET_ONE(buildDetailReq("GET", TICKET_ID, undefined, userAuth), detailParams());
    expect(res.status).toBe(404);
  });

  it("returns 403 when caller is neither raiser nor owner nor admin", async () => {
    mockFindUnique.mockResolvedValue(ticket);
    const stranger = makeAuthHeader("stranger-999", "USER");
    const res = await GET_ONE(buildDetailReq("GET", TICKET_ID, undefined, stranger), detailParams());
    expect(res.status).toBe(403);
  });

  it("returns ticket for raiser", async () => {
    mockFindUnique.mockResolvedValue(ticket);
    const res = await GET_ONE(buildDetailReq("GET", TICKET_ID, undefined, userAuth), detailParams());
    expect(res.status).toBe(200);
    expect((await res.json()).data.id).toBe(TICKET_ID);
  });

  it("returns ticket for listing owner", async () => {
    mockFindUnique.mockResolvedValue(ticket);
    const res = await GET_ONE(buildDetailReq("GET", TICKET_ID, undefined, ownerAuth), detailParams());
    expect(res.status).toBe(200);
  });
});

// ---------------------------------------------------------------------------
// PATCH /api/maintenance/:id
// ---------------------------------------------------------------------------
describe("PATCH /api/maintenance/:id", () => {
  const existingTicket = {
    raisedBy: USER_ID,
    status: "OPEN",
    title: "Leaking tap in bathroom",
    listing: { ownerId: OWNER_ID },
  };

  it("returns 401 without auth", async () => {
    expect(
      (await PATCH(buildDetailReq("PATCH", TICKET_ID, { status: "IN_PROGRESS" }), detailParams())).status
    ).toBe(401);
  });

  it("returns 404 for missing ticket", async () => {
    mockFindUnique.mockResolvedValue(null);
    const res = await PATCH(
      buildDetailReq("PATCH", TICKET_ID, { status: "IN_PROGRESS" }, ownerAuth),
      detailParams()
    );
    expect(res.status).toBe(404);
  });

  it("returns 409 when ticket is already CLOSED", async () => {
    mockFindUnique.mockResolvedValue({ ...existingTicket, status: "CLOSED" });
    const res = await PATCH(
      buildDetailReq("PATCH", TICKET_ID, { status: "IN_PROGRESS" }, ownerAuth),
      detailParams()
    );
    expect(res.status).toBe(409);
  });

  it("returns 403 when non-raiser tries to edit title", async () => {
    mockFindUnique.mockResolvedValue(existingTicket);
    const res = await PATCH(
      buildDetailReq("PATCH", TICKET_ID, { title: "New title here" }, ownerAuth),
      detailParams()
    );
    expect(res.status).toBe(403);
  });

  it("updates status and emits notification", async () => {
    mockFindUnique.mockResolvedValue(existingTicket);
    mockUpdate.mockResolvedValue({ ...ticket, status: "IN_PROGRESS" });

    const res = await PATCH(
      buildDetailReq("PATCH", TICKET_ID, { status: "IN_PROGRESS" }, ownerAuth),
      detailParams()
    );
    expect(res.status).toBe(200);
    expect((await res.json()).data.status).toBe("IN_PROGRESS");
    expect(mockEmit).toHaveBeenCalledWith(
      USER_ID,
      expect.objectContaining({ type: "MAINTENANCE" })
    );
  });
});

// ---------------------------------------------------------------------------
// DELETE /api/maintenance/:id
// ---------------------------------------------------------------------------
describe("DELETE /api/maintenance/:id", () => {
  const openTicket = {
    raisedBy: USER_ID,
    status: "OPEN",
    title: "Leaking tap in bathroom",
    listing: { ownerId: OWNER_ID },
  };

  it("returns 401 without auth", async () => {
    expect((await DELETE_ONE(buildDetailReq("DELETE", TICKET_ID), detailParams())).status).toBe(401);
  });

  it("returns 404 for missing ticket", async () => {
    mockFindUnique.mockResolvedValue(null);
    expect(
      (await DELETE_ONE(buildDetailReq("DELETE", TICKET_ID, undefined, userAuth), detailParams())).status
    ).toBe(404);
  });

  it("returns 403 for non-raiser non-admin", async () => {
    mockFindUnique.mockResolvedValue(openTicket);
    const stranger = makeAuthHeader("stranger-999", "USER");
    expect(
      (await DELETE_ONE(buildDetailReq("DELETE", TICKET_ID, undefined, stranger), detailParams())).status
    ).toBe(403);
  });

  it("returns 409 for RESOLVED ticket", async () => {
    mockFindUnique.mockResolvedValue({ ...openTicket, status: "RESOLVED" });
    expect(
      (await DELETE_ONE(buildDetailReq("DELETE", TICKET_ID, undefined, userAuth), detailParams())).status
    ).toBe(409);
  });

  it("deletes ticket and notifies owner", async () => {
    mockFindUnique.mockResolvedValue(openTicket);
    mockDelete.mockResolvedValue({});

    const res = await DELETE_ONE(
      buildDetailReq("DELETE", TICKET_ID, undefined, userAuth),
      detailParams()
    );
    expect(res.status).toBe(200);
    expect((await res.json()).success).toBe(true);
    expect(mockDelete).toHaveBeenCalledWith({ where: { id: TICKET_ID } });
    expect(mockEmit).toHaveBeenCalledWith(
      OWNER_ID,
      expect.objectContaining({ type: "MAINTENANCE" })
    );
  });
});
