import { NextRequest, NextResponse } from "next/server";
import { getSearchSuggestions } from "@/modules/search/service";
import { searchRateLimit } from "@/middleware/rateLimit";

export async function GET(req: NextRequest) {
  const limited = await searchRateLimit(req);
  if (limited) return limited;

  try {
    const { searchParams } = new URL(req.url);
    const q = searchParams.get("q")?.trim() ?? "";
    const city = searchParams.get("city")?.trim() ?? undefined;

    if (!q) {
      return NextResponse.json({ success: true, data: [] });
    }

    const suggestions = await getSearchSuggestions(q, city);

    const data = suggestions.map((text, i) => ({
      id: `${i}`,
      text,
      type: "locality",
    }));

    return NextResponse.json({ success: true, data });
  } catch (err) {
    console.error("[search/suggestions GET]", err);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 },
    );
  }
}
