import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { isCompanyRole } from "@/middleware/rbac";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { ListingStatus } from "@prisma/client";
import { emitCompanyUnitUpdate } from "@/lib/socket";
import { deleteUnit } from "@/modules/company/service";

const UpdateUnitSchema = z.object({
  name: z.string().min(1).optional(),
  bhk: z.number().int().positive().optional().nullable(),
  area: z.number().positive().optional(),
  price: z.number().min(0).optional(),
  floor: z.number().int().optional().nullable(),
  status: z.nativeEnum(ListingStatus).optional(),
});

export async function PUT(
  req: NextRequest,
  { params }: { params: Promise<{ id: string; unitId: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    if (!isCompanyRole(auth)) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only company accounts can access this resource" },
        { status: 403 }
      );
    }

    const { id: projectId, unitId } = await params;

    const company = await prisma.company.findUnique({ where: { userId: auth.userId }, select: { id: true } });
    if (!company) return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });

    const project = await prisma.project.findFirst({
      where: { id: projectId, companyId: company.id },
      select: { id: true },
    });
    if (!project) return NextResponse.json({ success: false, error: "Project not found" }, { status: 404 });

    const unit = await prisma.unit.findFirst({ where: { id: unitId, projectId }, select: { id: true } });
    if (!unit) return NextResponse.json({ success: false, error: "Unit not found" }, { status: 404 });

    const body = await req.json();
    const parsed = UpdateUnitSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const updated = await prisma.unit.update({
      where: { id: unitId },
      data: parsed.data,
      select: { id: true, name: true, bhk: true, area: true, price: true, floor: true, status: true, createdAt: true },
    });

    emitCompanyUnitUpdate(auth.userId, projectId, updated as Record<string, unknown>);

    return NextResponse.json({ success: true, data: updated, message: "Unit updated successfully" });
  } catch (err) {
    console.error("[company/projects/:id/units/:unitId PUT]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string; unitId: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    if (!isCompanyRole(auth)) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only company accounts can access this resource" },
        { status: 403 }
      );
    }

    const { id: projectId, unitId } = await params;
    const company = await prisma.company.findUnique({ where: { userId: auth.userId }, select: { id: true } });
    if (!company) return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });

    await deleteUnit(company.id, projectId, unitId);
    return NextResponse.json({ success: true, message: "Unit deleted successfully" });
  } catch (err: any) {
    if (err?.status === 404) return NextResponse.json({ success: false, error: err.message }, { status: 404 });
    console.error("[company/projects/:id/units/:unitId DELETE]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
