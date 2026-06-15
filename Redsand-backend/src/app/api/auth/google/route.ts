import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { admin } from "@/lib/firebase";
import { googleAuth } from "@/modules/auth/service";
import { authRateLimit } from "@/middleware/rateLimit";
import { getAccessTtlSeconds } from "@/utils/jwt";

const GoogleSchema = z.object({
  idToken: z.string().min(1, "idToken is required"),
});

export async function POST(req: NextRequest) {
  const rateLimited = await authRateLimit(req);
  if (rateLimited) return rateLimited;

  try {
    const body = await req.json();

    const parsed = GoogleSchema.safeParse(body);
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

    const { idToken } = parsed.data;

    let decodedToken: admin.auth.DecodedIdToken;
    try {
      decodedToken = await admin.auth().verifyIdToken(idToken);
    } catch {
      return NextResponse.json(
        { success: false, error: "Invalid or expired Google ID token" },
        { status: 401 }
      );
    }

    const { uid, email, name, picture } = decodedToken;

    if (!email) {
      return NextResponse.json(
        { success: false, error: "Google account has no email address" },
        { status: 400 }
      );
    }

    const result = await googleAuth(uid, email, name, picture);

    return NextResponse.json({
      success: true,
      accessToken: result.accessToken,
      refreshToken: result.refreshToken,
      expiresIn: getAccessTtlSeconds(),
      user: result.user,
      message: "Authenticated successfully",
    });
  } catch (err: unknown) {
    const status = (err as { status?: number }).status;
    if (status === 403) return NextResponse.json({ success: false, error: (err as Error).message }, { status: 403 });
    console.error("[google-auth]", err);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
