import { NextRequest } from "next/server";
import { PUT } from "@/app/api/company/projects/[id]/units/[unitId]/route";
import { COMPANY_USER_ID, COMPANY_ID, PROJECT_ID, UNIT_ID, mockUnit } from "../../../helpers/mockCompany";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    company: { findUnique: jest.fn() },
    project: { findFirst: jest.fn() },
    unit: { findFirst: jest.fn(), update: jest.fn() },
  },
}));

import { prisma } from "@/lib/prisma";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth = `Bearer ${jwt.sign({ sub: "owner-456", role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

const mockCompanyFindUnique = prisma.company.findUnique as jest.Mock;
const mockProjectFindFirst = prisma.project.findFirst as jest.Mock;
const mockUnitFindFirst = prisma.unit.findFirst as jest.Mock;
const mockUnitUpdate = prisma.unit.update as jest.Mock;

const companyStub = { id: COMPANY_ID };
const projectStub = { id: PROJECT_ID };
const unitStub = { id: UNIT_ID };
const idParams = Promise.resolve({ id: PROJECT_ID, unitId: UNIT_ID });

const validBody = { name: "Updated Unit", bhk: 3, area: 1400, price: 6000000, floor: 2, status: "ACTIVE" };

function req(auth: string, body?: unknown) {
  return new NextRequest(`http://localhost/api/company/projects/${PROJECT_ID}/units/${UNIT_ID}`, {
    method: "PUT",
    headers: { "Content-Type": "application/json", authorization: auth },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

describe("PUT /api/company/projects/[id]/units/[unitId]", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockProjectFindFirst.mockResolvedValue(projectStub);
    mockUnitFindFirst.mockResolvedValue(unitStub);
    mockUnitUpdate.mockResolvedValue({ ...mockUnit, ...validBody });
  });

  it("returns 401 when no auth header", async () => {
    const r = new NextRequest(`http://localhost/api/company/projects/${PROJECT_ID}/units/${UNIT_ID}`, { method: "PUT" });
    const res = await PUT(r, { params: idParams });
    expect(res.status).toBe(401);
  });

  it("returns 401 for invalid token", async () => {
    const r = new NextRequest(`http://localhost/api/company/projects/${PROJECT_ID}/units/${UNIT_ID}`, {
      method: "PUT",
      headers: { authorization: "Bearer bad-token" },
    });
    const res = await PUT(r, { params: idParams });
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await PUT(req(ownerAuth, validBody), { params: idParams });
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await PUT(req(companyAuth, validBody), { params: idParams });
    expect(res.status).toBe(404);
    const json = await res.json();
    expect(json.error).toBe("Company profile not found");
  });

  it("returns 404 when project belongs to different company", async () => {
    mockProjectFindFirst.mockResolvedValue(null);
    const res = await PUT(req(companyAuth, validBody), { params: idParams });
    expect(res.status).toBe(404);
    const json = await res.json();
    expect(json.error).toBe("Project not found");
  });

  it("returns 404 when unit not found in project", async () => {
    mockUnitFindFirst.mockResolvedValue(null);
    const res = await PUT(req(companyAuth, validBody), { params: idParams });
    expect(res.status).toBe(404);
    const json = await res.json();
    expect(json.error).toBe("Unit not found");
  });

  it("returns 422 for invalid status value", async () => {
    const res = await PUT(req(companyAuth, { ...validBody, status: "COMPLETE" }), { params: idParams });
    expect(res.status).toBe(422);
    const json = await res.json();
    expect(json.error).toBe("Validation failed");
    expect(json.details.status).toBeDefined();
  });

  it("returns 422 for negative area", async () => {
    const res = await PUT(req(companyAuth, { area: -100 }), { params: idParams });
    expect(res.status).toBe(422);
  });

  it("returns 200 and updates unit", async () => {
    const res = await PUT(req(companyAuth, validBody), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.message).toBe("Unit updated successfully");
  });

  it("updates only provided fields (partial update)", async () => {
    await PUT(req(companyAuth, { price: 7000000 }), { params: idParams });
    expect(mockUnitUpdate).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: UNIT_ID },
        data: { price: 7000000 },
      })
    );
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await PUT(req(companyAuth, validBody), { params: idParams });
    expect(res.status).toBe(500);
  });
});
