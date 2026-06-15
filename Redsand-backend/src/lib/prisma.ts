import { PrismaClient } from "@prisma/client";

declare global {
  // eslint-disable-next-line no-var
  var __prisma: PrismaClient | undefined;
}

function createPrismaClient() {
  return new PrismaClient({ log: ["error"] });
}

// Issue #17: use singleton in both dev and production to prevent connection pool exhaustion
// on Next.js module reloads / serverless cold starts
export const prisma = (global.__prisma ??= createPrismaClient());
