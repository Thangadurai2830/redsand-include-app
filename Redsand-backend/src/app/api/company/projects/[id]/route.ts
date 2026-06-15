import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { isCompanyRole } from "@/middleware/rbac";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { ProjectStatus } from "@prisma/client";
import { emitCompanyProjectUpdate } from "@/lib/socket";
import { deleteProject } from "@/modules/company/service";

const UpdateProjectSchema = z.object({
  name: z.string().min(2).optional(),
  description: z.string().optional().nullable(),
  launchDate: z.string().datetime().optional().nullable(),
  phase: z.string().optional().nullable(),
  status: z.nativeEnum(ProjectStatus).optional(),
});

async function getCompanyProject(userId: string, projectId: string) {
  const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
  if (!company) return { error: "Company profile not found", status: 404 };
  const project = await prisma.project.findFirst({ where: { id: projectId, companyId: company.id } });
  if (!project) return { error: "Project not found", status: 404 };
  return { companyId: company.id, project };
}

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

    const { id } = await params;
    const result = await getCompanyProject(auth.userId, id);
    if ("error" in result) return NextResponse.json({ success: false, error: result.error }, { status: result.status });

    const project = await prisma.project.findUnique({
      where: { id },
      select: {
        id: true, name: true, description: true, launchDate: true,
        phase: true, status: true, createdAt: true, updatedAt: true,
        units: {
          select: { id: true, name: true, bhk: true, area: true, price: true, floor: true, status: true, createdAt: true },
          orderBy: { createdAt: "asc" },
        },
        _count: { select: { units: true } },
      },
    });

    return NextResponse.json({ success: true, data: project });
  } catch (err) {
    console.error("[company/projects/:id GET]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function PUT(req: NextRequest, { params }: { params: Promise<{ id: string }> }) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    if (!isCompanyRole(auth)) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only company accounts can access this resource" },
        { status: 403 }
      );
    }

    const { id } = await params;
    const result = await getCompanyProject(auth.userId, id);
    if ("error" in result) return NextResponse.json({ success: false, error: result.error }, { status: result.status });

    const body = await req.json();
    const parsed = UpdateProjectSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const { name, description, launchDate, phase, status } = parsed.data;

    const project = await prisma.project.update({
      where: { id },
      data: {
        ...(name !== undefined && { name }),
        ...(description !== undefined && { description }),
        ...(launchDate !== undefined && { launchDate: launchDate ? new Date(launchDate) : null }),
        ...(phase !== undefined && { phase }),
        ...(status !== undefined && { status }),
      },
      select: {
        id: true, name: true, description: true, launchDate: true,
        phase: true, status: true, createdAt: true, updatedAt: true,
        _count: { select: { units: true } },
      },
    });

    emitCompanyProjectUpdate(auth.userId, project as Record<string, unknown>);

    return NextResponse.json({ success: true, data: project, message: "Project updated successfully" });
  } catch (err) {
    console.error("[company/projects/:id PUT]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function DELETE(req: NextRequest, { params }: { params: Promise<{ id: string }> }) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    if (!isCompanyRole(auth)) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only company accounts can access this resource" },
        { status: 403 }
      );
    }

    const { id } = await params;
    const company = await prisma.company.findUnique({ where: { userId: auth.userId }, select: { id: true } });
    if (!company) return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });

    await deleteProject(company.id, id);
    return NextResponse.json({ success: true, message: "Project deleted successfully" });
  } catch (err: any) {
    if (err?.status === 404) return NextResponse.json({ success: false, error: err.message }, { status: 404 });
    console.error("[company/projects/:id DELETE]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
