import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { emitProfileUpdate } from "@/lib/socket";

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

const UpdateProfileSchema = z.object({
  name: z.string().min(1).max(100).optional(),
  avatar: z.string().url().optional(),
  preferences: z.record(z.string(), z.unknown()).optional(),
});

// GET /api/user/profile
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
    console.error("[GET /api/user/profile]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// PATCH /api/user/profile  body: { name?, avatar?, preferences? }
export async function PATCH(req: NextRequest) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  try {
    const body = await req.json();
    const parsed = UpdateProfileSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const { preferences, ...rest } = parsed.data;

    const user = await prisma.user.update({
      where: { id: auth.userId },
      data: {
        ...rest,
        ...(preferences !== undefined && { preferences: preferences as object }),
      },
      select: USER_SELECT,
    });

    emitProfileUpdate(auth.userId, user as unknown as Record<string, unknown>);

    return NextResponse.json({ success: true, data: user, message: "Profile updated" });
  } catch (err) {
    console.error("[PATCH /api/user/profile]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
