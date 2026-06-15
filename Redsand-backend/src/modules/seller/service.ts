import { prisma } from "@/lib/prisma";
import {
  FurnishingStatus,
  LeadScore,
  LeadStatus,
  ListingPurpose,
  ListingStatus,
  ListingType,
  MediaType,
  PropertyType,
  Role,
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
  isBoosted: true,
  boostExpiresAt: true,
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
  area: number;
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
  status?: ListingStatus;
  reraId?: string;
}

export interface ListingsQuery {
  page: number;
  limit: number;
  status?: ListingStatus;
}

export interface LeadsQuery {
  page: number;
  limit: number;
  status?: LeadStatus;
  score?: LeadScore;
}

// ─── Profile ───────────────────────────────────────────────────────────────────

export async function getSellerProfile(userId: string) {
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
  if (!([Role.SELLER, Role.OWNER, Role.COMPANY] as Role[]).includes(user.role as Role)) {
    return { error: "forbidden" as const };
  }
  return { data: user };
}

// ─── Listings ──────────────────────────────────────────────────────────────────

export function serializeListing(listing: any) {
  const media: Array<{ filePath: string; type: string }> = listing.media ?? [];
  const firstImage = media.find((m) => m.type === "IMAGE");
  return {
    ...listing,
    image_url: firstImage ? firstImage.filePath : null,
  };
}

export async function getSellerListings(userId: string, query: ListingsQuery) {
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

export async function getSellerListing(userId: string, listingId: string) {
  const listing = await prisma.listing.findUnique({
    where: { id: listingId },
    select: listingSelect,
  });
  if (!listing) return { error: "not_found" as const };
  if (listing.ownerId !== userId) return { error: "forbidden" as const };
  return { data: serializeListing(listing) };
}

export async function createSellerListing(userId: string, input: CreateListingInput) {
  const listing = await prisma.listing.create({
    data: {
      ownerId: userId,
      purpose: input.purpose,
      type: input.type,
      listingType: input.listingType,
      bhk: input.bhk,
      area: input.area,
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
  return { data: serializeListing(listing) };
}

export async function updateSellerListing(
  userId: string,
  listingId: string,
  input: UpdateListingInput
) {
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

export async function deleteSellerListing(userId: string, listingId: string) {
  // Issue #3: merged ownership check into WHERE
  try {
    await prisma.listing.delete({ where: { id: listingId, ownerId: userId } });
    return { data: { id: listingId } };
  } catch (err: any) {
    if (err?.code === "P2025") return { error: "not_found" as const };
    throw err;
  }
}

// ─── Media ─────────────────────────────────────────────────────────────────────

export async function addSellerListingMedia(
  userId: string,
  listingId: string,
  filePath: string,
  type: MediaType = MediaType.IMAGE,
  order = 0
) {
  // Issue #3: use relation filter in findUnique instead of separate ownership check
  const listing = await prisma.listing.findUnique({
    where: { id: listingId },
    select: { ownerId: true },
  });
  if (!listing) return { error: "not_found" as const };
  if (listing.ownerId !== userId) return { error: "forbidden" as const };
  const media = await prisma.listingMedia.create({
    data: { listingId, filePath, type, order },
    select: { id: true, filePath: true, type: true, order: true, createdAt: true },
  });
  return { data: media };
}

export async function deleteSellerListingMedia(
  userId: string,
  listingId: string,
  mediaId: string
) {
  const listing = await prisma.listing.findUnique({
    where: { id: listingId },
    select: { ownerId: true },
  });
  if (!listing) return { error: "listing_not_found" as const };
  if (listing.ownerId !== userId) return { error: "forbidden" as const };

  try {
    await prisma.listingMedia.delete({ where: { id: mediaId, listingId } });
    return { data: { id: mediaId } };
  } catch (err: any) {
    if (err?.code === "P2025") return { error: "media_not_found" as const };
    throw err;
  }
}

// ─── Leads ─────────────────────────────────────────────────────────────────────

export async function getSellerLeads(userId: string, query: LeadsQuery) {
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
        listingId: true,
        buyerId: true,
        status: true,
        score: true,
        assignedTo: true,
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
        buyer: { select: { id: true, name: true, email: true, phone: true, avatar: true } },
        assignee: { select: { id: true, name: true } },
      },
    }),
    prisma.lead.count({ where }),
  ]);
  return { leads, total, page, limit };
}

