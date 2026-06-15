import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { Role } from "@prisma/client";
import { register } from "@/modules/auth/service";
import { authRateLimit } from "@/middleware/rateLimit";
import { getAccessTtlSeconds } from "@/utils/jwt";

const RegisterSchema = z.object({
  name: z.string().transform((s) => s.replace(/<[^>]*>/g, "").trim()).pipe(z.string().min(2, "Name must be at least 2 characters")).optional(),
  full_name: z.string().transform((s) => s.replace(/<[^>]*>/g, "").trim()).pipe(z.string().min(2, "Name must be at least 2 characters")).optional(),
  email: z.string().email("Invalid email address"),
  phone: z.string().min(7, "Invalid phone number").max(20, "Invalid phone number"),
  password: z.string().min(6, "Password must be at least 6 characters"),
  role: z
    .nativeEnum(Role)
    .optional()
    .default(Role.USER)
    .refine((r) => r !== Role.ADMIN, { message: "Cannot self-assign ADMIN role" }),
});

export async function POST(req: NextRequest) {
  const rateLimited = await authRateLimit(req);
  if (rateLimited) return rateLimited;

  try {
    const body = await req.json();

    const parsed = RegisterSchema.safeParse(body);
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

    const { full_name, email, phone, password, role } = parsed.data;
    const name = full_name ?? parsed.data.name;
    if (!name) {
      return NextResponse.json(
        { success: false, error: "Validation failed", details: { name: ["Required"] } },
        { status: 422 }
      );
    }

    const result = await register({ name, email, phone, password, role });

    return NextResponse.json(
      {
        success: true,
        data: result.user,
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
        expiresIn: getAccessTtlSeconds(),
        message: "User registered successfully",
      },
      { status: 201 }
    );
  } catch (err: unknown) {
    const status = (err as { status?: number }).status;
    if (status === 409) {
      return NextResponse.json(
        { success: false, error: (err as Error).message },
        { status: 409 }
      );
    }
    console.error("[register]", err);
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
