import { NextRequest } from "next/server";
import { GET, POST } from "@/app/api/company/projects/[id]/units/route";
import { COMPANY_USER_ID, COMPANY_ID, PROJECT_ID, UNIT_ID, mockUnit } from "../../../helpers/mockCompany";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    company: { findUnique: jest.fn() },
    project: { findFirst: jest.fn() },
    unit: { findMany: jest.fn(), create: jest.fn() },
  },
}));

import { prisma } from "@/lib/prisma";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth = `Bearer ${jwt.sign({ sub: "owner-456", role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

const mockCompanyFindUnique = prisma.company.findUnique as jest.Mock;
const mockProjectFindFirst = prisma.project.findFirst as jest.Mock;
const mockUnitFindMany = prisma.unit.findMany as jest.Mock;
const mockUnitCreate = prisma.unit.create as jest.Mock;

const companyStub = { id: COMPANY_ID };
const projectStub = { id: PROJECT_ID };
const idParams = Promise.resolve({ id: PROJECT_ID });

const validUnit = { name: "Unit A-101", bhk: 2, area: 1200, price: 5000000, floor: 1 };

function req(method: string, auth: string, body?: unknown) {
  return new NextRequest(`http://localhost/api/company/projects/${PROJECT_ID}/units`, {
    method,
    headers: { "Content-Type": "application/json", authorization: auth },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

// ── GET /api/company/projects/[id]/units ──────────────────────────────────────
describe("GET /api/company/projects/[id]/units", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockProjectFindFirst.mockResolvedValue(projectStub);
    mockUnitFindMany.mockResolvedValue([mockUnit]);
  });

  it("returns 401 when no auth header", async () => {
    const r = new NextRequest(`http://localhost/api/company/projects/${PROJECT_ID}/units`);
    const res = await GET(r, { params: idParams });
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await GET(req("GET", ownerAuth), { params: idParams });
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await GET(req("GET", companyAuth), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 404 when project not found", async () => {
    mockProjectFindFirst.mockResolvedValue(null);
    const res = await GET(req("GET", companyAuth), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 200 with units list", async () => {
    const res = await GET(req("GET", companyAuth), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data).toHaveLength(1);
    expect(json.data[0].id).toBe(UNIT_ID);
  });

  it("returns empty array when no units", async () => {
    mockUnitFindMany.mockResolvedValue([]);
    const res = await GET(req("GET", companyAuth), { params: idParams });
    const json = await res.json();
    expect(json.data).toEqual([]);
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await GET(req("GET", companyAuth), { params: idParams });
    expect(res.status).toBe(500);
  });
});

// ── POST /api/company/projects/[id]/units ─────────────────────────────────────
describe("POST /api/company/projects/[id]/units", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockProjectFindFirst.mockResolvedValue(projectStub);
    mockUnitCreate.mockResolvedValue(mockUnit);
  });

  it("returns 401 when no auth header", async () => {
    const r = new NextRequest(`http://localhost/api/company/projects/${PROJECT_ID}/units`, { method: "POST" });
    const res = await POST(r, { params: idParams });
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await POST(req("POST", ownerAuth, validUnit), { params: idParams });
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await POST(req("POST", companyAuth, validUnit), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 422 when name is missing", async () => {
    const res = await POST(req("POST", companyAuth, { area: 1200, price: 5000000 }), { params: idParams });
    expect(res.status).toBe(422);
  });

  it("returns 422 when area is zero or negative", async () => {
    const res = await POST(req("POST", companyAuth, { ...validUnit, area: 0 }), { params: idParams });
    expect(res.status).toBe(422);
  });

  it("returns 422 when price is below minimum", async () => {
    const res = await POST(req("POST", companyAuth, { ...validUnit, price: 50 }), { params: idParams });
    expect(res.status).toBe(422);
  });

  it("returns 201 and creates unit", async () => {
    const res = await POST(req("POST", companyAuth, validUnit), { params: idParams });
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.message).toBe("Unit added successfully");
    expect(json.data.id).toBe(UNIT_ID);
  });

  it("creates unit linked to correct project", async () => {
    await POST(req("POST", companyAuth, validUnit), { params: idParams });
    expect(mockUnitCreate).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ projectId: PROJECT_ID }),
      })
    );
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await POST(req("POST", companyAuth, validUnit), { params: idParams });
    expect(res.status).toBe(500);
  });
});
