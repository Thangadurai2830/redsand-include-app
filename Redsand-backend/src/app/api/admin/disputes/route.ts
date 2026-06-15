import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { getDisputes, createDispute } from "@/modules/admin/service";
import { DisputeStatus } from "@prisma/client";
import { prisma } from "@/lib/prisma";

const CreateDisputeSchema = z.object({
  againstId: z.string().uuid("againstId must be a valid UUID"),
  category: z.string().min(1).max(100),
  description: z.string().min(10).max(2000),
  entityType: z.string().optional(),
  entityId: z.string().optional(),
});

export async function GET(req: NextRequest) {
  const ctx = await requireAuth(req);
  if (!isAuthContext(ctx)) return ctx;
  const denied = requireRole(ctx, "ADMIN");
  if (denied) return denied;

  try {
    const { searchParams } = new URL(req.url);
    const statusRaw = searchParams.get("status") ?? undefined;
    const status = statusRaw && Object.values(DisputeStatus).includes(statusRaw as DisputeStatus)
      ? (statusRaw as DisputeStatus)
      : undefined;
    const page = Math.max(1, parseInt(searchParams.get("page") ?? "1"));
    const limit = Math.min(100, Math.max(1, parseInt(searchParams.get("limit") ?? "20")));

    const result = await getDisputes(status, page, limit);
    return NextResponse.json({ success: true, ...result });
  } catch {
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// Any authenticated user can file a dispute against another user
export async function POST(req: NextRequest) {
  const ctx = await requireAuth(req);
  if (!isAuthContext(ctx)) return ctx;

  try {
    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return NextResponse.json({ success: false, error: "Invalid JSON body" }, { status: 400 });
    }

    const parsed = CreateDisputeSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 },
      );
    }

    const { againstId, category, description, entityType, entityId } = parsed.data;

    // Prevent self-disputes
    if (ctx.userId === againstId) {
      return NextResponse.json(
        { success: false, error: "You cannot file a dispute against yourself" },
        { status: 422 }
      );
    }

    // Verify the target user exists
    const targetUser = await prisma.user.findUnique({
      where: { id: againstId },
      select: { id: true },
    });
    if (!targetUser) {
      return NextResponse.json({ success: false, error: "Target user not found" }, { status: 404 });
    }

    // Prevent duplicate open disputes between same users on same entity
    const duplicate = await prisma.dispute.findFirst({
      where: {
        raisedBy: ctx.userId,
        againstId,
        status: DisputeStatus.OPEN,
        ...(entityId ? { entityId } : {}),
      },
    });
    if (duplicate) {
      return NextResponse.json(
        { success: false, error: "You already have an open dispute against this user" },
        { status: 409 }
      );
    }

    const dispute = await createDispute(ctx.userId, againstId, category, description, entityType, entityId);
    return NextResponse.json({ success: true, data: dispute }, { status: 201 });
  } catch {
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
