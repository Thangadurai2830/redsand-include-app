import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { registerFcmToken, unregisterFcmToken } from "@/modules/notifications/service";

export async function POST(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const body = await req.json();
    const { token, platform } = body as { token?: string; platform?: string };

    if (!token || typeof token !== "string") {
      return NextResponse.json({ success: false, error: "token is required" }, { status: 400 });
    }

    const plat = platform ?? "unknown";
    await registerFcmToken(userId, token, plat);

    return NextResponse.json({ success: true });
  } catch (error) {
    console.error("Error registering FCM token:", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function DELETE(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    const body = await req.json();
    const { token } = body as { token?: string };

    if (!token || typeof token !== "string") {
      return NextResponse.json({ success: false, error: "token is required" }, { status: 400 });
    }

    await unregisterFcmToken(token);

    return NextResponse.json({ success: true });
  } catch (error) {
    console.error("Error unregistering FCM token:", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
