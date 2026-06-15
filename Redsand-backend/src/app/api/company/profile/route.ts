import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { isCompanyRole } from "@/middleware/rbac";
import { prisma } from "@/lib/prisma";

export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    if (!isCompanyRole(auth)) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only company accounts can access this resource" },
        { status: 403 }
      );
    }

    const company = await prisma.company.findUnique({
      where: { userId: auth.userId },
      include: {
        user: { select: { name: true, email: true, phone: true, avatar: true } },
      },
    });
    if (!company)
      return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });

    return NextResponse.json({ success: true, data: company });
  } catch (err) {
    console.error("[company/profile GET]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function PATCH(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    if (!isCompanyRole(auth)) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only company accounts can access this resource" },
        { status: 403 }
      );
    }

    const company = await prisma.company.findUnique({
      where: { userId: auth.userId },
      select: { id: true },
    });
    if (!company)
      return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });

    const body = await req.json();
    const { name, reraId, logo, address, website, description } = body;

    const updateData: Record<string, unknown> = {};
    if (name !== undefined) updateData.name = name;
    if (reraId !== undefined) updateData.reraId = reraId;
    if (logo !== undefined) updateData.logo = logo;
    if (address !== undefined) updateData.address = address;
    if (website !== undefined) updateData.website = website;
    if (description !== undefined) updateData.description = description;

    const updatedCompany = await prisma.company.update({
      where: { id: company.id },
      data: updateData,
      include: {
        user: { select: { name: true, email: true, phone: true, avatar: true } },
      },
    });

    return NextResponse.json({ success: true, data: updatedCompany });
  } catch (err) {
    console.error("[company/profile PATCH]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
