import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { getSellerAnalytics } from "@/modules/seller/service";


export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const analytics = await getSellerAnalytics(userId);

    // Flatten to the shape Flutter SellerAnalyticsModel expects
    return NextResponse.json({
      success: true,
      data: {
        total_listings: analytics.listings.total,
        total_views: analytics.totalViews,
        total_leads: analytics.leads.total,
        total_inquiries: analytics.leads.total,
        recent_leads: analytics.leads.recentCount,
        total_saved: analytics.totalSaved,
        featured_listings: analytics.activeBoosts,
        active_boosts: analytics.activeBoosts,
        lead_conversion_rate: analytics.leads.total > 0
          ? (analytics.leads.byStatus["CLOSED"] ?? 0) / analytics.leads.total
          : 0,
        average_response_minutes: 0,
        status_breakdown: analytics.listings.byStatus,
        listings_by_purpose: analytics.listings.byPurpose,
        leads_by_status: analytics.leads.byStatus,
        leads_by_score: analytics.leads.byScore,
        top_listings: analytics.topListings,
        recent_activity: analytics.recentLeads,
      },
    });
  } catch (err) {
    console.error("[seller] GET /api/seller/analytics", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
