import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { assignLead } from "@/modules/company/service";
import { prisma } from "@/lib/prisma";

async function handleAssignLead(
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
    // Accept both agentUserId (backend) and agentId (Flutter client)
    const agentUserId = body.agentUserId ?? body.agentId;

    if (!agentUserId) {
      return NextResponse.json({ success: false, error: "agentId required" }, { status: 400 });
    }

    const company = await prisma.company.findUnique({ where: { userId: ctx.userId }, select: { id: true } });
    if (!company && ctx.role !== "ADMIN") {
      return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });
    }

    const lead = await assignLead(company?.id ?? "admin", id, agentUserId);
    return NextResponse.json({ success: true, data: lead });
  } catch (err: any) {
    return NextResponse.json({ success: false, error: err.message }, { status: err.status ?? 500 });
  }
}

export const PUT = handleAssignLead;
export const POST = handleAssignLead;
