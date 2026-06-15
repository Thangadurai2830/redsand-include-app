import bcrypt from "bcryptjs";
import { PrismaClientKnownRequestError } from "@prisma/client/runtime/library";
import { prisma } from "@/lib/prisma";
import { signAccessToken, signRefreshToken, verifyRefreshToken, getRefreshTtlSeconds } from "@/utils/jwt";
import {
  storeRefreshToken,
  verifyRefreshToken as redisVerifyRefresh,
  revokeRefreshToken,
  revokeAllUserTokens,
  blockToken,
} from "@/lib/redis";
import { getAccessTtlSeconds } from "@/utils/jwt";
import { sendWelcomeEmail } from "@/lib/mailer";
import { Role, AuthProvider } from "@prisma/client";

const SALT_ROUNDS = 12;

const userSelect = {
  id: true,
  name: true,
  email: true,
  phone: true,
  role: true,
  plan: true,
  authProvider: true,
  isVerified: true,
  isActive: true,
  avatar: true,
  preferences: true,
  createdAt: true,
  updatedAt: true,
} as const;

// ─── Register ─────────────────────────────────────────────────────────────────

export interface RegisterInput {
  name: string;
  email: string;
  phone: string;
  password: string;
  role?: Role;
}

export async function register(input: RegisterInput) {
  const { name, phone, password, role = Role.USER } = input;
  const email = input.email.toLowerCase();

  const passwordHash = await bcrypt.hash(password, SALT_ROUNDS);

  let user: typeof userSelect extends object ? any : never;
  try {
    // Issue #1: removed pre-check findFirst; attempt create directly and catch P2002
    // eliminates the TOCTOU race between check and insert
    user = await prisma.user.create({
      data: { name, email, phone, passwordHash, role },
      select: userSelect,
    });
  } catch (err) {
    if (err instanceof PrismaClientKnownRequestError && err.code === "P2002") {
      const target = (err.meta?.target as string[]) ?? [];
      const field = target.includes("email") ? "email" : "phone";
      throw Object.assign(new Error(`${field} already in use`), { status: 409 });
    }
    throw err;
  }

  sendWelcomeEmail(email, name).catch(() => {});

  const { token: accessToken } = signAccessToken(user.id, user.role);
  const { token: refreshToken, jti: refreshJti } = signRefreshToken(user.id, user.role);

  await storeRefreshToken(user.id, refreshJti, getRefreshTtlSeconds());

  return { user, accessToken, refreshToken };
}

// ─── Login ────────────────────────────────────────────────────────────────────

export interface LoginInput {
  email?: string;
  phone?: string;
  password: string;
}

export async function login(input: LoginInput) {
  const { phone, password } = input;
  const email = input.email?.toLowerCase();

  const user = await prisma.user.findFirst({
    where: email ? { email } : { phone },
    select: { ...userSelect, passwordHash: true },
  });

  if (!user) throw Object.assign(new Error("Invalid credentials"), { status: 401 });
  if (!user.isActive) throw Object.assign(new Error("Account is disabled"), { status: 403 });
  if (user.authProvider === AuthProvider.GOOGLE) {
    throw Object.assign(new Error("Please sign in with Google"), { status: 401 });
  }

  const match = await bcrypt.compare(password, user.passwordHash);
  if (!match) throw Object.assign(new Error("Invalid credentials"), { status: 401 });

  const { passwordHash: _, ...safeUser } = user;

  const { token: accessToken } = signAccessToken(safeUser.id, safeUser.role);
  const { token: refreshToken, jti: refreshJti } = signRefreshToken(safeUser.id, safeUser.role);

  await storeRefreshToken(safeUser.id, refreshJti, getRefreshTtlSeconds());

  return { user: safeUser, accessToken, refreshToken };
}

// ─── Refresh ──────────────────────────────────────────────────────────────────

export async function refreshTokens(token: string) {
  let payload: ReturnType<typeof verifyRefreshToken>;
  try {
    payload = verifyRefreshToken(token);
  } catch {
    throw Object.assign(new Error("Invalid refresh token"), { status: 401 });
  }

  const valid = await redisVerifyRefresh(payload.sub, payload.jti);
  if (!valid) throw Object.assign(new Error("Refresh token revoked or expired"), { status: 401 });

  // Rotate: revoke old, issue new
  await revokeRefreshToken(payload.sub, payload.jti);

  const user = await prisma.user.findUnique({
    where: { id: payload.sub },
    select: { id: true, role: true, isActive: true },
  });

  if (!user || !user.isActive) {
    throw Object.assign(new Error("User not found or disabled"), { status: 401 });
  }

  const { token: accessToken } = signAccessToken(user.id, user.role);
  const { token: newRefreshToken, jti: newRefreshJti } = signRefreshToken(user.id, user.role);

  await storeRefreshToken(user.id, newRefreshJti, getRefreshTtlSeconds());

  return { accessToken, refreshToken: newRefreshToken };
}

// ─── Logout ───────────────────────────────────────────────────────────────────

export async function logout(userId: string, accessJti: string): Promise<void> {
  await blockToken(accessJti, getAccessTtlSeconds());
  await revokeAllUserTokens(userId);
}

// ─── Google OAuth ─────────────────────────────────────────────────────────────

export async function googleAuth(googleUid: string, rawEmail: string, name?: string, avatar?: string) {
  const email = rawEmail.toLowerCase();

  // Issue #2: attempt upsert-style create; catch P2002 on concurrent double-tap and retry
  let user = await prisma.user.findFirst({ where: { email }, select: userSelect });

  if (!user) {
    try {
      user = await prisma.user.create({
        data: {
          name: name ?? email.split("@")[0],
          email,
          passwordHash: "",
          phone: `google_${googleUid}`,
          avatar: avatar ?? null,
          isVerified: true,
          authProvider: AuthProvider.GOOGLE,
        },
        select: userSelect,
      });
      sendWelcomeEmail(email, user.name).catch(() => {});
    } catch (err) {
      if (err instanceof PrismaClientKnownRequestError && err.code === "P2002") {
        // Concurrent request created the user; fetch it now
        const found = await prisma.user.findFirst({ where: { email }, select: userSelect });
        if (!found) throw err;
        user = found;
      } else {
        throw err;
      }
    }
  }

  if (!user.isActive) throw Object.assign(new Error("Account is disabled"), { status: 403 });

  const { token: accessToken } = signAccessToken(user.id, user.role);
  const { token: refreshToken, jti: refreshJti } = signRefreshToken(user.id, user.role);
  await storeRefreshToken(user.id, refreshJti, getRefreshTtlSeconds());

  return { user, accessToken, refreshToken };
}

// ─── Current user ─────────────────────────────────────────────────────────────

export async function getMe(userId: string) {
  const user = await prisma.user.findUnique({ where: { id: userId }, select: userSelect });
  if (!user) throw Object.assign(new Error("User not found"), { status: 404 });
  return user;
}
