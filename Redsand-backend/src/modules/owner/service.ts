import { prisma } from "@/lib/prisma";
import {
  FurnishingStatus,
  LeadScore,
  LeadStatus,
  ListingPurpose,
  ListingStatus,
  ListingType,
  PropertyType,
} from "@prisma/client";

// ─── Shared select ─────────────────────────────────────────────────────────────

export const listingSelect = {
  id: true,
  ownerId: true,
  purpose: true,
  type: true,
  listingType: true,
  bhk: true,
  area: true,
  rent: true,
  price: true,
  furnishing: true,
  description: true,
  amenities: true,
  address: true,
  city: true,
  locality: true,
  lat: true,
  lng: true,
  status: true,
  viewCount: true,
  reraId: true,
  createdAt: true,
  updatedAt: true,
  media: {
    select: { id: true, filePath: true, type: true, order: true },
    orderBy: { order: "asc" as const },
  },
} as const;

// ─── Input types ───────────────────────────────────────────────────────────────

export interface CreateListingInput {
  purpose: ListingPurpose;
  type: PropertyType;
  listingType?: ListingType;
  bhk?: number;
  area?: number;
  rent?: number;
  price?: number;
  furnishing?: FurnishingStatus;
  description: string;
  amenities: string[];
  address: string;
  city: string;
  locality: string;
  lat: number;
  lng: number;
  reraId?: string;
}

export interface UpdateListingInput {
  title?: string;
  status?: ListingStatus;
  purpose?: ListingPurpose;
  type?: PropertyType;
  listingType?: ListingType;
  bhk?: number;
  area?: number;
  rent?: number;
  price?: number;
  furnishing?: FurnishingStatus;
  description?: string;
  amenities?: string[];
  address?: string;
  city?: string;
  locality?: string;
  lat?: number;
  lng?: number;
  reraId?: string;
}

export interface ListingsQuery {
  page: number;
  limit: number;
  status?: ListingStatus;
}

export interface InterestsQuery {
  page: number;
  limit: number;
  status?: LeadStatus;
  score?: LeadScore;
}

// ─── Profile ───────────────────────────────────────────────────────────────────

export async function getOwnerProfile(userId: string) {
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
      preferences: true,
      createdAt: true,
      updatedAt: true,
      _count: { select: { listings: true } },
    },
  });
  if (!user) return { error: "not_found" as const };
  if (!user.isActive) return { error: "inactive" as const };
  return { data: user };
}

export interface UpdateOwnerProfileInput {
  name?: string;
  phone?: string;
  avatar?: string;
  preferences?: Record<string, unknown>;
}

export async function updateOwnerProfile(userId: string, input: UpdateOwnerProfileInput) {
  if (input.phone) {
    const existing = await prisma.user.findFirst({
      where: { phone: input.phone, NOT: { id: userId } },
      select: { id: true },
    });
    if (existing) return { error: "phone_exists" as const };
  }

  const user = await prisma.user.update({
    where: { id: userId },
    data: input as any,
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
      preferences: true,
      createdAt: true,
      updatedAt: true,
      _count: { select: { listings: true } },
    },
  });

  return { data: user };
}

export async function deleteOwnerProfile(userId: string) {
  const user = await prisma.user.update({
    where: { id: userId },
    data: { isActive: false },
    select: { id: true, isActive: true },
  });

  return { data: user };
}

// ─── Listings ──────────────────────────────────────────────────────────────────

export async function getOwnerListings(userId: string, query: ListingsQuery) {
  const { page, limit, status } = query;
  const skip = (page - 1) * limit;
  const where = { ownerId: userId, ...(status ? { status } : {}) };
  const [listings, total] = await Promise.all([
    prisma.listing.findMany({
      where,
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
      select: listingSelect,
    }),
    prisma.listing.count({ where }),
  ]);
  return { listings: listings.map(serializeListing), total, page, limit };
}

export async function getOwnerListing(userId: string, listingId: string) {
  const listing = await prisma.listing.findUnique({
    where: { id: listingId },
    select: listingSelect,
  });
  if (!listing) return { error: "not_found" as const };
  if (listing.ownerId !== userId) return { error: "forbidden" as const };
  return { data: serializeListing(listing) };
}

export function serializeListing(listing: any) {
  const media: Array<{ filePath: string; type: string }> = listing.media ?? [];
  const firstImage = media.find((m) => m.type === "IMAGE");
  return {
    ...listing,
    image_url: firstImage ? firstImage.filePath : null,
  };
}

