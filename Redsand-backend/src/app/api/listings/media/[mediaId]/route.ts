import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import fs from "fs/promises";
import path from "path";

export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ mediaId: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const { mediaId } = await params;

    const media = await prisma.listingMedia.findUnique({
      where: { id: mediaId },
      include: { listing: { select: { ownerId: true } } },
    });

    if (!media) {
      return NextResponse.json(
        { success: false, error: "Media not found" },
        { status: 404 }
      );
    }

    // Check if user owns the listing
    if (media.listing.ownerId !== userId) {
      return NextResponse.json(
        { success: false, error: "Forbidden: you do not own this listing" },
        { status: 403 }
      );
    }

    // Delete physical file if exists
    if (media.filePath) {
      try {
        const filePath = path.join(process.cwd(), "public", media.filePath);
        await fs.unlink(filePath);
      } catch (fileError) {
        console.warn("File not found, continuing with database deletion");
      }
    }

    await prisma.listingMedia.delete({
      where: { id: mediaId },
    });

    return NextResponse.json({
      success: true,
      message: "Media deleted successfully",
    });
  } catch (error) {
    console.error("Error deleting media:", error);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}