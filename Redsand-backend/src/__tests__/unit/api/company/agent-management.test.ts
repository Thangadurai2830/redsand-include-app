import { NextRequest } from "next/server";
import { PUT, PATCH, DELETE } from "@/app/api/company/agents/[id]/route";
import { COMPANY_USER_ID, COMPANY_ID, AGENT_ID, mockAgent } from "../../../helpers/mockCompany";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    company: { findUnique: jest.fn() },
    agent:   { update: jest.fn(), delete: jest.fn() },
  },
}));

jest.mock("@/modules/company/service", () => ({
  updateAgent: jest.fn(),
  deleteAgent: jest.fn(),
}));

import { prisma } from "@/lib/prisma";
import * as service from "@/modules/company/service";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth   = `Bearer ${jwt.sign({ sub: "other-456",    role: "OWNER",   jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

const mockCompanyFindUnique = prisma.company.findUnique as jest.Mock;
const mockUpdateAgent = service.updateAgent as jest.Mock;
const mockDeleteAgent = service.deleteAgent as jest.Mock;

const companyStub   = { id: COMPANY_ID };
const idParams      = Promise.resolve({ id: AGENT_ID });

function req(method: string, auth: string, body?: unknown) {
  return new NextRequest(`http://localhost/api/company/agents/${AGENT_ID}`, {
    method,
    headers: { "Content-Type": "application/json", authorization: auth },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

function noAuth(method: string) {
  return new NextRequest(`http://localhost/api/company/agents/${AGENT_ID}`, { method });
}

// ── PUT /api/company/agents/[id] ──────────────────────────────────────────────
describe("PUT /api/company/agents/[id]", () => {
  const updatedAgent = { ...mockAgent, name: "Suresh Patel", isActive: false };

  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockUpdateAgent.mockResolvedValue(updatedAgent);
  });

  it("returns 401 when no auth header", async () => {
    const res = await PUT(noAuth("PUT"), { params: idParams });
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await PUT(req("PUT", ownerAuth, { name: "X" }), { params: idParams });
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await PUT(req("PUT", companyAuth, { name: "X" }), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 404 when agent not found or not owned by company", async () => {
    mockUpdateAgent.mockRejectedValue(Object.assign(new Error("Agent not found"), { status: 404 }));
    const res = await PUT(req("PUT", companyAuth, { name: "X" }), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 200 and updates agent name", async () => {
    const res = await PUT(req("PUT", companyAuth, { name: "Suresh Patel" }), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data.name).toBe("Suresh Patel");
  });

  it("returns 200 and deactivates agent (isActive: false)", async () => {
    const res = await PUT(req("PUT", companyAuth, { isActive: false }), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data.isActive).toBe(false);
  });

  it("returns 200 and reactivates agent (isActive: true)", async () => {
    mockUpdateAgent.mockResolvedValue({ ...mockAgent, isActive: true });
    const res = await PUT(req("PUT", companyAuth, { isActive: true }), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data.isActive).toBe(true);
  });

  it("calls updateAgent service with correct company and agent ids", async () => {
    await PUT(req("PUT", companyAuth, { name: "Suresh Patel" }), { params: idParams });
    expect(mockUpdateAgent).toHaveBeenCalledWith(COMPANY_ID, AGENT_ID, expect.objectContaining({ name: "Suresh Patel" }));
  });

  it("PATCH is an alias for PUT", async () => {
    const res = await PATCH(req("PATCH", companyAuth, { phone: "9111111111" }), { params: idParams });
    expect(res.status).toBe(200);
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await PUT(req("PUT", companyAuth, { name: "X" }), { params: idParams });
    expect(res.status).toBe(500);
  });
});

// ── DELETE /api/company/agents/[id] ───────────────────────────────────────────
describe("DELETE /api/company/agents/[id]", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockDeleteAgent.mockResolvedValue(undefined);
  });

  it("returns 401 when no auth header", async () => {
    const res = await DELETE(noAuth("DELETE"), { params: idParams });
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await DELETE(req("DELETE", ownerAuth), { params: idParams });
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await DELETE(req("DELETE", companyAuth), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 404 when agent not found or not owned by company", async () => {
    mockDeleteAgent.mockRejectedValue(Object.assign(new Error("Agent not found"), { status: 404 }));
    const res = await DELETE(req("DELETE", companyAuth), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 200 and confirms agent removal", async () => {
    const res = await DELETE(req("DELETE", companyAuth), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.message).toBe("Agent removed");
  });

  it("calls deleteAgent service with correct companyId and agentId", async () => {
    await DELETE(req("DELETE", companyAuth), { params: idParams });
    expect(mockDeleteAgent).toHaveBeenCalledWith(COMPANY_ID, AGENT_ID);
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await DELETE(req("DELETE", companyAuth), { params: idParams });
    expect(res.status).toBe(500);
  });
});
