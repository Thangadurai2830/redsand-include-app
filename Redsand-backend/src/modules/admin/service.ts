import { prisma } from "@/lib/prisma";
import { ModerationStatus, ModerationEntityType, Role, DisputeStatus } from "@prisma/client";
import { deleteListingFromIndex } from "@/lib/elasticsearch";
import { cacheDelPattern } from "@/lib/redis";
import { notifyListingApproved, notifyListingRejected } from "@/modules/notifications/service";

// ─── Dashboard stats ──────────────────────────────────────────────────────────

export async function getDashboardStats() {
  const [
    totalUsers,
    totalListings,
    activeListings,
    pendingListings,
    totalCompanies,
    pendingModeration,
  ] = await Promise.all([
    prisma.user.count({ where: { isActive: true } }),
    prisma.listing.count(),
    prisma.listing.count({ where: { status: "ACTIVE" } }),
    prisma.listing.count({ where: { status: "PENDING" } }),
    prisma.company.count(),
    prisma.moderationQueue.count({ where: { status: ModerationStatus.PENDING } }),
  ]);

  return {
    users: { total: totalUsers },
    listings: { total: totalListings, active: activeListings, pending: pendingListings },
    companies: { total: totalCompanies },
    moderation: { pending: pendingModeration },
  };
}

// ─── Listing moderation ───────────────────────────────────────────────────────

export async function getModerationQueue(
  entityType?: ModerationEntityType,
  status: ModerationStatus = ModerationStatus.PENDING,
  page = 1,
  limit = 20,
) {
  const skip = (page - 1) * limit;
  const where = {
    status,
    ...(entityType ? { entityType } : {}),
  };

  const [items, total] = await Promise.all([
    prisma.moderationQueue.findMany({
      where,
      skip,
      take: limit,
      orderBy: { createdAt: "asc" },
      include: { reviewer: { select: { id: true, name: true } } },
    }),
    prisma.moderationQueue.count({ where }),
  ]);

  return { items, total, page, limit, totalPages: Math.ceil(total / limit) };
}

export async function approveListing(listingId: string, adminId: string): Promise<void> {
  const listing = await prisma.listing.findUnique({
    where: { id: listingId },
    include: { owner: { select: { email: true, name: true } } },
  });
  if (!listing) throw Object.assign(new Error("Listing not found"), { status: 404 });
  if (listing.status === "ACTIVE") throw Object.assign(new Error("Listing is already active"), { status: 409 });

  const previousStatus = listing.status;

  // Issue #9: wrap all three writes in a transaction so partial state is impossible
  await prisma.$transaction(async (tx) => {
    await tx.listing.update({ where: { id: listingId }, data: { status: "ACTIVE" } });

    await tx.moderationQueue.updateMany({
      where: { entityId: listingId, entityType: ModerationEntityType.LISTING, status: ModerationStatus.PENDING },
      data: { status: ModerationStatus.APPROVED, reviewerId: adminId },
    });

    await tx.auditLog.create({
      data: {
        userId: adminId,
        action: "LISTING_APPROVED",
        entityType: "LISTING",
        entityId: listingId,
        oldVal: { status: previousStatus },
        newVal: { status: "ACTIVE" },
      },
    });
  });

  cacheDelPattern("search:*").catch(() => {});

  notifyListingApproved(listing.ownerId, listing.address, listingId).catch((err) =>
    console.error("[admin] notifyListingApproved failed:", err),
  );
}

export async function rejectListing(listingId: string, adminId: string, note?: string): Promise<void> {
  const listing = await prisma.listing.findUnique({
    where: { id: listingId },
    include: { owner: { select: { email: true, name: true } } },
  });
  if (!listing) throw Object.assign(new Error("Listing not found"), { status: 404 });
  if (listing.status === "REJECTED") throw Object.assign(new Error("Listing is already rejected"), { status: 409 });

  const previousStatus = listing.status;

  // Issue #9: atomic reject — all three writes succeed or none do
  await prisma.$transaction(async (tx) => {
    await tx.listing.update({ where: { id: listingId }, data: { status: "REJECTED" } });

    await tx.moderationQueue.updateMany({
      where: { entityId: listingId, entityType: ModerationEntityType.LISTING, status: ModerationStatus.PENDING },
      data: { status: ModerationStatus.REJECTED, reviewerId: adminId, note },
    });

    await tx.auditLog.create({
      data: {
        userId: adminId,
        action: "LISTING_REJECTED",
        entityType: "LISTING",
        entityId: listingId,
        oldVal: { status: previousStatus },
        newVal: { status: "REJECTED", note },
      },
    });
  });

  deleteListingFromIndex(listingId).catch(() => {});

  notifyListingRejected(listing.ownerId, listing.address, note, listingId).catch((err) =>
    console.error("[admin] notifyListingRejected failed:", err),
  );
}

