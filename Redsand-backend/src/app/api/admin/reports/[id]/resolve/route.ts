import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { z } from "zod";
import { prisma } from "@/lib/prisma";

const ResolveSchema = z.object({
  status: z.enum(["APPROVED", "REJECTED"]),
  note: z.string().optional(),
});

export async function PUT(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { id } = await params;
  const body = await req.json().catch(() => ({}));
  const parsed = ResolveSchema.safeParse(body);

  if (!parsed.success) {
    return NextResponse.json(
      { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
      { status: 422 }
    );
  }

  try {
    const report = await prisma.$transaction(async (tx) => {
      const existing = await tx.moderationQueue.findUnique({ where: { id } });
      if (!existing) throw Object.assign(new Error("Report not found"), { code: "P2025" });

      const updated = await tx.moderationQueue.update({
        where: { id },
        data: {
          status: parsed.data.status,
          reviewerId: auth.userId,
          note: parsed.data.note,
        },
        select: { id: true, entityType: true, entityId: true, status: true, note: true },
      });

      await tx.auditLog.create({
        data: {
          userId: auth.userId,
          action: `REPORT_${parsed.data.status}`,
          entityType: existing.entityType,
          entityId: existing.entityId,
          newVal: { reportId: id, status: parsed.data.status, note: parsed.data.note ?? null },
        },
      });

      return updated;
    });

    return NextResponse.json({ success: true, data: report, message: "Report resolved" });
  } catch (err: unknown) {
    const code = (err as { code?: string }).code;
    if (code === "P2025") {
      return NextResponse.json({ success: false, error: "Report not found" }, { status: 404 });
    }
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
