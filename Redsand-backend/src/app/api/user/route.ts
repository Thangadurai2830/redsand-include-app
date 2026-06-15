import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";

const USER_SELECT = {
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
} as const;

export async function GET(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  try {
    const user = await prisma.user.findUnique({
      where: { id: auth.userId },
      select: USER_SELECT,
    });

    if (!user) {
      return NextResponse.json({ success: false, error: "User not found" }, { status: 404 });
    }

    return NextResponse.json({ success: true, data: user });
  } catch (err) {
    console.error("[GET /api/user]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
