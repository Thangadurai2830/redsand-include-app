import { prisma } from "@/lib/prisma";
import bcrypt from "bcryptjs";
import { revokeAllUserTokens } from "@/lib/redis";

const userSelect = {
  id: true,
  name: true,
  email: true,
  phone: true,
  role: true,
  plan: true,
  isVerified: true,
  isActive: true,
  avatar: true,
  preferences: true,
  createdAt: true,
  updatedAt: true,
} as const;

// ─── Profile ──────────────────────────────────────────────────────────────────

export async function getUserProfile(userId: string) {
  const user = await prisma.user.findUnique({ where: { id: userId }, select: userSelect });
  if (!user) throw Object.assign(new Error("User not found"), { status: 404 });
  return user;
}

export interface UpdateProfileInput {
  name?: string;
  phone?: string;
  avatar?: string;
  preferences?: Record<string, unknown>;
}

export async function updateUserProfile(userId: string, input: UpdateProfileInput) {
  if (input.phone) {
    const existing = await prisma.user.findFirst({
      where: { phone: input.phone, NOT: { id: userId } },
      select: { id: true },
    });
    if (existing) throw Object.assign(new Error("Phone number already in use"), { status: 409 });
  }

  return prisma.user.update({
    where: { id: userId },
    data: input as any,
    select: userSelect,
  });
}

export async function changePassword(
  userId: string,
  currentPassword: string,
  newPassword: string,
): Promise<void> {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: { passwordHash: true },
  });
  if (!user) throw Object.assign(new Error("User not found"), { status: 404 });

  const match = await bcrypt.compare(currentPassword, user.passwordHash);
  if (!match) throw Object.assign(new Error("Current password is incorrect"), { status: 400 });

  const passwordHash = await bcrypt.hash(newPassword, 12);
  await prisma.user.update({ where: { id: userId }, data: { passwordHash } });
}

export async function deleteAccount(userId: string): Promise<void> {
  // Issue #18: revoke all active Redis tokens so existing JWTs are immediately invalid
  await revokeAllUserTokens(userId);

  await prisma.user.update({
    where: { id: userId },
    data: {
      isActive: false,
      email: `deleted_${userId}@redsand.invalid`,
      phone: `deleted_${userId}`,
    },
  });
}

// ─── Saved listings ───────────────────────────────────────────────────────────

export async function getSavedListings(userId: string, page = 1, limit = 20) {
  const skip = (page - 1) * limit;
  const [items, total] = await Promise.all([
    prisma.savedListing.findMany({
      where: { userId },
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
      include: {
        listing: {
          include: {
            media: { select: { filePath: true, type: true }, take: 1 },
          },
        },
      },
    }),
    prisma.savedListing.count({ where: { userId } }),
  ]);
  return { items, total, page, limit, totalPages: Math.ceil(total / limit) };
}

export async function saveListing(userId: string, listingId: string) {
  const listing = await prisma.listing.findUnique({ where: { id: listingId }, select: { id: true } });
  if (!listing) throw Object.assign(new Error("Listing not found"), { status: 404 });

  await prisma.savedListing.upsert({
    where: { userId_listingId: { userId, listingId } },
    create: { userId, listingId },
    update: {},
  });
}

export async function unsaveListing(userId: string, listingId: string): Promise<void> {
  await prisma.savedListing.deleteMany({ where: { userId, listingId } });
}

// ─── Site visits ──────────────────────────────────────────────────────────────

export interface ScheduleVisitInput {
  listingId: string;
  scheduledAt: Date;
}

export async function scheduleSiteVisit(userId: string, input: ScheduleVisitInput) {
  const listing = await prisma.listing.findUnique({
    where: { id: input.listingId },
    select: { id: true, status: true },
  });
  if (!listing) throw Object.assign(new Error("Listing not found"), { status: 404 });
  if (listing.status !== "ACTIVE") {
    throw Object.assign(new Error("Listing is not available"), { status: 400 });
  }

  return prisma.siteVisit.create({
    data: {
      listingId: input.listingId,
      seekerId: userId,
      scheduledAt: input.scheduledAt,
      status: "SCHEDULED",
    },
  });
}

export async function getUserSiteVisits(userId: string, page = 1, limit = 20) {
  const skip = (page - 1) * limit;
  const [items, total] = await Promise.all([
    prisma.siteVisit.findMany({
      where: { seekerId: userId },
      skip,
      take: limit,
      orderBy: { scheduledAt: "desc" },
      include: {
        listing: {
          select: {
            id: true,
            address: true,
            city: true,
            locality: true,
            rent: true,
            price: true,
            purpose: true,
            media: { select: { filePath: true }, take: 1 },
          },
        },
      },
    }),
    prisma.siteVisit.count({ where: { seekerId: userId } }),
  ]);
  return { items, total, page, limit, totalPages: Math.ceil(total / limit) };
}

export async function cancelSiteVisit(userId: string, visitId: string) {
  const visit = await prisma.siteVisit.findUnique({ where: { id: visitId } });
  if (!visit) throw Object.assign(new Error("Visit not found"), { status: 404 });
  if (visit.seekerId !== userId) throw Object.assign(new Error("Forbidden"), { status: 403 });
  if (visit.status !== "SCHEDULED") {
    throw Object.assign(new Error("Only scheduled visits can be cancelled"), { status: 400 });
  }

  return prisma.siteVisit.update({ where: { id: visitId }, data: { status: "CANCELLED" } });
}

// ─── Maintenance tickets ──────────────────────────────────────────────────────

export async function raiseMaintenanceTicket(userId: string, listingId: string, title: string, description?: string) {
  const listing = await prisma.listing.findUnique({ where: { id: listingId }, select: { id: true } });
  if (!listing) throw Object.assign(new Error("Listing not found"), { status: 404 });

  return prisma.maintenanceTicket.create({
    data: { listingId, raisedBy: userId, title, description, status: "OPEN" },
  });
}

export async function getUserMaintenanceTickets(userId: string) {
  return prisma.maintenanceTicket.findMany({
    where: { raisedBy: userId },
    orderBy: { createdAt: "desc" },
    include: {
      listing: { select: { id: true, address: true, city: true } },
    },
  });
}
