import { NextRequest } from "next/server";
import { GET, POST } from "@/app/api/company/campaigns/route";
import { GET as getCampaign, PUT, PATCH, DELETE } from "@/app/api/company/campaigns/[id]/route";
import { COMPANY_USER_ID, COMPANY_ID } from "../../../helpers/mockCompany";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    company:  { findUnique: jest.fn() },
    campaign: { findMany: jest.fn(), findFirst: jest.fn(), create: jest.fn(), update: jest.fn(), delete: jest.fn(), count: jest.fn() },
  },
}));

jest.mock("@/modules/company/service", () => ({
  createCampaign:      jest.fn(),
  getCompanyCampaigns: jest.fn(),
  updateCampaign:      jest.fn(),
  deleteCampaign:      jest.fn(),
}));

import { prisma } from "@/lib/prisma";
import * as service from "@/modules/company/service";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth   = `Bearer ${jwt.sign({ sub: "other-456",    role: "OWNER",   jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

const CAMPAIGN_ID = "campaign-abc";
const companyStub = { id: COMPANY_ID };

const campaignFull = {
  id:        CAMPAIGN_ID,
  companyId: COMPANY_ID,
  title:     "Summer Launch",
  type:      "EMAIL",
  status:    "ACTIVE",
  targetUrl: "https://example.com",
  budget:    50000,
  startsAt:  new Date("2026-07-01T00:00:00.000Z"),
  endsAt:    new Date("2026-07-31T00:00:00.000Z"),
  createdAt: new Date("2026-06-01T00:00:00.000Z"),
};

const validBody = {
  title:    "Summer Launch",
  type:     "EMAIL",
  startsAt: "2026-07-01T00:00:00.000Z",
  endsAt:   "2026-07-31T00:00:00.000Z",
};

const mockGetCampaigns    = service.getCompanyCampaigns as jest.Mock;
const mockCreateCampaign  = service.createCampaign      as jest.Mock;
const mockUpdateCampaign  = service.updateCampaign      as jest.Mock;
const mockDeleteCampaign  = service.deleteCampaign      as jest.Mock;
const mockCompanyFindUnique = prisma.company.findUnique as jest.Mock;
const mockCampaignFindFirst = prisma.campaign.findFirst as jest.Mock;

const idParams   = Promise.resolve({ id: CAMPAIGN_ID });

function req(method: string, url: string, auth: string, body?: unknown) {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: { "Content-Type": "application/json", authorization: auth },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

function noAuth(method: string, url: string) {
  return new NextRequest(`http://localhost${url}`, { method });
}

// ── GET /api/company/campaigns ────────────────────────────────────────────────
describe("GET /api/company/campaigns", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockGetCampaigns.mockResolvedValue({
      campaigns: [campaignFull],
      total: 1,
      page: 1,
      limit: 20,
      totalPages: 1,
    });
  });

  it("returns 401 when no auth header", async () => {
    const res = await GET(noAuth("GET", "/api/company/campaigns"));
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await GET(req("GET", "/api/company/campaigns", ownerAuth));
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await GET(req("GET", "/api/company/campaigns", companyAuth));
    expect(res.status).toBe(404);
  });

  it("returns 200 with campaigns list and meta", async () => {
    const res = await GET(req("GET", "/api/company/campaigns", companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.campaigns).toHaveLength(1);
    expect(json.campaigns[0].title).toBe("Summer Launch");
    expect(json.total).toBe(1);
  });

  it("returns empty list when company has no campaigns", async () => {
    mockGetCampaigns.mockResolvedValue({ campaigns: [], total: 0, page: 1, limit: 20, totalPages: 0 });
    const res = await GET(req("GET", "/api/company/campaigns", companyAuth));
    const json = await res.json();
    expect(json.campaigns).toEqual([]);
    expect(json.total).toBe(0);
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await GET(req("GET", "/api/company/campaigns", companyAuth));
    expect(res.status).toBe(500);
  });
});

// ── POST /api/company/campaigns ───────────────────────────────────────────────
describe("POST /api/company/campaigns", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockCreateCampaign.mockResolvedValue(campaignFull);
  });

  it("returns 401 when no auth header", async () => {
    const res = await POST(noAuth("POST", "/api/company/campaigns"));
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await POST(req("POST", "/api/company/campaigns", ownerAuth, validBody));
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await POST(req("POST", "/api/company/campaigns", companyAuth, validBody));
    expect(res.status).toBe(404);
  });

  it("returns 400 when required fields are missing (no title)", async () => {
    const { title: _t, ...noTitle } = validBody;
    const res = await POST(req("POST", "/api/company/campaigns", companyAuth, noTitle));
    expect(res.status).toBe(400);
    const json = await res.json();
    expect(json.error).toContain("title");
  });

  it("returns 400 when type is missing", async () => {
    const { type: _ty, ...noType } = validBody;
    const res = await POST(req("POST", "/api/company/campaigns", companyAuth, noType));
    expect(res.status).toBe(400);
  });

  it("returns 400 when startsAt is missing", async () => {
    const { startsAt: _s, ...noStart } = validBody;
    const res = await POST(req("POST", "/api/company/campaigns", companyAuth, noStart));
    expect(res.status).toBe(400);
  });

  it("returns 400 when endsAt is missing", async () => {
    const { endsAt: _e, ...noEnd } = validBody;
    const res = await POST(req("POST", "/api/company/campaigns", companyAuth, noEnd));
    expect(res.status).toBe(400);
  });

  it("returns 201 and creates campaign", async () => {
    const res = await POST(req("POST", "/api/company/campaigns", companyAuth, validBody));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data.id).toBe(CAMPAIGN_ID);
    expect(json.data.title).toBe("Summer Launch");
    expect(json.data.status).toBe("ACTIVE");
  });

  it("creates campaign with optional budget and targetUrl", async () => {
    const withOptionals = { ...validBody, budget: 50000, targetUrl: "https://example.com" };
    const res = await POST(req("POST", "/api/company/campaigns", companyAuth, withOptionals));
    expect(res.status).toBe(201);
  });

  it("calls createCampaign service with correct companyId", async () => {
    await POST(req("POST", "/api/company/campaigns", companyAuth, validBody));
    expect(mockCreateCampaign).toHaveBeenCalledWith(
      COMPANY_ID,
      expect.objectContaining({ title: "Summer Launch", type: "EMAIL" }),
    );
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await POST(req("POST", "/api/company/campaigns", companyAuth, validBody));
    expect(res.status).toBe(500);
  });
});

