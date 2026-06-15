import { NextResponse } from "next/server";
import { AuthContext } from "@/middleware/auth";

type Role = "USER" | "OWNER" | "SELLER" | "COMPANY" | "ADMIN";

export function requireRole(ctx: AuthContext, ...allowed: Role[]): NextResponse | null {
  if (!(allowed as string[]).includes(ctx.role)) {
    return NextResponse.json(
      { success: false, error: `Forbidden: requires one of [${allowed.join(", ")}]` },
      { status: 403 },
    );
  }
  return null;
}

export function isAdmin(ctx: AuthContext): boolean {
  return ctx.role === "ADMIN";
}

export function isOwnerRole(ctx: AuthContext): boolean {
  return ctx.role === "OWNER" || ctx.role === "ADMIN";
}

export function isSellerRole(ctx: AuthContext): boolean {
  return ctx.role === "SELLER" || ctx.role === "ADMIN";
}

export function isCompanyRole(ctx: AuthContext): boolean {
  return ctx.role === "COMPANY" || ctx.role === "ADMIN";
}
