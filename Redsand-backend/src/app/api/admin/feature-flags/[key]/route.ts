import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { z } from "zod";
import { getFeatureFlags, updateFeatureFlag, deleteFeatureFlag } from "@/modules/admin/service";
import { prisma } from "@/lib/prisma";

const UpdateFlagSchema = z.object({
  value: z.unknown().optional(),
  enabled: z.boolean().optional(),
});

const KeySchema = z.object({
  key: z.string().min(1, "Key is required"),
});

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ key: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { key } = await params;
  if (!KeySchema.safeParse({ key }).success) {
    return NextResponse.json({ success: false, error: "Key is required" }, { status: 400 });
  }

  try {
    const flag = await prisma.featureFlag.findUnique({ where: { key } });
    if (!flag) {
      return NextResponse.json({ success: false, error: "Feature flag not found" }, { status: 404 });
    }
    return NextResponse.json({ success: true, data: flag });
  } catch {
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function PATCH(
  req: NextRequest,
  { params }: { params: Promise<{ key: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { key } = await params;
  if (!KeySchema.safeParse({ key }).success) {
    return NextResponse.json({ success: false, error: "Key is required" }, { status: 400 });
  }

  const body = await req.json().catch(() => ({}));
  const parsed = UpdateFlagSchema.safeParse(body);
  if (!parsed.success) {
    return NextResponse.json(
      { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
      { status: 422 }
    );
  }

  try {
    const flag = await updateFeatureFlag(key, parsed.data, auth.userId);
    return NextResponse.json({ success: true, data: flag });
  } catch (err: any) {
    return NextResponse.json(
      { success: false, error: err.message },
      { status: err.status ?? 500 }
    );
  }
}

export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ key: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { key } = await params;

  try {
    await deleteFeatureFlag(key, auth.userId);
    return NextResponse.json({ success: true, message: "Feature flag deleted" });
  } catch (err: any) {
    return NextResponse.json(
      { success: false, error: err.message },
      { status: err.status ?? 500 }
    );
  }
}
