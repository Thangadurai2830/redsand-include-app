import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { z } from "zod";
import { prisma } from "@/lib/prisma";

const UpdateUserSchema = z.object({
  name: z.string().min(1).optional(),
  role: z.enum(["USER", "OWNER", "SELLER", "COMPANY", "ADMIN"]).optional(),
  plan: z.enum(["FREE", "BASIC", "PRO", "ENTERPRISE"]).optional(),
  isVerified: z.boolean().optional(),
  isActive: z.boolean().optional(),
});

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { id } = await params;
  const user = await prisma.user.findUnique({
    where: { id },
    select: {
      id: true,
      name: true,
      email: true,
      phone: true,
      role: true,
      plan: true,
      isVerified: true,
      isActive: true,
      avatar: true,
      preferences: true,
      createdAt: true,
      updatedAt: true,
    },
  });

  if (!user) {
    return NextResponse.json({ success: false, error: "User not found" }, { status: 404 });
  }

  return NextResponse.json({ success: true, data: user });
}

export async function PATCH(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { id } = await params;

  if (id === auth.userId) {
    return NextResponse.json({ success: false, error: "Cannot modify your own admin account" }, { status: 422 });
  }

  const body = await req.json().catch(() => ({}));
  const parsed = UpdateUserSchema.safeParse(body);

  if (!parsed.success) {
    return NextResponse.json(
      { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
      { status: 422 }
    );
  }

  // Prevent demoting or modifying another admin account
  const target = await prisma.user.findUnique({ where: { id }, select: { role: true } });
  if (target?.role === "ADMIN") {
    return NextResponse.json({ success: false, error: "Cannot modify another admin account" }, { status: 403 });
  }

  try {
    const user = await prisma.$transaction(async (tx) => {
      const updated = await tx.user.update({
        where: { id },
        data: parsed.data,
        select: {
          id: true,
          name: true,
          email: true,
          phone: true,
          role: true,
          plan: true,
          isVerified: true,
          isActive: true,
          updatedAt: true,
        },
      });

      await tx.auditLog.create({
        data: {
          userId: auth.userId,
          action: "USER_UPDATED",
          entityType: "USER",
          entityId: id,
          newVal: parsed.data as any,
        },
      });

      return updated;
    });

    return NextResponse.json({ success: true, data: user });
  } catch (err: unknown) {
    const code = (err as { code?: string }).code;
    if (code === "P2025") {
      return NextResponse.json({ success: false, error: "User not found" }, { status: 404 });
    }
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { id } = await params;

  if (id === auth.userId) {
    return NextResponse.json({ success: false, error: "Cannot delete your own admin account" }, { status: 422 });
  }

  try {
    await prisma.$transaction(async (tx) => {
      const user = await tx.user.findUnique({
        where: { id },
        select: { id: true, name: true, email: true, role: true },
      });
      if (!user) throw Object.assign(new Error("User not found"), { code: "P2025" });
      if (user.role === "ADMIN") throw Object.assign(new Error("Cannot delete another admin account"), { code: "ADMIN_GUARD" });

      await tx.auditLog.create({
        data: {
          userId: auth.userId,
          action: "USER_DELETED",
          entityType: "USER",
          entityId: id,
          newVal: { deletedUser: { id: user.id, name: user.name, email: user.email, role: user.role } },
        },
      });

      await tx.user.delete({ where: { id } });
    });

    return NextResponse.json({ success: true, message: "User deleted" });
  } catch (err: unknown) {
    const code = (err as { code?: string }).code;
    const message = (err as { message?: string }).message;
    if (code === "P2025") {
      return NextResponse.json({ success: false, error: "User not found" }, { status: 404 });
    }
    if (code === "ADMIN_GUARD") {
      return NextResponse.json({ success: false, error: message }, { status: 403 });
    }
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
