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

const CLOSED_STATUSES = ["RESOLVED", "CLOSED"] as const;

const VALID_TRANSITIONS: Record<string, string[]> = {
  OPEN:        ["IN_PROGRESS", "RESOLVED", "CLOSED"],
  IN_PROGRESS: ["RESOLVED", "CLOSED"],
  RESOLVED:    ["CLOSED"],
  CLOSED:      [],
};

const PatchTicketSchema = z.object({
  title:       z.string().min(5).max(200).optional(),
  description: z.string().max(2000).optional(),
  status:      z.enum(["OPEN", "IN_PROGRESS", "RESOLVED", "CLOSED"]).optional(),
}).refine((d) => Object.keys(d).length > 0, { message: "At least one field is required" });

// GET /api/maintenance/:id
export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const limited = await maintenanceRateLimit(req);
  if (limited) return limited;

  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  try {
    const { id } = await params;
    const ticket = await prisma.maintenanceTicket.findUnique({
      where: { id },
      select: TICKET_SELECT,
    });

    if (!ticket) {
      return NextResponse.json({ success: false, error: "Ticket not found" }, { status: 404 });
    }

    const isAdmin  = auth.role === "ADMIN";
    const isRaiser = ticket.raisedBy === auth.userId;
    const isOwner  = ticket.listing.ownerId === auth.userId;

    if (!isAdmin && !isRaiser && !isOwner) {
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    return NextResponse.json({ success: true, data: ticket });
  } catch {
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// PATCH /api/maintenance/:id
export async function PATCH(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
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

  const parsed = PatchTicketSchema.safeParse(body);
  if (!parsed.success) {
    return NextResponse.json(
      { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
      { status: 422 }
    );
  }

  try {
    const { id } = await params;
    const ticket = await prisma.maintenanceTicket.findUnique({
      where: { id },
      select: {
        raisedBy: true,
        status: true,
        title: true,
        listing: { select: { ownerId: true } },
      },
    });

    if (!ticket) {
      return NextResponse.json({ success: false, error: "Ticket not found" }, { status: 404 });
    }

    const isAdmin  = auth.role === "ADMIN";
    const isRaiser = ticket.raisedBy === auth.userId;
    const isOwner  = ticket.listing.ownerId === auth.userId;

    const { title, description, status } = parsed.data;

    if (status !== undefined && !isAdmin) {
      const allowed = VALID_TRANSITIONS[ticket.status] ?? [];
      if (!allowed.includes(status)) {
        return NextResponse.json(
          { success: false, error: `Cannot transition ticket from ${ticket.status} to ${status}` },
          { status: 409 }
        );
      }
    }

    // Only the raiser (or admin) may edit title / description
    if ((title !== undefined || description !== undefined) && !isRaiser && !isAdmin) {
      return NextResponse.json({ success: false, error: "Forbidden: only the ticket raiser can edit details" }, { status: 403 });
    }

    // Only the listing owner or admin may update status
    if (status !== undefined && !isOwner && !isAdmin) {
      return NextResponse.json({ success: false, error: "Forbidden: only the listing owner can update status" }, { status: 403 });
    }

    const updateData: Record<string, unknown> = {};
    if (title !== undefined)       updateData.title       = title;
    if (description !== undefined) updateData.description = description;
    if (status !== undefined) {
      updateData.status = status;
      if ((CLOSED_STATUSES as readonly string[]).includes(status)) {
        updateData.resolvedAt = new Date();
      }
    }

    const updated = await prisma.maintenanceTicket.update({
      where: { id },
      data: updateData,
      select: TICKET_SELECT,
    });

    // Notify the raiser when the owner changes status
    if (status !== undefined && isOwner) {
      emitNotification(ticket.raisedBy, {
        type: "MAINTENANCE",
        title: "Maintenance ticket updated",
        body: `Your ticket status changed to ${status}.`,
        ticketId: id,
      });
    }

    return NextResponse.json({ success: true, data: updated });
  } catch {
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

// DELETE /api/maintenance/:id
export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const limited = await maintenanceRateLimit(req);
  if (limited) return limited;

  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  try {
    const { id } = await params;
    const ticket = await prisma.maintenanceTicket.findUnique({
      where: { id },
      select: {
        raisedBy: true,
        status: true,
        title: true,
        listing: { select: { ownerId: true } },
      },
    });

    if (!ticket) {
      return NextResponse.json({ success: false, error: "Ticket not found" }, { status: 404 });
    }

    const isAdmin  = auth.role === "ADMIN";
    const isRaiser = ticket.raisedBy === auth.userId;

    if (!isAdmin && !isRaiser) {
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    // Cannot delete a resolved/closed ticket
    if ((CLOSED_STATUSES as readonly string[]).includes(ticket.status)) {
      return NextResponse.json(
        { success: false, error: "Cannot delete a resolved or closed ticket" },
        { status: 409 }
      );
    }

    await prisma.maintenanceTicket.delete({ where: { id } });

    emitNotification(ticket.listing.ownerId, {
      type: "MAINTENANCE",
      title: "Maintenance ticket deleted",
      body: `Ticket "${ticket.title}" was deleted by ${isAdmin ? "an administrator" : "the tenant"}.`,
      ticketId: id,
    });

    return NextResponse.json({ success: true, message: "Ticket deleted" });
  } catch {
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
