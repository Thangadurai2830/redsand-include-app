import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { prisma } from "@/lib/prisma";

export async function GET(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { searchParams } = new URL(req.url);
  const page = Math.max(1, parseInt(searchParams.get("page") ?? "1"));
  const limit = Math.min(100, Math.max(1, parseInt(searchParams.get("limit") ?? "20")));
  const skip = (page - 1) * limit;
  const status = searchParams.get("status") ?? undefined;

  const where = {
    ...(status ? { status: status as never } : {}),
  };

  const [reports, total] = await Promise.all([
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
    data: reports,
    meta: { page, limit, total, totalPages: Math.ceil(total / limit) },
  });
}
