import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { updateListingInIndex, deleteListingFromIndex } from "@/lib/elasticsearch";
import { cacheDelPattern } from "@/lib/redis";

// Statuses only ADMIN can set
const ADMIN_ONLY_STATUSES = ["ACTIVE", "REJECTED"] as const;
// Statuses any owner can set on their own listing
const OWNER_STATUSES = ["PENDING", "RENTED", "SOLD"] as const;
const ALL_VALID_STATUSES = [...ADMIN_ONLY_STATUSES, ...OWNER_STATUSES] as const;

const StatusSchema = z.object({
  status: z.enum(ALL_VALID_STATUSES),
});

export async function PATCH(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    const { id } = await params;

    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return NextResponse.json({ success: false, error: "Invalid JSON body" }, { status: 400 });
    }

    const parsed = StatusSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        {
          success: false,
          error: "Validation failed",
          details: parsed.error.flatten().fieldErrors,
        },
        { status: 422 }
      );
    }

    const { status } = parsed.data;

    // ACTIVE and REJECTED transitions are admin-only — owners cannot self-approve/reject
    if ((ADMIN_ONLY_STATUSES as readonly string[]).includes(status) && auth.role !== "ADMIN") {
      return NextResponse.json(
        { success: false, error: "Forbidden: only admins can set status to ACTIVE or REJECTED" },
        { status: 403 }
      );
    }

    const existingListing = await prisma.listing.findUnique({
      where: { id },
      select: { ownerId: true },
    });

    if (!existingListing) {
      return NextResponse.json(
        { success: false, error: "Listing not found" },
        { status: 404 }
      );
    }

    if (existingListing.ownerId !== auth.userId && auth.role !== "ADMIN") {
      return NextResponse.json(
        { success: false, error: "Forbidden: you do not own this listing" },
        { status: 403 }
      );
    }

    const updatedListing = await prisma.listing.update({
      where: { id },
      data: { status, updatedAt: new Date() },
      select: { id: true, status: true, updatedAt: true },
    });

    // Keep ElasticSearch in sync — ACTIVE listings are searchable, everything else is not.
    if (status === "ACTIVE") {
      updateListingInIndex(id, { status: "ACTIVE" }).catch(() => {});
    } else {
      deleteListingFromIndex(id).catch(() => {});
    }
    // Bust cached search results so the change is immediately visible.
    cacheDelPattern("search:*").catch(() => {});

    const messages: Record<string, string> = {
      ACTIVE: "Listing activated successfully",
      RENTED: "Listing marked as rented",
      SOLD: "Listing marked as sold",
      REJECTED: "Listing rejected",
      PENDING: "Listing status set to pending",
    };

    return NextResponse.json({
      success: true,
      message: messages[status] ?? "Listing status updated successfully",
      data: updatedListing,
    });
  } catch (error) {
    console.error("Error updating listing status:", error);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
