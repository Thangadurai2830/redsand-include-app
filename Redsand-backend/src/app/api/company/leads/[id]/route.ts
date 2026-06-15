import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { getLeadById, updateLeadStatus } from "@/modules/company/service";
import { prisma } from "@/lib/prisma";
import { LeadStatus, LeadScore } from "@prisma/client";

async function getCompanyId(userId: string): Promise<string | null> {
  const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
  return company?.id ?? null;
}

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> },
) {
  const ctx = await requireAuth(req);
  if (!isAuthContext(ctx)) return ctx;
  const denied = requireRole(ctx, "COMPANY", "ADMIN");
  if (denied) return denied;

  const { id } = await params;
  try {
    const companyId = ctx.role === "ADMIN" ? null : await getCompanyId(ctx.userId);
    if (!companyId && ctx.role !== "ADMIN") {
      return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });
    }

    const lead = companyId
      ? await getLeadById(companyId, id)
      : await prisma.lead.findUnique({ where: { id }, include: { buyer: { select: { id: true, name: true, email: true } }, listing: true } });

    return NextResponse.json({ success: true, data: lead });
  } catch (err: any) {
    return NextResponse.json({ success: false, error: err.message }, { status: err.status ?? 500 });
  }
}

export async function PUT(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> },
) {
  const ctx = await requireAuth(req);
  if (!isAuthContext(ctx)) return ctx;
  const denied = requireRole(ctx, "COMPANY", "ADMIN");
  if (denied) return denied;

  const { id } = await params;
  try {
    const body = await req.json();
    const companyId = await getCompanyId(ctx.userId);
    if (!companyId && ctx.role !== "ADMIN") {
      return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });
    }

    const lead = await updateLeadStatus(
      companyId ?? "admin",
      id,
      body.status as LeadStatus,
      body.score as LeadScore | undefined,
    );
    return NextResponse.json({ success: true, data: lead });
  } catch (err: any) {
    return NextResponse.json({ success: false, error: err.message }, { status: err.status ?? 500 });
  }
}
