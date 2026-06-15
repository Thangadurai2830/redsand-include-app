/**
 * Integration tests for all company API endpoints.
 * Tests the full request → handler → prisma mock → response cycle.
 */
import { NextRequest } from "next/server";
import { GET as getProfile, POST as postProfile, PUT as putProfile } from "@/app/api/company/route";
import { GET as getProjects, POST as postProject } from "@/app/api/company/projects/route";
import { GET as getProjectDetail, PUT as putProject } from "@/app/api/company/projects/[id]/route";
import { GET as getUnits, POST as postUnit } from "@/app/api/company/projects/[id]/units/route";
import { PUT as putUnit } from "@/app/api/company/projects/[id]/units/[unitId]/route";
import { GET as getAgents, POST as postAgent } from "@/app/api/company/agents/route";
import { GET as getLeads } from "@/app/api/company/leads/route";
import { GET as getAnalytics } from "@/app/api/company/analytics/route";
import { POST as bulkImport } from "@/app/api/company/bulk-import/route";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user:     { findUnique: jest.fn() },
    company:  { findUnique: jest.fn(), upsert: jest.fn(), update: jest.fn() },
    project:  { findMany: jest.fn(), findFirst: jest.fn(), findUnique: jest.fn(), create: jest.fn(), update: jest.fn(), upsert: jest.fn(), count: jest.fn() },
    unit:     { findMany: jest.fn(), findFirst: jest.fn(), create: jest.fn(), update: jest.fn(), count: jest.fn() },
    agent:    { findMany: jest.fn(), create: jest.fn(), count: jest.fn() },
    lead:     { findMany: jest.fn(), count: jest.fn(), groupBy: jest.fn() },
    campaign: { count: jest.fn() },
  },
}));

import { prisma } from "@/lib/prisma";

