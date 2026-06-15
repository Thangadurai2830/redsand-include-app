import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { isCompanyRole } from "@/middleware/rbac";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { emitProfileUpdate } from "@/lib/socket";

const CompanyProfileSchema = z.object({
  name: z.string().min(2).optional(),
  reraId: z.string().optional().nullable(),
  logo: z.string().url().optional().nullable(),
  address: z.string().optional().nullable(),
  website: z.string().url().optional().nullable(),
  description: z.string().optional().nullable(),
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

    const user = await prisma.user.findUnique({
      where: { id: auth.userId },
      select: { isActive: true, name: true },
    });

    if (!user) {
      return NextResponse.json({ success: false, error: "User not found" }, { status: 404 });
    }

    if (!user.isActive) {
      return NextResponse.json({ success: false, error: "Account is disabled" }, { status: 403 });
    }

    await prisma.company.upsert({
      where: { userId: auth.userId },
      create: { userId: auth.userId, name: user.name },
      update: {},
    });

    const company = await prisma.company.findUnique({
      where: { userId: auth.userId },
      select: {
        id: true,
        name: true,
        reraId: true,
        isVerified: true,
        plan: true,
        logo: true,
        address: true,
        website: true,
        description: true,
        createdAt: true,
        updatedAt: true,
        user: {
          select: { id: true, name: true, email: true, phone: true, avatar: true },
        },
        _count: {
          select: { projects: true, agents: true },
        },
      },
    });

    return NextResponse.json({ success: true, data: company });
  } catch (err) {
    console.error("[company GET]", err);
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

    const user = await prisma.user.findUnique({
      where: { id: auth.userId },
      select: { isActive: true, name: true },
    });

    if (!user) {
      return NextResponse.json({ success: false, error: "User not found" }, { status: 404 });
    }

    if (!user.isActive) {
      return NextResponse.json({ success: false, error: "Account is disabled" }, { status: 403 });
    }

    const body = await req.json();
    const parsed = CompanyProfileSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const { name, reraId, logo, address, website, description } = parsed.data;

    const company = await prisma.company.upsert({
      where: { userId: auth.userId },
      create: { userId: auth.userId, name: name ?? user.name, reraId, logo, address, website, description },
      update: {
        ...(name !== undefined && { name }),
        ...(reraId !== undefined && { reraId }),
        ...(logo !== undefined && { logo }),
        ...(address !== undefined && { address }),
        ...(website !== undefined && { website }),
        ...(description !== undefined && { description }),
      },
      select: {
        id: true,
        name: true,
        reraId: true,
        isVerified: true,
        plan: true,
        logo: true,
        address: true,
        website: true,
        description: true,
        createdAt: true,
        updatedAt: true,
        user: {
          select: { id: true, name: true, email: true, phone: true, avatar: true },
        },
        _count: {
          select: { projects: true, agents: true },
        },
      },
    });

    emitProfileUpdate(auth.userId, company as Record<string, unknown>);

    return NextResponse.json(
      { success: true, data: company, message: "Company profile saved successfully" },
      { status: 201 }
    );
  } catch (err) {
    console.error("[company POST]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function PUT(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    if (!isCompanyRole(auth)) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only company accounts can access this resource" },
        { status: 403 }
      );
    }

    const user = await prisma.user.findUnique({
      where: { id: auth.userId },
      select: { isActive: true },
    });

    if (!user) {
      return NextResponse.json({ success: false, error: "User not found" }, { status: 404 });
    }

    if (!user.isActive) {
      return NextResponse.json({ success: false, error: "Account is disabled" }, { status: 403 });
    }

    const existing = await prisma.company.findUnique({ where: { userId: auth.userId } });
    if (!existing) {
      return NextResponse.json(
        { success: false, error: "Company profile not found. Use POST to create it first." },
        { status: 404 }
      );
    }

    const body = await req.json();
    const parsed = CompanyProfileSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const { name, reraId, logo, address, website, description } = parsed.data;

    const company = await prisma.company.update({
      where: { userId: auth.userId },
      data: {
        ...(name !== undefined && { name }),
        ...(reraId !== undefined && { reraId }),
        ...(logo !== undefined && { logo }),
        ...(address !== undefined && { address }),
        ...(website !== undefined && { website }),
        ...(description !== undefined && { description }),
      },
      select: {
        id: true,
        name: true,
        reraId: true,
        isVerified: true,
        plan: true,
        logo: true,
        address: true,
        website: true,
        description: true,
        createdAt: true,
        updatedAt: true,
        user: {
          select: { id: true, name: true, email: true, phone: true, avatar: true },
        },
        _count: {
          select: { projects: true, agents: true },
        },
      },
    });

    emitProfileUpdate(auth.userId, company as Record<string, unknown>);

    return NextResponse.json(
      { success: true, data: company, message: "Company profile updated successfully" }
    );
  } catch (err) {
    console.error("[company PUT]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
