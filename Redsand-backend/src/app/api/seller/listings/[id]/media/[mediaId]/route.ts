import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { deleteSellerListingMedia } from "@/modules/seller/service";


export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string; mediaId: string }> }
) {
  try {
    const { id, mediaId } = await params;
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const result = await deleteSellerListingMedia(userId, id, mediaId);
    if ("error" in result) {
      if (result.error === "listing_not_found") {
        return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
      }
      if (result.error === "media_not_found") {
        return NextResponse.json({ success: false, error: "Media not found" }, { status: 404 });
      }
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    return NextResponse.json({ success: true, message: "Media deleted successfully" });
  } catch (err) {
    console.error("[seller] DELETE /api/seller/listings/[id]/media/[mediaId]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