// ── Constants ─────────────────────────────────────────────────────────────────
const COMPANY_USER_ID = "company-user-abc";
const OTHER_USER_ID = "other-user-xyz";
const COMPANY_ID = "company-abc";
const PROJECT_ID = "project-abc";
const UNIT_ID = "unit-abc";
const AGENT_ID = "agent-abc";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth = `Bearer ${jwt.sign({ sub: OTHER_USER_ID, role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const userAuth = `Bearer ${jwt.sign({ sub: OTHER_USER_ID, role: "USER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

const idParams = Promise.resolve({ id: PROJECT_ID });
const unitParams = Promise.resolve({ id: PROJECT_ID, unitId: UNIT_ID });

// ── Fixtures ──────────────────────────────────────────────────────────────────
const activeUser = { isActive: true, name: "Shree" };
const companyStub = { id: COMPANY_ID };
const projectStub = { id: PROJECT_ID };
const unitStub = { id: UNIT_ID };

const companyFull = {
  id: COMPANY_ID,
  name: "Shree Builders",
  reraId: "RERA12345",
  isVerified: false,
  plan: "FREE",
  logo: null,
  createdAt: new Date("2024-01-01"),
  updatedAt: new Date("2024-01-01"),
  user: { id: COMPANY_USER_ID, name: "Shree", email: "shree@gmail.com", phone: "7338871447", kycStatus: "UNVERIFIED", avatar: null },
  _count: { projects: 1, agents: 1 },
};

const projectFull = {
  id: PROJECT_ID,
  name: "Shree Residency",
  description: "Luxury apartments",
  launchDate: new Date("2026-06-01"),
  phase: "Foundation",
  status: "UPCOMING",
  createdAt: new Date("2024-01-01"),
  updatedAt: new Date("2024-01-01"),
  _count: { units: 2 },
};

const unitFull = {
  id: UNIT_ID,
  name: "Unit A-101",
  bhk: 2,
  area: 1200,
  price: 5000000,
  floor: 1,
  status: "PENDING",
  createdAt: new Date("2024-01-01"),
};

const agentFull = {
  id: AGENT_ID,
  name: "Ravi Kumar",
  email: "ravi@shreebuilders.com",
  phone: "9876543210",
  isActive: true,
  createdAt: new Date("2024-01-01"),
};

const leadFull = {
  id: "lead-abc",
  status: "NEW",
  score: "COLD",
  assignedTo: null,
  createdAt: new Date("2024-01-01"),
  updatedAt: new Date("2024-01-01"),
  listing: { id: "listing-abc", address: "123 Main St", city: "Chennai", purpose: "SALE", type: "APARTMENT" },
  buyer: { id: "buyer-abc", name: "John", email: "john@example.com", phone: "9000000000" },
  assignee: null,
};

// ── Helpers ───────────────────────────────────────────────────────────────────
function req(method: string, url: string, auth: string, body?: unknown) {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      authorization: auth,
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

function noAuth(method: string, url: string) {
  return new NextRequest(`http://localhost${url}`, { method });
}

// ── Authentication boundary ───────────────────────────────────────────────────
describe("Authentication boundary — all company routes reject wrong roles", () => {
  it("rejects OWNER role on GET /api/company", async () => {
    const res = await getProfile(req("GET", "/api/company", ownerAuth));
    expect(res.status).toBe(403);
  });

  it("rejects USER role on GET /api/company/projects", async () => {
    const res = await getProjects(req("GET", "/api/company/projects", userAuth));
    expect(res.status).toBe(403);
  });

  it("rejects missing token on GET /api/company/agents", async () => {
    const res = await getAgents(noAuth("GET", "/api/company/agents"));
    expect(res.status).toBe(401);
  });

  it("rejects OWNER on GET /api/company/analytics", async () => {
    const res = await getAnalytics(req("GET", "/api/company/analytics", ownerAuth));
    expect(res.status).toBe(403);
  });

  it("rejects all roles except COMPANY on all routes", async () => {
    const results = await Promise.all([
      getProfile(req("GET", "/api/company", ownerAuth)),
      getProjects(req("GET", "/api/company/projects", userAuth)),
      getAgents(req("GET", "/api/company/agents", ownerAuth)),
      getLeads(req("GET", "/api/company/leads", userAuth)),
      getAnalytics(req("GET", "/api/company/analytics", ownerAuth)),
    ]);
    for (const res of results) {
      expect(res.status).toBe(403);
    }
  });
});

// ── Company Profile lifecycle ─────────────────────────────────────────────────
describe("Company profile lifecycle", () => {
  beforeEach(() => {
    (prisma.user.findUnique as jest.Mock).mockResolvedValue(activeUser);
    (prisma.company.upsert as jest.Mock).mockResolvedValue(companyFull);
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(companyFull);
    (prisma.company.update as jest.Mock).mockResolvedValue({ ...companyFull, name: "Updated Builders" });
  });

  it("GET returns company profile with user info and counts", async () => {
    const res = await getProfile(req("GET", "/api/company", companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data.user.email).toBe("shree@gmail.com");
    expect(json.data._count.projects).toBe(1);
  });

  it("POST creates company profile", async () => {
    const res = await postProfile(req("POST", "/api/company", companyAuth, { name: "Shree Builders", reraId: "RERA12345" }));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.message).toBe("Company profile saved successfully");
  });

  it("PUT updates company profile", async () => {
    const res = await putProfile(req("PUT", "/api/company", companyAuth, { name: "Updated Builders" }));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.message).toBe("Company profile updated successfully");
  });

  it("PUT returns 404 when no company exists yet", async () => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(null);
    const res = await putProfile(req("PUT", "/api/company", companyAuth, { name: "X" }));
    expect(res.status).toBe(404);
  });

  it("GET returns 403 for disabled account", async () => {
    (prisma.user.findUnique as jest.Mock).mockResolvedValue({ isActive: false, name: "Shree" });
    const res = await getProfile(req("GET", "/api/company", companyAuth));
    expect(res.status).toBe(403);
  });
});

// ── Projects lifecycle ────────────────────────────────────────────────────────
describe("Projects lifecycle", () => {
  beforeEach(() => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(companyStub);
    (prisma.project.findMany as jest.Mock).mockResolvedValue([projectFull]);
    (prisma.project.create as jest.Mock).mockResolvedValue(projectFull);
    (prisma.project.findFirst as jest.Mock).mockResolvedValue(projectStub);
    (prisma.project.findUnique as jest.Mock).mockResolvedValue({ ...projectFull, units: [unitFull] });
    (prisma.project.update as jest.Mock).mockResolvedValue({ ...projectFull, status: "ONGOING" });
  });

  it("GET lists all projects for company", async () => {
    const res = await getProjects(req("GET", "/api/company/projects", companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data).toHaveLength(1);
    expect(json.data[0].name).toBe("Shree Residency");
  });

  it("POST creates a new project", async () => {
    const body = { name: "Shree Residency", status: "UPCOMING" };
    const res = await postProject(req("POST", "/api/company/projects", companyAuth, body));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.data.id).toBe(PROJECT_ID);
  });

  it("GET project detail includes units", async () => {
    const res = await getProjectDetail(req("GET", `/api/company/projects/${PROJECT_ID}`, companyAuth), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data.units).toBeDefined();
    expect(json.data.units).toHaveLength(1);
  });

  it("PUT updates project status", async () => {
    const res = await putProject(req("PUT", `/api/company/projects/${PROJECT_ID}`, companyAuth, { status: "ONGOING" }), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.message).toBe("Project updated successfully");
  });

  it("returns empty list when company has no projects", async () => {
    (prisma.project.findMany as jest.Mock).mockResolvedValue([]);
    const res = await getProjects(req("GET", "/api/company/projects", companyAuth));
    const json = await res.json();
    expect(json.data).toEqual([]);
  });

  it("GET project detail returns 404 for another company's project", async () => {
    (prisma.project.findFirst as jest.Mock).mockResolvedValue(null);
    const res = await getProjectDetail(req("GET", `/api/company/projects/${PROJECT_ID}`, companyAuth), { params: idParams });
    expect(res.status).toBe(404);
  });
});

// ── Units lifecycle ───────────────────────────────────────────────────────────
describe("Units lifecycle", () => {
  beforeEach(() => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(companyStub);
    (prisma.project.findFirst as jest.Mock).mockResolvedValue(projectStub);
    (prisma.unit.findMany as jest.Mock).mockResolvedValue([unitFull]);
    (prisma.unit.create as jest.Mock).mockResolvedValue(unitFull);
    (prisma.unit.findFirst as jest.Mock).mockResolvedValue(unitStub);
    (prisma.unit.update as jest.Mock).mockResolvedValue({ ...unitFull, status: "ACTIVE" });
  });

  it("GET lists units in a project", async () => {
    const res = await getUnits(req("GET", `/api/company/projects/${PROJECT_ID}/units`, companyAuth), { params: idParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data[0].id).toBe(UNIT_ID);
  });

  it("POST adds a unit to project", async () => {
    const body = { name: "Unit A-101", area: 1200, price: 5000000 };
    const res = await postUnit(req("POST", `/api/company/projects/${PROJECT_ID}/units`, companyAuth, body), { params: idParams });
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.message).toBe("Unit added successfully");
  });

  it("PUT updates unit status from PENDING to ACTIVE", async () => {
    const res = await putUnit(req("PUT", `/api/company/projects/${PROJECT_ID}/units/${UNIT_ID}`, companyAuth, { status: "ACTIVE" }), { params: unitParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.message).toBe("Unit updated successfully");
  });

  it("PUT returns 422 for invalid status COMPLETE", async () => {
    const res = await putUnit(req("PUT", `/api/company/projects/${PROJECT_ID}/units/${UNIT_ID}`, companyAuth, { status: "COMPLETE" }), { params: unitParams });
    expect(res.status).toBe(422);
    const json = await res.json();
    expect(json.details.status).toBeDefined();
  });

  it("PUT returns 404 when unit not found", async () => {
    (prisma.unit.findFirst as jest.Mock).mockResolvedValue(null);
    const res = await putUnit(req("PUT", `/api/company/projects/${PROJECT_ID}/units/${UNIT_ID}`, companyAuth, { price: 100000 }), { params: unitParams });
    expect(res.status).toBe(404);
  });
});

// ── Agents lifecycle ──────────────────────────────────────────────────────────
describe("Agents lifecycle", () => {
  beforeEach(() => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(companyStub);
    (prisma.agent.findMany as jest.Mock).mockResolvedValue([agentFull]);
    (prisma.agent.create as jest.Mock).mockResolvedValue(agentFull);
  });

  it("GET returns agents list", async () => {
    const res = await getAgents(req("GET", "/api/company/agents", companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data[0].name).toBe("Ravi Kumar");
    expect(json.data[0].isActive).toBe(true);
  });

  it("POST creates an agent", async () => {
    const body = { name: "Ravi Kumar", email: "ravi@shreebuilders.com", phone: "9876543210" };
    const res = await postAgent(req("POST", "/api/company/agents", companyAuth, body));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.message).toBe("Agent added successfully");
    expect(json.data.email).toBe("ravi@shreebuilders.com");
  });

  it("POST rejects invalid agent email", async () => {
    const res = await postAgent(req("POST", "/api/company/agents", companyAuth, { name: "Ravi", email: "bad", phone: "9876543210" }));
    expect(res.status).toBe(422);
  });
});

