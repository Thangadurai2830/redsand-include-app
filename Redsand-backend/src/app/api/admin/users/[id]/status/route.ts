import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { notifyAccountStatusChanged } from "@/modules/notifications/service";

const StatusSchema = z.object({
  isActive: z.boolean(),
});

export async function POST(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { id } = await params;

  if (id === auth.userId) {
    return NextResponse.json({ success: false, error: "Cannot change your own account status" }, { status: 422 });
  }

  const body = await req.json().catch(() => ({}));
  const parsed = StatusSchema.safeParse(body);

  if (!parsed.success) {
    return NextResponse.json(
      { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
      { status: 422 }
    );
  }

  try {
    const user = await prisma.$transaction(async (tx) => {
      const updated = await tx.user.update({
        where: { id },
        data: { isActive: parsed.data.isActive },
        select: { id: true, name: true, email: true, isActive: true, updatedAt: true },
      });

      await tx.auditLog.create({
        data: {
          userId: auth.userId,
          action: parsed.data.isActive ? "USER_ACTIVATED" : "USER_BANNED",
          entityType: "USER",
          entityId: id,
          newVal: { isActive: parsed.data.isActive },
        },
      });

      return updated;
    });

    notifyAccountStatusChanged(id, parsed.data.isActive).catch(() => {});

    return NextResponse.json({
      success: true,
      data: user,
      message: `User ${parsed.data.isActive ? "activated" : "deactivated"}`,
    });
  } catch (err: unknown) {
    const code = (err as { code?: string }).code;
    if (code === "P2025") {
      return NextResponse.json({ success: false, error: "User not found" }, { status: 404 });
    }
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
