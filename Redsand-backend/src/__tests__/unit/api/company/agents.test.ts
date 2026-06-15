import { NextRequest } from "next/server";
import { GET, POST } from "@/app/api/company/agents/route";
import { COMPANY_USER_ID, COMPANY_ID, mockAgent } from "../../../helpers/mockCompany";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    company: { findUnique: jest.fn() },
    agent: { findMany: jest.fn(), create: jest.fn() },
  },
}));

import { prisma } from "@/lib/prisma";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth = `Bearer ${jwt.sign({ sub: "owner-456", role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

const mockCompanyFindUnique = prisma.company.findUnique as jest.Mock;
const mockAgentFindMany = prisma.agent.findMany as jest.Mock;
const mockAgentCreate = prisma.agent.create as jest.Mock;

const companyStub = { id: COMPANY_ID };
const validAgent = { name: "Ravi Kumar", email: "ravi@shreebuilders.com", phone: "9876543210" };

function req(method: string, auth: string, body?: unknown) {
  return new NextRequest("http://localhost/api/company/agents", {
    method,
    headers: { "Content-Type": "application/json", authorization: auth },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

// ── GET /api/company/agents ───────────────────────────────────────────────────
describe("GET /api/company/agents", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockAgentFindMany.mockResolvedValue([mockAgent]);
  });

  it("returns 401 when no auth header", async () => {
    const res = await GET(new NextRequest("http://localhost/api/company/agents"));
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await GET(req("GET", ownerAuth));
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await GET(req("GET", companyAuth));
    expect(res.status).toBe(404);
  });

  it("returns 200 with agents list", async () => {
    const res = await GET(req("GET", companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data).toHaveLength(1);
    expect(json.data[0].id).toBe(mockAgent.id);
  });

  it("returns empty array when no agents", async () => {
    mockAgentFindMany.mockResolvedValue([]);
    const res = await GET(req("GET", companyAuth));
    const json = await res.json();
    expect(json.data).toEqual([]);
  });

  it("queries agents filtered by companyId", async () => {
    await GET(req("GET", companyAuth));
    expect(mockAgentFindMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: { companyId: COMPANY_ID } })
    );
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await GET(req("GET", companyAuth));
    expect(res.status).toBe(500);
  });
});

// ── POST /api/company/agents ──────────────────────────────────────────────────
describe("POST /api/company/agents", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockAgentCreate.mockResolvedValue(mockAgent);
  });

  it("returns 401 when no auth header", async () => {
    const res = await POST(new NextRequest("http://localhost/api/company/agents", { method: "POST" }));
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await POST(req("POST", ownerAuth, validAgent));
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await POST(req("POST", companyAuth, validAgent));
    expect(res.status).toBe(404);
  });

  it("returns 422 when name is too short", async () => {
    const res = await POST(req("POST", companyAuth, { ...validAgent, name: "A" }));
    expect(res.status).toBe(422);
  });

  it("returns 422 for invalid email", async () => {
    const res = await POST(req("POST", companyAuth, { ...validAgent, email: "not-an-email" }));
    expect(res.status).toBe(422);
    const json = await res.json();
    expect(json.details.email).toBeDefined();
  });

  it("returns 422 when phone is missing", async () => {
    const res = await POST(req("POST", companyAuth, { name: "Ravi Kumar", email: "ravi@test.com" }));
    expect(res.status).toBe(422);
  });

  it("returns 201 and creates agent", async () => {
    const res = await POST(req("POST", companyAuth, validAgent));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.message).toBe("Agent added successfully");
    expect(json.data.id).toBe(mockAgent.id);
  });

  it("creates agent linked to correct company", async () => {
    await POST(req("POST", companyAuth, validAgent));
    expect(mockAgentCreate).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ companyId: COMPANY_ID }),
      })
    );
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await POST(req("POST", companyAuth, validAgent));
    expect(res.status).toBe(500);
  });
});
