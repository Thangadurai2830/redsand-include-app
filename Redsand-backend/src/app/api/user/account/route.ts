import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";

// DELETE /api/user/account  — soft-deletes the account (isActive = false)
export async function DELETE(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  try {
    await prisma.user.update({
      where: { id: auth.userId },
      data: { isActive: false },
    });

    return NextResponse.json({ success: true, message: "Account deleted" });
  } catch (err) {
    console.error("[DELETE /api/user/account]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
