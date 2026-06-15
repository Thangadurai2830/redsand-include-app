import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { isCompanyRole } from "@/middleware/rbac";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { getIO } from "@/lib/socket";

const CreateAgentSchema = z.object({
  name: z.string().min(2, "Name must be at least 2 characters"),
  email: z.string().email("Invalid email address"),
  phone: z.string().min(7).max(20),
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

    const company = await prisma.company.findUnique({ where: { userId: auth.userId }, select: { id: true } });
    if (!company) return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });

    const agents = await prisma.agent.findMany({
      where: { companyId: company.id },
      select: { id: true, name: true, email: true, phone: true, isActive: true, createdAt: true },
      orderBy: { createdAt: "desc" },
    });

    return NextResponse.json({ success: true, data: agents });
  } catch (err) {
    console.error("[company/agents GET]", err);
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

    const company = await prisma.company.findUnique({ where: { userId: auth.userId }, select: { id: true } });
    if (!company) return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });

    const body = await req.json();
    const parsed = CreateAgentSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const agent = await prisma.agent.create({
      data: { companyId: company.id, ...parsed.data },
      select: { id: true, name: true, email: true, phone: true, isActive: true, createdAt: true },
    });

    try {
      getIO().to(`company:${auth.userId}`).emit("company:agent:created", agent);
    } catch { /* socket not initialised in test env */ }

    return NextResponse.json(
      { success: true, data: agent, message: "Agent added successfully" },
      { status: 201 }
    );
  } catch (err) {
    console.error("[company/agents POST]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
