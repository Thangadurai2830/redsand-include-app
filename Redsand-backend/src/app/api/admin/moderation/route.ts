import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { getModerationQueue } from "@/modules/admin/service";
import { ModerationStatus, ModerationEntityType } from "@prisma/client";

export async function GET(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  try {
    const { searchParams } = new URL(req.url);
    const page = Math.max(1, parseInt(searchParams.get("page") ?? "1"));
    const limit = Math.min(100, Math.max(1, parseInt(searchParams.get("limit") ?? "20")));

    const statusRaw = searchParams.get("status") ?? undefined;
    const typeRaw = searchParams.get("type") ?? undefined;

    const status =
      statusRaw && Object.values(ModerationStatus).includes(statusRaw as ModerationStatus)
        ? (statusRaw as ModerationStatus)
        : ModerationStatus.PENDING;

    const entityType =
      typeRaw && Object.values(ModerationEntityType).includes(typeRaw as ModerationEntityType)
        ? (typeRaw as ModerationEntityType)
        : undefined;

    const result = await getModerationQueue(entityType, status, page, limit);

    return NextResponse.json({
      success: true,
      data: result.items,
      meta: {
        page: result.page,
        limit: result.limit,
        total: result.total,
        totalPages: result.totalPages,
      },
    });
  } catch {
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
