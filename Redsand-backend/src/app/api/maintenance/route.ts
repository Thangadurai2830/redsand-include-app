import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { emitNotification } from "@/lib/socket";
import { maintenanceRateLimit } from "@/middleware/rateLimit";

const TICKET_SELECT = {
  id: true,
  listingId: true,
  raisedBy: true,
  title: true,
  description: true,
  status: true,
  resolvedAt: true,
  createdAt: true,
  updatedAt: true,
  listing: {
    select: { address: true, city: true, locality: true, type: true, ownerId: true },
  },
  user: { select: { id: true, name: true, email: true } },
} as const;

const CreateTicketSchema = z.object({
  listingId: z.string().uuid("listingId must be a valid UUID"),
  title: z.string().min(5, "title must be at least 5 characters").max(200),
  description: z.string().max(2000).optional(),
});

// GET /api/maintenance
export async function GET(req: NextRequest) {
  const limited = await maintenanceRateLimit(req);
  if (limited) return limited;

  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  try {
    const isAdmin = auth.role === "ADMIN";

    const { searchParams } = req.nextUrl;
    const page  = Math.max(1, parseInt(searchParams.get("page")  ?? "1",  10) || 1);
    const limit = Math.min(50, Math.max(1, parseInt(searchParams.get("limit") ?? "20", 10) || 20));
    const skip  = (page - 1) * limit;

    const [tickets, total] = await prisma.$transaction([
      prisma.maintenanceTicket.findMany({
        where: isAdmin ? {} : { raisedBy: auth.userId },
        select: TICKET_SELECT,
        orderBy: { createdAt: "desc" },
        skip,
        take: limit,
      }),
      prisma.maintenanceTicket.count({
        where: isAdmin ? {} : { raisedBy: auth.userId },
      }),
    ]);

    return NextResponse.json({ success: true, data: tickets, meta: { page, limit, total } });
  } catch {
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// POST /api/maintenance
export async function POST(req: NextRequest) {
  const limited = await maintenanceRateLimit(req);
  if (limited) return limited;

  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  let body: unknown;
  try {
    body = await req.json();
  } catch {
    return NextResponse.json({ success: false, error: "Invalid JSON body" }, { status: 400 });
  }

  const parsed = CreateTicketSchema.safeParse(body);
  if (!parsed.success) {
    return NextResponse.json(
      { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
      { status: 422 }
    );
  }

  try {
    const { listingId, title, description } = parsed.data;

    const listing = await prisma.listing.findUnique({
      where: { id: listingId },
      select: { id: true, ownerId: true, status: true },
    });

    if (!listing) {
      return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
    }

    const ticket = await prisma.maintenanceTicket.create({
      data: { listingId, raisedBy: auth.userId, title, description },
      select: TICKET_SELECT,
    });

    emitNotification(listing.ownerId, {
      type: "MAINTENANCE",
      title: "New maintenance ticket raised",
      body: `A tenant raised a ticket: ${title}`,
      ticketId: ticket.id,
      listingId,
    });

    return NextResponse.json({ success: true, data: ticket }, { status: 201 });
  } catch {
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
