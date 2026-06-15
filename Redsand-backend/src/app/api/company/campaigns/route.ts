import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { createCampaign, getCompanyCampaigns } from "@/modules/company/service";
import { prisma } from "@/lib/prisma";

async function getCompanyId(userId: string) {
  const c = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
  return c?.id;
}

export async function GET(req: NextRequest) {
  const ctx = await requireAuth(req);
  if (!isAuthContext(ctx)) return ctx;
  const denied = requireRole(ctx, "COMPANY", "ADMIN");
  if (denied) return denied;

  try {
    const { searchParams } = new URL(req.url);
    const page = parseInt(searchParams.get("page") ?? "1");
    const limit = parseInt(searchParams.get("limit") ?? "20");

    const companyId = await getCompanyId(ctx.userId);
    if (!companyId) return NextResponse.json({ success: false, error: "Company not found" }, { status: 404 });

    const result = await getCompanyCampaigns(companyId, page, limit);
    return NextResponse.json({ success: true, ...result });
  } catch (err: any) {
    return NextResponse.json({ success: false, error: err.message }, { status: err.status ?? 500 });
  }
}

export async function POST(req: NextRequest) {
  const ctx = await requireAuth(req);
  if (!isAuthContext(ctx)) return ctx;
  const denied = requireRole(ctx, "COMPANY", "ADMIN");
  if (denied) return denied;

  try {
    const body = await req.json();
    const companyId = await getCompanyId(ctx.userId);
    if (!companyId) return NextResponse.json({ success: false, error: "Company not found" }, { status: 404 });

    const { title, type, targetUrl, budget, startsAt, endsAt } = body;
    if (!title || !type || !startsAt || !endsAt) {
      return NextResponse.json({ success: false, error: "title, type, startsAt, endsAt are required" }, { status: 400 });
    }

    const campaign = await createCampaign(companyId, {
      title,
      type,
      targetUrl,
      budget,
      startsAt: new Date(startsAt),
      endsAt: new Date(endsAt),
    });
    return NextResponse.json({ success: true, data: campaign }, { status: 201 });
  } catch (err: any) {
    return NextResponse.json({ success: false, error: err.message }, { status: err.status ?? 500 });
  }
}
