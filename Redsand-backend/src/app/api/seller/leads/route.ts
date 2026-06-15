import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { LeadScore, LeadStatus } from "@prisma/client";
import { prisma } from "@/lib/prisma";


export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const { searchParams } = new URL(req.url);
    const page = Math.max(1, parseInt(searchParams.get("page") ?? "1", 10) || 1);
    const limit = Math.min(100, Math.max(1, parseInt(searchParams.get("limit") ?? "10", 10) || 10));
    const statusParam = searchParams.get("status");
    const scoreParam = searchParams.get("score");

    const status =
      statusParam && Object.values(LeadStatus).includes(statusParam as LeadStatus)
        ? (statusParam as LeadStatus)
        : undefined;
    const score =
      scoreParam && Object.values(LeadScore).includes(scoreParam as LeadScore)
        ? (scoreParam as LeadScore)
        : undefined;

    const skip = (page - 1) * limit;

    // First get listing IDs for this seller
    const sellerListings = await prisma.listing.findMany({
      where: { ownerId: userId },
      select: { id: true },
    });
    const listingIds = sellerListings.map((l: { id: string }) => l.id);

    // Then get leads for those listings
    const leads = await prisma.lead.findMany({
      where: {
        listingId: { in: listingIds },
        ...(status ? { status } : {}),
        ...(score ? { score } : {}),
      },
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
      include: {
        buyer: {
          select: { id: true, name: true, email: true, phone: true },
        },
        listing: {
          select: { id: true, address: true, city: true, locality: true, type: true },
        },
      },
    });

    const shaped = leads.map((lead) => ({
      id: lead.id,
      status: lead.status,
      score: lead.score,
      createdAt: lead.createdAt,
      buyer_name: lead.buyer.name,
      buyer_email: lead.buyer.email,
      buyer_phone: lead.buyer.phone,
      listing_id: lead.listingId,
      listing_title: [lead.listing.locality, lead.listing.city].filter(Boolean).join(", ") || lead.listing.address,
    }));

    return NextResponse.json({
      success: true,
      data: shaped,
    });
  } catch (err) {
    console.error("[seller] GET /api/seller/leads", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
