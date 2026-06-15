import { NextRequest } from "next/server";
import { GET } from "@/app/api/company/analytics/route";
import { COMPANY_USER_ID, COMPANY_ID } from "../../../helpers/mockCompany";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    company:  { findUnique: jest.fn() },
    project:  { count: jest.fn() },
    agent:    { count: jest.fn() },
    unit:     { count: jest.fn() },
    lead:     { count: jest.fn(), groupBy: jest.fn() },
    campaign: { count: jest.fn() },
  },
}));

import { prisma } from "@/lib/prisma";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth = `Bearer ${jwt.sign({ sub: "owner-456", role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

const mockCompanyFindUnique = prisma.company.findUnique as jest.Mock;
const mockProjectCount      = prisma.project.count as jest.Mock;
const mockAgentCount        = prisma.agent.count as jest.Mock;
const mockUnitCount         = prisma.unit.count as jest.Mock;
const mockLeadCount         = prisma.lead.count as jest.Mock;
const mockLeadGroupBy       = prisma.lead.groupBy as jest.Mock;
const mockCampaignCount     = prisma.campaign.count as jest.Mock;

const companyStub = { id: COMPANY_ID };

function req(auth: string) {
  return new NextRequest("http://localhost/api/company/analytics", {
    headers: { authorization: auth },
  });
}

describe("GET /api/company/analytics", () => {
  beforeEach(() => {
    mockCompanyFindUnique.mockResolvedValue(companyStub);
    // Promise.all fires 22 calls in this order (matches route's Promise.all array):
    mockProjectCount
      .mockResolvedValueOnce(5)   // totalProjects
      .mockResolvedValueOnce(2)   // upcomingProjects
      .mockResolvedValueOnce(2)   // ongoingProjects
      .mockResolvedValueOnce(1);  // completedProjects
    mockAgentCount
      .mockResolvedValueOnce(3)   // totalAgents
      .mockResolvedValueOnce(2);  // activeAgents
    mockUnitCount
      .mockResolvedValueOnce(20)  // totalUnits
      .mockResolvedValueOnce(15)  // availableUnits
      .mockResolvedValueOnce(4);  // soldUnits
    mockLeadCount
      .mockResolvedValueOnce(10)  // totalLeads
      .mockResolvedValueOnce(3)   // newLeads
      .mockResolvedValueOnce(2)   // contactedLeads
      .mockResolvedValueOnce(1)   // siteVisitLeads
      .mockResolvedValueOnce(1)   // negotiationLeads
      .mockResolvedValueOnce(2)   // closedLeads
      .mockResolvedValueOnce(1)   // lostLeads
      .mockResolvedValueOnce(4)   // hotLeads
      .mockResolvedValueOnce(3)   // warmLeads
      .mockResolvedValueOnce(3);  // coldLeads
    mockCampaignCount
      .mockResolvedValueOnce(5)   // totalCampaigns
      .mockResolvedValueOnce(3);  // activeCampaigns
    mockLeadGroupBy.mockResolvedValueOnce([]); // agentLeadCounts
  });

  it("returns 401 when no auth header", async () => {
    const res = await GET(new NextRequest("http://localhost/api/company/analytics"));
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

  it("returns 200 with full analytics shape", async () => {
    const res = await GET(req(companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data).toHaveProperty("projects");
    expect(json.data).toHaveProperty("agents");
    expect(json.data).toHaveProperty("units");
  });

  it("returns correct project breakdown", async () => {
    const res = await GET(req(companyAuth));
    const { data } = await res.json();
    expect(data.projects.total).toBe(5);
    expect(data.projects.upcoming).toBe(2);
    expect(data.projects.ongoing).toBe(2);
    expect(data.projects.completed).toBe(1);
  });

  it("returns correct agent breakdown", async () => {
    const res = await GET(req(companyAuth));
    const { data } = await res.json();
    expect(data.agents.total).toBe(3);
    expect(data.agents.active).toBe(2);
    expect(data.agents.inactive).toBe(1);
  });

  it("returns correct unit breakdown", async () => {
    const res = await GET(req(companyAuth));
    const { data } = await res.json();
    expect(data.units.total).toBe(20);
    expect(data.units.available).toBe(15);
    expect(data.units.sold).toBe(4);
  });

  it("returns zeros when company has no data", async () => {
    mockProjectCount.mockReset().mockResolvedValue(0);
    mockAgentCount.mockReset().mockResolvedValue(0);
    mockUnitCount.mockReset().mockResolvedValue(0);
    mockLeadCount.mockReset().mockResolvedValue(0);
    mockCampaignCount.mockReset().mockResolvedValue(0);
    mockLeadGroupBy.mockReset().mockResolvedValue([]);
    const res = await GET(req(companyAuth));
    const { data } = await res.json();
    expect(data.projects.total).toBe(0);
    expect(data.agents.total).toBe(0);
    expect(data.units.total).toBe(0);
  });

  it("returns 500 on db error", async () => {
    mockCompanyFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await GET(req(companyAuth));
    expect(res.status).toBe(500);
  });
});
