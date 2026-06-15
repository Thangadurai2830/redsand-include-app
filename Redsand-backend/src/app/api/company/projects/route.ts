import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { isCompanyRole } from "@/middleware/rbac";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { ProjectStatus } from "@prisma/client";
import { emitCompanyProjectUpdate } from "@/lib/socket";

const CreateProjectSchema = z.object({
  name: z.string().min(2, "Name must be at least 2 characters"),
  description: z.string().optional().nullable(),
  launchDate: z.string().datetime().optional().nullable(),
  phase: z.string().optional().nullable(),
  status: z.nativeEnum(ProjectStatus).optional().default(ProjectStatus.UPCOMING),
});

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
      select: { id: true },
    });

    if (!company) {
      return NextResponse.json(
        { success: false, error: "Company profile not found" },
        { status: 404 }
      );
    }

    const projects = await prisma.project.findMany({
      where: { companyId: company.id },
      select: {
        id: true,
        name: true,
        description: true,
        launchDate: true,
        phase: true,
        status: true,
        createdAt: true,
        updatedAt: true,
        _count: { select: { units: true } },
      },
      orderBy: { createdAt: "desc" },
    });

    return NextResponse.json({ success: true, data: projects });
  } catch (err) {
    console.error("[company/projects GET]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function POST(req: NextRequest) {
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

    if (!company) {
      return NextResponse.json(
        { success: false, error: "Company profile not found" },
        { status: 404 }
      );
    }

    const body = await req.json();
    const parsed = CreateProjectSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const { name, description, launchDate, phase, status } = parsed.data;

    const project = await prisma.project.create({
      data: {
        companyId: company.id,
        name,
        description,
        launchDate: launchDate ? new Date(launchDate) : null,
        phase,
        status,
      },
      select: {
        id: true,
        name: true,
        description: true,
        launchDate: true,
        phase: true,
        status: true,
        createdAt: true,
        updatedAt: true,
        _count: { select: { units: true } },
      },
    });

    emitCompanyProjectUpdate(auth.userId, project as Record<string, unknown>);

    return NextResponse.json(
      { success: true, data: project, message: "Project created successfully" },
      { status: 201 }
    );
  } catch (err) {
    console.error("[company/projects POST]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
