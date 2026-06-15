import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { login } from "@/modules/auth/service";
import { authRateLimit } from "@/middleware/rateLimit";
import { getAccessTtlSeconds } from "@/utils/jwt";

const LoginSchema = z.object({
  email: z.string().email("Invalid email address").optional(),
  phone: z.string().min(7).max(20).optional(),
  password: z.string().min(1, "Password is required"),
}).refine((d) => d.email || d.phone, {
  message: "Either email or phone is required",
});

export async function POST(req: NextRequest) {
  const rateLimited = await authRateLimit(req);
  if (rateLimited) return rateLimited;

  try {
    const body = await req.json();

    const parsed = LoginSchema.safeParse(body);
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

    const result = await login(parsed.data);

    return NextResponse.json({
      success: true,
      data: result.user,
      accessToken: result.accessToken,
      refreshToken: result.refreshToken,
      expiresIn: getAccessTtlSeconds(),
      message: "Login successful",
    });
  } catch (err: unknown) {
    const status = (err as { status?: number }).status;
    if (status === 401 || status === 403) {
      return NextResponse.json(
        { success: false, error: (err as Error).message },
        { status }
      );
    }
    console.error("[login]", err);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