// ── Leads ─────────────────────────────────────────────────────────────────────
describe("GET /api/company/leads", () => {
  beforeEach(() => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(companyStub);
    (prisma.lead.findMany as jest.Mock).mockResolvedValue([leadFull]);
    (prisma.lead.count as jest.Mock).mockResolvedValue(1);
  });

  it("returns leads with buyer and listing info", async () => {
    const res = await getLeads(req("GET", "/api/company/leads", companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data[0].buyer.name).toBe("John");
    expect(json.data[0].listing.city).toBe("Chennai");
    expect(json.meta.total).toBe(1);
  });

  it("returns empty leads when none assigned", async () => {
    (prisma.lead.findMany as jest.Mock).mockResolvedValue([]);
    (prisma.lead.count as jest.Mock).mockResolvedValue(0);
    const res = await getLeads(req("GET", "/api/company/leads", companyAuth));
    const json = await res.json();
    expect(json.data).toEqual([]);
    expect(json.meta.total).toBe(0);
  });
});

// ── Analytics ─────────────────────────────────────────────────────────────────
describe("GET /api/company/analytics", () => {
  beforeEach(() => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(companyStub);
    // Route calls Promise.all with 22 operations — must mock all of them
    (prisma.project.count as jest.Mock)
      .mockResolvedValueOnce(3)   // totalProjects
      .mockResolvedValueOnce(1)   // upcomingProjects
      .mockResolvedValueOnce(1)   // ongoingProjects
      .mockResolvedValueOnce(1);  // completedProjects
    (prisma.agent.count as jest.Mock)
      .mockResolvedValueOnce(2)   // totalAgents
      .mockResolvedValueOnce(2);  // activeAgents
    (prisma.unit.count as jest.Mock)
      .mockResolvedValueOnce(10)  // totalUnits
      .mockResolvedValueOnce(8)   // availableUnits
      .mockResolvedValueOnce(2);  // soldUnits
    (prisma.lead.count as jest.Mock)
      .mockResolvedValueOnce(5)   // totalLeads
      .mockResolvedValueOnce(1)   // newLeads
      .mockResolvedValueOnce(1)   // contactedLeads
      .mockResolvedValueOnce(1)   // siteVisitLeads
      .mockResolvedValueOnce(1)   // negotiationLeads
      .mockResolvedValueOnce(1)   // closedLeads
      .mockResolvedValueOnce(0)   // lostLeads
      .mockResolvedValueOnce(2)   // hotLeads
      .mockResolvedValueOnce(2)   // warmLeads
      .mockResolvedValueOnce(1);  // coldLeads
    (prisma.campaign.count as jest.Mock)
      .mockResolvedValueOnce(2)   // totalCampaigns
      .mockResolvedValueOnce(1);  // activeCampaigns
    (prisma.lead.groupBy as jest.Mock).mockResolvedValueOnce([]); // agentLeadCounts
  });

  it("returns structured analytics data", async () => {
    const res = await getAnalytics(req("GET", "/api/company/analytics", companyAuth));
    expect(res.status).toBe(200);
    const { data } = await res.json();
    expect(data.projects.total).toBe(3);
    expect(data.agents.total).toBe(2);
    expect(data.units.total).toBe(10);
    expect(data.units.sold).toBe(2);
  });
});

