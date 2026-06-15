import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { getMe } from "@/modules/auth/service";

export async function GET(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    const user = await getMe(auth.userId);

    if (!user.isActive) {
      return NextResponse.json(
        { success: false, error: "Account is disabled" },
        { status: 403 }
      );
    }

    return NextResponse.json({ success: true, data: user });
  } catch (err: unknown) {
    const status = (err as { status?: number }).status;
    if (status === 404) return NextResponse.json({ success: false, error: (err as Error).message }, { status: 404 });
    console.error("[auth/me]", err);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
