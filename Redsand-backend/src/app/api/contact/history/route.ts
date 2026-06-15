import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { prisma } from "@/lib/prisma";

export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const { userId } = auth;

    const { searchParams } = new URL(req.url);
    const page = Math.max(1, parseInt(searchParams.get("page") || "1"));
    const limit = Math.min(100, Math.max(1, parseInt(searchParams.get("limit") || "20")));
    const skip = (page - 1) * limit;
    const type = searchParams.get("type") ?? undefined;

    const where = {
      seekerId: userId,
      ...(type ? { type } : {}),
    };

    const [events, total] = await Promise.all([
      prisma.contactEvent.findMany({
        where,
        orderBy: { revealedAt: "desc" },
        skip,
        take: limit,
        select: {
          id: true,
          type: true,
          revealedAt: true,
          listing: {
            select: {
              id: true,
              purpose: true,
              type: true,
              address: true,
              city: true,
              locality: true,
              status: true,
              owner: {
                select: { id: true, name: true },
              },
            },
          },
        },
      }),
      prisma.contactEvent.count({ where }),
    ]);

    return NextResponse.json({
      success: true,
      data: events,
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    });
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
