import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { updateCampaign, deleteCampaign } from "@/modules/company/service";
import { prisma } from "@/lib/prisma";

async function getCompanyId(userId: string) {
  const c = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
  return c?.id;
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
    const companyId = await getCompanyId(ctx.userId);
    if (!companyId) return NextResponse.json({ success: false, error: "Company not found" }, { status: 404 });

    const campaign = await prisma.campaign.findFirst({ where: { id, companyId } });
    if (!campaign) return NextResponse.json({ success: false, error: "Campaign not found" }, { status: 404 });

    return NextResponse.json({ success: true, data: campaign });
  } catch (err: any) {
    return NextResponse.json({ success: false, error: err.message }, { status: err.status ?? 500 });
  }
}

async function handleCampaignUpdate(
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
    if (!companyId) return NextResponse.json({ success: false, error: "Company not found" }, { status: 404 });

    const campaign = await updateCampaign(companyId, id, body);
    return NextResponse.json({ success: true, data: campaign });
  } catch (err: any) {
    return NextResponse.json({ success: false, error: err.message }, { status: err.status ?? 500 });
  }
}

export const PUT = handleCampaignUpdate;
export const PATCH = handleCampaignUpdate;

export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> },
) {
  const ctx = await requireAuth(req);
  if (!isAuthContext(ctx)) return ctx;
  const denied = requireRole(ctx, "COMPANY", "ADMIN");
  if (denied) return denied;

  const { id } = await params;
  try {
    const companyId = await getCompanyId(ctx.userId);
    if (!companyId) return NextResponse.json({ success: false, error: "Company not found" }, { status: 404 });

    await deleteCampaign(companyId, id);
    return NextResponse.json({ success: true, message: "Campaign deleted" });
  } catch (err: any) {
    return NextResponse.json({ success: false, error: err.message }, { status: err.status ?? 500 });
  }
}
