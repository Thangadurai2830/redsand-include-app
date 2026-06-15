import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { updateAgent, deleteAgent } from "@/modules/company/service";
import { prisma } from "@/lib/prisma";

async function handleAgentUpdate(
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
    const company = await prisma.company.findUnique({ where: { userId: ctx.userId }, select: { id: true } });
    if (!company) return NextResponse.json({ success: false, error: "Company not found" }, { status: 404 });

    const agent = await updateAgent(company.id, id, body);
    return NextResponse.json({ success: true, data: agent });
  } catch (err: any) {
    return NextResponse.json({ success: false, error: err.message }, { status: err.status ?? 500 });
  }
}

export const PUT = handleAgentUpdate;
export const PATCH = handleAgentUpdate;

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
    const company = await prisma.company.findUnique({ where: { userId: ctx.userId }, select: { id: true } });
    if (!company) return NextResponse.json({ success: false, error: "Company not found" }, { status: 404 });

    await deleteAgent(company.id, id);
    return NextResponse.json({ success: true, message: "Agent removed" });
  } catch (err: any) {
    return NextResponse.json({ success: false, error: err.message }, { status: err.status ?? 500 });
  }
}
