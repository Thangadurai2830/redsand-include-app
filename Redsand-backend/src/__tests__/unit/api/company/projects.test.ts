import { NextRequest } from "next/server";
import { GET, POST } from "@/app/api/company/projects/route";
import { COMPANY_USER_ID, COMPANY_ID, mockProject } from "../../../helpers/mockCompany";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    company: { findUnique: jest.fn() },
    project: { findMany: jest.fn(), create: jest.fn() },
  },
}));

import { prisma } from "@/lib/prisma";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth = `Bearer ${jwt.sign({ sub: "owner-456", role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

const mockCompanyFindUnique = prisma.company.findUnique as jest.Mock;
const mockProjectFindMany = prisma.project.findMany as jest.Mock;
const mockProjectCreate = prisma.project.create as jest.Mock;

const companyStub = { id: COMPANY_ID };

function req(method: string, auth: string, body?: unknown) {
  return new NextRequest("http://localhost/api/company/projects", {
    method,
    headers: {
      "Content-Type": "application/json",
      authorization: auth,
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

const validProject = {
  name: "Shree Residency",
  description: "Luxury apartments",
  launchDate: "2026-06-01T00:00:00.000Z",
  phase: "Foundation",
  status: "UPCOMING",
};

// ── GET /api/company/projects ─────────────────────────────────────────────────
describe("GET /api/company/projects", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockProjectFindMany.mockResolvedValue([mockProject]);
  });

  it("returns 401 when no auth header", async () => {
    const res = await GET(new NextRequest("http://localhost/api/company/projects"));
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

  it("returns 200 with projects list", async () => {
    const res = await GET(req("GET", companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data).toHaveLength(1);
    expect(json.data[0].id).toBe(mockProject.id);
  });

  it("returns empty array when no projects", async () => {
    mockProjectFindMany.mockResolvedValue([]);
    const res = await GET(req("GET", companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data).toEqual([]);
  });

  it("queries projects filtered by companyId", async () => {
    await GET(req("GET", companyAuth));
    expect(mockProjectFindMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: { companyId: COMPANY_ID } })
    );
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await GET(req("GET", companyAuth));
    expect(res.status).toBe(500);
  });
});

// ── POST /api/company/projects ────────────────────────────────────────────────
describe("POST /api/company/projects", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockProjectCreate.mockResolvedValue(mockProject);
  });

  it("returns 401 when no auth header", async () => {
    const res = await POST(new NextRequest("http://localhost/api/company/projects", { method: "POST" }));
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await POST(req("POST", ownerAuth, validProject));
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await POST(req("POST", companyAuth, validProject));
    expect(res.status).toBe(404);
  });

  it("returns 422 when name is missing", async () => {
    const res = await POST(req("POST", companyAuth, { description: "No name" }));
    expect(res.status).toBe(422);
    const json = await res.json();
    expect(json.error).toBe("Validation failed");
  });

  it("returns 422 for invalid status", async () => {
    const res = await POST(req("POST", companyAuth, { ...validProject, status: "INVALID" }));
    expect(res.status).toBe(422);
  });

  it("returns 201 and creates project", async () => {
    const res = await POST(req("POST", companyAuth, validProject));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.message).toBe("Project created successfully");
    expect(json.data.id).toBe(mockProject.id);
  });

  it("creates project with correct companyId", async () => {
    await POST(req("POST", companyAuth, validProject));
    expect(mockProjectCreate).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ companyId: COMPANY_ID }),
      })
    );
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await POST(req("POST", companyAuth, validProject));
    expect(res.status).toBe(500);
  });
});
