import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { prisma } from "@/lib/prisma";
import { Role } from "@prisma/client";
import { unlink } from "fs/promises";
import { join } from "path";
import { emitNotification } from "@/lib/socket";

// ── DELETE /api/owner/listings/{id}/media/{mediaId} ───────────────────────────
export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string; mediaId: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners can delete media" },
        { status: 403 }
      );
    }

    const { id: listingId, mediaId } = await params;

    const listing = await prisma.listing.findUnique({
      where: { id: listingId },
      select: { ownerId: true },
    });

    if (!listing) {
      return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
    }
    if (listing.ownerId !== auth.userId) {
      return NextResponse.json(
        { success: false, error: "Forbidden: you do not own this listing" },
        { status: 403 }
      );
    }

    const media = await prisma.listingMedia.findFirst({
      where: { id: mediaId, listingId },
      select: { id: true, filePath: true },
    });

    if (!media) {
      return NextResponse.json({ success: false, error: "Media not found" }, { status: 404 });
    }

    try {
      await unlink(join(process.cwd(), "public", media.filePath));
    } catch {
      // File already gone — continue
    }

    await prisma.listingMedia.delete({ where: { id: mediaId } });

    emitNotification(auth.userId, {
      type: "MEDIA_DELETED",
      message: "Media item has been removed from your listing.",
      listingId,
      mediaId,
    });

    return NextResponse.json({ success: true, message: "Media deleted successfully" });
  } catch (err) {
    console.error("[owner/listings/:id/media/:mediaId DELETE]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
