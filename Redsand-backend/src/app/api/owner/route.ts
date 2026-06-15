import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { Role } from "@prisma/client";
import { getOwnerProfile, updateOwnerProfile, deleteOwnerProfile } from "@/modules/owner/service";
import { emitProfileUpdate } from "@/lib/socket";

const UpdateProfileSchema = z.object({
  name: z.string().min(1).max(100).optional(),
  phone: z.string().regex(/^\+?[1-9]\d{1,14}$/).optional(),
  avatar: z.string().url().optional(),
  preferences: z.record(z.unknown()).optional(),
});

// ── GET /api/owner ─────────────────────────────────────────────────────────────
export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners can access this resource" },
        { status: 403 }
      );
    }

    const result = await getOwnerProfile(auth.userId);
    if (result.error === "not_found") {
      return NextResponse.json({ success: false, error: "User not found" }, { status: 404 });
    }
    if (result.error === "inactive") {
      return NextResponse.json({ success: false, error: "Account is disabled" }, { status: 403 });
    }

    return NextResponse.json({ success: true, data: result.data });
  } catch (err) {
    console.error("[owner GET]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// ── PATCH /api/owner ───────────────────────────────────────────────────────────
export async function PATCH(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners can update their profile" },
        { status: 403 }
      );
    }

    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return NextResponse.json({ success: false, error: "Invalid JSON body" }, { status: 400 });
    }

    const parsed = UpdateProfileSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    if (Object.keys(parsed.data).length === 0) {
      return NextResponse.json({ success: false, error: "No fields provided to update" }, { status: 400 });
    }

    const result = await updateOwnerProfile(auth.userId, parsed.data);

    if (result.error === "phone_exists") {
      return NextResponse.json({ success: false, error: "Phone number already in use" }, { status: 409 });
    }

    // Push the updated profile to any open socket connections for this user
    emitProfileUpdate(auth.userId, result.data as unknown as Record<string, unknown>);

    return NextResponse.json({
      success: true,
      data: result.data,
      message: "Profile updated successfully",
    });
  } catch (err) {
    console.error("[owner PATCH]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// ── DELETE /api/owner ──────────────────────────────────────────────────────────
export async function DELETE(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners can delete their account" },
        { status: 403 }
      );
    }

    const result = await deleteOwnerProfile(auth.userId);

    return NextResponse.json({
      success: true,
      message: "Account deactivated successfully",
    });
  } catch (err) {
    console.error("[owner DELETE]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