// ── GET /api/company/campaigns/[id] ───────────────────────────────────────────
describe("GET /api/company/campaigns/[id]", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockCampaignFindFirst.mockResolvedValue(campaignFull);
  });

  it("returns 401 when no auth header", async () => {
    const res = await getCampaign(noAuth("GET", `/api/company/campaigns/${CAMPAIGN_ID}`), { params: idParams });
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await getCampaign(req("GET", `/api/company/campaigns/${CAMPAIGN_ID}`, ownerAuth), { params: idParams });
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await getCampaign(req("GET", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 404 when campaign not found or belongs to another company", async () => {
    mockCampaignFindFirst.mockResolvedValue(null);
    const res = await getCampaign(req("GET", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: idParams });
    expect(res.status).toBe(404);
    const json = await res.json();
    expect(json.error).toBe("Campaign not found");
  });

  it("returns 200 with campaign detail", async () => {
    const res = await getCampaign(req("GET", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data.id).toBe(CAMPAIGN_ID);
    expect(json.data.type).toBe("EMAIL");
    expect(json.data.status).toBe("ACTIVE");
  });

  it("fetches campaign scoped to correct company", async () => {
    await getCampaign(req("GET", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: idParams });
    expect(mockCampaignFindFirst).toHaveBeenCalledWith(
      expect.objectContaining({ where: { id: CAMPAIGN_ID, companyId: COMPANY_ID } }),
    );
  });
});

// ── PUT /api/company/campaigns/[id] ───────────────────────────────────────────
describe("PUT /api/company/campaigns/[id]", () => {
  const updatedCampaign = { ...campaignFull, title: "Monsoon Offer", status: "PAUSED" };

  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockUpdateCampaign.mockResolvedValue(updatedCampaign);
  });

  it("returns 401 when no auth header", async () => {
    const res = await PUT(noAuth("PUT", `/api/company/campaigns/${CAMPAIGN_ID}`), { params: idParams });
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await PUT(req("PUT", `/api/company/campaigns/${CAMPAIGN_ID}`, ownerAuth, { title: "X" }), { params: idParams });
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await PUT(req("PUT", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth, { title: "X" }), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 404 when campaign not found or not owned", async () => {
    mockUpdateCampaign.mockRejectedValue(Object.assign(new Error("Campaign not found"), { status: 404 }));
    const res = await PUT(req("PUT", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth, { title: "X" }), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 200 and updates campaign title", async () => {
    const res = await PUT(req("PUT", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth, { title: "Monsoon Offer" }), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data.title).toBe("Monsoon Offer");
  });

  it("PATCH is an alias for PUT", async () => {
    const res = await PATCH(req("PATCH", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth, { status: "PAUSED" }), { params: idParams });
    expect(res.status).toBe(200);
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await PUT(req("PUT", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth, { title: "X" }), { params: idParams });
    expect(res.status).toBe(500);
  });
});

// ── DELETE /api/company/campaigns/[id] ────────────────────────────────────────
describe("DELETE /api/company/campaigns/[id]", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    mockDeleteCampaign.mockResolvedValue(undefined);
  });

  it("returns 401 when no auth header", async () => {
    const res = await DELETE(noAuth("DELETE", `/api/company/campaigns/${CAMPAIGN_ID}`), { params: idParams });
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await DELETE(req("DELETE", `/api/company/campaigns/${CAMPAIGN_ID}`, ownerAuth), { params: idParams });
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await DELETE(req("DELETE", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 404 when campaign not found", async () => {
    mockDeleteCampaign.mockRejectedValue(Object.assign(new Error("Campaign not found"), { status: 404 }));
    const res = await DELETE(req("DELETE", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: idParams });
    expect(res.status).toBe(404);
  });

  it("returns 200 and confirms deletion", async () => {
    const res = await DELETE(req("DELETE", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.message).toBe("Campaign deleted");
  });

  it("calls deleteCampaign with correct companyId and campaignId", async () => {
    await DELETE(req("DELETE", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: idParams });
    expect(mockDeleteCampaign).toHaveBeenCalledWith(COMPANY_ID, CAMPAIGN_ID);
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await DELETE(req("DELETE", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: idParams });
    expect(res.status).toBe(500);
  });
});
