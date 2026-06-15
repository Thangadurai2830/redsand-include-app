import { prisma } from "@/lib/prisma";
import { LeadStatus, LeadScore, ProjectStatus, ListingStatus } from "@prisma/client";

// ─── Company profile ──────────────────────────────────────────────────────────

export async function getCompanyProfile(userId: string) {
  const company = await prisma.company.findUnique({
    where: { userId },
    include: {
      agents: { select: { id: true, name: true, email: true, phone: true, isActive: true } },
    },
  });
  if (!company) throw Object.assign(new Error("Company profile not found"), { status: 404 });
  return company;
}

export interface UpsertCompanyInput {
  name: string;
  reraId?: string;
  description?: string;
  website?: string;
  logo?: string;
}

export async function upsertCompanyProfile(userId: string, input: UpsertCompanyInput) {
  // Issue #16: use Prisma native upsert — atomic, no TOCTOU race between findUnique+create
  return prisma.company.upsert({
    where: { userId },
    create: { userId, ...input, isVerified: false, plan: "FREE" },
    update: input,
  });
}

// ─── Projects ─────────────────────────────────────────────────────────────────

export interface CreateProjectInput {
  name: string;
  description?: string;
  address: string;
  city: string;
  locality: string;
  lat?: number;
  lng?: number;
  launchDate?: Date;
  status?: ProjectStatus;
  reraId?: string;
}

export async function createProject(companyId: string, input: CreateProjectInput) {
  return prisma.project.create({
    data: { companyId, ...input, status: input.status ?? ProjectStatus.UPCOMING },
  });
}

export async function getCompanyProjects(companyId: string, page = 1, limit = 20) {
  const skip = (page - 1) * limit;
  const [projects, total] = await Promise.all([
    prisma.project.findMany({
      where: { companyId },
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
      include: { units: { select: { id: true, status: true } } },
    }),
    prisma.project.count({ where: { companyId } }),
  ]);
  return { projects, total, page, limit, totalPages: Math.ceil(total / limit) };
}

export async function updateProject(companyId: string, projectId: string, input: Partial<CreateProjectInput>) {
  // Issue #3: merged ownership into WHERE
  try {
    return await prisma.project.update({ where: { id: projectId, companyId }, data: input });
  } catch (err: any) {
    if (err?.code === "P2025") throw Object.assign(new Error("Project not found"), { status: 404 });
    throw err;
  }
}

export async function deleteProject(companyId: string, projectId: string): Promise<void> {
  // Issue #3: merged ownership into WHERE
  try {
    await prisma.project.delete({ where: { id: projectId, companyId } });
  } catch (err: any) {
    if (err?.code === "P2025") throw Object.assign(new Error("Project not found"), { status: 404 });
    throw err;
  }
}

// ─── Units ────────────────────────────────────────────────────────────────────

export interface CreateUnitInput {
  name: string;
  bhk?: number;
  area?: number;
  price?: number;
  floor?: number;
  status?: ListingStatus;
}

export async function addUnit(companyId: string, projectId: string, input: CreateUnitInput) {
  const project = await prisma.project.findFirst({ where: { id: projectId, companyId } });
  if (!project) throw Object.assign(new Error("Project not found"), { status: 404 });
  return prisma.unit.create({
    data: {
      projectId,
      name: input.name,
      bhk: input.bhk,
      area: input.area ?? 0,
      price: input.price ?? 0,
      floor: input.floor,
      status: input.status ?? ListingStatus.ACTIVE,
    },
  });
}

export async function getProjectUnits(projectId: string, companyId: string, page = 1, limit = 50) {
  const project = await prisma.project.findFirst({ where: { id: projectId, companyId } });
  if (!project) throw Object.assign(new Error("Project not found"), { status: 404 });

  const skip = (page - 1) * limit;
  const [units, total] = await Promise.all([
    prisma.unit.findMany({
      where: { projectId },
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
    }),
    prisma.unit.count({ where: { projectId } }),
  ]);
  return { units, total, page, limit, totalPages: Math.ceil(total / limit) };
}

export async function updateUnit(
  companyId: string,
  projectId: string,
  unitId: string,
  input: Partial<CreateUnitInput>,
) {
  const project = await prisma.project.findFirst({ where: { id: projectId, companyId } });
  if (!project) throw Object.assign(new Error("Project not found"), { status: 404 });
  try {
    return await prisma.unit.update({ where: { id: unitId, projectId }, data: input });
  } catch (err: any) {
    if (err?.code === "P2025") throw Object.assign(new Error("Unit not found"), { status: 404 });
    throw err;
  }
}

export async function deleteUnit(companyId: string, projectId: string, unitId: string): Promise<void> {
  const project = await prisma.project.findFirst({ where: { id: projectId, companyId } });
  if (!project) throw Object.assign(new Error("Project not found"), { status: 404 });
  try {
    await prisma.unit.delete({ where: { id: unitId, projectId } });
  } catch (err: any) {
    if (err?.code === "P2025") throw Object.assign(new Error("Unit not found"), { status: 404 });
    throw err;
  }
}

// ─── Leads ────────────────────────────────────────────────────────────────────

export async function getCompanyLeads(companyId: string, page = 1, limit = 20) {
  const skip = (page - 1) * limit;
  const [leads, total] = await Promise.all([
    prisma.lead.findMany({
      where: { listing: { owner: { company: { id: companyId } } } },
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
      include: {
        buyer: { select: { id: true, name: true, email: true, phone: true } },
        listing: { select: { id: true, address: true, city: true, purpose: true } },
        assignee: { select: { id: true, name: true } },
      },
    }),
    prisma.lead.count({ where: { listing: { owner: { company: { id: companyId } } } } }),
  ]);
  return { leads, total, page, limit, totalPages: Math.ceil(total / limit) };
}

