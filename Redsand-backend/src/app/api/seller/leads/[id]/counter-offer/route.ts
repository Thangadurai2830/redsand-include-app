import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { z } from "zod";
import { sendSellerCounterOffer } from "@/modules/seller/service";
import { emitCounterOfferToBuyer } from "@/lib/socket";


const CounterOfferSchema = z.object({
  price: z.number().positive("Price must be positive"),
  message: z.string().optional(),
});

export async function POST(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const { id: leadId } = await params;
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const body = await req.json();
    const parsed = CounterOfferSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: parsed.error.flatten().fieldErrors },
        { status: 422 }
      );
    }

    const result = await sendSellerCounterOffer(userId, leadId, parsed.data.price, parsed.data.message);
    if ("error" in result) {
      if (result.error === "not_found") {
        return NextResponse.json({ success: false, error: "Lead not found" }, { status: 404 });
      }
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    // Push real-time notification to buyer
    emitCounterOfferToBuyer(result.data.lead.buyerId, {
      leadId,
      counterPrice: parsed.data.price,
      message: parsed.data.message,
    });

    return NextResponse.json({
      success: true,
      message: "Counter offer sent successfully",
      data: result.data.lead,
    });
  } catch (err) {
    console.error("[seller] POST /api/seller/leads/[id]/counter-offer", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
