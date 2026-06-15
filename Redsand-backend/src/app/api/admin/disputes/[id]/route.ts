import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { getDisputeById, resolveDispute } from "@/modules/admin/service";

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> },
) {
  const ctx = await requireAuth(req);
  if (!isAuthContext(ctx)) return ctx;
  const denied = requireRole(ctx, "ADMIN");
  if (denied) return denied;

  const { id } = await params;
  try {
    const dispute = await getDisputeById(id);
    return NextResponse.json({ success: true, data: dispute });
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
  const denied = requireRole(ctx, "ADMIN");
  if (denied) return denied;

  const { id } = await params;
  try {
    const body = await req.json();
    const { resolution } = body;

    if (!resolution) {
      return NextResponse.json({ success: false, error: "resolution is required" }, { status: 400 });
    }

    await resolveDispute(id, ctx.userId, resolution);
    return NextResponse.json({ success: true, message: "Dispute resolved" });
  } catch (err: any) {
    return NextResponse.json({ success: false, error: err.message }, { status: err.status ?? 500 });
  }
}
