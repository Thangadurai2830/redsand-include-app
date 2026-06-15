import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { refreshTokens } from "@/modules/auth/service";
import { authRateLimit } from "@/middleware/rateLimit";
import { getAccessTtlSeconds } from "@/utils/jwt";

const RefreshSchema = z.object({
  refreshToken: z.string().min(1, "Refresh token is required"),
});

export async function POST(req: NextRequest) {
  const rateLimited = await authRateLimit(req);
  if (rateLimited) return rateLimited;

  try {
    const body = await req.json();

    const parsed = RefreshSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        {
          success: false,
          error: "Validation failed",
          details: parsed.error.flatten().fieldErrors,
        },
        { status: 422 }
      );
    }

    const result = await refreshTokens(parsed.data.refreshToken);

    return NextResponse.json({
      success: true,
      accessToken: result.accessToken,
      refreshToken: result.refreshToken,
      expiresIn: getAccessTtlSeconds(),
    });
  } catch (err: unknown) {
    const status = (err as { status?: number }).status;
    if (status === 401) return NextResponse.json({ success: false, error: (err as Error).message }, { status: 401 });
    console.error("[refresh]", err);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
