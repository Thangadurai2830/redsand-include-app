import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { z } from "zod";
import { prisma } from "@/lib/prisma";

const ReviewSchema = z.object({
  status: z.enum(["APPROVED", "REJECTED"]),
  note: z.string().optional(),
});

const VALID_TYPES = ["LISTING", "USER", "REVIEW", "COMPANY"] as const;

export async function PATCH(
  req: NextRequest,
  { params }: { params: Promise<{ type: string; id: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { type, id } = await params;

  if (!VALID_TYPES.includes(type as (typeof VALID_TYPES)[number])) {
    return NextResponse.json(
      { success: false, error: `Invalid type. Must be one of: ${VALID_TYPES.join(", ")}` },
      { status: 400 }
    );
  }

  const body = await req.json().catch(() => ({}));
  const parsed = ReviewSchema.safeParse(body);

  if (!parsed.success) {
    return NextResponse.json(
      { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
      { status: 422 }
    );
  }

  try {
    const item = await prisma.$transaction(async (tx) => {
      const existing = await tx.moderationQueue.findUnique({ where: { id } });
      if (!existing) throw Object.assign(new Error("Moderation item not found"), { code: "P2025" });

      const updated = await tx.moderationQueue.update({
        where: { id },
        data: {
          status: parsed.data.status,
          reviewerId: auth.userId,
          note: parsed.data.note,
        },
        select: { id: true, entityType: true, entityId: true, status: true, note: true, reviewerId: true },
      });

      await tx.auditLog.create({
        data: {
          userId: auth.userId,
          action: `MODERATION_${parsed.data.status}`,
          entityType: type,
          entityId: existing.entityId,
          newVal: { moderationId: id, status: parsed.data.status, note: parsed.data.note ?? null },
        },
      });

      return updated;
    });

    return NextResponse.json({ success: true, data: item });
  } catch (err: unknown) {
    const code = (err as { code?: string }).code;
    if (code === "P2025") {
      return NextResponse.json({ success: false, error: "Moderation item not found" }, { status: 404 });
    }
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
