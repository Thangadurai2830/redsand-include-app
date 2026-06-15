import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { isCompanyRole } from "@/middleware/rbac";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { ListingStatus } from "@prisma/client";
import { emitCompanyUnitUpdate } from "@/lib/socket";

const CreateUnitSchema = z.object({
  name: z.string().min(1, "Name is required"),
  bhk: z.number().int().positive().optional().nullable(),
  area: z.number().positive("Area must be positive"),
  price: z.number().min(100, "Price must be at least 100"),
  floor: z.number().int().optional().nullable(),
  status: z.nativeEnum(ListingStatus).optional().default(ListingStatus.PENDING),
});

export async function GET(req: NextRequest, { params }: { params: Promise<{ id: string }> }) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    if (!isCompanyRole(auth)) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only company accounts can access this resource" },
        { status: 403 }
      );
    }

    const { id: projectId } = await params;

    const company = await prisma.company.findUnique({ where: { userId: auth.userId }, select: { id: true } });
    if (!company) return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });

    const project = await prisma.project.findFirst({ where: { id: projectId, companyId: company.id }, select: { id: true } });
    if (!project) return NextResponse.json({ success: false, error: "Project not found" }, { status: 404 });

    const units = await prisma.unit.findMany({
      where: { projectId },
      select: { id: true, name: true, bhk: true, area: true, price: true, floor: true, status: true, createdAt: true },
      orderBy: { createdAt: "asc" },
    });

    return NextResponse.json({ success: true, data: units });
  } catch (err) {
    console.error("[company/projects/:id/units GET]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function POST(req: NextRequest, { params }: { params: Promise<{ id: string }> }) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    if (!isCompanyRole(auth)) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only company accounts can access this resource" },
        { status: 403 }
      );
    }

    const { id: projectId } = await params;

    const company = await prisma.company.findUnique({ where: { userId: auth.userId }, select: { id: true } });
    if (!company) return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });

    const project = await prisma.project.findFirst({ where: { id: projectId, companyId: company.id }, select: { id: true } });
    if (!project) return NextResponse.json({ success: false, error: "Project not found" }, { status: 404 });

    const body = await req.json();
    const parsed = CreateUnitSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const unit = await prisma.unit.create({
      data: { projectId, ...parsed.data },
      select: { id: true, name: true, bhk: true, area: true, price: true, floor: true, status: true, createdAt: true },
    });

    emitCompanyUnitUpdate(auth.userId, projectId, unit as Record<string, unknown>);

    return NextResponse.json(
      { success: true, data: unit, message: "Unit added successfully" },
      { status: 201 }
    );
  } catch (err) {
    console.error("[company/projects/:id/units POST]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
