/**
 * Company Workflow Integration Tests
 *
 * Exercises the complete company lifecycle in order:
 *   1. Company profile — create, read, update
 *   2. Agent management — create 3 agents, update, deactivate, delete
 *   3. Project creation — 2 projects with validation
 *   4. Unit creation — multiple units per project
 *   5. Lead assignment — assign leads to agents
 *   6. Bulk import — batch-import units via JSON upload
 *   7. Campaign creation — create, update, delete campaigns
 *
 * Validates all cross-entity relationships throughout.
 */

import { NextRequest } from "next/server";

// ── Route handlers ────────────────────────────────────────────────────────────
import { GET as getProfile, POST as postProfile, PUT as putProfile } from "@/app/api/company/route";
import { GET as getProjects, POST as postProject } from "@/app/api/company/projects/route";
import { GET as getProjectDetail, PUT as putProject } from "@/app/api/company/projects/[id]/route";
import { GET as getUnits, POST as postUnit } from "@/app/api/company/projects/[id]/units/route";
import { PUT as putUnit } from "@/app/api/company/projects/[id]/units/[unitId]/route";
import { GET as getAgents, POST as postAgent } from "@/app/api/company/agents/route";
import { PUT as putAgent, DELETE as deleteAgent } from "@/app/api/company/agents/[id]/route";
import { GET as getLeads } from "@/app/api/company/leads/route";
import { GET as getCampaigns, POST as postCampaign } from "@/app/api/company/campaigns/route";
import { GET as getCampaign, PUT as putCampaign, DELETE as deleteCampaign } from "@/app/api/company/campaigns/[id]/route";
import { POST as bulkImport } from "@/app/api/company/bulk-import/route";
import { POST as assignLead } from "@/app/api/leads/assign/route";
import { GET as getAnalytics } from "@/app/api/company/analytics/route";

// ── Prisma mock ───────────────────────────────────────────────────────────────
jest.mock("@/lib/prisma", () => ({
  prisma: {
    user:     { findUnique: jest.fn() },
    company:  { findUnique: jest.fn(), upsert: jest.fn(), update: jest.fn() },
    project:  { findMany: jest.fn(), findFirst: jest.fn(), findUnique: jest.fn(), create: jest.fn(), update: jest.fn(), upsert: jest.fn(), count: jest.fn() },
    unit:     { findMany: jest.fn(), findFirst: jest.fn(), create: jest.fn(), update: jest.fn(), count: jest.fn() },
    agent:    { findMany: jest.fn(), findFirst: jest.fn(), create: jest.fn(), update: jest.fn(), delete: jest.fn(), count: jest.fn() },
    lead:     { findMany: jest.fn(), findFirst: jest.fn(), findUnique: jest.fn(), create: jest.fn(), update: jest.fn(), count: jest.fn(), groupBy: jest.fn() },
    campaign: { findMany: jest.fn(), findFirst: jest.fn(), create: jest.fn(), update: jest.fn(), delete: jest.fn(), count: jest.fn() },
  },
}));

jest.mock("@/modules/company/service", () => ({
  updateAgent:         jest.fn(),
  deleteAgent:         jest.fn(),
  createCampaign:      jest.fn(),
  getCompanyCampaigns: jest.fn(),
  updateCampaign:      jest.fn(),
  deleteCampaign:      jest.fn(),
}));

import { prisma } from "@/lib/prisma";
import * as service from "@/modules/company/service";