// ── Bulk import ───────────────────────────────────────────────────────────────
describe("POST /api/company/bulk-import", () => {
  beforeEach(() => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(companyStub);
    (prisma.project.upsert as jest.Mock).mockResolvedValue(projectStub);
    (prisma.project.findFirst as jest.Mock).mockResolvedValue(projectStub);
    (prisma.project.create as jest.Mock).mockResolvedValue(projectStub);
    (prisma.unit.create as jest.Mock).mockResolvedValue({ id: UNIT_ID });
  });

  const validRows = [
    { projectName: "Shree Residency", unitName: "Unit A-101", area: 1200, price: 5000000 },
    { projectName: "Shree Residency", unitName: "Unit A-102", area: 1500, price: 7000000 },
  ];

  function makeBulkReq(rows: unknown[]) {
    const blob = new Blob([JSON.stringify(rows)], { type: "application/json" });
    const fd = new FormData();
    fd.append("file", new File([blob], "units.json", { type: "application/json" }));
    return new NextRequest("http://localhost/api/company/bulk-import", {
      method: "POST",
      headers: { authorization: companyAuth },
      body: fd,
    });
  }

  it("imports units and reports count", async () => {
    const res = await bulkImport(makeBulkReq(validRows));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.message).toContain("2 unit(s) imported");
  });

  it("rejects rows missing required fields", async () => {
    const res = await bulkImport(makeBulkReq([{ projectName: "X" }]));
    expect(res.status).toBe(422);
  });

  it("rejects empty array", async () => {
    const res = await bulkImport(makeBulkReq([]));
    expect(res.status).toBe(422);
  });
});

