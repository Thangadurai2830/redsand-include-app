import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { isCompanyRole } from "@/middleware/rbac";
import { prisma } from "@/lib/prisma";
import { ProjectStatus, ListingStatus, LeadStatus, LeadScore } from "@prisma/client";

export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    if (!isCompanyRole(auth)) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only company accounts can access this resource" },
        { status: 403 }
      );
    }

    const company = await prisma.company.findUnique({ where: { userId: auth.userId }, select: { id: true } });
    if (!company) return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });

    const leadWhere = { listing: { owner: { company: { id: company.id } } } };

    const [
      totalProjects,
      upcomingProjects,
      ongoingProjects,
      completedProjects,
      totalAgents,
      activeAgents,
      totalUnits,
      availableUnits,
      soldUnits,
      totalLeads,
      newLeads,
      contactedLeads,
      siteVisitLeads,
      negotiationLeads,
      closedLeads,
      lostLeads,
      hotLeads,
      warmLeads,
      coldLeads,
      totalCampaigns,
      activeCampaigns,
      agentLeadCounts,
    ] = await Promise.all([
      prisma.project.count({ where: { companyId: company.id } }),
      prisma.project.count({ where: { companyId: company.id, status: ProjectStatus.UPCOMING } }),
      prisma.project.count({ where: { companyId: company.id, status: ProjectStatus.ONGOING } }),
      prisma.project.count({ where: { companyId: company.id, status: ProjectStatus.COMPLETED } }),
      prisma.agent.count({ where: { companyId: company.id } }),
      prisma.agent.count({ where: { companyId: company.id, isActive: true } }),
      prisma.unit.count({ where: { project: { companyId: company.id } } }),
      prisma.unit.count({ where: { project: { companyId: company.id }, status: ListingStatus.ACTIVE } }),
      prisma.unit.count({ where: { project: { companyId: company.id }, status: ListingStatus.SOLD } }),
      prisma.lead.count({ where: leadWhere }),
      prisma.lead.count({ where: { ...leadWhere, status: LeadStatus.NEW } }),
      prisma.lead.count({ where: { ...leadWhere, status: LeadStatus.CONTACTED } }),
      prisma.lead.count({ where: { ...leadWhere, status: LeadStatus.SITE_VISIT } }),
      prisma.lead.count({ where: { ...leadWhere, status: LeadStatus.NEGOTIATION } }),
      prisma.lead.count({ where: { ...leadWhere, status: LeadStatus.CLOSED } }),
      prisma.lead.count({ where: { ...leadWhere, status: LeadStatus.LOST } }),
      prisma.lead.count({ where: { ...leadWhere, score: LeadScore.HOT } }),
      prisma.lead.count({ where: { ...leadWhere, score: LeadScore.WARM } }),
      prisma.lead.count({ where: { ...leadWhere, score: LeadScore.COLD } }),
      prisma.campaign.count({ where: { companyId: company.id } }),
      prisma.campaign.count({ where: { companyId: company.id, status: "ACTIVE" } }),
      prisma.lead.groupBy({
        by: ["assignedTo"],
        where: { ...leadWhere, assignedTo: { not: null } },
        _count: { id: true },
      }),
    ]);

    const conversionRate = totalLeads > 0 ? Math.round((closedLeads / totalLeads) * 100) : 0;

    const agentPerformance = agentLeadCounts
      .filter((r) => r.assignedTo)
      .map((r) => ({ agentUserId: r.assignedTo, leadsAssigned: r._count.id }))
      .sort((a, b) => b.leadsAssigned - a.leadsAssigned);

    return NextResponse.json({
      success: true,
      data: {
        projects: {
          total: totalProjects,
          upcoming: upcomingProjects,
          ongoing: ongoingProjects,
          completed: completedProjects,
        },
        agents: {
          total: totalAgents,
          active: activeAgents,
          inactive: totalAgents - activeAgents,
          performance: agentPerformance,
        },
        units: {
          total: totalUnits,
          available: availableUnits,
          sold: soldUnits,
        },
        leads: {
          total: totalLeads,
          new: newLeads,
          contacted: contactedLeads,
          siteVisit: siteVisitLeads,
          negotiation: negotiationLeads,
          closed: closedLeads,
          lost: lostLeads,
          conversionRate,
          byScore: { hot: hotLeads, warm: warmLeads, cold: coldLeads },
        },
        campaigns: {
          total: totalCampaigns,
          active: activeCampaigns,
        },
      },
    });
  } catch (err) {
    console.error("[company/analytics GET]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
