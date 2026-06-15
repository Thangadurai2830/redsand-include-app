import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { prisma } from "@/lib/prisma";

export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const sellerListings = await prisma.listing.findMany({
      where: { ownerId: userId },
      select: { id: true },
    });
    const listingIds = sellerListings.map((l: { id: string }) => l.id);

    const leads = await prisma.lead.findMany({
      where: { listingId: { in: listingIds } },
      orderBy: { createdAt: "desc" },
      include: {
        buyer: { select: { name: true, email: true, phone: true } },
        listing: { select: { address: true, city: true, locality: true, rent: true, price: true } },
      },
    });

    const data = leads.map((lead) => ({
      id: lead.id,
      buyer_name: lead.buyer.name,
      email: lead.buyer.email,
      phone: lead.buyer.phone ?? "",
      listing_title: [lead.listing.locality, lead.listing.city]
        .filter(Boolean)
        .join(", ") || lead.listing.address,
      budget: lead.listing.rent
        ? `₹${lead.listing.rent.toLocaleString()}/mo`
        : lead.listing.price
        ? `₹${lead.listing.price.toLocaleString()}`
        : "",
      note: lead.score,
      requested_at: lead.createdAt,
    }));

    return NextResponse.json({ success: true, data });
  } catch (err) {
    console.error("[seller] GET /api/seller/inquiries", err);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
