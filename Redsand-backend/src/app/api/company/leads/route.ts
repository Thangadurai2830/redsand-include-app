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

    const company = await prisma.company.findUnique({ where: { userId: auth.userId }, select: { id: true } });
    if (!company) return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });

    const [leads, total] = await Promise.all([
      prisma.lead.findMany({
        where: { listing: { ownerId: auth.userId } },
        select: {
          id: true,
          status: true,
          score: true,
          assignedTo: true,
          createdAt: true,
          updatedAt: true,
          listing: { select: { id: true, address: true, city: true, purpose: true, type: true } },
          buyer: { select: { id: true, name: true, email: true, phone: true } },
          assignee: { select: { id: true, name: true, email: true } },
        },
        orderBy: { createdAt: "desc" },
      }),
      prisma.lead.count({ where: { listing: { ownerId: auth.userId } } }),
    ]);

    return NextResponse.json({ success: true, data: leads, meta: { total } });
  } catch (err) {
    console.error("[company/leads GET]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
