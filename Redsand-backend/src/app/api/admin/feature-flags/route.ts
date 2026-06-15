import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { z } from "zod";
import { getFeatureFlags, createFeatureFlag } from "@/modules/admin/service";

const CreateFlagSchema = z.object({
  key: z.string().min(1),
  value: z.unknown(),
  enabled: z.boolean().default(false),
});

export async function GET(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  try {
    const flags = await getFeatureFlags();
    return NextResponse.json({ success: true, data: flags });
  } catch {
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function POST(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const body = await req.json().catch(() => ({}));
  const parsed = CreateFlagSchema.safeParse(body);

  if (!parsed.success) {
    return NextResponse.json(
      { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
      { status: 422 }
    );
  }

  try {
    const flag = await createFeatureFlag(
      parsed.data.key,
      parsed.data.value,
      parsed.data.enabled,
      auth.userId,
    );
    return NextResponse.json({ success: true, data: flag }, { status: 201 });
  } catch (err: any) {
    return NextResponse.json(
      { success: false, error: err.message },
      { status: err.status ?? 500 }
    );
  }
}
