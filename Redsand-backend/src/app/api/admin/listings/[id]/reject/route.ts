import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { z } from "zod";
import { rejectListing } from "@/modules/admin/service";

const RejectSchema = z.object({
  reason: z.string().min(1).optional(),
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
  const parsed = RejectSchema.safeParse(body);

  try {
    await rejectListing(id, auth.userId, parsed.success ? parsed.data.reason : undefined);
    return NextResponse.json({ success: true, message: "Listing rejected" });
  } catch (err: any) {
    return NextResponse.json(
      { success: false, error: err.message },
      { status: err.status ?? 500 }
    );
  }
}
