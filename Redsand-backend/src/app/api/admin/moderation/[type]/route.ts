import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { prisma } from "@/lib/prisma";

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ type: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { type } = await params;
  const validTypes = ["LISTING", "USER", "REVIEW", "COMPANY"];
  if (!validTypes.includes(type.toUpperCase())) {
    return NextResponse.json({ success: false, error: "Invalid entity type" }, { status: 400 });
  }

  const { searchParams } = new URL(req.url);
  const page = Math.max(1, parseInt(searchParams.get("page") ?? "1"));
  const limit = Math.min(100, Math.max(1, parseInt(searchParams.get("limit") ?? "20")));
  const skip = (page - 1) * limit;
  const status = searchParams.get("status") ?? undefined;

  const where = {
    entityType: type.toUpperCase() as never,
    ...(status ? { status: status as never } : {}),
  };

  const [items, total] = await Promise.all([
    prisma.moderationQueue.findMany({
      where,
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
      include: {
        reviewer: { select: { id: true, name: true, email: true } },
      },
    }),
    prisma.moderationQueue.count({ where }),
  ]);

  return NextResponse.json({
    success: true,
    data: items,
    meta: { page, limit, total, totalPages: Math.ceil(total / limit) },
  });
}
