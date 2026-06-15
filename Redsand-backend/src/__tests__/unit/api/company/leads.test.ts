import { NextRequest } from "next/server";
import { GET } from "@/app/api/company/leads/route";
import { COMPANY_USER_ID, COMPANY_ID, mockLead } from "../../../helpers/mockCompany";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    company: { findUnique: jest.fn() },
    lead: { findMany: jest.fn(), count: jest.fn() },
  },
}));

import { prisma } from "@/lib/prisma";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth = `Bearer ${jwt.sign({ sub: "owner-456", role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

const mockCompanyFindUnique = prisma.company.findUnique as jest.Mock;
const mockLeadFindMany = prisma.lead.findMany as jest.Mock;
const mockLeadCount = prisma.lead.count as jest.Mock;

const companyStub = { id: COMPANY_ID };

function req(auth: string) {
  return new NextRequest("http://localhost/api/company/leads", {
    headers: { authorization: auth },
  });
}

describe("GET /api/company/leads", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockLeadFindMany.mockResolvedValue([mockLead]);
    mockLeadCount.mockResolvedValue(1);
  });

  it("returns 401 when no auth header", async () => {
    const res = await GET(new NextRequest("http://localhost/api/company/leads"));
    expect(res.status).toBe(401);
  });

  it("returns 401 for invalid token", async () => {
    const r = new NextRequest("http://localhost/api/company/leads", {
      headers: { authorization: "Bearer invalid" },
    });
    const res = await GET(r);
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await GET(req(ownerAuth));
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await GET(req(companyAuth));
    expect(res.status).toBe(404);
  });

  it("returns 200 with leads and meta", async () => {
    const res = await GET(req(companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data).toHaveLength(1);
    expect(json.meta.total).toBe(1);
  });

  it("returns empty leads when no leads exist", async () => {
    mockLeadFindMany.mockResolvedValue([]);
    mockLeadCount.mockResolvedValue(0);
    const res = await GET(req(companyAuth));
    const json = await res.json();
    expect(json.data).toEqual([]);
    expect(json.meta.total).toBe(0);
  });

  it("filters leads by company owner listings", async () => {
    await GET(req(companyAuth));
    expect(mockLeadFindMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { listing: { ownerId: COMPANY_USER_ID } },
      })
    );
  });

  it("includes buyer and listing details in response", async () => {
    const res = await GET(req(companyAuth));
    const json = await res.json();
    expect(json.data[0].buyer).toBeDefined();
    expect(json.data[0].listing).toBeDefined();
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await GET(req(companyAuth));
    expect(res.status).toBe(500);
  });
});
