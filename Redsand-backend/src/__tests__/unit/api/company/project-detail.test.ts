import { NextRequest } from "next/server";
import { GET, PUT } from "@/app/api/company/projects/[id]/route";
import { COMPANY_USER_ID, COMPANY_ID, PROJECT_ID, mockProject } from "../../../helpers/mockCompany";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    company: { findUnique: jest.fn() },
    project: { findFirst: jest.fn(), findUnique: jest.fn(), update: jest.fn() },
  },
}));

import { prisma } from "@/lib/prisma";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth = `Bearer ${jwt.sign({ sub: "owner-456", role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

const mockCompanyFindUnique = prisma.company.findUnique as jest.Mock;
const mockProjectFindFirst = prisma.project.findFirst as jest.Mock;
const mockProjectFindUnique = prisma.project.findUnique as jest.Mock;
const mockProjectUpdate = prisma.project.update as jest.Mock;

const companyStub = { id: COMPANY_ID };
const projectStub = { id: PROJECT_ID };
const idParams = Promise.resolve({ id: PROJECT_ID });

function req(method: string, auth: string, body?: unknown) {
  return new NextRequest(`http://localhost/api/company/projects/${PROJECT_ID}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      authorization: auth,
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

const projectWithUnits = { ...mockProject, units: [{ id: "unit-1", name: "A-101", bhk: 2, area: 1200, price: 5000000, floor: 1, status: "PENDING", createdAt: new Date() }] };

// ── GET /api/company/projects/[id] ────────────────────────────────────────────
describe("GET /api/company/projects/[id]", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockProjectFindFirst.mockResolvedValue(projectStub);
    mockProjectFindUnique.mockResolvedValue(projectWithUnits);
  });

  it("returns 401 when no auth header", async () => {
    const r = new NextRequest(`http://localhost/api/company/projects/${PROJECT_ID}`);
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
    const json = await res.json();
    expect(json.error).toBe("Company profile not found");
  });

  it("returns 404 when project not found", async () => {
    mockProjectFindFirst.mockResolvedValue(null);
    const res = await GET(req("GET", companyAuth), { params: idParams });
    expect(res.status).toBe(404);
    const json = await res.json();
    expect(json.error).toBe("Project not found");
  });

  it("returns 200 with project and units", async () => {
    const res = await GET(req("GET", companyAuth), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data.id).toBe(PROJECT_ID);
    expect(json.data.units).toBeDefined();
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await GET(req("GET", companyAuth), { params: idParams });
    expect(res.status).toBe(500);
  });
});

// ── PUT /api/company/projects/[id] ────────────────────────────────────────────
describe("PUT /api/company/projects/[id]", () => {
  const validBody = { name: "Updated Residency", status: "ONGOING" };

  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockProjectFindFirst.mockResolvedValue(projectStub);
    mockProjectUpdate.mockResolvedValue({ ...mockProject, name: "Updated Residency", status: "ONGOING" });
  });

  it("returns 401 when no auth header", async () => {
    const r = new NextRequest(`http://localhost/api/company/projects/${PROJECT_ID}`, { method: "PUT" });
    const res = await PUT(r, { params: idParams });
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await PUT(req("PUT", ownerAuth, validBody), { params: idParams });
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await PUT(req("PUT", companyAuth, validBody), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 404 when project not found or belongs to other company", async () => {
    mockProjectFindFirst.mockResolvedValue(null);
    const res = await PUT(req("PUT", companyAuth, validBody), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 422 for invalid status value", async () => {
    const res = await PUT(req("PUT", companyAuth, { status: "BENDING" }), { params: idParams });
    expect(res.status).toBe(422);
  });

  it("returns 200 and updates project", async () => {
    const res = await PUT(req("PUT", companyAuth, validBody), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.message).toBe("Project updated successfully");
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await PUT(req("PUT", companyAuth, validBody), { params: idParams });
    expect(res.status).toBe(500);
  });
});