// ── Error handling ────────────────────────────────────────────────────────────
describe("Database error handling", () => {
  it("GET /api/company returns 500 on db error", async () => {
    (prisma.user.findUnique as jest.Mock).mockRejectedValue(new Error("DB error"));
    const res = await getProfile(req("GET", "/api/company", companyAuth));
    expect(res.status).toBe(500);
    const json = await res.json();
    expect(json.error).toBe("Internal server error");
  });

  it("GET /api/company/projects returns 500 on db error", async () => {
    (prisma.company.findUnique as jest.Mock).mockRejectedValue(new Error("DB error"));
    const res = await getProjects(req("GET", "/api/company/projects", companyAuth));
    expect(res.status).toBe(500);
  });

  it("GET /api/company/agents returns 500 on db error", async () => {
    (prisma.company.findUnique as jest.Mock).mockRejectedValue(new Error("DB error"));
    const res = await getAgents(req("GET", "/api/company/agents", companyAuth));
    expect(res.status).toBe(500);
  });

  it("GET /api/company/analytics returns 500 on db error", async () => {
    (prisma.company.findUnique as jest.Mock).mockRejectedValue(new Error("DB error"));
    const res = await getAnalytics(req("GET", "/api/company/analytics", companyAuth));
    expect(res.status).toBe(500);
  });
});
