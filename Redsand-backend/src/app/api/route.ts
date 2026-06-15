import { NextResponse } from "next/server";

export async function GET() {
  return NextResponse.json({
    success: true,
    data: {
      name: "Redsand API",
      version: "v1",
      description: "Direct Owner-to-Tenant & Buyer-to-Seller Property Platform",
      docs: "/api/docs",
      health: "/api/health",
      endpoints: {
        auth:          "/api/auth",
        search:        "/api/search",
        owner:         "/api/owner",
        seller:        "/api/seller",
        company:       "/api/company",
        user:          "/api/user",
        admin:         "/api/admin",
        chat:          "/api/chat",
        notifications: "/api/notifications",
        reviews:       "/api/reviews",
        upload:        "/api/upload",
      },
    },
  });
}