export async function getSellerLead(userId: string, leadId: string) {
  // Issue #10: replaced N+1 (fetch all listing IDs then filter) with a single relation-filter query
  const lead = await prisma.lead.findFirst({
    where: { id: leadId, listing: { ownerId: userId } },
    select: {
      id: true,
      listingId: true,
      buyerId: true,
      status: true,
      score: true,
      assignedTo: true,
      createdAt: true,
      updatedAt: true,
      listing: {
        select: {
          id: true,
          address: true,
          city: true,
          locality: true,
          price: true,
          rent: true,
          purpose: true,
          type: true,
          area: true,
          bhk: true,
        },
      },
      buyer: {
        select: {
          id: true,
          name: true,
          email: true,
          phone: true,
          avatar: true,
          createdAt: true,
        },
      },
    },
  });
  if (!lead) return { error: "not_found" as const };
  return { data: lead };
}

export async function sendSellerCounterOffer(
  userId: string,
  leadId: string,
  price: number,
  message?: string
) {
  const lead = await prisma.lead.findUnique({
    where: { id: leadId },
    select: {
      id: true,
      listingId: true,
      buyerId: true,
      listing: { select: { ownerId: true } },
    },
  });
  if (!lead) return { error: "not_found" as const };
  if (lead.listing.ownerId !== userId) return { error: "forbidden" as const };

  // Issue #8: wrap notification create + lead update in a transaction so both
  // succeed or both roll back — prevents ghost notifications on lead update failure
  const result = await prisma.$transaction(async (tx) => {
    const notification = await tx.notification.create({
      data: {
        userId: lead.buyerId,
        type: "MESSAGE",
        channel: "IN_APP",
        title: "Counter Offer Received",
        body: message || `Counter offer of ₹${price.toLocaleString("en-IN")} received`,
        payload: { leadId: lead.id, counterPrice: price, listingId: lead.listingId },
      },
    });

    const updatedLead = await tx.lead.update({
      where: { id: leadId },
      data: { status: "NEGOTIATION" },
      select: {
        id: true,
        listingId: true,
        buyerId: true,
        status: true,
        score: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    return { lead: updatedLead, notification };
  });

  return { data: result };
}

// ─── Analytics ─────────────────────────────────────────────────────────────────

export async function getSellerAnalytics(userId: string) {
  const now = new Date();
  const thirtyDaysAgo = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);

  const [
    listingsByStatus,
    listingsByPurpose,
    totalViews,
    leadsByStatus,
    leadsByScore,
    recentLeadsCount,
    totalSaved,
    activeBoosts,
    topListings,
    recentLeads,
    totalMedia,
  ] = await Promise.all([
    prisma.listing.groupBy({
      by: ["status"],
      where: { ownerId: userId },
      _count: { id: true },
    }),
    prisma.listing.groupBy({
      by: ["purpose"],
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
    prisma.lead.count({
      where: { listing: { ownerId: userId }, createdAt: { gte: thirtyDaysAgo } },
    }),
    prisma.savedListing.count({ where: { listing: { ownerId: userId } } }),
    prisma.listingBoost.count({
      where: { listing: { ownerId: userId }, expiresAt: { gt: now } },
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
        isBoosted: true,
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
      byPurpose: Object.fromEntries(listingsByPurpose.map((g) => [g.purpose, g._count.id])),
    },
    totalViews: totalViews._sum.viewCount ?? 0,
    totalSaved,
    leads: {
      total: leadsByStatus.reduce((s, g) => s + g._count.id, 0),
      recentCount: recentLeadsCount,
      byStatus: Object.fromEntries(leadsByStatus.map((g) => [g.status, g._count.id])),
      byScore: Object.fromEntries(leadsByScore.map((g) => [g.score, g._count.id])),
    },
    activeBoosts,
    totalMedia,
    topListings,
    recentLeads,
  };
}
