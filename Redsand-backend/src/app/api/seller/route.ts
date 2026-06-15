import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { prisma } from "@/lib/prisma";

const SELLER_SELECT = {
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
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    const user = await prisma.user.findUnique({
      where: { id: auth.userId },
      select: SELLER_SELECT,
    });

    if (!user) {
      return NextResponse.json({ success: false, error: "Seller profile not found" }, { status: 404 });
    }

    if (!["SELLER", "OWNER", "COMPANY"].includes(user.role)) {
      return NextResponse.json({ success: false, error: "Seller profile not found" }, { status: 404 });
    }

    return NextResponse.json({ success: true, data: user });
  } catch (err) {
    console.error("[seller] GET /api/seller", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
