import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { requireRole } from "@/middleware/rbac";
import { approveListing } from "@/modules/admin/service";

export async function PUT(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;
  const roleCheck = requireRole(auth, "ADMIN");
  if (roleCheck) return roleCheck;

  const { id } = await params;

  try {
    await approveListing(id, auth.userId);
    return NextResponse.json({ success: true, message: "Listing approved" });
  } catch (err: any) {
    return NextResponse.json(
      { success: false, error: err.message },
      { status: err.status ?? 500 }
    );
  }
}
