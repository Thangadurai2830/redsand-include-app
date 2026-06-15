import { NextRequest } from "next/server";
import { POST } from "@/app/api/company/bulk-import/route";
import { COMPANY_USER_ID, COMPANY_ID, PROJECT_ID, UNIT_ID } from "../../../helpers/mockCompany";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    company: { findUnique: jest.fn() },
    project: { upsert: jest.fn(), findFirst: jest.fn(), create: jest.fn() },
    unit: { create: jest.fn() },
  },
}));

import { prisma } from "@/lib/prisma";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth = `Bearer ${jwt.sign({ sub: "owner-456", role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

const mockCompanyFindUnique = prisma.company.findUnique as jest.Mock;
const mockProjectUpsert = prisma.project.upsert as jest.Mock;
const mockProjectFindFirst = prisma.project.findFirst as jest.Mock;
const mockProjectCreate = prisma.project.create as jest.Mock;
const mockUnitCreate = prisma.unit.create as jest.Mock;

const companyStub = { id: COMPANY_ID };
const projectStub = { id: PROJECT_ID };

const validRows = [
  { projectName: "Shree Residency", unitName: "Unit A-101", bhk: 2, area: 1200, price: 5000000, floor: 1 },
  { projectName: "Shree Residency", unitName: "Unit A-102", bhk: 3, area: 1500, price: 7000000, floor: 2 },
];

function makeFormData(content: unknown, filename = "units.json", type = "application/json") {
  const blob = new Blob([JSON.stringify(content)], { type });
  const file = new File([blob], filename, { type });
  const fd = new FormData();
  fd.append("file", file);
  return fd;
}

function req(auth: string, formData: FormData) {
  return new NextRequest("http://localhost/api/company/bulk-import", {
    method: "POST",
    headers: { authorization: auth },
    body: formData,
  });
}

describe("POST /api/company/bulk-import", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockProjectUpsert.mockResolvedValue(projectStub);
    mockProjectFindFirst.mockResolvedValue(projectStub);
    mockProjectCreate.mockResolvedValue(projectStub);
    mockUnitCreate.mockResolvedValue({ id: UNIT_ID });
  });

  it("returns 401 when no auth header", async () => {
    const res = await POST(new NextRequest("http://localhost/api/company/bulk-import", { method: "POST" }));
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await POST(req(ownerAuth, makeFormData(validRows)));
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await POST(req(companyAuth, makeFormData(validRows)));
    expect(res.status).toBe(404);
  });

  it("returns 422 when no file is attached", async () => {
    const r = new NextRequest("http://localhost/api/company/bulk-import", {
      method: "POST",
      headers: { authorization: companyAuth },
      body: new FormData(),
    });
    const res = await POST(r);
    expect(res.status).toBe(422);
    const json = await res.json();
    expect(json.error).toBe("A CSV or JSON file is required");
  });

  it("returns 422 when file is not valid JSON", async () => {
    const blob = new Blob(["not json"], { type: "application/json" });
    const fd = new FormData();
    fd.append("file", new File([blob], "bad.json", { type: "application/json" }));
    const res = await POST(req(companyAuth, fd));
    expect(res.status).toBe(422);
    const json = await res.json();
    expect(json.error).toContain("Invalid file format");
  });

  it("returns 422 when JSON is not an array", async () => {
    const res = await POST(req(companyAuth, makeFormData({ projectName: "X" })));
    expect(res.status).toBe(422);
  });

  it("returns 422 when rows are missing required fields", async () => {
    const badRows = [{ projectName: "X", unitName: "Y" }]; // missing area and price
    const res = await POST(req(companyAuth, makeFormData(badRows)));
    expect(res.status).toBe(422);
    const json = await res.json();
    expect(json.error).toContain("missing required fields");
  });

  it("returns 422 for empty array", async () => {
    const res = await POST(req(companyAuth, makeFormData([])));
    expect(res.status).toBe(422);
    const json = await res.json();
    expect(json.error).toBe("File is empty");
  });

  it("returns 201 and reports correct import counts", async () => {
    const res = await POST(req(companyAuth, makeFormData(validRows)));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.message).toContain("2 unit(s) imported");
    expect(json.message).toContain("1 project(s)");
  });

  it("creates one unit per row", async () => {
    await POST(req(companyAuth, makeFormData(validRows)));
    expect(mockUnitCreate).toHaveBeenCalledTimes(2);
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await POST(req(companyAuth, makeFormData(validRows)));
    expect(res.status).toBe(500);
  });
});