// ── IDs ───────────────────────────────────────────────────────────────────────
const COMPANY_USER_ID = "wf-company-user-001";
const OTHER_USER_ID   = "wf-other-user-999";
const COMPANY_ID      = "wf-company-001";
const PROJECT_A_ID    = "wf-project-alpha-001";
const PROJECT_B_ID    = "wf-project-beta-002";
const AGENT_1_ID      = "wf-agent-001";
const AGENT_2_ID      = "wf-agent-002";
const AGENT_3_ID      = "wf-agent-003";
const UNIT_A1_ID      = "wf-unit-alpha-101";
const UNIT_A2_ID      = "wf-unit-alpha-102";
const UNIT_A3_ID      = "wf-unit-alpha-201";
const UNIT_B1_ID      = "wf-unit-beta-101";
const LEAD_1_ID       = "a1b2c3d4-e5f6-4789-abcd-ef0123456701";
const LEAD_2_ID       = "a1b2c3d4-e5f6-4789-abcd-ef0123456702";
const AGENT_UUID_1    = "a1b2c3d4-e5f6-4789-abcd-ef0123456703";
const CAMPAIGN_ID     = "wf-campaign-001";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth   = `Bearer ${jwt.sign({ sub: OTHER_USER_ID,   role: "OWNER",   jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const userAuth    = `Bearer ${jwt.sign({ sub: OTHER_USER_ID,   role: "USER",    jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

// ── Param helpers ─────────────────────────────────────────────────────────────
const projectAParams  = Promise.resolve({ id: PROJECT_A_ID });
const projectBParams  = Promise.resolve({ id: PROJECT_B_ID });
const unitA1Params    = Promise.resolve({ id: PROJECT_A_ID, unitId: UNIT_A1_ID });
const unitA2Params    = Promise.resolve({ id: PROJECT_A_ID, unitId: UNIT_A2_ID });
const agentIdParams   = (id: string) => Promise.resolve({ id });
const campaignParams  = Promise.resolve({ id: CAMPAIGN_ID });

// ── Fixture factories ─────────────────────────────────────────────────────────
const activeUser   = { isActive: true, name: "Shree Rajan" };
const companyStub  = { id: COMPANY_ID };
const companyFull  = {
  id: COMPANY_ID,
  name: "Shree Developers Ltd",
  reraId: "RERA-WF-001",
  isVerified: false,
  plan: "FREE",
  logo: null,
  createdAt: new Date("2026-01-01"),
  updatedAt: new Date("2026-01-01"),
  user: { id: COMPANY_USER_ID, name: "Shree Rajan", email: "shree@sdevs.in", phone: "9000011111", kycStatus: "UNVERIFIED", avatar: null },
  _count: { projects: 2, agents: 3 },
};

const makeAgent = (id: string, n: number, isActive = true) => ({
  id,
  companyId: COMPANY_ID,
  name: `Agent ${n}`,
  email: `agent${n}@sdevs.in`,
  phone: `900000000${n}`,
  isActive,
  createdAt: new Date("2026-02-01"),
});

const projectAlpha = {
  id: PROJECT_A_ID,
  companyId: COMPANY_ID,
  name: "Alpha Towers",
  description: "Premium high-rise",
  address: "12 Main Road",
  city: "Chennai",
  locality: "Anna Nagar",
  launchDate: new Date("2026-09-01"),
  phase: "Foundation",
  status: "UPCOMING",
  createdAt: new Date("2026-02-01"),
  updatedAt: new Date("2026-02-01"),
  _count: { units: 3 },
};

const projectBeta = {
  id: PROJECT_B_ID,
  companyId: COMPANY_ID,
  name: "Beta Villas",
  description: "Eco-friendly villas",
  address: "45 ECR Road",
  city: "Chennai",
  locality: "Sholinganallur",
  launchDate: new Date("2026-12-01"),
  phase: null,
  status: "UPCOMING",
  createdAt: new Date("2026-03-01"),
  updatedAt: new Date("2026-03-01"),
  _count: { units: 1 },
};

const makeUnit = (id: string, projectId: string, name: string, bhk = 2) => ({
  id,
  projectId,
  name,
  bhk,
  area: 1000 + bhk * 100,
  price: 4000000 + bhk * 1000000,
  floor: 1,
  status: "PENDING",
  createdAt: new Date("2026-02-15"),
});

const makeLead = (id: string, agentId: string | null = null) => ({
  id,
  status: "NEW",
  score: "COLD",
  assignedTo: agentId,
  createdAt: new Date("2026-03-01"),
  updatedAt: new Date("2026-03-01"),
  listing: { id: "listing-wf-001", address: "12 Main Road", city: "Chennai", purpose: "SALE", type: "APARTMENT" },
  buyer: { id: "buyer-wf-001", name: "Priya Sharma", email: "priya@example.com", phone: "9876500001" },
  assignee: agentId ? { id: agentId, name: "Agent 1" } : null,
});

const campaignFull = {
  id: CAMPAIGN_ID,
  companyId: COMPANY_ID,
  title: "Q3 Launch Campaign",
  type: "EMAIL",
  status: "ACTIVE",
  targetUrl: "https://sdevs.in/launch",
  budget: 100000,
  startsAt: new Date("2026-07-01"),
  endsAt:   new Date("2026-09-30"),
  createdAt: new Date("2026-06-01"),
};

// ── Request builders ──────────────────────────────────────────────────────────
function r(method: string, url: string, auth: string, body?: unknown): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: { "Content-Type": "application/json", authorization: auth },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

function noAuth(method: string, url: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, { method });
}

// ─────────────────────────────────────────────────────────────────────────────
// PHASE 0 — Authentication boundary
// ─────────────────────────────────────────────────────────────────────────────
describe("Phase 0 — Authentication boundary: all company routes reject wrong roles", () => {
  it("rejects missing token on profile", async () => {
    expect((await getProfile(noAuth("GET", "/api/company"))).status).toBe(401);
  });

  it("rejects OWNER on profile", async () => {
    expect((await getProfile(r("GET", "/api/company", ownerAuth))).status).toBe(403);
  });

  it("rejects USER on projects", async () => {
    expect((await getProjects(r("GET", "/api/company/projects", userAuth))).status).toBe(403);
  });

  it("rejects missing token on agents", async () => {
    expect((await getAgents(noAuth("GET", "/api/company/agents"))).status).toBe(401);
  });

  it("rejects OWNER on analytics", async () => {
    expect((await getAnalytics(r("GET", "/api/company/analytics", ownerAuth))).status).toBe(403);
  });

  it("rejects OWNER on campaigns", async () => {
    expect((await getCampaigns(r("GET", "/api/company/campaigns", ownerAuth))).status).toBe(403);
  });

  it("all six core routes reject non-COMPANY roles in parallel", async () => {
    const results = await Promise.all([
      getProfile(r("GET",   "/api/company",           ownerAuth)),
      getProjects(r("GET",  "/api/company/projects",  userAuth)),
      getAgents(r("GET",    "/api/company/agents",    ownerAuth)),
      getLeads(r("GET",     "/api/company/leads",     userAuth)),
      getAnalytics(r("GET", "/api/company/analytics", ownerAuth)),
      getCampaigns(r("GET", "/api/company/campaigns", ownerAuth)),
    ]);
    for (const res of results) {
      expect(res.status).toBe(403);
    }
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// PHASE 1 — Company Profile
// ─────────────────────────────────────────────────────────────────────────────
describe("Phase 1 — Company Profile lifecycle", () => {
  beforeEach(() => {
    (prisma.user.findUnique    as jest.Mock).mockResolvedValue(activeUser);
    (prisma.company.upsert     as jest.Mock).mockResolvedValue(companyFull);
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(companyFull);
    (prisma.company.update     as jest.Mock).mockResolvedValue({ ...companyFull, name: "Shree Developers Ltd (Updated)" });
  });

  it("GET returns 404 when user not found", async () => {
    (prisma.user.findUnique as jest.Mock).mockResolvedValue(null);
    const res = await getProfile(r("GET", "/api/company", companyAuth));
    expect(res.status).toBe(404);
  });

  it("GET returns 403 for disabled account", async () => {
    (prisma.user.findUnique as jest.Mock).mockResolvedValue({ isActive: false, name: "Shree" });
    const res = await getProfile(r("GET", "/api/company", companyAuth));
    expect(res.status).toBe(403);
    expect((await res.json()).error).toBe("Account is disabled");
  });

  it("POST creates company profile with name and reraId", async () => {
    const res = await postProfile(r("POST", "/api/company", companyAuth, { name: "Shree Developers Ltd", reraId: "RERA-WF-001" }));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.message).toBe("Company profile saved successfully");
  });

  it("POST rejects invalid logo URL", async () => {
    const res = await postProfile(r("POST", "/api/company", companyAuth, { name: "X", logo: "not-a-url" }));
    expect(res.status).toBe(422);
    expect((await res.json()).error).toBe("Validation failed");
  });

  it("GET returns full company profile with user and counts", async () => {
    const res = await getProfile(r("GET", "/api/company", companyAuth));
    expect(res.status).toBe(200);
    const { data } = await res.json();
    expect(data.id).toBe(COMPANY_ID);
    expect(data.name).toBe("Shree Developers Ltd");
    expect(data.reraId).toBe("RERA-WF-001");
    expect(data.user.email).toBe("shree@sdevs.in");
    expect(data._count.projects).toBe(2);
    expect(data._count.agents).toBe(3);
  });

  it("GET auto-upserts company row on every call", async () => {
    await getProfile(r("GET", "/api/company", companyAuth));
    expect(prisma.company.upsert as jest.Mock).toHaveBeenCalledWith(
      expect.objectContaining({ where: { userId: COMPANY_USER_ID } }),
    );
  });

  it("PUT updates company name", async () => {
    const res = await putProfile(r("PUT", "/api/company", companyAuth, { name: "Shree Developers Ltd (Updated)" }));
    expect(res.status).toBe(200);
    expect((await res.json()).message).toBe("Company profile updated successfully");
  });

  it("PUT returns 404 when no profile exists yet", async () => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(null);
    const res = await putProfile(r("PUT", "/api/company", companyAuth, { name: "X" }));
    expect(res.status).toBe(404);
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// PHASE 2 — Agent Management (3 agents)
// ─────────────────────────────────────────────────────────────────────────────
describe("Phase 2 — Agent Management (3 agents)", () => {
  const agent1 = makeAgent(AGENT_1_ID, 1);
  const agent2 = makeAgent(AGENT_2_ID, 2);
  const agent3 = makeAgent(AGENT_3_ID, 3);

  beforeEach(() => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(companyStub);
    (prisma.agent.findMany     as jest.Mock).mockResolvedValue([agent1, agent2, agent3]);
    (prisma.agent.create       as jest.Mock)
      .mockResolvedValueOnce(agent1)
      .mockResolvedValueOnce(agent2)
      .mockResolvedValueOnce(agent3);
    (service.updateAgent as jest.Mock).mockResolvedValue({ ...agent1, name: "Agent One Updated" });
    (service.deleteAgent as jest.Mock).mockResolvedValue(undefined);
  });

  it("POST creates agent 1 — validates required fields", async () => {
    const res = await postAgent(r("POST", "/api/company/agents", companyAuth, { name: "Agent 1", email: "agent1@sdevs.in", phone: "9000000001" }));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.message).toBe("Agent added successfully");
    expect(json.data.id).toBe(AGENT_1_ID);
    expect(json.data.companyId).toBe(COMPANY_ID);
  });

  it("POST creates agent 2", async () => {
    (prisma.agent.create as jest.Mock).mockResolvedValueOnce(agent2);
    const res = await postAgent(r("POST", "/api/company/agents", companyAuth, { name: "Agent 2", email: "agent2@sdevs.in", phone: "9000000002" }));
    expect(res.status).toBe(201);
    expect((await res.json()).data.id).toBe(AGENT_2_ID);
  });

  it("POST creates agent 3", async () => {
    (prisma.agent.create as jest.Mock).mockResolvedValueOnce(agent3);
    const res = await postAgent(r("POST", "/api/company/agents", companyAuth, { name: "Agent 3", email: "agent3@sdevs.in", phone: "9000000003" }));
    expect(res.status).toBe(201);
    expect((await res.json()).data.id).toBe(AGENT_3_ID);
  });

  it("POST rejects agent with invalid email", async () => {
    const res = await postAgent(r("POST", "/api/company/agents", companyAuth, { name: "Bad Agent", email: "not-an-email", phone: "9000000004" }));
    expect(res.status).toBe(422);
    expect((await res.json()).details.email).toBeDefined();
  });

  it("POST rejects agent with name too short", async () => {
    const res = await postAgent(r("POST", "/api/company/agents", companyAuth, { name: "A", email: "a@sdevs.in", phone: "9000000005" }));
    expect(res.status).toBe(422);
  });

  it("POST rejects agent when phone is missing", async () => {
    const res = await postAgent(r("POST", "/api/company/agents", companyAuth, { name: "Valid Agent", email: "valid@sdevs.in" }));
    expect(res.status).toBe(422);
  });

  it("GET returns all 3 agents for the company", async () => {
    const res = await getAgents(r("GET", "/api/company/agents", companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data).toHaveLength(3);
    expect(json.data.map((a: any) => a.id)).toEqual([AGENT_1_ID, AGENT_2_ID, AGENT_3_ID]);
  });

  it("GET agents are filtered by companyId (no cross-company leakage)", async () => {
    await getAgents(r("GET", "/api/company/agents", companyAuth));
    expect(prisma.agent.findMany as jest.Mock).toHaveBeenCalledWith(
      expect.objectContaining({ where: { companyId: COMPANY_ID } }),
    );
  });

  it("PUT updates agent 1 name", async () => {
    const res = await putAgent(r("PUT", `/api/company/agents/${AGENT_1_ID}`, companyAuth, { name: "Agent One Updated" }), { params: agentIdParams(AGENT_1_ID) });
    expect(res.status).toBe(200);
    expect((await res.json()).data.name).toBe("Agent One Updated");
  });

  it("PUT deactivates agent 2", async () => {
    (service.updateAgent as jest.Mock).mockResolvedValueOnce({ ...agent2, isActive: false });
    const res = await putAgent(r("PUT", `/api/company/agents/${AGENT_2_ID}`, companyAuth, { isActive: false }), { params: agentIdParams(AGENT_2_ID) });
    expect(res.status).toBe(200);
    expect((await res.json()).data.isActive).toBe(false);
  });

  it("PUT reactivates agent 2", async () => {
    (service.updateAgent as jest.Mock).mockResolvedValueOnce({ ...agent2, isActive: true });
    const res = await putAgent(r("PUT", `/api/company/agents/${AGENT_2_ID}`, companyAuth, { isActive: true }), { params: agentIdParams(AGENT_2_ID) });
    expect(res.status).toBe(200);
    expect((await res.json()).data.isActive).toBe(true);
  });

  it("PUT returns 404 for agent not belonging to company", async () => {
    (service.updateAgent as jest.Mock).mockRejectedValueOnce(Object.assign(new Error("Agent not found"), { status: 404 }));
    const res = await putAgent(r("PUT", `/api/company/agents/nonexistent-id`, companyAuth, { name: "X" }), { params: agentIdParams("nonexistent-id") });
    expect(res.status).toBe(404);
  });

  it("DELETE removes agent 3", async () => {
    const res = await deleteAgent(r("DELETE", `/api/company/agents/${AGENT_3_ID}`, companyAuth), { params: agentIdParams(AGENT_3_ID) });
    expect(res.status).toBe(200);
    expect((await res.json()).message).toBe("Agent removed");
  });

  it("DELETE calls service with correct companyId and agentId", async () => {
    await deleteAgent(r("DELETE", `/api/company/agents/${AGENT_3_ID}`, companyAuth), { params: agentIdParams(AGENT_3_ID) });
    expect(service.deleteAgent as jest.Mock).toHaveBeenCalledWith(COMPANY_ID, AGENT_3_ID);
  });

  it("GET returns empty list when company has no agents", async () => {
    (prisma.agent.findMany as jest.Mock).mockResolvedValueOnce([]);
    const res = await getAgents(r("GET", "/api/company/agents", companyAuth));
    expect((await res.json()).data).toEqual([]);
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// PHASE 3 — Project Creation (2 projects)
// ─────────────────────────────────────────────────────────────────────────────
describe("Phase 3 — Project Creation (2 projects)", () => {
  beforeEach(() => {
    (prisma.company.findUnique  as jest.Mock).mockResolvedValue(companyStub);
    (prisma.project.create      as jest.Mock)
      .mockResolvedValueOnce(projectAlpha)
      .mockResolvedValueOnce(projectBeta);
    (prisma.project.findMany    as jest.Mock).mockResolvedValue([projectAlpha, projectBeta]);
    (prisma.project.findFirst   as jest.Mock).mockResolvedValue({ id: PROJECT_A_ID });
    (prisma.project.findUnique  as jest.Mock).mockResolvedValue({ ...projectAlpha, units: [makeUnit(UNIT_A1_ID, PROJECT_A_ID, "Unit A-101")] });
    (prisma.project.update      as jest.Mock).mockResolvedValue({ ...projectAlpha, status: "ONGOING" });
  });

  it("POST creates project Alpha (high-rise)", async () => {
    const body = { name: "Alpha Towers", description: "Premium high-rise", address: "12 Main Road", city: "Chennai", locality: "Anna Nagar", status: "UPCOMING" };
    const res = await postProject(r("POST", "/api/company/projects", companyAuth, body));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.data.id).toBe(PROJECT_A_ID);
    expect(json.data.name).toBe("Alpha Towers");
  });

  it("POST creates project Beta (villas)", async () => {
    (prisma.project.create as jest.Mock).mockResolvedValueOnce(projectBeta);
    const body = { name: "Beta Villas", description: "Eco-friendly villas", address: "45 ECR Road", city: "Chennai", locality: "Sholinganallur", status: "UPCOMING" };
    const res = await postProject(r("POST", "/api/company/projects", companyAuth, body));
    expect(res.status).toBe(201);
    expect((await res.json()).data.id).toBe(PROJECT_B_ID);
  });

  it("GET lists both projects for the company", async () => {
    const res = await getProjects(r("GET", "/api/company/projects", companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data).toHaveLength(2);
    const names = json.data.map((p: any) => p.name);
    expect(names).toContain("Alpha Towers");
    expect(names).toContain("Beta Villas");
  });

  it("GET project Alpha detail includes its units", async () => {
    const res = await getProjectDetail(r("GET", `/api/company/projects/${PROJECT_A_ID}`, companyAuth), { params: projectAParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data.id).toBe(PROJECT_A_ID);
    expect(json.data.units).toBeDefined();
    expect(json.data.units.length).toBeGreaterThan(0);
  });

  it("GET project detail returns 404 for another company's project", async () => {
    (prisma.project.findFirst as jest.Mock).mockResolvedValueOnce(null);
    const res = await getProjectDetail(r("GET", `/api/company/projects/${PROJECT_A_ID}`, companyAuth), { params: projectAParams });
    expect(res.status).toBe(404);
  });

  it("PUT updates project Alpha status to ONGOING", async () => {
    const res = await putProject(r("PUT", `/api/company/projects/${PROJECT_A_ID}`, companyAuth, { status: "ONGOING" }), { params: projectAParams });
    expect(res.status).toBe(200);
    expect((await res.json()).message).toBe("Project updated successfully");
  });

  it("GET returns empty list when company has no projects yet", async () => {
    (prisma.project.findMany as jest.Mock).mockResolvedValueOnce([]);
    const res = await getProjects(r("GET", "/api/company/projects", companyAuth));
    expect((await res.json()).data).toEqual([]);
  });

  it("projects are scoped to company — no cross-company leakage", async () => {
    await getProjects(r("GET", "/api/company/projects", companyAuth));
    expect(prisma.project.findMany as jest.Mock).toHaveBeenCalledWith(
      expect.objectContaining({ where: expect.objectContaining({ companyId: COMPANY_ID }) }),
    );
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// PHASE 4 — Unit Creation (multiple units per project)
// ─────────────────────────────────────────────────────────────────────────────
describe("Phase 4 — Unit Creation (multiple units)", () => {
  const unitA1 = makeUnit(UNIT_A1_ID, PROJECT_A_ID, "Unit A-101", 2);
  const unitA2 = makeUnit(UNIT_A2_ID, PROJECT_A_ID, "Unit A-102", 3);
  const unitA3 = makeUnit(UNIT_A3_ID, PROJECT_A_ID, "Unit A-201", 4);
  const unitB1 = makeUnit(UNIT_B1_ID, PROJECT_B_ID, "Villa B-01",  3);

  beforeEach(() => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(companyStub);
    (prisma.project.findFirst  as jest.Mock).mockResolvedValue({ id: PROJECT_A_ID });
    (prisma.unit.create        as jest.Mock)
      .mockResolvedValueOnce(unitA1)
      .mockResolvedValueOnce(unitA2)
      .mockResolvedValueOnce(unitA3);
    (prisma.unit.findMany  as jest.Mock).mockResolvedValue([unitA1, unitA2, unitA3]);
    (prisma.unit.findFirst as jest.Mock).mockResolvedValue({ id: UNIT_A1_ID });
    (prisma.unit.update    as jest.Mock).mockResolvedValue({ ...unitA1, status: "ACTIVE" });
  });

  it("POST adds unit A-101 (2BHK) to project Alpha", async () => {
    const res = await postUnit(r("POST", `/api/company/projects/${PROJECT_A_ID}/units`, companyAuth, { name: "Unit A-101", bhk: 2, area: 1200, price: 5000000 }), { params: projectAParams });
    expect(res.status).toBe(201);
    expect((await res.json()).message).toBe("Unit added successfully");
  });

  it("POST adds unit A-102 (3BHK) to project Alpha", async () => {
    (prisma.unit.create as jest.Mock).mockResolvedValueOnce(unitA2);
    const res = await postUnit(r("POST", `/api/company/projects/${PROJECT_A_ID}/units`, companyAuth, { name: "Unit A-102", bhk: 3, area: 1500, price: 6500000 }), { params: projectAParams });
    expect(res.status).toBe(201);
    expect((await res.json()).data.id).toBe(UNIT_A2_ID);
  });

  it("POST adds unit A-201 (4BHK penthouse) to project Alpha", async () => {
    (prisma.unit.create as jest.Mock).mockResolvedValueOnce(unitA3);
    const res = await postUnit(r("POST", `/api/company/projects/${PROJECT_A_ID}/units`, companyAuth, { name: "Unit A-201", bhk: 4, area: 2200, price: 12000000 }), { params: projectAParams });
    expect(res.status).toBe(201);
    expect((await res.json()).data.id).toBe(UNIT_A3_ID);
  });

  it("POST adds Villa B-01 to project Beta", async () => {
    (prisma.project.findFirst as jest.Mock).mockReset().mockResolvedValueOnce({ id: PROJECT_B_ID });
    (prisma.unit.create       as jest.Mock).mockReset().mockResolvedValueOnce({ ...unitB1, id: UNIT_B1_ID, name: "Villa B-01" });
    const res = await postUnit(r("POST", `/api/company/projects/${PROJECT_B_ID}/units`, companyAuth, { name: "Villa B-01", bhk: 3, area: 2000, price: 9000000 }), { params: projectBParams });
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.data.id).toBe(UNIT_B1_ID);
    expect(json.data.name).toBe("Villa B-01");
  });

  it("GET lists all 3 units for project Alpha", async () => {
    const res = await getUnits(r("GET", `/api/company/projects/${PROJECT_A_ID}/units`, companyAuth), { params: projectAParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data).toHaveLength(3);
    expect(json.data.map((u: any) => u.id)).toEqual([UNIT_A1_ID, UNIT_A2_ID, UNIT_A3_ID]);
  });

  it("GET returns 404 for units in another company's project", async () => {
    (prisma.project.findFirst as jest.Mock).mockResolvedValueOnce(null);
    const res = await getUnits(r("GET", `/api/company/projects/${PROJECT_A_ID}/units`, companyAuth), { params: projectAParams });
    expect(res.status).toBe(404);
  });

  it("PUT updates unit A-101 status from PENDING to ACTIVE", async () => {
    const res = await putUnit(r("PUT", `/api/company/projects/${PROJECT_A_ID}/units/${UNIT_A1_ID}`, companyAuth, { status: "ACTIVE" }), { params: unitA1Params });
    expect(res.status).toBe(200);
    expect((await res.json()).message).toBe("Unit updated successfully");
  });

  it("PUT rejects invalid status value (COMPLETE is not valid)", async () => {
    const res = await putUnit(r("PUT", `/api/company/projects/${PROJECT_A_ID}/units/${UNIT_A1_ID}`, companyAuth, { status: "COMPLETE" }), { params: unitA1Params });
    expect(res.status).toBe(422);
    expect((await res.json()).details.status).toBeDefined();
  });

  it("PUT updates unit A-102 price", async () => {
    (prisma.unit.findFirst as jest.Mock).mockResolvedValueOnce({ id: UNIT_A2_ID });
    (prisma.unit.update    as jest.Mock).mockResolvedValueOnce({ ...unitA2, price: 7000000 });
    const res = await putUnit(r("PUT", `/api/company/projects/${PROJECT_A_ID}/units/${UNIT_A2_ID}`, companyAuth, { price: 7000000 }), { params: unitA2Params });
    expect(res.status).toBe(200);
  });

  it("PUT returns 404 for non-existent unit", async () => {
    (prisma.unit.findFirst as jest.Mock).mockResolvedValueOnce(null);
    const res = await putUnit(r("PUT", `/api/company/projects/${PROJECT_A_ID}/units/ghost-unit`, companyAuth, { price: 1 }), { params: Promise.resolve({ id: PROJECT_A_ID, unitId: "ghost-unit" }) });
    expect(res.status).toBe(404);
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// PHASE 5 — Lead Assignment
// ─────────────────────────────────────────────────────────────────────────────
describe("Phase 5 — Lead Assignment", () => {
  const lead1 = makeLead(LEAD_1_ID);
  const lead2 = makeLead(LEAD_2_ID);

  const agentUser = { id: AGENT_UUID_1, name: "Agent 1", role: "SELLER", isActive: true };
  const updatedLead = {
    id: LEAD_1_ID,
    status: "NEW",
    score: "COLD",
    assignedTo: AGENT_UUID_1,
    listingId: "listing-wf-001",
    updatedAt: new Date(),
    assignee: { id: AGENT_UUID_1, name: "Agent 1", email: "agent1@sdevs.in" },
  };

  beforeEach(() => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(companyStub);
    (prisma.lead.findMany      as jest.Mock).mockResolvedValue([lead1, lead2]);
    (prisma.lead.count         as jest.Mock).mockResolvedValue(2);
  });

  it("GET /api/company/leads returns all company leads with buyer and listing info", async () => {
    const res = await getLeads(r("GET", "/api/company/leads", companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data).toHaveLength(2);
    expect(json.data[0].buyer.name).toBe("Priya Sharma");
    expect(json.data[0].listing.city).toBe("Chennai");
    expect(json.meta.total).toBe(2);
  });

  it("POST /api/leads/assign — assigns lead 1 to agent 1 (listing owner)", async () => {
    (prisma.lead.findUnique as jest.Mock).mockResolvedValue({
      id: LEAD_1_ID,
      status: "NEW",
      assignedTo: null,
      listing: { ownerId: COMPANY_USER_ID },
    });
    (prisma.user.findUnique as jest.Mock).mockResolvedValue(agentUser);
    (prisma.lead.update     as jest.Mock).mockResolvedValue(updatedLead);

    const ownerToken = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
    const res = await assignLead(r("POST", "/api/leads/assign", ownerToken, { leadId: LEAD_1_ID, agentId: AGENT_UUID_1 }));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data.assignee.name).toBe("Agent 1");
    expect(json.data.assignedTo).toBe(AGENT_UUID_1);
    expect(json.message).toContain("Agent 1");
  });

  it("POST /api/leads/assign — ADMIN can assign without owning the listing", async () => {
    (prisma.lead.findUnique as jest.Mock).mockResolvedValue({
      id: LEAD_1_ID,
      status: "NEW",
      assignedTo: null,
      listing: { ownerId: "someone-else" },
    });
    (prisma.user.findUnique as jest.Mock).mockResolvedValue(agentUser);
    (prisma.lead.update     as jest.Mock).mockResolvedValue(updatedLead);

    const adminToken = `Bearer ${jwt.sign({ sub: "admin-001", role: "ADMIN", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
    const res = await assignLead(r("POST", "/api/leads/assign", adminToken, { leadId: LEAD_1_ID, agentId: AGENT_UUID_1 }));
    expect(res.status).toBe(200);
  });

  it("POST /api/leads/assign — 403 when non-owner tries to assign", async () => {
    (prisma.lead.findUnique as jest.Mock).mockResolvedValue({
      id: LEAD_1_ID,
      status: "NEW",
      assignedTo: null,
      listing: { ownerId: "real-owner-id" },
    });
    const res = await assignLead(r("POST", "/api/leads/assign", userAuth, { leadId: LEAD_1_ID, agentId: AGENT_UUID_1 }));
    expect(res.status).toBe(403);
  });

  it("POST /api/leads/assign — 404 for nonexistent lead", async () => {
    (prisma.lead.findUnique as jest.Mock).mockResolvedValue(null);
    const ownerToken = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
    const res = await assignLead(r("POST", "/api/leads/assign", ownerToken, { leadId: LEAD_1_ID, agentId: AGENT_UUID_1 }));
    expect(res.status).toBe(404);
    expect((await res.json()).error).toBe("Lead not found");
  });

  it("POST /api/leads/assign — 404 for nonexistent agent user", async () => {
    (prisma.lead.findUnique as jest.Mock).mockResolvedValue({ id: LEAD_1_ID, status: "NEW", assignedTo: null, listing: { ownerId: COMPANY_USER_ID } });
    (prisma.user.findUnique as jest.Mock).mockResolvedValue(null);
    const ownerToken = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
    const res = await assignLead(r("POST", "/api/leads/assign", ownerToken, { leadId: LEAD_1_ID, agentId: AGENT_UUID_1 }));
    expect(res.status).toBe(404);
    expect((await res.json()).error).toBe("Assignee user not found");
  });

  it("POST /api/leads/assign — 400 for inactive agent account", async () => {
    (prisma.lead.findUnique as jest.Mock).mockResolvedValue({ id: LEAD_1_ID, status: "NEW", assignedTo: null, listing: { ownerId: COMPANY_USER_ID } });
    (prisma.user.findUnique as jest.Mock).mockResolvedValue({ ...agentUser, isActive: false });
    const ownerToken = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
    const res = await assignLead(r("POST", "/api/leads/assign", ownerToken, { leadId: LEAD_1_ID, agentId: AGENT_UUID_1 }));
    expect(res.status).toBe(400);
    expect((await res.json()).error).toBe("Assignee account is inactive");
  });

  it("POST /api/leads/assign — 422 for invalid UUID format", async () => {
    const ownerToken = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
    const res = await assignLead(r("POST", "/api/leads/assign", ownerToken, { leadId: "not-a-uuid", agentId: AGENT_UUID_1 }));
    expect(res.status).toBe(422);
  });

  it("GET returns empty leads list when no leads exist", async () => {
    (prisma.lead.findMany as jest.Mock).mockResolvedValueOnce([]);
    (prisma.lead.count    as jest.Mock).mockResolvedValueOnce(0);
    const res = await getLeads(r("GET", "/api/company/leads", companyAuth));
    const json = await res.json();
    expect(json.data).toEqual([]);
    expect(json.meta.total).toBe(0);
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// PHASE 6 — Bulk Import
// ─────────────────────────────────────────────────────────────────────────────
describe("Phase 6 — Bulk Import", () => {
  const validRows = [
    { projectName: "Alpha Towers", unitName: "Unit A-301", bhk: 2, area: 1200, price: 5000000, floor: 3 },
    { projectName: "Alpha Towers", unitName: "Unit A-302", bhk: 3, area: 1500, price: 7000000, floor: 3 },
    { projectName: "Beta Villas",  unitName: "Villa B-02",  bhk: 4, area: 2500, price: 11000000, floor: 1 },
  ];

  beforeEach(() => {
    (prisma.company.findUnique  as jest.Mock).mockResolvedValue(companyStub);
    (prisma.project.upsert      as jest.Mock).mockResolvedValue({ id: PROJECT_A_ID });
    (prisma.project.findFirst   as jest.Mock).mockResolvedValue({ id: PROJECT_A_ID });
    (prisma.project.create      as jest.Mock).mockResolvedValue({ id: PROJECT_B_ID });
    (prisma.unit.create         as jest.Mock).mockResolvedValue({ id: UNIT_A1_ID });
  });

  function makeBulkReq(rows: unknown[], auth = companyAuth): NextRequest {
    const blob = new Blob([JSON.stringify(rows)], { type: "application/json" });
    const fd = new FormData();
    fd.append("file", new File([blob], "units.json", { type: "application/json" }));
    return new NextRequest("http://localhost/api/company/bulk-import", {
      method: "POST",
      headers: { authorization: auth },
      body: fd,
    });
  }

  it("imports 3 units across 2 projects and reports correct counts", async () => {
    const res = await bulkImport(makeBulkReq(validRows));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.message).toContain("3 unit(s) imported");
    expect(json.message).toContain("project(s)");
  });

  it("creates one unit per row in the database", async () => {
    await bulkImport(makeBulkReq(validRows));
    expect(prisma.unit.create as jest.Mock).toHaveBeenCalledTimes(3);
  });

  it("returns 422 when no file is attached", async () => {
    const emptyFd = new FormData();
    const res = await bulkImport(new NextRequest("http://localhost/api/company/bulk-import", {
      method: "POST",
      headers: { authorization: companyAuth },
      body: emptyFd,
    }));
    expect(res.status).toBe(422);
    expect((await res.json()).error).toBe("A CSV or JSON file is required");
  });

  it("returns 422 for empty array", async () => {
    const res = await bulkImport(makeBulkReq([]));
    expect(res.status).toBe(422);
    expect((await res.json()).error).toBe("File is empty");
  });

  it("returns 422 when rows are missing required fields (no area/price)", async () => {
    const res = await bulkImport(makeBulkReq([{ projectName: "X", unitName: "Y" }]));
    expect(res.status).toBe(422);
    expect((await res.json()).error).toContain("missing required fields");
  });

  it("returns 422 for invalid JSON content", async () => {
    const blob = new Blob(["this is not json"], { type: "application/json" });
    const fd = new FormData();
    fd.append("file", new File([blob], "bad.json", { type: "application/json" }));
    const res = await bulkImport(new NextRequest("http://localhost/api/company/bulk-import", {
      method: "POST",
      headers: { authorization: companyAuth },
      body: fd,
    }));
    expect(res.status).toBe(422);
    expect((await res.json()).error).toContain("Invalid file format");
  });

  it("returns 422 when JSON is not an array", async () => {
    const res = await bulkImport(makeBulkReq({ projectName: "X" }));
    expect(res.status).toBe(422);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await bulkImport(makeBulkReq(validRows, ownerAuth));
    expect(res.status).toBe(403);
  });

  it("returns 404 when company not found", async () => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValueOnce(null);
    const res = await bulkImport(makeBulkReq(validRows));
    expect(res.status).toBe(404);
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// PHASE 7 — Campaign Creation & Management
// ─────────────────────────────────────────────────────────────────────────────
describe("Phase 7 — Campaign Creation & Management", () => {
  const validCampaignBody = {
    title:    "Q3 Launch Campaign",
    type:     "EMAIL",
    startsAt: "2026-07-01T00:00:00.000Z",
    endsAt:   "2026-09-30T00:00:00.000Z",
    budget:   100000,
    targetUrl: "https://sdevs.in/launch",
  };

  beforeEach(() => {
    (prisma.company.findUnique   as jest.Mock).mockResolvedValue(companyStub);
    (service.createCampaign      as jest.Mock).mockResolvedValue(campaignFull);
    (service.getCompanyCampaigns as jest.Mock).mockResolvedValue({ campaigns: [campaignFull], total: 1, page: 1, limit: 20, totalPages: 1 });
    (service.updateCampaign      as jest.Mock).mockResolvedValue({ ...campaignFull, title: "Q3 Revised Campaign", status: "PAUSED" });
    (service.deleteCampaign      as jest.Mock).mockResolvedValue(undefined);
    (prisma.campaign.findFirst   as jest.Mock).mockResolvedValue(campaignFull);
  });

  it("POST creates campaign with all fields", async () => {
    const res = await postCampaign(r("POST", "/api/company/campaigns", companyAuth, validCampaignBody));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data.id).toBe(CAMPAIGN_ID);
    expect(json.data.type).toBe("EMAIL");
    expect(json.data.status).toBe("ACTIVE");
  });

  it("POST links campaign to correct company", async () => {
    await postCampaign(r("POST", "/api/company/campaigns", companyAuth, validCampaignBody));
    expect(service.createCampaign as jest.Mock).toHaveBeenCalledWith(
      COMPANY_ID,
      expect.objectContaining({ title: "Q3 Launch Campaign", type: "EMAIL" }),
    );
  });

  it("POST returns 400 when title is missing", async () => {
    const { title: _t, ...noTitle } = validCampaignBody;
    const res = await postCampaign(r("POST", "/api/company/campaigns", companyAuth, noTitle));
    expect(res.status).toBe(400);
    expect((await res.json()).error).toContain("title");
  });

  it("POST returns 400 when type is missing", async () => {
    const { type: _ty, ...noType } = validCampaignBody;
    const res = await postCampaign(r("POST", "/api/company/campaigns", companyAuth, noType));
    expect(res.status).toBe(400);
  });

  it("GET lists all campaigns with meta", async () => {
    const res = await getCampaigns(r("GET", "/api/company/campaigns", companyAuth));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.campaigns).toHaveLength(1);
    expect(json.total).toBe(1);
    expect(json.campaigns[0].title).toBe("Q3 Launch Campaign");
  });

  it("GET campaign detail by id", async () => {
    const res = await getCampaign(r("GET", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: campaignParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data.id).toBe(CAMPAIGN_ID);
    expect(json.data.budget).toBe(100000);
  });

  it("GET campaign detail returns 404 for another company's campaign", async () => {
    (prisma.campaign.findFirst as jest.Mock).mockResolvedValueOnce(null);
    const res = await getCampaign(r("GET", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: campaignParams });
    expect(res.status).toBe(404);
  });

  it("PUT updates campaign title and pauses it", async () => {
    const res = await putCampaign(r("PUT", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth, { title: "Q3 Revised Campaign", status: "PAUSED" }), { params: campaignParams });
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.data.title).toBe("Q3 Revised Campaign");
    expect(json.data.status).toBe("PAUSED");
  });

  it("PUT returns 404 when campaign not found", async () => {
    (service.updateCampaign as jest.Mock).mockRejectedValueOnce(Object.assign(new Error("Campaign not found"), { status: 404 }));
    const res = await putCampaign(r("PUT", `/api/company/campaigns/ghost`, companyAuth, { title: "X" }), { params: Promise.resolve({ id: "ghost" }) });
    expect(res.status).toBe(404);
  });

  it("DELETE removes campaign and confirms", async () => {
    const res = await deleteCampaign(r("DELETE", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: campaignParams });
    expect(res.status).toBe(200);
    expect((await res.json()).message).toBe("Campaign deleted");
  });

  it("DELETE calls service with correct ids", async () => {
    await deleteCampaign(r("DELETE", `/api/company/campaigns/${CAMPAIGN_ID}`, companyAuth), { params: campaignParams });
    expect(service.deleteCampaign as jest.Mock).toHaveBeenCalledWith(COMPANY_ID, CAMPAIGN_ID);
  });

  it("GET returns empty campaigns list", async () => {
    (service.getCompanyCampaigns as jest.Mock).mockResolvedValueOnce({ campaigns: [], total: 0, page: 1, limit: 20, totalPages: 0 });
    const res = await getCampaigns(r("GET", "/api/company/campaigns", companyAuth));
    expect((await res.json()).campaigns).toEqual([]);
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// PHASE 8 — Analytics dashboard (validates cross-entity relationships)
// ─────────────────────────────────────────────────────────────────────────────
describe("Phase 8 — Analytics dashboard (cross-entity relationships)", () => {
  beforeEach(() => {
    (prisma.company.findUnique as jest.Mock).mockResolvedValue(companyStub);
    (prisma.project.count  as jest.Mock)
      .mockResolvedValueOnce(2)   // totalProjects (2 projects created)
      .mockResolvedValueOnce(2)   // upcomingProjects
      .mockResolvedValueOnce(0)   // ongoingProjects
      .mockResolvedValueOnce(0);  // completedProjects
    (prisma.agent.count    as jest.Mock)
      .mockResolvedValueOnce(2)   // totalAgents (agent3 was deleted)
      .mockResolvedValueOnce(1);  // activeAgents (agent2 was deactivated)
    (prisma.unit.count     as jest.Mock)
      .mockResolvedValueOnce(7)   // totalUnits (4 manual + 3 bulk)
      .mockResolvedValueOnce(6)   // availableUnits
      .mockResolvedValueOnce(1);  // soldUnits
    (prisma.lead.count     as jest.Mock)
      .mockResolvedValueOnce(2)   // totalLeads
      .mockResolvedValueOnce(1)   // newLeads
      .mockResolvedValueOnce(1)   // contactedLeads
      .mockResolvedValueOnce(0)   // siteVisitLeads
      .mockResolvedValueOnce(0)   // negotiationLeads
      .mockResolvedValueOnce(0)   // closedLeads
      .mockResolvedValueOnce(0)   // lostLeads
      .mockResolvedValueOnce(1)   // hotLeads
      .mockResolvedValueOnce(1)   // warmLeads
      .mockResolvedValueOnce(0);  // coldLeads
    (prisma.campaign.count as jest.Mock)
      .mockResolvedValueOnce(1)   // totalCampaigns
      .mockResolvedValueOnce(1);  // activeCampaigns (1 created, campaign was NOT deleted in this phase)
    (prisma.lead.groupBy   as jest.Mock).mockResolvedValue([
      { assignedTo: AGENT_UUID_1, _count: { id: 1 } },
    ]);
  });

  it("GET /api/company/analytics returns 200 with full dashboard", async () => {
    const res = await getAnalytics(r("GET", "/api/company/analytics", companyAuth));
    expect(res.status).toBe(200);
    const { data } = await res.json();

    // Projects — 2 total across the workflow
    expect(data.projects.total).toBe(2);
    expect(data.projects.upcoming).toBe(2);
    expect(data.projects.ongoing).toBe(0);

    // Agents — agent3 deleted, agent2 deactivated → 2 total, 1 active
    expect(data.agents.total).toBe(2);
    expect(data.agents.active).toBe(1);
    expect(data.agents.inactive).toBe(1);

    // Units — 4 manual + 3 bulk imported = 7
    expect(data.units.total).toBe(7);
    expect(data.units.available).toBe(6);
    expect(data.units.sold).toBe(1);

    // Leads — 2 total
    expect(data.leads.total).toBe(2);

    // Campaigns — 1 active
    expect(data.campaigns.total).toBe(1);
    expect(data.campaigns.active).toBe(1);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await getAnalytics(r("GET", "/api/company/analytics", ownerAuth));
    expect(res.status).toBe(403);
  });

  it("returns zeros for a fresh company with no data", async () => {
    (prisma.project.count  as jest.Mock).mockReset().mockResolvedValue(0);
    (prisma.agent.count    as jest.Mock).mockReset().mockResolvedValue(0);
    (prisma.unit.count     as jest.Mock).mockReset().mockResolvedValue(0);
    (prisma.lead.count     as jest.Mock).mockReset().mockResolvedValue(0);
    (prisma.campaign.count as jest.Mock).mockReset().mockResolvedValue(0);
    (prisma.lead.groupBy   as jest.Mock).mockReset().mockResolvedValue([]);

    const res = await getAnalytics(r("GET", "/api/company/analytics", companyAuth));
    const { data } = await res.json();
    expect(data.projects.total).toBe(0);
    expect(data.agents.total).toBe(0);
    expect(data.units.total).toBe(0);
    expect(data.leads.total).toBe(0);
    expect(data.campaigns.total).toBe(0);
  });

  it("returns 500 on db error", async () => {
    (prisma.company.findUnique as jest.Mock).mockRejectedValueOnce(new Error("DB error"));
    const res = await getAnalytics(r("GET", "/api/company/analytics", companyAuth));
    expect(res.status).toBe(500);
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// PHASE 9 — Global error handling
// ─────────────────────────────────────────────────────────────────────────────
describe("Phase 9 — Database error handling across all routes", () => {
  it("GET /api/company returns 500 on db error", async () => {
    (prisma.user.findUnique as jest.Mock).mockRejectedValue(new Error("DB"));
    expect((await getProfile(r("GET", "/api/company", companyAuth))).status).toBe(500);
  });

  it("GET /api/company/projects returns 500 on db error", async () => {
    (prisma.company.findUnique as jest.Mock).mockRejectedValue(new Error("DB"));
    expect((await getProjects(r("GET", "/api/company/projects", companyAuth))).status).toBe(500);
  });

  it("POST /api/company/projects returns 500 on db error", async () => {
    (prisma.company.findUnique as jest.Mock).mockRejectedValue(new Error("DB"));
    expect((await postProject(r("POST", "/api/company/projects", companyAuth, { name: "X", address: "A", city: "B", locality: "C" }))).status).toBe(500);
  });

  it("GET /api/company/agents returns 500 on db error", async () => {
    (prisma.company.findUnique as jest.Mock).mockRejectedValue(new Error("DB"));
    expect((await getAgents(r("GET", "/api/company/agents", companyAuth))).status).toBe(500);
  });

  it("GET /api/company/leads returns 500 on db error", async () => {
    (prisma.company.findUnique as jest.Mock).mockRejectedValue(new Error("DB"));
    expect((await getLeads(r("GET", "/api/company/leads", companyAuth))).status).toBe(500);
  });

  it("GET /api/company/analytics returns 500 on db error", async () => {
    (prisma.company.findUnique as jest.Mock).mockRejectedValue(new Error("DB"));
    expect((await getAnalytics(r("GET", "/api/company/analytics", companyAuth))).status).toBe(500);
  });

  it("POST /api/company/campaigns returns 500 on db error", async () => {
    (prisma.company.findUnique as jest.Mock).mockRejectedValue(new Error("DB"));
    expect((await postCampaign(r("POST", "/api/company/campaigns", companyAuth, { title: "X", type: "EMAIL", startsAt: "2026-07-01", endsAt: "2026-09-30" }))).status).toBe(500);
  });

  it("POST /api/company/bulk-import returns 500 on db error", async () => {
    (prisma.company.findUnique as jest.Mock).mockRejectedValue(new Error("DB"));
    const blob = new Blob([JSON.stringify([{ projectName: "X", unitName: "Y", area: 100, price: 1000 }])], { type: "application/json" });
    const fd = new FormData();
    fd.append("file", new File([blob], "units.json", { type: "application/json" }));
    const req = new NextRequest("http://localhost/api/company/bulk-import", {
      method: "POST", headers: { authorization: companyAuth }, body: fd,
    });
    expect((await bulkImport(req)).status).toBe(500);
  });
});