// ─── User management ──────────────────────────────────────────────────────────

export async function getUsers(
  page = 1,
  limit = 20,
  role?: Role,
  search?: string,
) {
  const skip = (page - 1) * limit;
  const where: any = {};
  if (role) where.role = role;
  if (search) {
    where.OR = [
      { name: { contains: search, mode: "insensitive" } },
      { email: { contains: search, mode: "insensitive" } },
      { phone: { contains: search } },
    ];
  }

  const [users, total] = await Promise.all([
    prisma.user.findMany({
      where,
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
      select: {
        id: true,
        name: true,
        email: true,
        phone: true,
        role: true,
        plan: true,
        isVerified: true,
        isActive: true,
        createdAt: true,
      },
    }),
    prisma.user.count({ where }),
  ]);

  return { users, total, page, limit, totalPages: Math.ceil(total / limit) };
}

export async function getUserById(userId: string) {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: {
      id: true,
      name: true,
      email: true,
      phone: true,
      role: true,
      plan: true,
      isVerified: true,
      isActive: true,
      avatar: true,
      createdAt: true,
      updatedAt: true,
      _count: { select: { listings: true, savedListings: true } },
    },
  });
  if (!user) throw Object.assign(new Error("User not found"), { status: 404 });
  return user;
}

export async function setUserStatus(
  targetUserId: string,
  adminId: string,
  isActive: boolean,
): Promise<void> {
  // Issue #9: atomic user status change + audit log
  await prisma.$transaction(async (tx) => {
    await tx.user.update({ where: { id: targetUserId }, data: { isActive } });
    await tx.auditLog.create({
      data: {
        userId: adminId,
        action: isActive ? "USER_ACTIVATED" : "USER_BANNED",
        entityType: "USER",
        entityId: targetUserId,
        newVal: { isActive },
      },
    });
  });
}

export async function updateUserRole(targetUserId: string, adminId: string, role: Role): Promise<void> {
  // Issue #9: atomic role change + audit log
  await prisma.$transaction(async (tx) => {
    await tx.user.update({ where: { id: targetUserId }, data: { role } });
    await tx.auditLog.create({
      data: {
        userId: adminId,
        action: "USER_ROLE_CHANGED",
        entityType: "USER",
        entityId: targetUserId,
        newVal: { role },
      },
    });
  });
}

// ─── Audit logs ───────────────────────────────────────────────────────────────

export async function getAuditLogs(page = 1, limit = 50) {
  const skip = (page - 1) * limit;
  const [logs, total] = await Promise.all([
    prisma.auditLog.findMany({
      skip,
      take: limit,
      orderBy: { ts: "desc" },
      include: { user: { select: { id: true, name: true, role: true } } },
    }),
    prisma.auditLog.count(),
  ]);
  return { logs, total, page, limit, totalPages: Math.ceil(total / limit) };
}

// ─── Feature flags ────────────────────────────────────────────────────────────

export async function getFeatureFlags() {
  return prisma.featureFlag.findMany({ orderBy: { key: "asc" } });
}

export async function createFeatureFlag(
  key: string,
  value: unknown,
  enabled: boolean,
  adminId: string,
) {
  const existing = await prisma.featureFlag.findUnique({ where: { key } });
  if (existing) throw Object.assign(new Error(`Feature flag "${key}" already exists`), { status: 409 });

  return prisma.$transaction(async (tx) => {
    const flag = await tx.featureFlag.create({
      data: { key, value: value as any, enabled, updatedBy: adminId },
    });
    await tx.auditLog.create({
      data: {
        userId: adminId,
        action: "FEATURE_FLAG_CREATED",
        entityType: "FEATURE_FLAG",
        entityId: key,
        newVal: { key, value: value as object, enabled },
      },
    });
    return flag;
  });
}