export async function getLeadById(companyId: string, leadId: string) {
  const lead = await prisma.lead.findFirst({
    where: { id: leadId, listing: { owner: { company: { id: companyId } } } },
    include: {
      buyer: { select: { id: true, name: true, email: true, phone: true } },
      listing: { select: { id: true, address: true, city: true, purpose: true, rent: true, price: true } },
      assignee: { select: { id: true, name: true } },
    },
  });
  if (!lead) throw Object.assign(new Error("Lead not found"), { status: 404 });
  return lead;
}

export async function updateLeadStatus(companyId: string, leadId: string, status: LeadStatus, score?: LeadScore) {
  const lead = await prisma.lead.findFirst({
    where: { id: leadId, listing: { owner: { company: { id: companyId } } } },
  });
  if (!lead) throw Object.assign(new Error("Lead not found"), { status: 404 });
  return prisma.lead.update({
    where: { id: leadId },
    data: { status, ...(score ? { score } : {}) },
  });
}

export async function assignLead(companyId: string, leadId: string, agentUserId: string) {
  const lead = await prisma.lead.findFirst({
    where: { id: leadId, listing: { owner: { company: { id: companyId } } } },
  });
  if (!lead) throw Object.assign(new Error("Lead not found"), { status: 404 });
  return prisma.lead.update({ where: { id: leadId }, data: { assignedTo: agentUserId } });
}

// ─── Agents ───────────────────────────────────────────────────────────────────

export interface CreateAgentInput {
  name: string;
  email: string;
  phone: string;
}

export async function addAgent(companyId: string, input: CreateAgentInput) {
  return prisma.agent.create({ data: { companyId, ...input } });
}

export async function getCompanyAgents(companyId: string) {
  return prisma.agent.findMany({
    where: { companyId },
    orderBy: { createdAt: "desc" },
  });
}

export async function updateAgent(companyId: string, agentId: string, input: Partial<CreateAgentInput> & { isActive?: boolean }) {
  try {
    return await prisma.agent.update({ where: { id: agentId, companyId }, data: input });
  } catch (err: any) {
    if (err?.code === "P2025") throw Object.assign(new Error("Agent not found"), { status: 404 });
    throw err;
  }
}

export async function deleteAgent(companyId: string, agentId: string): Promise<void> {
  try {
    await prisma.agent.delete({ where: { id: agentId, companyId } });
  } catch (err: any) {
    if (err?.code === "P2025") throw Object.assign(new Error("Agent not found"), { status: 404 });
    throw err;
  }
}

// ─── Campaigns ────────────────────────────────────────────────────────────────

export interface CreateCampaignInput {
  title: string;
  type: string;
  targetUrl?: string;
  budget?: number;
  startsAt: Date;
  endsAt: Date;
}

export async function createCampaign(companyId: string, input: CreateCampaignInput) {
  return prisma.campaign.create({
    data: { companyId, ...input, status: "ACTIVE" },
  });
}

export async function getCompanyCampaigns(companyId: string, page = 1, limit = 20) {
  const skip = (page - 1) * limit;
  const [campaigns, total] = await Promise.all([
    prisma.campaign.findMany({
      where: { companyId },
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
    }),
    prisma.campaign.count({ where: { companyId } }),
  ]);
  return { campaigns, total, page, limit, totalPages: Math.ceil(total / limit) };
}

export async function updateCampaign(companyId: string, campaignId: string, input: Partial<CreateCampaignInput> & { status?: string }) {
  // Issue #3: merged ownership into WHERE
  try {
    return await prisma.campaign.update({ where: { id: campaignId, companyId }, data: input });
  } catch (err: any) {
    if (err?.code === "P2025") throw Object.assign(new Error("Campaign not found"), { status: 404 });
    throw err;
  }
}

export async function deleteCampaign(companyId: string, campaignId: string): Promise<void> {
  // Issue #3: merged ownership into WHERE
  try {
    await prisma.campaign.delete({ where: { id: campaignId, companyId } });
  } catch (err: any) {
    if (err?.code === "P2025") throw Object.assign(new Error("Campaign not found"), { status: 404 });
    throw err;
  }
}

// ─── Bulk import ──────────────────────────────────────────────────────────────

export interface BulkListingRow {
  address: string;
  city: string;
  locality: string;
  purpose: string;
  type: string;
  bhk?: number;
  rent?: number;
  price?: number;
  area?: number;
  lat?: number;
  lng?: number;
  description?: string;
}

export async function bulkImportListings(companyUserId: string, rows: BulkListingRow[]) {
  // Issue #13: validate rows first, then use createMany for a single batched INSERT
  // instead of N sequential round-trips
  const valid: any[] = [];
  const errors: { row: number; error: string }[] = [];

  for (let i = 0; i < rows.length; i++) {
    const row = rows[i];
    if (!row.address || !row.city || !row.locality || !row.purpose || !row.type) {
      errors.push({ row: i + 1, error: "Missing required fields: address, city, locality, purpose, type" });
      continue;
    }
    valid.push({
      ownerId: companyUserId,
      address: row.address,
      city: row.city,
      locality: row.locality,
      purpose: row.purpose as any,
      type: row.type as any,
      bhk: row.bhk,
      rent: row.rent,
      price: row.price,
      area: row.area ?? 0,
      lat: row.lat ?? 0,
      lng: row.lng ?? 0,
      description: row.description ?? "",
      status: "PENDING" as const,
    });
  }

  let created = 0;
  if (valid.length > 0) {
    const result = await prisma.listing.createMany({ data: valid, skipDuplicates: false });
    created = result.count;
  }

  return { created, errors };
}