export async function createOwnerListing(userId: string, input: CreateListingInput) {
  const listing = await prisma.listing.create({
    data: {
      ownerId: userId,
      purpose: input.purpose,
      type: input.type,
      listingType: input.listingType,
      bhk: input.bhk,
      area: input.area ?? 0,
      rent: input.rent,
      price: input.price,
      furnishing: input.furnishing,
      description: input.description,
      amenities: input.amenities,
      address: input.address,
      city: input.city,
      locality: input.locality,
      lat: input.lat,
      lng: input.lng,
      reraId: input.reraId,
      status: ListingStatus.PENDING,
    },
    select: listingSelect,
  });
  return { data: listing };
}

export async function updateOwnerListing(
  userId: string,
  listingId: string,
  input: UpdateListingInput
) {
  // Issue #3: merged ownership check into the update WHERE clause — eliminates TOCTOU race
  // and the extra round-trip; P2025 means not found or not owned
  try {
    const updated = await prisma.listing.update({
      where: { id: listingId, ownerId: userId },
      data: input,
      select: listingSelect,
    });
    return { data: serializeListing(updated) };
  } catch (err: any) {
    if (err?.code === "P2025") return { error: "not_found" as const };
    throw err;
  }
}

export async function deleteOwnerListing(userId: string, listingId: string) {
  // Issue #3: merged ownership check into delete WHERE clause
  try {
    await prisma.listing.delete({ where: { id: listingId, ownerId: userId } });
    return { data: { id: listingId } };
  } catch (err: any) {
    if (err?.code === "P2025") return { error: "not_found" as const };
    throw err;
  }
}

// ─── Interests / Leads ─────────────────────────────────────────────────────────

export async function getOwnerInterests(userId: string, query: InterestsQuery) {
  const { page, limit, status, score } = query;
  const skip = (page - 1) * limit;
  const where = {
    listing: { ownerId: userId },
    ...(status ? { status } : {}),
    ...(score ? { score } : {}),
  };
  const [leads, total] = await Promise.all([
    prisma.lead.findMany({
      where,
      skip,
      take: limit,
      orderBy: { createdAt: "desc" },
      select: {
        id: true,
        status: true,
        score: true,
        createdAt: true,
        updatedAt: true,
        listing: {
          select: {
            id: true,
            purpose: true,
            type: true,
            address: true,
            city: true,
            locality: true,
            rent: true,
            price: true,
          },
        },
        buyer: { select: { id: true, name: true, email: true, phone: true } },
        assignee: { select: { id: true, name: true } },
      },
    }),
    prisma.lead.count({ where }),
  ]);
  return { leads, total, page, limit };
}

// ─── Analytics ─────────────────────────────────────────────────────────────────

export async function getOwnerAnalytics(userId: string) {
  const [
    listingsByStatus,
    totalViews,
    leadsByStatus,
    leadsByScore,
    topListings,
    recentLeads,
    totalMedia,
  ] = await Promise.all([
    prisma.listing.groupBy({
      by: ["status"],
      where: { ownerId: userId },
      _count: { id: true },
    }),
    prisma.listing.aggregate({ where: { ownerId: userId }, _sum: { viewCount: true } }),
    prisma.lead.groupBy({
      by: ["status"],
      where: { listing: { ownerId: userId } },
      _count: { id: true },
    }),
    prisma.lead.groupBy({
      by: ["score"],
      where: { listing: { ownerId: userId } },
      _count: { id: true },
    }),
    prisma.listing.findMany({
      where: { ownerId: userId },
      orderBy: { viewCount: "desc" },
      take: 5,
      select: {
        id: true,
        address: true,
        city: true,
        locality: true,
        purpose: true,
        type: true,
        rent: true,
        price: true,
        status: true,
        viewCount: true,
      },
    }),
    prisma.lead.findMany({
      where: { listing: { ownerId: userId } },
      orderBy: { createdAt: "desc" },
      take: 5,
      select: {
        id: true,
        status: true,
        score: true,
        createdAt: true,
        listing: { select: { id: true, address: true, city: true } },
        buyer: { select: { id: true, name: true, phone: true } },
      },
    }),
    prisma.listingMedia.count({ where: { listing: { ownerId: userId } } }),
  ]);
  return {
    listings: {
      total: listingsByStatus.reduce((s, g) => s + g._count.id, 0),
      byStatus: Object.fromEntries(listingsByStatus.map((g) => [g.status, g._count.id])),
    },
    totalViews: totalViews._sum.viewCount ?? 0,
    leads: {
      total: leadsByStatus.reduce((s, g) => s + g._count.id, 0),
      byStatus: Object.fromEntries(leadsByStatus.map((g) => [g.status, g._count.id])),
      byScore: Object.fromEntries(leadsByScore.map((g) => [g.score, g._count.id])),
    },
    totalMedia,
    topListings,
    recentLeads,
  };
}