export async function updateFeatureFlag(
  key: string,
  patch: { value?: unknown; enabled?: boolean },
  adminId: string,
) {
  const existing = await prisma.featureFlag.findUnique({ where: { key } });
  if (!existing) throw Object.assign(new Error("Feature flag not found"), { status: 404 });

  return prisma.$transaction(async (tx) => {
    const flag = await tx.featureFlag.update({
      where: { key },
      data: {
        ...(patch.value !== undefined ? { value: patch.value as any } : {}),
        ...(patch.enabled !== undefined ? { enabled: patch.enabled } : {}),
        updatedBy: adminId,
      },
    });
    await tx.auditLog.create({
      data: {
        userId: adminId,
        action: "FEATURE_FLAG_UPDATED",
        entityType: "FEATURE_FLAG",
        entityId: key,
        oldVal: { value: existing.value, enabled: existing.enabled },
        newVal: { value: flag.value, enabled: flag.enabled },
      },
    });
    return flag;
  });
}

export async function deleteFeatureFlag(key: string, adminId: string): Promise<void> {
  const existing = await prisma.featureFlag.findUnique({ where: { key } });
  if (!existing) throw Object.assign(new Error("Feature flag not found"), { status: 404 });

  await prisma.$transaction(async (tx) => {
    await tx.featureFlag.delete({ where: { key } });
    await tx.auditLog.create({
      data: {
        userId: adminId,
        action: "FEATURE_FLAG_DELETED",
        entityType: "FEATURE_FLAG",
        entityId: key,
        oldVal: { key, value: existing.value, enabled: existing.enabled },
      },
    });
  });
}

// ─── Disputes ─────────────────────────────────────────────────────────────────

export async function getDisputes(status?: DisputeStatus, page = 1, limit = 20) {
  const skip = (page - 1) * limit;
  const where = status ? { status } : {};

  const [disputes, total] = await Promise.all([
    prisma.dispute.findMany({
      where,
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
      include: {
        raisedByUser: { select: { id: true, name: true, email: true } },
        againstUser: { select: { id: true, name: true, email: true } },
      },
    }),
    prisma.dispute.count({ where }),
  ]);

  return { disputes, total, page, limit, totalPages: Math.ceil(total / limit) };
}

export async function createDispute(
  raisedBy: string,
  againstId: string,
  category: string,
  description: string,
  entityType?: string,
  entityId?: string,
) {
  return prisma.dispute.create({
    data: {
      raisedBy,
      againstId,
      category,
      description,
      entityType,
      entityId,
      status: DisputeStatus.OPEN,
    },
  });
}

export async function resolveDispute(disputeId: string, adminId: string, resolution: string): Promise<void> {
  const dispute = await prisma.dispute.findUnique({ where: { id: disputeId } });
  if (!dispute) throw Object.assign(new Error("Dispute not found"), { status: 404 });

  // Issue #9: atomic dispute resolution + audit log
  // Issue #20: use DisputeStatus enum instead of raw string
  await prisma.$transaction(async (tx) => {
    await tx.dispute.update({
      where: { id: disputeId },
      data: {
        status: DisputeStatus.RESOLVED,
        resolution,
        resolvedAt: new Date(),
        resolvedBy: adminId,
      },
    });

    await tx.auditLog.create({
      data: {
        userId: adminId,
        action: "DISPUTE_RESOLVED",
        entityType: "DISPUTE",
        entityId: disputeId,
        newVal: { resolution },
      },
    });
  });
}

export async function getDisputeById(disputeId: string) {
  const dispute = await prisma.dispute.findUnique({
    where: { id: disputeId },
    include: {
      raisedByUser: { select: { id: true, name: true, email: true } },
      againstUser: { select: { id: true, name: true, email: true } },
    },
  });
  if (!dispute) throw Object.assign(new Error("Dispute not found"), { status: 404 });
  return dispute;
}

// ─── Reports / stats ──────────────────────────────────────────────────────────

export async function getPlatformStats() {
  const thirtyDaysAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);

  const [newUsersThisMonth, newListingsThisMonth] = await Promise.all([
    prisma.user.count({ where: { createdAt: { gte: thirtyDaysAgo } } }),
    prisma.listing.count({ where: { createdAt: { gte: thirtyDaysAgo } } }),
  ]);

  return {
    period: "last_30_days",
    newUsers: newUsersThisMonth,
    newListings: newListingsThisMonth,
  };
}
