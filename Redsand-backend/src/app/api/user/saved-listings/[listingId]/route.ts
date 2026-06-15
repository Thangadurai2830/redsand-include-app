import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireAuth, isAuthContext } from "@/middleware/auth";

// DELETE /api/user/saved-listings/:listingId
export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ listingId: string }> }
) {
  const auth = await requireAuth(req);
  if (!isAuthContext(auth)) return auth;

  try {
    const { listingId } = await params;

    const saved = await prisma.savedListing.findUnique({
      where: { userId_listingId: { userId: auth.userId, listingId } },
    });
    if (!saved) {
      return NextResponse.json({ success: false, error: "Saved listing not found" }, { status: 404 });
    }

    await prisma.savedListing.delete({
      where: { userId_listingId: { userId: auth.userId, listingId } },
    });

    return NextResponse.json({ success: true, message: "Listing removed from saved" });
  } catch (err) {
    console.error("[DELETE /api/user/saved-listings/:listingId]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
