import { Server as SocketIOServer, Socket } from "socket.io";
import type { Server as HttpServer } from "http";
import jwt from "jsonwebtoken";
import { prisma } from "@/lib/prisma";
import { notifyCounterOffer, notifyListingApproved, notifyListingRejected, notifyChatMessage, notifyReviewSubmitted } from "@/modules/notifications/service";
import {
  createOwnerListing,
  deleteOwnerListing,
  getOwnerAnalytics,
  getOwnerInterests,
  getOwnerListing,
  getOwnerListings,
  getOwnerProfile,
  updateOwnerListing,
} from "@/modules/owner/service";
import {
  createSellerListing,
  deleteSellerListing,
  getSellerAnalytics,
  getSellerLead,
  getSellerLeads,
  getSellerListing,
  getSellerListings,
  getSellerProfile,
  sendSellerCounterOffer,
  updateSellerListing,
} from "@/modules/seller/service";
import {
  FurnishingStatus,
  LeadScore,
  LeadStatus,
  ListingPurpose,
  ListingStatus,
  ListingType,
  ProjectStatus,
  PropertyType,
} from "@prisma/client";
import { updateListingInIndex, deleteListingFromIndex } from "@/lib/elasticsearch";
import { cacheDelPattern, isTokenBlocked } from "@/lib/redis";
import { wsChatLimit, wsLeadLimit, wsListingLimit } from "@/middleware/rateLimit";

const JWT_SECRET = process.env.JWT_SECRET ?? "change-me-in-production";

// ─── Types ─────────────────────────────────────────────────────────────────────

interface JwtPayload {
  sub: string;
  role: string;
  jti: string;
}

interface AuthSocket extends Socket {
  userId: string;
  userRole: string;
}

// ─── Terminal logger ───────────────────────────────────────────────────────────

const C = {
  reset:  "\x1b[0m",
  dim:    "\x1b[2m",
  green:  "\x1b[32m",
  red:    "\x1b[31m",
  cyan:   "\x1b[36m",
  yellow: "\x1b[33m",
  magenta:"\x1b[35m",
  blue:   "\x1b[34m",
  bold:   "\x1b[1m",
};

function wsLog(
  direction: "IN" | "OUT" | "SYS" | "ERR",
  event: string,
  meta: Record<string, string | number> = {}
) {
  const now = new Date();
  const time = `${now.getHours().toString().padStart(2,"0")}:${now.getMinutes().toString().padStart(2,"0")}:${now.getSeconds().toString().padStart(2,"0")}.${now.getMilliseconds().toString().padStart(3,"0")}`;

  const arrow =
    direction === "IN"  ? `${C.green} ←${C.reset}` :
    direction === "OUT" ? `${C.cyan}  →${C.reset}` :
    direction === "SYS" ? `${C.yellow}  •${C.reset}` :
                          `${C.red}  ✖${C.reset}`;

  const evColor =
    direction === "IN"  ? C.green :
    direction === "OUT" ? C.cyan  :
    direction === "SYS" ? C.yellow:
                          C.red;

  const metaStr = Object.entries(meta)
    .map(([k, v]) => `${C.dim}${k}=${C.reset}${v}`)
    .join("  ");

  console.log(
    `${C.dim}${time}${C.reset}  [ws]${arrow}  ${evColor}${C.bold}${event.padEnd(20)}${C.reset}  ${metaStr}`
  );
}

// ─── Singleton ─────────────────────────────────────────────────────────────────

let io: SocketIOServer | null = null;

export function getIO(): SocketIOServer {
  if (!io) throw new Error("Socket.io not initialised — call initSocketServer first");
  return io;
}

// ─── Init ──────────────────────────────────────────────────────────────────────

export function initSocketServer(httpServer: HttpServer): SocketIOServer {
  if (io) return io;

  const isProduction = process.env.NODE_ENV === "production";
  const allowedOrigins = process.env.ALLOWED_ORIGINS?.split(",").map((o) => o.trim());
  if (isProduction && !allowedOrigins?.length) {
    throw new Error("ALLOWED_ORIGINS must be set in production (Socket.io CORS)");
  }
  // In dev/test fall back to "*"; in production the env-var check above ensures it is always set.
  const corsOrigin = allowedOrigins?.length ? allowedOrigins : "*";

  io = new SocketIOServer(httpServer, {
    cors: {
      origin: corsOrigin,
      methods: ["GET", "POST"],
      credentials: corsOrigin !== "*",
    },
    transports: ["websocket", "polling"],
    pingTimeout: 20_000,
    pingInterval: 25_000,
  });

  // ── JWT auth middleware ────────────────────────────────────────────────────────
  io.use(async (socket, next) => {
    const token =
      (socket.handshake.auth?.token as string | undefined) ??
      socket.handshake.headers.authorization?.replace(/^Bearer\s+/i, "");

    if (!token) return next(new Error("Authentication token required"));

    let payload: JwtPayload;
    try {
      payload = jwt.verify(token, JWT_SECRET) as JwtPayload;
    } catch {
      return next(new Error("Invalid or expired token"));
    }

    if (!payload.sub || !payload.jti) {
      return next(new Error("Invalid token payload"));
    }

    // Reject tokens that were revoked via logout (blocklist check mirrors requireAuth middleware)
    try {
      const blocked = await isTokenBlocked(payload.jti);
      if (blocked) return next(new Error("Token has been revoked"));
    } catch {
      // Redis unavailable — fail open to avoid blocking all WS connections during outage
    }

    (socket as AuthSocket).userId = payload.sub;
    (socket as AuthSocket).userRole = payload.role ?? "USER";
    next();
  });

  // ── Connection handler ─────────────────────────────────────────────────────────
  io.on("connection", (rawSocket) => {
    const socket = rawSocket as AuthSocket;
    const { userId, userRole } = socket;

    wsLog("SYS", "connect", { uid: userId, role: userRole, sid: socket.id.slice(0, 8) });

    socket.join(`user:${userId}`);

    registerChatHandlers(socket, userId);
    registerUserHandlers(socket, userId);
    registerNotificationHandlers(socket, userId);
    registerPresenceHandlers(socket, userId);
    registerSearchHandlers(socket);
    registerListingHandlers(socket, userId);
    registerReviewHandlers(socket, userId);
    registerLeadHandlers(socket, userId, userRole);
    registerContactHandlers(socket, userId);

    if (userRole === "OWNER" || userRole === "ADMIN") {
      registerOwnerHandlers(socket, userId);
    }

    if (userRole === "SELLER" || userRole === "OWNER" || userRole === "COMPANY" || userRole === "ADMIN") {
      registerSellerHandlers(socket, userId);
    }

    if (userRole === "COMPANY" || userRole === "ADMIN") {
      registerCompanyHandlers(socket, userId);
    }

    if (userRole === "ADMIN") {
      registerAdminHandlers(socket, userId);
      registerInternalHandlers(socket);
    }

    socket.on("disconnect", (reason) => {
      wsLog("SYS", "disconnect", { uid: userId, reason });
    });

    socket.on("error", (err) => {
      console.error(`[ws] socket error uid=${userId}`, err);
    });
  });

  wsLog("SYS", "initialised", { transport: "websocket+polling" });
  return io;
}

// ─── Owner handlers ────────────────────────────────────────────────────────────
// Mirror of every REST endpoint under /api/owner.
// Event naming: owner:<resource>:<action>
// Client emits → server responds with same event name + :ack suffix (or :error).

function registerOwnerHandlers(socket: AuthSocket, userId: string) {
  // ── Profile ──────────────────────────────────────────────────────────────────

  socket.on("owner:profile:get", async () => {
    try {
      const result = await getOwnerProfile(userId);
      if ("error" in result) {
        socket.emit("owner:profile:error", { message: result.error });
        return;
      }
      socket.emit("owner:profile", result.data);
    } catch (err) {
      console.error("[ws] owner:profile:get", err);
      socket.emit("owner:profile:error", { message: "Failed to fetch profile" });
    }
  });

  // ── Listings list ─────────────────────────────────────────────────────────────

  socket.on(
    "owner:listings:get",
    async (query?: { page?: number; limit?: number; status?: string }) => {
      try {
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(100, Math.max(1, query?.limit ?? 10));
        const status =
          query?.status && Object.values(ListingStatus).includes(query.status as ListingStatus)
            ? (query.status as ListingStatus)
            : undefined;

        const result = await getOwnerListings(userId, { page, limit, status });
        socket.emit("owner:listings", {
          data: result.listings,
          pagination: {
            page: result.page,
            limit: result.limit,
            total: result.total,
            totalPages: Math.ceil(result.total / result.limit),
          },
        });
      } catch (err) {
        console.error("[ws] owner:listings:get", err);
        socket.emit("owner:listings:error", { message: "Failed to fetch listings" });
      }
    }
  );

  // ── Single listing ────────────────────────────────────────────────────────────

  socket.on("owner:listing:get", async (listingId: string) => {
    if (!listingId || typeof listingId !== "string") {
      socket.emit("owner:listing:error", { message: "listingId is required" });
      return;
    }
    try {
      const result = await getOwnerListing(userId, listingId);
      if ("error" in result) {
        socket.emit("owner:listing:error", { listingId, message: result.error });
        return;
      }
      socket.emit("owner:listing", result.data);
    } catch (err) {
      console.error("[ws] owner:listing:get", err);
      socket.emit("owner:listing:error", { message: "Failed to fetch listing" });
    }
  });

  // ── Create listing ────────────────────────────────────────────────────────────

  socket.on(
    "owner:listing:create",
    async (data: {
      purpose: string;
      type: string;
      listingType?: string;
      bhk?: number;
      area: number;
      rent?: number;
      price?: number;
      furnishing?: string;
      description: string;
      amenities?: string[];
      address: string;
      city: string;
      locality: string;
      lat: number;
      lng: number;
      reraId?: string;
    }) => {
      if (await wsListingLimit(userId)) {
        socket.emit("owner:listing:create:error", { message: "Too many listing creates — slow down" });
        return;
      }
      if (!data || typeof data !== "object") {
        socket.emit("owner:listing:create:error", { message: "Invalid payload" });
        return;
      }

      // Basic required field validation
      const required = ["purpose", "type", "area", "description", "address", "city", "locality", "lat", "lng"] as const;
      for (const field of required) {
        if (data[field] === undefined || data[field] === null || data[field] === "") {
          socket.emit("owner:listing:create:error", { message: `${field} is required` });
          return;
        }
      }

      if (!Object.values(ListingPurpose).includes(data.purpose as ListingPurpose)) {
        socket.emit("owner:listing:create:error", { message: "Invalid purpose" });
        return;
      }
      if (!Object.values(PropertyType).includes(data.type as PropertyType)) {
        socket.emit("owner:listing:create:error", { message: "Invalid type" });
        return;
      }
      if (data.purpose === ListingPurpose.RENT && !data.rent) {
        socket.emit("owner:listing:create:error", { message: "rent is required for RENT listings" });
        return;
      }
      if (data.purpose === ListingPurpose.SALE && !data.price) {
        socket.emit("owner:listing:create:error", { message: "price is required for SALE listings" });
        return;
      }

      try {
        const result = await createOwnerListing(userId, {
          purpose: data.purpose as ListingPurpose,
          type: data.type as PropertyType,
          listingType: data.listingType as ListingType | undefined,
          bhk: data.bhk,
          area: data.area,
          rent: data.rent,
          price: data.price,
          furnishing: data.furnishing as FurnishingStatus | undefined,
          description: data.description,
          amenities: data.amenities ?? [],
          address: data.address,
          city: data.city,
          locality: data.locality,
          lat: data.lat,
          lng: data.lng,
          reraId: data.reraId,
        });

        socket.emit("owner:listing:created", result.data);

        // Broadcast to owner's other sessions
        socket.to(`user:${userId}`).emit("owner:listings:refresh", {
          reason: "new_listing",
          listingId: result.data.id,
        });
      } catch (err) {
        console.error("[ws] owner:listing:create", err);
        socket.emit("owner:listing:create:error", { message: "Failed to create listing" });
      }
    }
  );

  // ── Update listing ────────────────────────────────────────────────────────────

  socket.on(
    "owner:listing:update",
    async (payload: {
      listingId: string;
      data: {
        purpose?: string;
        type?: string;
        listingType?: string;
        bhk?: number;
        area?: number;
        rent?: number;
        price?: number;
        furnishing?: string;
        description?: string;
        amenities?: string[];
        address?: string;
        city?: string;
        locality?: string;
        lat?: number;
        lng?: number;
        reraId?: string;
      };
    }) => {
      const { listingId, data } = payload ?? {};
      if (!listingId || typeof listingId !== "string") {
        socket.emit("owner:listing:update:error", { message: "listingId is required" });
        return;
      }
      if (!data || Object.keys(data).length === 0) {
        socket.emit("owner:listing:update:error", { message: "No fields provided to update" });
        return;
      }

      try {
        const result = await updateOwnerListing(userId, listingId, {
          purpose: data.purpose as ListingPurpose | undefined,
          type: data.type as PropertyType | undefined,
          listingType: data.listingType as ListingType | undefined,
          bhk: data.bhk,
          area: data.area,
          rent: data.rent,
          price: data.price,
          furnishing: data.furnishing as FurnishingStatus | undefined,
          description: data.description,
          amenities: data.amenities,
          address: data.address,
          city: data.city,
          locality: data.locality,
          lat: data.lat,
          lng: data.lng,
          reraId: data.reraId,
        });

        if ("error" in result) {
          socket.emit("owner:listing:update:error", { listingId, message: result.error });
          return;
        }

        socket.emit("owner:listing:updated", result.data);

        // Broadcast update to all connected sessions of this owner
        socket.to(`user:${userId}`).emit("owner:listing:updated", result.data);
      } catch (err) {
        console.error("[ws] owner:listing:update", err);
        socket.emit("owner:listing:update:error", { message: "Failed to update listing" });
      }
    }
  );

  // ── Delete listing ────────────────────────────────────────────────────────────

  socket.on("owner:listing:delete", async (listingId: string) => {
    if (!listingId || typeof listingId !== "string") {
      socket.emit("owner:listing:delete:error", { message: "listingId is required" });
      return;
    }
    try {
      const result = await deleteOwnerListing(userId, listingId);
      if ("error" in result) {
        socket.emit("owner:listing:delete:error", { listingId, message: result.error });
        return;
      }
      socket.emit("owner:listing:deleted", { listingId });
      socket.to(`user:${userId}`).emit("owner:listing:deleted", { listingId });
    } catch (err) {
      console.error("[ws] owner:listing:delete", err);
      socket.emit("owner:listing:delete:error", { message: "Failed to delete listing" });
    }
  });

  // ── Interests / Leads ─────────────────────────────────────────────────────────

  socket.on(
    "owner:interests:get",
    async (query?: { page?: number; limit?: number; status?: string; score?: string }) => {
      try {
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(100, Math.max(1, query?.limit ?? 10));
        const status =
          query?.status && Object.values(LeadStatus).includes(query.status as LeadStatus)
            ? (query.status as LeadStatus)
            : undefined;
        const score =
          query?.score && Object.values(LeadScore).includes(query.score as LeadScore)
            ? (query.score as LeadScore)
            : undefined;

        const result = await getOwnerInterests(userId, { page, limit, status, score });
        socket.emit("owner:interests", {
          data: result.leads,
          pagination: {
            page: result.page,
            limit: result.limit,
            total: result.total,
            totalPages: Math.ceil(result.total / result.limit),
          },
        });
      } catch (err) {
        console.error("[ws] owner:interests:get", err);
        socket.emit("owner:interests:error", { message: "Failed to fetch interests" });
      }
    }
  );

  // ── Analytics ─────────────────────────────────────────────────────────────────

  socket.on("owner:analytics:get", async () => {
    try {
      const data = await getOwnerAnalytics(userId);
      socket.emit("owner:analytics", data);
    } catch (err) {
      console.error("[ws] owner:analytics:get", err);
      socket.emit("owner:analytics:error", { message: "Failed to fetch analytics" });
    }
  });

  // ── Subscribe to owner-specific room for broadcasts ───────────────────────────
  // Other server-side code can push to `owner:<userId>` to reach this owner.
  socket.join(`owner:${userId}`);
  socket.emit("owner:ready", { userId });
}

// ─── Chat handlers ─────────────────────────────────────────────────────────────

function registerChatHandlers(socket: AuthSocket, userId: string) {
  socket.on("chat:join", async (roomId: string) => {
    if (!roomId || typeof roomId !== "string") {
      socket.emit("error", { event: "chat:join", message: "roomId is required" });
      return;
    }
    try {
      const participant = await prisma.chatParticipant.findUnique({
        where: { roomId_userId: { roomId, userId } },
      });
      if (!participant) {
        socket.emit("error", { event: "chat:join", message: "Not a participant of this room" });
        return;
      }
      socket.join(`room:${roomId}`);
      socket.emit("chat:joined", { roomId });
    } catch (err) {
      console.error("[ws] chat:join", err);
      socket.emit("error", { event: "chat:join", message: "Failed to join room" });
    }
  });

  socket.on("chat:leave", (roomId: string) => {
    socket.leave(`room:${roomId}`);
    socket.emit("chat:left", { roomId });
  });

  socket.on(
    "chat:send",
    async (data: { roomId: string; content: string; type?: "TEXT" | "IMAGE" | "DOC" }) => {
      if (await wsChatLimit(userId)) {
        socket.emit("error", { event: "chat:send", message: "Too many messages — slow down" });
        return;
      }
      const { roomId, content, type = "TEXT" } = data ?? {};
      if (!roomId || !content?.trim()) {
        socket.emit("error", { event: "chat:send", message: "roomId and content are required" });
        return;
      }
      try {
        const participant = await prisma.chatParticipant.findUnique({
          where: { roomId_userId: { roomId, userId } },
        });
        if (!participant) {
          socket.emit("error", { event: "chat:send", message: "Not a participant of this room" });
          return;
        }
        const message = await prisma.chatMessage.create({
          data: { roomId, senderId: userId, content: content.trim(), type },
          select: {
            id: true,
            roomId: true,
            senderId: true,
            type: true,
            content: true,
            mediaUrl: true,
            createdAt: true,
            sender: { select: { id: true, name: true, avatar: true } },
          },
        });
        await prisma.chatRoom.update({
          where: { id: roomId },
          data: { updatedAt: new Date() },
        });
        io!.to(`room:${roomId}`).emit("chat:message", message);

        // Notify offline participants — skip sender
        const otherParticipants = await prisma.chatParticipant.findMany({
          where: { roomId, userId: { not: userId } },
          select: { userId: true },
        });
        const senderName = message.sender?.name ?? "Someone";
        await Promise.allSettled(
          otherParticipants.map((p) =>
            notifyChatMessage(p.userId, senderName, content.trim(), roomId)
          )
        );
      } catch (err) {
        console.error("[ws] chat:send", err);
        socket.emit("error", { event: "chat:send", message: "Failed to send message" });
      }
    }
  );

  socket.on("chat:typing", (data: { roomId: string; isTyping: boolean }) => {
    const { roomId, isTyping } = data ?? {};
    if (!roomId) return;
    socket.to(`room:${roomId}`).emit("chat:typing", { roomId, userId, isTyping });
  });

  socket.on("chat:read", async (roomId: string) => {
    if (!roomId) return;
    try {
      await prisma.chatParticipant.update({
        where: { roomId_userId: { roomId, userId } },
        data: { lastReadAt: new Date() },
      });
      socket.to(`room:${roomId}`).emit("chat:read", { roomId, userId });
    } catch (err) {
      console.error("[ws] chat:read", err);
    }
  });
}

// ─── User handlers ─────────────────────────────────────────────────────────────

function registerUserHandlers(socket: AuthSocket, userId: string) {
  socket.on("user:profile:get", async () => {
    try {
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
          updatedAt: true,
        },
      });
      socket.emit("user:profile", user);
    } catch (err) {
      console.error("[ws] user:profile:get", err);
      socket.emit("error", { event: "user:profile:get", message: "Failed to fetch profile" });
    }
  });

  socket.on("user:saved-listings:get", async () => {
    try {
      const saved = await prisma.savedListing.findMany({
        where: { userId },
        include: {
          listing: {
            select: {
              id: true,
              purpose: true,
              type: true,
              bhk: true,
              area: true,
              rent: true,
              price: true,
              city: true,
              locality: true,
              status: true,
              isBoosted: true,
            },
          },
        },
        orderBy: { createdAt: "desc" },
      });
      socket.emit("user:saved-listings", saved.map((s) => ({ savedAt: s.createdAt, ...s.listing })));
    } catch (err) {
      console.error("[ws] user:saved-listings:get", err);
      socket.emit("error", { event: "user:saved-listings:get", message: "Failed to fetch saved listings" });
    }
  });

  socket.on("user:saved-listings:save", async (listingId: string) => {
    if (!listingId || typeof listingId !== "string") {
      socket.emit("error", { event: "user:saved-listings:save", message: "listingId is required" });
      return;
    }
    try {
      const listing = await prisma.listing.findUnique({ where: { id: listingId }, select: { id: true } });
      if (!listing) {
        socket.emit("error", { event: "user:saved-listings:save", message: "Listing not found" });
        return;
      }
      const existing = await prisma.savedListing.findUnique({
        where: { userId_listingId: { userId, listingId } },
      });
      if (existing) {
        socket.emit("error", { event: "user:saved-listings:save", message: "Listing already saved" });
        return;
      }
      const saved = await prisma.savedListing.create({
        data: { userId, listingId },
        select: { listingId: true, createdAt: true },
      });
      socket.emit("user:saved-listings:saved", saved);
    } catch (err) {
      console.error("[ws] user:saved-listings:save", err);
      socket.emit("error", { event: "user:saved-listings:save", message: "Failed to save listing" });
    }
  });

  socket.on("user:saved-listings:remove", async (listingId: string) => {
    if (!listingId || typeof listingId !== "string") {
      socket.emit("error", { event: "user:saved-listings:remove", message: "listingId is required" });
      return;
    }
    try {
      const saved = await prisma.savedListing.findUnique({
        where: { userId_listingId: { userId, listingId } },
      });
      if (!saved) {
        socket.emit("error", { event: "user:saved-listings:remove", message: "Saved listing not found" });
        return;
      }
      await prisma.savedListing.delete({ where: { userId_listingId: { userId, listingId } } });
      socket.emit("user:saved-listings:removed", { listingId });
    } catch (err) {
      console.error("[ws] user:saved-listings:remove", err);
      socket.emit("error", { event: "user:saved-listings:remove", message: "Failed to remove saved listing" });
    }
  });

  socket.on("user:site-visits:get", async () => {
    try {
      const visits = await prisma.siteVisit.findMany({
        where: { seekerId: userId },
        select: {
          id: true,
          listingId: true,
          seekerId: true,
          scheduledAt: true,
          status: true,
          createdAt: true,
          listing: { select: { address: true, city: true, locality: true, type: true } },
        },
        orderBy: { scheduledAt: "asc" },
      });
      socket.emit("user:site-visits", visits);
    } catch (err) {
      console.error("[ws] user:site-visits:get", err);
      socket.emit("error", { event: "user:site-visits:get", message: "Failed to fetch site visits" });
    }
  });

  socket.on("user:site-visits:cancel", async (visitId: string) => {
    if (!visitId || typeof visitId !== "string") {
      socket.emit("error", { event: "user:site-visits:cancel", message: "visitId is required" });
      return;
    }
    try {
      const visit = await prisma.siteVisit.findUnique({
        where: { id: visitId },
        select: { seekerId: true, status: true, listing: { select: { ownerId: true } } },
      });
      if (!visit) {
        socket.emit("error", { event: "user:site-visits:cancel", message: "Site visit not found" });
        return;
      }
      if (visit.seekerId !== userId) {
        socket.emit("error", { event: "user:site-visits:cancel", message: "Forbidden" });
        return;
      }
      if (visit.status === "COMPLETED") {
        socket.emit("error", { event: "user:site-visits:cancel", message: "Cannot cancel a completed visit" });
        return;
      }
      await prisma.siteVisit.delete({ where: { id: visitId } });
      socket.emit("user:site-visits:cancelled", { visitId });

      io!.to(`user:${visit.listing.ownerId}`).emit("notification:new", {
        type: "SITE_VISIT",
        message: "A scheduled site visit has been cancelled by the seeker.",
        visitId,
      });

      // Also push to owner WebSocket handler room
      io!.to(`owner:${visit.listing.ownerId}`).emit("owner:interests:refresh", {
        reason: "site_visit_cancelled",
        visitId,
      });
    } catch (err) {
      console.error("[ws] user:site-visits:cancel", err);
      socket.emit("error", { event: "user:site-visits:cancel", message: "Failed to cancel site visit" });
    }
  });
}

// ─── Notification handlers ─────────────────────────────────────────────────────

function registerNotificationHandlers(socket: AuthSocket, userId: string) {
  socket.on("notifications:subscribe", () => {
    socket.emit("notifications:subscribed", { userId });
  });

  socket.on("notifications:read", async (notificationId: string) => {
    if (!notificationId) return;
    try {
      await prisma.notification.update({
        where: { id: notificationId },
        data: { readAt: new Date() },
      });
      socket.emit("notifications:read:ack", { notificationId });
    } catch (err) {
      console.error("[ws] notifications:read", err);
    }
  });

  socket.on("notifications:read-all", async () => {
    try {
      await prisma.notification.updateMany({
        where: { userId, readAt: null },
        data: { readAt: new Date() },
      });
      socket.emit("notifications:read-all:ack");
    } catch (err) {
      console.error("[ws] notifications:read-all", err);
    }
  });

  socket.on("notifications:unread-count", async () => {
    try {
      const count = await prisma.notification.count({ where: { userId, readAt: null } });
      socket.emit("notifications:unread-count", { count });
    } catch (err) {
      console.error("[ws] notifications:unread-count", err);
    }
  });
}

// ─── Presence handlers ─────────────────────────────────────────────────────────

// In-memory online set. Fine for single-instance; replace with Redis for
// multi-instance deployments.
const onlineUsers = new Set<string>();

function registerPresenceHandlers(socket: AuthSocket, userId: string) {
  // ── Application-level heartbeat ────────────────────────────────────────────
  // Flutter emits "ping" every 20 s with a client timestamp.
  // We echo it back as "pong" so the client can cancel its pong-timeout timer.
  socket.on("ping", (data?: { ts?: number }) => {
    const serverTs = Date.now();
    const clientTs = data?.ts ?? serverTs;
    const rtt = serverTs - clientTs;
    wsLog("IN",  "ping", { uid: userId, rtt: `${rtt}ms` });
    socket.emit("pong", { ts: clientTs, serverTs });
    wsLog("OUT", "pong", { uid: userId });
  });

  // ── Presence: online ───────────────────────────────────────────────────────
  socket.on("presence:online", () => {
    onlineUsers.add(userId);
    // Notify only the user's own other sessions (not a global broadcast).
    socket.to(`user:${userId}`).emit("presence:status", { userId, online: true });
  });

  // ── Presence: ping/pong (legacy — kept for backwards compat) ──────────────
  socket.on("presence:ping", () => {
    socket.emit("presence:pong", { ts: Date.now(), userId });
  });

  // ── Disconnect ─────────────────────────────────────────────────────────────
  socket.on("disconnect", () => {
    // Only mark offline once the user has no more connected sockets.
    const remainingSockets = io?.sockets.adapter.rooms.get(`user:${userId}`);
    if (!remainingSockets || remainingSockets.size === 0) {
      onlineUsers.delete(userId);
      socket.broadcast.emit("presence:status", { userId, online: false });
    }
  });
}

/** Returns true if the user has at least one connected socket. */
export function isUserOnline(userId: string): boolean {
  return onlineUsers.has(userId);
}

/** Returns the set of all currently online user IDs. */
export function getOnlineUsers(): ReadonlySet<string> {
  return onlineUsers;
}

// ─── Seller handlers ───────────────────────────────────────────────────────────
// Mirror of every REST endpoint under /api/seller.
// Event naming: seller:<resource>:<action>

function registerSellerHandlers(socket: AuthSocket, userId: string) {
  socket.join(`seller:${userId}`);

  // ── Profile ──────────────────────────────────────────────────────────────────

  socket.on("seller:profile:get", async () => {
    try {
      const result = await getSellerProfile(userId);
      if ("error" in result) {
        socket.emit("seller:profile:error", { message: result.error });
        return;
      }
      socket.emit("seller:profile", result.data);
    } catch (err) {
      console.error("[ws] seller:profile:get", err);
      socket.emit("seller:profile:error", { message: "Failed to fetch profile" });
    }
  });

  // ── Listings list ─────────────────────────────────────────────────────────────

  socket.on(
    "seller:listings:get",
    async (query?: { page?: number; limit?: number; status?: string }) => {
      try {
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(100, Math.max(1, query?.limit ?? 10));
        const status =
          query?.status && Object.values(ListingStatus).includes(query.status as ListingStatus)
            ? (query.status as ListingStatus)
            : undefined;

        const result = await getSellerListings(userId, { page, limit, status });
        socket.emit("seller:listings", {
          data: result.listings,
          pagination: {
            page: result.page,
            limit: result.limit,
            total: result.total,
            totalPages: Math.ceil(result.total / result.limit),
          },
        });
      } catch (err) {
        console.error("[ws] seller:listings:get", err);
        socket.emit("seller:listings:error", { message: "Failed to fetch listings" });
      }
    }
  );

  // ── Single listing ────────────────────────────────────────────────────────────

  socket.on("seller:listing:get", async (listingId: string) => {
    if (!listingId || typeof listingId !== "string") {
      socket.emit("seller:listing:error", { message: "listingId is required" });
      return;
    }
    try {
      const result = await getSellerListing(userId, listingId);
      if ("error" in result) {
        socket.emit("seller:listing:error", { listingId, message: result.error });
        return;
      }
      socket.emit("seller:listing", result.data);
    } catch (err) {
      console.error("[ws] seller:listing:get", err);
      socket.emit("seller:listing:error", { message: "Failed to fetch listing" });
    }
  });

  // ── Create listing ────────────────────────────────────────────────────────────

  socket.on(
    "seller:listing:create",
    async (data: {
      purpose: string;
      type: string;
      listingType?: string;
      bhk?: number;
      area: number;
      rent?: number;
      price?: number;
      furnishing?: string;
      description: string;
      amenities?: string[];
      address: string;
      city: string;
      locality: string;
      lat: number;
      lng: number;
      reraId?: string;
    }) => {
      if (await wsListingLimit(userId)) {
        socket.emit("seller:listing:create:error", { message: "Too many listing creates — slow down" });
        return;
      }
      if (!data || typeof data !== "object") {
        socket.emit("seller:listing:create:error", { message: "Invalid payload" });
        return;
      }

      const required = ["purpose", "type", "area", "description", "address", "city", "locality", "lat", "lng"] as const;
      for (const field of required) {
        if (data[field] === undefined || data[field] === null || data[field] === "") {
          socket.emit("seller:listing:create:error", { message: `${field} is required` });
          return;
        }
      }

      if (!Object.values(ListingPurpose).includes(data.purpose as ListingPurpose)) {
        socket.emit("seller:listing:create:error", { message: "Invalid purpose" });
        return;
      }
      if (!Object.values(PropertyType).includes(data.type as PropertyType)) {
        socket.emit("seller:listing:create:error", { message: "Invalid type" });
        return;
      }
      if (data.purpose === ListingPurpose.RENT && !data.rent) {
        socket.emit("seller:listing:create:error", { message: "rent is required for RENT listings" });
        return;
      }
      if (data.purpose === ListingPurpose.SALE && !data.price) {
        socket.emit("seller:listing:create:error", { message: "price is required for SALE listings" });
        return;
      }

      try {
        const result = await createSellerListing(userId, {
          purpose: data.purpose as ListingPurpose,
          type: data.type as PropertyType,
          listingType: data.listingType as ListingType | undefined,
          bhk: data.bhk,
          area: data.area,
          rent: data.rent,
          price: data.price,
          furnishing: data.furnishing as FurnishingStatus | undefined,
          description: data.description,
          amenities: data.amenities ?? [],
          address: data.address,
          city: data.city,
          locality: data.locality,
          lat: data.lat,
          lng: data.lng,
          reraId: data.reraId,
        });

        socket.emit("seller:listing:created", result.data);
        socket.to(`user:${userId}`).emit("seller:listings:refresh", {
          reason: "new_listing",
          listingId: result.data.id,
        });
      } catch (err) {
        console.error("[ws] seller:listing:create", err);
        socket.emit("seller:listing:create:error", { message: "Failed to create listing" });
      }
    }
  );

  // ── Update listing ────────────────────────────────────────────────────────────

  socket.on(
    "seller:listing:update",
    async (payload: {
      listingId: string;
      data: {
        purpose?: string;
        type?: string;
        listingType?: string;
        bhk?: number;
        area?: number;
        rent?: number;
        price?: number;
        furnishing?: string;
        description?: string;
        amenities?: string[];
        address?: string;
        city?: string;
        locality?: string;
        lat?: number;
        lng?: number;
        status?: string;
        reraId?: string;
      };
    }) => {
      const { listingId, data } = payload ?? {};
      if (!listingId || typeof listingId !== "string") {
        socket.emit("seller:listing:update:error", { message: "listingId is required" });
        return;
      }
      if (!data || Object.keys(data).length === 0) {
        socket.emit("seller:listing:update:error", { message: "No fields provided to update" });
        return;
      }

      try {
        const result = await updateSellerListing(userId, listingId, {
          purpose: data.purpose as ListingPurpose | undefined,
          type: data.type as PropertyType | undefined,
          listingType: data.listingType as ListingType | undefined,
          bhk: data.bhk,
          area: data.area,
          rent: data.rent,
          price: data.price,
          furnishing: data.furnishing as FurnishingStatus | undefined,
          description: data.description,
          amenities: data.amenities,
          address: data.address,
          city: data.city,
          locality: data.locality,
          lat: data.lat,
          lng: data.lng,
          status: data.status as ListingStatus | undefined,
          reraId: data.reraId,
        });

        if ("error" in result) {
          socket.emit("seller:listing:update:error", { listingId, message: result.error });
          return;
        }

        socket.emit("seller:listing:updated", result.data);
        socket.to(`user:${userId}`).emit("seller:listing:updated", result.data);
      } catch (err) {
        console.error("[ws] seller:listing:update", err);
        socket.emit("seller:listing:update:error", { message: "Failed to update listing" });
      }
    }
  );

  // ── Delete listing ────────────────────────────────────────────────────────────

  socket.on("seller:listing:delete", async (listingId: string) => {
    if (!listingId || typeof listingId !== "string") {
      socket.emit("seller:listing:delete:error", { message: "listingId is required" });
      return;
    }
    try {
      const result = await deleteSellerListing(userId, listingId);
      if ("error" in result) {
        socket.emit("seller:listing:delete:error", { listingId, message: result.error });
        return;
      }
      socket.emit("seller:listing:deleted", { listingId });
      socket.to(`user:${userId}`).emit("seller:listing:deleted", { listingId });
    } catch (err) {
      console.error("[ws] seller:listing:delete", err);
      socket.emit("seller:listing:delete:error", { message: "Failed to delete listing" });
    }
  });

  // ── Leads list ────────────────────────────────────────────────────────────────

  socket.on(
    "seller:leads:get",
    async (query?: { page?: number; limit?: number; status?: string; score?: string }) => {
      try {
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(100, Math.max(1, query?.limit ?? 10));
        const status =
          query?.status && Object.values(LeadStatus).includes(query.status as LeadStatus)
            ? (query.status as LeadStatus)
            : undefined;
        const score =
          query?.score && Object.values(LeadScore).includes(query.score as LeadScore)
            ? (query.score as LeadScore)
            : undefined;

        const result = await getSellerLeads(userId, { page, limit, status, score });
        socket.emit("seller:leads", {
          data: result.leads,
          pagination: {
            page: result.page,
            limit: result.limit,
            total: result.total,
            totalPages: Math.ceil(result.total / result.limit),
          },
        });
      } catch (err) {
        console.error("[ws] seller:leads:get", err);
        socket.emit("seller:leads:error", { message: "Failed to fetch leads" });
      }
    }
  );

  // ── Single lead ───────────────────────────────────────────────────────────────

  socket.on("seller:lead:get", async (leadId: string) => {
    if (!leadId || typeof leadId !== "string") {
      socket.emit("seller:lead:error", { message: "leadId is required" });
      return;
    }
    try {
      const result = await getSellerLead(userId, leadId);
      if ("error" in result) {
        socket.emit("seller:lead:error", { leadId, message: result.error });
        return;
      }
      socket.emit("seller:lead", result.data);
    } catch (err) {
      console.error("[ws] seller:lead:get", err);
      socket.emit("seller:lead:error", { message: "Failed to fetch lead" });
    }
  });

  // ── Counter offer ─────────────────────────────────────────────────────────────

  socket.on(
    "seller:lead:counter-offer",
    async (payload: { leadId: string; price: number; message?: string }) => {
      const { leadId, price, message } = payload ?? {};
      if (!leadId || typeof leadId !== "string") {
        socket.emit("seller:lead:counter-offer:error", { message: "leadId is required" });
        return;
      }
      if (!price || typeof price !== "number" || price <= 0) {
        socket.emit("seller:lead:counter-offer:error", { message: "price must be a positive number" });
        return;
      }

      try {
        const result = await sendSellerCounterOffer(userId, leadId, price, message);
        if ("error" in result) {
          socket.emit("seller:lead:counter-offer:error", { leadId, message: result.error });
          return;
        }

        socket.emit("seller:lead:counter-offer:sent", { leadId, lead: result.data.lead });

        // Persist to DB + real-time emit + push notification
        await notifyCounterOffer(result.data.lead.buyerId, price, leadId, message);
      } catch (err) {
        console.error("[ws] seller:lead:counter-offer", err);
        socket.emit("seller:lead:counter-offer:error", { message: "Failed to send counter offer" });
      }
    }
  );

  // ── Analytics ─────────────────────────────────────────────────────────────────

  socket.on("seller:analytics:get", async () => {
    try {
      const data = await getSellerAnalytics(userId);
      socket.emit("seller:analytics", data);
    } catch (err) {
      console.error("[ws] seller:analytics:get", err);
      socket.emit("seller:analytics:error", { message: "Failed to fetch analytics" });
    }
  });

  socket.emit("seller:ready", { userId });
}

// ─── Company handlers ──────────────────────────────────────────────────────────
// Mirror of every REST endpoint under /api/company.
// Event naming: company:<resource>:<action>

function registerCompanyHandlers(socket: AuthSocket, userId: string) {
  socket.join(`company:${userId}`);

  // ── Profile ──────────────────────────────────────────────────────────────────

  socket.on("company:profile:get", async () => {
    try {
      const company = await prisma.company.findUnique({
        where: { userId },
        include: {
          user: { select: { id: true, name: true, email: true, phone: true } },
          _count: { select: { projects: true, agents: true } },
        },
      });
      if (!company) {
        socket.emit("company:profile:error", { message: "Company profile not found" });
        return;
      }
      socket.emit("company:profile", company);
    } catch (err) {
      console.error("[ws] company:profile:get", err);
      socket.emit("company:profile:error", { message: "Failed to fetch profile" });
    }
  });

  socket.on(
    "company:profile:update",
    async (data: { name?: string; reraId?: string; logo?: string }) => {
      if (!data || typeof data !== "object") {
        socket.emit("company:profile:update:error", { message: "Invalid payload" });
        return;
      }
      try {
        const company = await prisma.company.upsert({
          where: { userId },
          update: {
            ...(data.name !== undefined && { name: data.name }),
            ...(data.reraId !== undefined && { reraId: data.reraId }),
            ...(data.logo !== undefined && { logo: data.logo }),
          },
          create: { userId, name: data.name ?? "", reraId: data.reraId, logo: data.logo },
        });
        socket.emit("company:profile:updated", company);
        socket.to(`user:${userId}`).emit("company:profile:updated", company);
      } catch (err) {
        console.error("[ws] company:profile:update", err);
        socket.emit("company:profile:update:error", { message: "Failed to update profile" });
      }
    }
  );

  // ── Projects ──────────────────────────────────────────────────────────────────

  socket.on(
    "company:projects:get",
    async (query?: { page?: number; limit?: number }) => {
      try {
        const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
        if (!company) {
          socket.emit("company:projects:error", { message: "Company profile not found" });
          return;
        }
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(100, Math.max(1, query?.limit ?? 20));
        const [projects, total] = await Promise.all([
          prisma.project.findMany({
            where: { companyId: company.id },
            include: { _count: { select: { units: true } } },
            orderBy: { createdAt: "desc" },
            skip: (page - 1) * limit,
            take: limit,
          }),
          prisma.project.count({ where: { companyId: company.id } }),
        ]);
        socket.emit("company:projects", {
          data: projects,
          pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
        });
      } catch (err) {
        console.error("[ws] company:projects:get", err);
        socket.emit("company:projects:error", { message: "Failed to fetch projects" });
      }
    }
  );

  socket.on(
    "company:project:get",
    async (projectId: string) => {
      if (!projectId || typeof projectId !== "string") {
        socket.emit("company:project:error", { message: "projectId is required" });
        return;
      }
      try {
        const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
        if (!company) {
          socket.emit("company:project:error", { message: "Company profile not found" });
          return;
        }
        const project = await prisma.project.findFirst({
          where: { id: projectId, companyId: company.id },
          include: { units: { orderBy: { createdAt: "asc" } } },
        });
        if (!project) {
          socket.emit("company:project:error", { projectId, message: "Project not found" });
          return;
        }
        socket.emit("company:project", project);
      } catch (err) {
        console.error("[ws] company:project:get", err);
        socket.emit("company:project:error", { message: "Failed to fetch project" });
      }
    }
  );

  socket.on(
    "company:project:create",
    async (data: {
      name: string;
      description?: string;
      launchDate?: string;
      phase?: string;
      status?: string;
    }) => {
      if (!data?.name || typeof data.name !== "string" || data.name.trim().length < 2) {
        socket.emit("company:project:create:error", { message: "name must be at least 2 characters" });
        return;
      }
      try {
        const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
        if (!company) {
          socket.emit("company:project:create:error", { message: "Company profile not found" });
          return;
        }
        const project = await prisma.project.create({
          data: {
            companyId: company.id,
            name: data.name.trim(),
            description: data.description ?? null,
            launchDate: data.launchDate ? new Date(data.launchDate) : null,
            phase: data.phase ?? null,
            status: (data.status as ProjectStatus | undefined) ?? ProjectStatus.UPCOMING,
          },
          include: { _count: { select: { units: true } } },
        });
        socket.emit("company:project:created", project);
        socket.to(`company:${userId}`).emit("company:projects:refresh", { reason: "new_project", projectId: project.id });
      } catch (err) {
        console.error("[ws] company:project:create", err);
        socket.emit("company:project:create:error", { message: "Failed to create project" });
      }
    }
  );

  socket.on(
    "company:project:update",
    async (payload: {
      projectId: string;
      data: { name?: string; description?: string; launchDate?: string; phase?: string; status?: string };
    }) => {
      const { projectId, data } = payload ?? {};
      if (!projectId || typeof projectId !== "string") {
        socket.emit("company:project:update:error", { message: "projectId is required" });
        return;
      }
      try {
        const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
        if (!company) {
          socket.emit("company:project:update:error", { message: "Company profile not found" });
          return;
        }
        const existing = await prisma.project.findFirst({ where: { id: projectId, companyId: company.id }, select: { id: true } });
        if (!existing) {
          socket.emit("company:project:update:error", { projectId, message: "Project not found" });
          return;
        }
        const project = await prisma.project.update({
          where: { id: projectId },
          data: {
            ...(data?.name !== undefined && { name: data.name }),
            ...(data?.description !== undefined && { description: data.description }),
            ...(data?.launchDate !== undefined && { launchDate: data.launchDate ? new Date(data.launchDate) : null }),
            ...(data?.phase !== undefined && { phase: data.phase }),
            ...(data?.status !== undefined && { status: data.status as ProjectStatus }),
          },
          include: { _count: { select: { units: true } } },
        });
        socket.emit("company:project:updated", project);
        socket.to(`company:${userId}`).emit("company:project:updated", project);
      } catch (err) {
        console.error("[ws] company:project:update", err);
        socket.emit("company:project:update:error", { message: "Failed to update project" });
      }
    }
  );

  // ── Units ─────────────────────────────────────────────────────────────────────

  socket.on(
    "company:units:get",
    async (projectId: string) => {
      if (!projectId || typeof projectId !== "string") {
        socket.emit("company:units:error", { message: "projectId is required" });
        return;
      }
      try {
        const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
        if (!company) {
          socket.emit("company:units:error", { message: "Company profile not found" });
          return;
        }
        const project = await prisma.project.findFirst({ where: { id: projectId, companyId: company.id }, select: { id: true } });
        if (!project) {
          socket.emit("company:units:error", { projectId, message: "Project not found" });
          return;
        }
        const units = await prisma.unit.findMany({
          where: { projectId },
          select: { id: true, name: true, bhk: true, area: true, price: true, floor: true, status: true, createdAt: true },
          orderBy: { createdAt: "asc" },
        });
        socket.emit("company:units", { projectId, data: units });
      } catch (err) {
        console.error("[ws] company:units:get", err);
        socket.emit("company:units:error", { message: "Failed to fetch units" });
      }
    }
  );

  socket.on(
    "company:unit:create",
    async (payload: {
      projectId: string;
      data: { name: string; area: number; price: number; bhk?: number; floor?: number; status?: string };
    }) => {
      const { projectId, data } = payload ?? {};
      if (!projectId || typeof projectId !== "string") {
        socket.emit("company:unit:create:error", { message: "projectId is required" });
        return;
      }
      if (!data?.name || data.area == null || data.price == null) {
        socket.emit("company:unit:create:error", { message: "name, area, and price are required" });
        return;
      }
      try {
        const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
        if (!company) {
          socket.emit("company:unit:create:error", { message: "Company profile not found" });
          return;
        }
        const project = await prisma.project.findFirst({ where: { id: projectId, companyId: company.id }, select: { id: true } });
        if (!project) {
          socket.emit("company:unit:create:error", { projectId, message: "Project not found" });
          return;
        }
        const unit = await prisma.unit.create({
          data: {
            projectId,
            name: data.name,
            area: data.area,
            price: data.price,
            bhk: data.bhk ?? null,
            floor: data.floor ?? null,
            status: (data.status as ListingStatus | undefined) ?? ListingStatus.PENDING,
          },
          select: { id: true, name: true, bhk: true, area: true, price: true, floor: true, status: true, createdAt: true },
        });
        socket.emit("company:unit:created", { projectId, unit });
        socket.to(`company:${userId}`).emit("company:units:refresh", { reason: "new_unit", projectId, unitId: unit.id });
      } catch (err) {
        console.error("[ws] company:unit:create", err);
        socket.emit("company:unit:create:error", { message: "Failed to create unit" });
      }
    }
  );

  socket.on(
    "company:unit:update",
    async (payload: {
      projectId: string;
      unitId: string;
      data: { name?: string; bhk?: number; area?: number; price?: number; floor?: number; status?: string };
    }) => {
      const { projectId, unitId, data } = payload ?? {};
      if (!projectId || typeof projectId !== "string") {
        socket.emit("company:unit:update:error", { message: "projectId is required" });
        return;
      }
      if (!unitId || typeof unitId !== "string") {
        socket.emit("company:unit:update:error", { message: "unitId is required" });
        return;
      }
      try {
        const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
        if (!company) {
          socket.emit("company:unit:update:error", { message: "Company profile not found" });
          return;
        }
        const project = await prisma.project.findFirst({ where: { id: projectId, companyId: company.id }, select: { id: true } });
        if (!project) {
          socket.emit("company:unit:update:error", { projectId, message: "Project not found" });
          return;
        }
        const existing = await prisma.unit.findFirst({ where: { id: unitId, projectId }, select: { id: true } });
        if (!existing) {
          socket.emit("company:unit:update:error", { unitId, message: "Unit not found" });
          return;
        }
        const unit = await prisma.unit.update({
          where: { id: unitId },
          data: {
            ...(data?.name !== undefined && { name: data.name }),
            ...(data?.bhk !== undefined && { bhk: data.bhk }),
            ...(data?.area !== undefined && { area: data.area }),
            ...(data?.price !== undefined && { price: data.price }),
            ...(data?.floor !== undefined && { floor: data.floor }),
            ...(data?.status !== undefined && { status: data.status as ListingStatus }),
          },
          select: { id: true, name: true, bhk: true, area: true, price: true, floor: true, status: true, createdAt: true },
        });
        socket.emit("company:unit:updated", { projectId, unit });
        socket.to(`company:${userId}`).emit("company:unit:updated", { projectId, unit });
      } catch (err) {
        console.error("[ws] company:unit:update", err);
        socket.emit("company:unit:update:error", { message: "Failed to update unit" });
      }
    }
  );

  // ── Agents ────────────────────────────────────────────────────────────────────

  socket.on("company:agents:get", async () => {
    try {
      const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
      if (!company) {
        socket.emit("company:agents:error", { message: "Company profile not found" });
        return;
      }
      const agents = await prisma.agent.findMany({
        where: { companyId: company.id },
        select: { id: true, name: true, email: true, phone: true, isActive: true, createdAt: true },
        orderBy: { createdAt: "desc" },
      });
      socket.emit("company:agents", agents);
    } catch (err) {
      console.error("[ws] company:agents:get", err);
      socket.emit("company:agents:error", { message: "Failed to fetch agents" });
    }
  });

  socket.on(
    "company:agent:create",
    async (data: { name: string; email: string; phone: string }) => {
      if (!data?.name || !data?.email || !data?.phone) {
        socket.emit("company:agent:create:error", { message: "name, email, and phone are required" });
        return;
      }
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(data.email)) {
        socket.emit("company:agent:create:error", { message: "Invalid email address" });
        return;
      }
      try {
        const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
        if (!company) {
          socket.emit("company:agent:create:error", { message: "Company profile not found" });
          return;
        }
        const agent = await prisma.agent.create({
          data: { companyId: company.id, name: data.name, email: data.email, phone: data.phone },
          select: { id: true, name: true, email: true, phone: true, isActive: true, createdAt: true },
        });
        socket.emit("company:agent:created", agent);
        socket.to(`company:${userId}`).emit("company:agents:refresh", { reason: "new_agent", agentId: agent.id });
      } catch (err) {
        console.error("[ws] company:agent:create", err);
        socket.emit("company:agent:create:error", { message: "Failed to create agent" });
      }
    }
  );

  // ── Leads ─────────────────────────────────────────────────────────────────────

  socket.on(
    "company:leads:get",
    async (query?: { page?: number; limit?: number }) => {
      try {
        const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
        if (!company) {
          socket.emit("company:leads:error", { message: "Company profile not found" });
          return;
        }
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(100, Math.max(1, query?.limit ?? 20));
        const [leads, total] = await Promise.all([
          prisma.lead.findMany({
            where: { listing: { ownerId: userId } },
            include: {
              listing: { select: { id: true, address: true, city: true } },
              buyer: { select: { id: true, name: true, email: true, phone: true } },
              assignee: { select: { id: true, name: true, email: true } },
            },
            orderBy: { createdAt: "desc" },
            skip: (page - 1) * limit,
            take: limit,
          }),
          prisma.lead.count({ where: { listing: { ownerId: userId } } }),
        ]);
        socket.emit("company:leads", {
          data: leads,
          pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
        });
      } catch (err) {
        console.error("[ws] company:leads:get", err);
        socket.emit("company:leads:error", { message: "Failed to fetch leads" });
      }
    }
  );

  // ── Analytics ─────────────────────────────────────────────────────────────────

  socket.on("company:analytics:get", async () => {
    try {
      const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
      if (!company) {
        socket.emit("company:analytics:error", { message: "Company profile not found" });
        return;
      }
      const [projectStats, agentStats, unitStats] = await Promise.all([
        prisma.project.groupBy({
          by: ["status"],
          where: { companyId: company.id },
          _count: { _all: true },
        }),
        prisma.agent.groupBy({
          by: ["isActive"],
          where: { companyId: company.id },
          _count: { _all: true },
        }),
        prisma.unit.groupBy({
          by: ["status"],
          where: { project: { companyId: company.id } },
          _count: { _all: true },
        }),
      ]);

      const projectCounts = { total: 0, UPCOMING: 0, ONGOING: 0, COMPLETED: 0 } as Record<string, number>;
      for (const row of projectStats) {
        projectCounts[row.status] = row._count._all;
        projectCounts.total += row._count._all;
      }

      const agentCounts = { total: 0, active: 0, inactive: 0 };
      for (const row of agentStats) {
        if (row.isActive) agentCounts.active = row._count._all;
        else agentCounts.inactive = row._count._all;
        agentCounts.total += row._count._all;
      }

      const unitCounts = { total: 0, AVAILABLE: 0, SOLD: 0, BOOKED: 0 } as Record<string, number>;
      for (const row of unitStats) {
        unitCounts[row.status] = row._count._all;
        unitCounts.total += row._count._all;
      }

      socket.emit("company:analytics", {
        projects: projectCounts,
        agents: agentCounts,
        units: unitCounts,
      });
    } catch (err) {
      console.error("[ws] company:analytics:get", err);
      socket.emit("company:analytics:error", { message: "Failed to fetch analytics" });
    }
  });

  // ── Bulk import ───────────────────────────────────────────────────────────────

  socket.on(
    "company:bulk-import",
    async (units: Array<{
      projectName: string;
      unitName: string;
      area: number;
      price: number;
      bhk?: number;
      floor?: number;
      status?: string;
    }>) => {
      if (!Array.isArray(units) || units.length === 0) {
        socket.emit("company:bulk-import:error", { message: "units array is required" });
        return;
      }
      for (const u of units) {
        if (!u.projectName || !u.unitName || u.area == null || u.price == null) {
          socket.emit("company:bulk-import:error", { message: "Each unit requires projectName, unitName, area, and price" });
          return;
        }
      }
      try {
        const company = await prisma.company.findUnique({ where: { userId }, select: { id: true } });
        if (!company) {
          socket.emit("company:bulk-import:error", { message: "Company profile not found" });
          return;
        }

        const projectCache = new Map<string, string>();
        let importedCount = 0;
        const affectedProjects = new Set<string>();

        for (const u of units) {
          let projectId = projectCache.get(u.projectName);
          if (!projectId) {
            let project = await prisma.project.findFirst({ where: { companyId: company.id, name: u.projectName }, select: { id: true } });
            if (!project) {
              project = await prisma.project.create({ data: { companyId: company.id, name: u.projectName }, select: { id: true } });
            }
            projectId = project.id;
            projectCache.set(u.projectName, projectId);
          }
          await prisma.unit.create({
            data: {
              projectId,
              name: u.unitName,
              area: u.area,
              price: u.price,
              bhk: u.bhk ?? null,
              floor: u.floor ?? null,
              status: (u.status as ListingStatus | undefined) ?? ListingStatus.PENDING,
            },
          });
          importedCount++;
          affectedProjects.add(projectId);
        }

        socket.emit("company:bulk-import:done", {
          importedUnits: importedCount,
          affectedProjects: affectedProjects.size,
        });
        socket.to(`company:${userId}`).emit("company:projects:refresh", { reason: "bulk_import" });
      } catch (err) {
        console.error("[ws] company:bulk-import", err);
        socket.emit("company:bulk-import:error", { message: "Bulk import failed" });
      }
    }
  );

  socket.emit("company:ready", { userId });
}

// ─── Server-side emit helpers (called from REST routes) ───────────────────────

/** Push a real-time notification to a specific user's personal room. */
export function emitNotification(
  targetUserId: string,
  notification: Record<string, unknown>
): void {
  io?.to(`user:${targetUserId}`).emit("notification:new", notification);
}

/** Broadcast a chat message to everyone in a room (for REST-originated messages). */
export function emitChatMessage(
  roomId: string,
  message: Record<string, unknown>
): void {
  io?.to(`room:${roomId}`).emit("chat:message", message);
}

/** Push a user-profile update event to the user's own socket(s). */
export function emitProfileUpdate(
  targetUserId: string,
  profile: Record<string, unknown>
): void {
  io?.to(`user:${targetUserId}`).emit("user:profile:updated", profile);
}

/** Push a site-visit update to both the seeker and the listing owner. */
export function emitSiteVisitUpdate(
  seekerId: string,
  ownerId: string,
  visit: Record<string, unknown>
): void {
  io?.to(`user:${seekerId}`).emit("user:site-visit:updated", visit);
  io?.to(`user:${ownerId}`).emit("user:site-visit:updated", visit);
}

/** Push a listing update to all connected owner sessions. */
export function emitOwnerListingUpdate(
  ownerId: string,
  listing: Record<string, unknown>
): void {
  io?.to(`owner:${ownerId}`).emit("owner:listing:updated", listing);
}

/** Push a new lead/interest notification to the owner's room. */
export function emitOwnerNewLead(
  ownerId: string,
  lead: Record<string, unknown>
): void {
  io?.to(`owner:${ownerId}`).emit("owner:interests:new", lead);
  io?.to(`user:${ownerId}`).emit("notification:new", {
    type: "NEW_LEAD",
    message: "You have a new buyer interest on your listing.",
    lead,
  });
}

/** Push analytics refresh signal to owner — client should re-fetch. */
export function emitOwnerAnalyticsRefresh(ownerId: string): void {
  io?.to(`owner:${ownerId}`).emit("owner:analytics:refresh");
}

/** Push a live view-count update to the listing owner. */
export function emitListingViewCount(
  ownerId: string,
  listingId: string,
  viewCount: number
): void {
  io?.to(`user:${ownerId}`).emit("listing:view:count", { listingId, viewCount });
}

/** Push a listing update to all connected seller sessions. */
export function emitSellerListingUpdate(
  sellerId: string,
  listing: Record<string, unknown>
): void {
  io?.to(`seller:${sellerId}`).emit("seller:listing:updated", listing);
}

/** Push a new lead notification to the seller's room. */
export function emitSellerNewLead(
  sellerId: string,
  lead: Record<string, unknown>
): void {
  io?.to(`seller:${sellerId}`).emit("seller:leads:new", lead);
  io?.to(`user:${sellerId}`).emit("notification:new", {
    type: "NEW_LEAD",
    message: "You have a new buyer interest on your listing.",
    lead,
  });
}

/** Push analytics refresh signal to seller — client should re-fetch. */
export function emitSellerAnalyticsRefresh(sellerId: string): void {
  io?.to(`seller:${sellerId}`).emit("seller:analytics:refresh");
}

/** Push a counter-offer notification to a buyer. */
export function emitCounterOfferToBuyer(
  buyerId: string,
  payload: { leadId: string; counterPrice: number; message?: string }
): void {
  io?.to(`user:${buyerId}`).emit("notification:new", {
    type: "COUNTER_OFFER",
    title: "Counter Offer Received",
    body: payload.message || `Counter offer of ₹${payload.counterPrice.toLocaleString("en-IN")} received`,
    payload,
  });
}

/** Push a project update to all connected company sessions. */
export function emitCompanyProjectUpdate(
  companyUserId: string,
  project: Record<string, unknown>
): void {
  io?.to(`company:${companyUserId}`).emit("company:project:updated", project);
}

/** Push a unit update to all connected company sessions. */
export function emitCompanyUnitUpdate(
  companyUserId: string,
  projectId: string,
  unit: Record<string, unknown>
): void {
  io?.to(`company:${companyUserId}`).emit("company:unit:updated", { projectId, unit });
}

/** Push a new lead notification to the company's room. */
export function emitCompanyNewLead(
  companyUserId: string,
  lead: Record<string, unknown>
): void {
  io?.to(`company:${companyUserId}`).emit("company:leads:new", lead);
  io?.to(`user:${companyUserId}`).emit("notification:new", {
    type: "NEW_LEAD",
    message: "You have a new buyer interest on one of your listings.",
    lead,
  });
}

/** Push analytics refresh signal to company — client should re-fetch. */
export function emitCompanyAnalyticsRefresh(companyUserId: string): void {
  io?.to(`company:${companyUserId}`).emit("company:analytics:refresh");
}


// ─── Search handlers ───────────────────────────────────────────────────────────
// Event naming: search:<type>

function registerSearchHandlers(socket: AuthSocket) {
  // Full-text property search
  socket.on(
    "search:query",
    async (query: {
      q?: string;
      city?: string;
      purpose?: string;
      type?: string;
      minPrice?: number;
      maxPrice?: number;
      minArea?: number;
      maxArea?: number;
      bhk?: number;
      page?: number;
      limit?: number;
    }) => {
      try {
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(50, Math.max(1, query?.limit ?? 20));
        const skip = (page - 1) * limit;

        const where: Record<string, unknown> = { status: "ACTIVE" };
        if (query?.city) where.city = { contains: query.city, mode: "insensitive" };
        if (query?.purpose) where.purpose = query.purpose;
        if (query?.type) where.type = query.type;
        if (query?.bhk) where.bhk = query.bhk;
        if (query?.q) {
          where.OR = [
            { description: { contains: query.q, mode: "insensitive" } },
            { address: { contains: query.q, mode: "insensitive" } },
            { locality: { contains: query.q, mode: "insensitive" } },
            { city: { contains: query.q, mode: "insensitive" } },
          ];
        }
        if (query?.purpose === "SALE" && (query?.minPrice || query?.maxPrice)) {
          where.price = {
            ...(query.minPrice ? { gte: query.minPrice } : {}),
            ...(query.maxPrice ? { lte: query.maxPrice } : {}),
          };
        }
        if (query?.purpose === "RENT" && (query?.minPrice || query?.maxPrice)) {
          where.rent = {
            ...(query.minPrice ? { gte: query.minPrice } : {}),
            ...(query.maxPrice ? { lte: query.maxPrice } : {}),
          };
        }
        if (query?.minArea || query?.maxArea) {
          where.area = {
            ...(query.minArea ? { gte: query.minArea } : {}),
            ...(query.maxArea ? { lte: query.maxArea } : {}),
          };
        }

        const [listings, total] = await Promise.all([
          prisma.listing.findMany({
            where: where as never,
            orderBy: [{ isBoosted: "desc" }, { createdAt: "desc" }],
            skip,
            take: limit,
            select: {
              id: true, purpose: true, type: true, bhk: true, area: true,
              rent: true, price: true, furnishing: true, city: true,
              locality: true, address: true, lat: true, lng: true,
              status: true, isBoosted: true, viewCount: true, createdAt: true,
              media: { select: { filePath: true, type: true }, take: 1 },
            },
          }),
          prisma.listing.count({ where: where as never }),
        ]);

        socket.emit("search:results", {
          data: listings,
          pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
        });
      } catch (err) {
        console.error("[ws] search:query", err);
        socket.emit("search:error", { message: "Search failed" });
      }
    }
  );

  // Autocomplete suggestions
  socket.on("search:suggestions", async (q: string) => {
    if (!q || typeof q !== "string" || q.trim().length < 2) {
      socket.emit("search:suggestions:result", []);
      return;
    }
    try {
      const [cities, localities] = await Promise.all([
        prisma.listing.findMany({
          where: { city: { contains: q.trim(), mode: "insensitive" }, status: "ACTIVE" },
          select: { city: true },
          distinct: ["city"],
          take: 5,
        }),
        prisma.listing.findMany({
          where: { locality: { contains: q.trim(), mode: "insensitive" }, status: "ACTIVE" },
          select: { locality: true, city: true },
          distinct: ["locality"],
          take: 5,
        }),
      ]);

      const suggestions = [
        ...cities.map((r) => ({ type: "city", label: r.city, value: r.city })),
        ...localities.map((r) => ({ type: "locality", label: `${r.locality}, ${r.city}`, value: r.locality, city: r.city })),
      ];
      socket.emit("search:suggestions:result", suggestions);
    } catch (err) {
      console.error("[ws] search:suggestions", err);
      socket.emit("search:suggestions:result", []);
    }
  });

  // Map view listings
  socket.on(
    "search:map",
    async (bounds: { swLat: number; swLng: number; neLat: number; neLng: number; purpose?: string; type?: string }) => {
      const { swLat, swLng, neLat, neLng, purpose, type } = bounds ?? {};
      if (swLat == null || swLng == null || neLat == null || neLng == null) {
        socket.emit("search:map:error", { message: "swLat, swLng, neLat, neLng are required" });
        return;
      }
      try {
        const where: Record<string, unknown> = {
          status: "ACTIVE",
          lat: { gte: swLat, lte: neLat },
          lng: { gte: swLng, lte: neLng },
        };
        if (purpose) where.purpose = purpose;
        if (type) where.type = type;

        const listings = await prisma.listing.findMany({
          where: where as never,
          take: 200,
          select: {
            id: true, lat: true, lng: true, purpose: true, type: true,
            bhk: true, price: true, rent: true, city: true, locality: true,
            isBoosted: true,
          },
        });
        socket.emit("search:map:result", listings);
      } catch (err) {
        console.error("[ws] search:map", err);
        socket.emit("search:map:error", { message: "Failed to fetch map listings" });
      }
    }
  );
}

// ─── Listings handlers (public browse + CRUD) ──────────────────────────────────
// Event naming: listing:<resource>:<action>

function registerListingHandlers(socket: AuthSocket, userId: string) {
  // Public browse
  socket.on(
    "listing:browse",
    async (query?: {
      page?: number; limit?: number; city?: string; purpose?: string;
      type?: string; minPrice?: number; maxPrice?: number; status?: string;
    }) => {
      try {
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(50, Math.max(1, query?.limit ?? 20));
        const where: Record<string, unknown> = { status: query?.status ?? "ACTIVE" };
        if (query?.city) where.city = { contains: query.city, mode: "insensitive" };
        if (query?.purpose) where.purpose = query.purpose;
        if (query?.type) where.type = query.type;
        if (query?.purpose === "SALE" && (query?.minPrice || query?.maxPrice)) {
          where.price = {
            ...(query.minPrice ? { gte: query.minPrice } : {}),
            ...(query.maxPrice ? { lte: query.maxPrice } : {}),
          };
        }
        if (query?.purpose === "RENT" && (query?.minPrice || query?.maxPrice)) {
          where.rent = {
            ...(query.minPrice ? { gte: query.minPrice } : {}),
            ...(query.maxPrice ? { lte: query.maxPrice } : {}),
          };
        }

        const [listings, total] = await Promise.all([
          prisma.listing.findMany({
            where: where as never,
            orderBy: [{ isBoosted: "desc" }, { createdAt: "desc" }],
            skip: (page - 1) * limit,
            take: limit,
            include: { media: { take: 1 } },
          }),
          prisma.listing.count({ where: where as never }),
        ]);

        socket.emit("listing:browse:result", {
          data: listings,
          pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
        });
      } catch (err) {
        console.error("[ws] listing:browse", err);
        socket.emit("listing:browse:error", { message: "Failed to browse listings" });
      }
    }
  );

  // Get single listing (public)
  socket.on("listing:get", async (listingId: string) => {
    if (!listingId || typeof listingId !== "string") {
      socket.emit("listing:get:error", { message: "listingId is required" });
      return;
    }
    try {
      const listing = await prisma.listing.findUnique({
        where: { id: listingId },
        include: {
          media: true,
          owner: { select: { id: true, name: true, avatar: true } },
          _count: { select: { reviews: true } },
        },
      });
      if (!listing) {
        socket.emit("listing:get:error", { listingId, message: "Listing not found" });
        return;
      }
      const updated = await prisma.listing.update({
        where: { id: listingId },
        data: { viewCount: { increment: 1 } },
        select: { viewCount: true },
      });
      socket.emit("listing:detail", { ...listing, viewCount: updated.viewCount });
      emitListingViewCount(listing.ownerId, listingId, updated.viewCount);
    } catch (err) {
      console.error("[ws] listing:get", err);
      socket.emit("listing:get:error", { message: "Failed to fetch listing" });
    }
  });

  // Update listing status (active/sold/rented)
  socket.on(
    "listing:status:update",
    async (payload: { listingId: string; status: string }) => {
      const { listingId, status } = payload ?? {};
      if (!listingId || !status) {
        socket.emit("listing:status:update:error", { message: "listingId and status are required" });
        return;
      }
      const VALID_STATUSES = ["ACTIVE", "SOLD", "RENTED", "INACTIVE"];
      if (!VALID_STATUSES.includes(status.toUpperCase())) {
        socket.emit("listing:status:update:error", { message: `status must be one of: ${VALID_STATUSES.join(", ")}` });
        return;
      }
      try {
        const listing = await prisma.listing.findUnique({ where: { id: listingId }, select: { ownerId: true } });
        if (!listing) {
          socket.emit("listing:status:update:error", { listingId, message: "Listing not found" });
          return;
        }
        if (listing.ownerId !== userId) {
          socket.emit("listing:status:update:error", { listingId, message: "Forbidden" });
          return;
        }
        const normalised = status.toUpperCase();
        const updated = await prisma.listing.update({
          where: { id: listingId },
          data: { status: normalised as never },
          select: { id: true, status: true, updatedAt: true },
        });

        // Keep ElasticSearch in sync — only ACTIVE listings should be searchable.
        if (normalised === "ACTIVE") {
          updateListingInIndex(listingId, { status: "ACTIVE" }).catch(() => {});
        } else {
          deleteListingFromIndex(listingId).catch(() => {});
        }
        cacheDelPattern("search:*").catch(() => {});

        socket.emit("listing:status:updated", updated);
        socket.to(`user:${userId}`).emit("listing:status:updated", updated);
      } catch (err) {
        console.error("[ws] listing:status:update", err);
        socket.emit("listing:status:update:error", { message: "Failed to update listing status" });
      }
    }
  );

  // Delete listing media
  socket.on("listing:media:delete", async (mediaId: string) => {
    if (!mediaId || typeof mediaId !== "string") {
      socket.emit("listing:media:delete:error", { message: "mediaId is required" });
      return;
    }
    try {
      const media = await prisma.listingMedia.findUnique({
        where: { id: mediaId },
        include: { listing: { select: { ownerId: true } } },
      });
      if (!media) {
        socket.emit("listing:media:delete:error", { mediaId, message: "Media not found" });
        return;
      }
      if (media.listing.ownerId !== userId) {
        socket.emit("listing:media:delete:error", { mediaId, message: "Forbidden" });
        return;
      }
      await prisma.listingMedia.delete({ where: { id: mediaId } });
      socket.emit("listing:media:deleted", { mediaId, listingId: media.listingId });
    } catch (err) {
      console.error("[ws] listing:media:delete", err);
      socket.emit("listing:media:delete:error", { message: "Failed to delete media" });
    }
  });
}

// ─── Review handlers ───────────────────────────────────────────────────────────
// Event naming: review:<resource>:<action>

function registerReviewHandlers(socket: AuthSocket, userId: string) {
  // Post a review
  socket.on(
    "review:create",
    async (data: { listingId: string; rating: number; body: string }) => {
      const { listingId, rating, body } = data ?? {};
      if (!listingId || typeof listingId !== "string") {
        socket.emit("review:create:error", { message: "listingId is required" });
        return;
      }
      if (!rating || typeof rating !== "number" || rating < 1 || rating > 5) {
        socket.emit("review:create:error", { message: "rating must be an integer between 1 and 5" });
        return;
      }
      if (!body || typeof body !== "string" || body.trim().length < 10) {
        socket.emit("review:create:error", { message: "body must be at least 10 characters" });
        return;
      }
      try {
        const existing = await prisma.review.findFirst({ where: { listingId, reviewerId: userId } });
        if (existing) {
          socket.emit("review:create:error", { message: "You have already reviewed this listing" });
          return;
        }
        const listing = await prisma.listing.findUnique({ where: { id: listingId }, select: { ownerId: true } });
        if (!listing) {
          socket.emit("review:create:error", { message: "Listing not found" });
          return;
        }

        const review = await prisma.review.create({
          data: {
            listingId,
            reviewerId: userId,
            revieweeId: listing.ownerId,
            rating: Math.round(rating),
            body: body.trim(),
          },
          include: { reviewer: { select: { id: true, name: true, avatar: true } } },
        });

        socket.emit("review:created", review);
        notifyReviewSubmitted(listing.ownerId, rating, listingId, review.id).catch(
          (err) => console.error("[ws] review notify failed:", err),
        );
      } catch (err) {
        console.error("[ws] review:create", err);
        socket.emit("review:create:error", { message: "Failed to create review" });
      }
    }
  );

  // Get reviews for a listing
  socket.on("review:listing:get", async (listingId: string) => {
    if (!listingId || typeof listingId !== "string") {
      socket.emit("review:listing:error", { message: "listingId is required" });
      return;
    }
    try {
      const reviews = await prisma.review.findMany({
        where: { listingId },
        include: { reviewer: { select: { id: true, name: true, avatar: true } } },
        orderBy: { createdAt: "desc" },
      });
      const avg =
        reviews.length > 0
          ? reviews.reduce((sum, r) => sum + r.rating, 0) / reviews.length
          : null;

      socket.emit("review:listing", { listingId, reviews, averageRating: avg, total: reviews.length });
    } catch (err) {
      console.error("[ws] review:listing:get", err);
      socket.emit("review:listing:error", { message: "Failed to fetch reviews" });
    }
  });

  // Update a review
  socket.on(
    "review:update",
    async (payload: { reviewId: string; rating?: number; body?: string }) => {
      const { reviewId, rating, body } = payload ?? {};
      if (!reviewId || typeof reviewId !== "string") {
        socket.emit("review:update:error", { message: "reviewId is required" });
        return;
      }
      try {
        const review = await prisma.review.findUnique({ where: { id: reviewId }, select: { reviewerId: true } });
        if (!review) {
          socket.emit("review:update:error", { reviewId, message: "Review not found" });
          return;
        }
        if (review.reviewerId !== userId) {
          socket.emit("review:update:error", { reviewId, message: "Forbidden" });
          return;
        }
        if (rating !== undefined && (typeof rating !== "number" || rating < 1 || rating > 5)) {
          socket.emit("review:update:error", { message: "rating must be between 1 and 5" });
          return;
        }
        const updated = await prisma.review.update({
          where: { id: reviewId },
          data: {
            ...(rating !== undefined && { rating: Math.round(rating) }),
            ...(body !== undefined && { body: body.trim() }),
          },
          include: { reviewer: { select: { id: true, name: true, avatar: true } } },
        });
        socket.emit("review:updated", updated);
      } catch (err) {
        console.error("[ws] review:update", err);
        socket.emit("review:update:error", { message: "Failed to update review" });
      }
    }
  );

  // Delete a review
  socket.on("review:delete", async (reviewId: string) => {
    if (!reviewId || typeof reviewId !== "string") {
      socket.emit("review:delete:error", { message: "reviewId is required" });
      return;
    }
    try {
      const review = await prisma.review.findUnique({ where: { id: reviewId }, select: { reviewerId: true } });
      if (!review) {
        socket.emit("review:delete:error", { reviewId, message: "Review not found" });
        return;
      }
      if (review.reviewerId !== userId) {
        socket.emit("review:delete:error", { reviewId, message: "Forbidden" });
        return;
      }
      await prisma.review.delete({ where: { id: reviewId } });
      socket.emit("review:deleted", { reviewId });
    } catch (err) {
      console.error("[ws] review:delete", err);
      socket.emit("review:delete:error", { message: "Failed to delete review" });
    }
  });
}

// ─── Lead handlers ─────────────────────────────────────────────────────────────
// Event naming: lead:<resource>:<action>

function registerLeadHandlers(socket: AuthSocket, userId: string, userRole: string) {
  // Assign lead to agent (OWNER, COMPANY, ADMIN)
  socket.on(
    "lead:assign",
    async (payload: { leadId: string; agentId: string }) => {
      const { leadId, agentId } = payload ?? {};
      if (!leadId || !agentId) {
        socket.emit("lead:assign:error", { message: "leadId and agentId are required" });
        return;
      }
      const ALLOWED_ROLES = ["OWNER", "COMPANY", "ADMIN"];
      if (!ALLOWED_ROLES.includes(userRole)) {
        socket.emit("lead:assign:error", { message: "Forbidden: insufficient role" });
        return;
      }
      try {
        const lead = await prisma.lead.findUnique({ where: { id: leadId } });
        if (!lead) {
          socket.emit("lead:assign:error", { leadId, message: "Lead not found" });
          return;
        }
        const agent = await prisma.user.findUnique({
          where: { id: agentId },
          select: { id: true, role: true },
        });
        if (!agent || !["SELLER", "ADMIN"].includes(agent.role)) {
          socket.emit("lead:assign:error", { message: "Agent not found or invalid role" });
          return;
        }

        const updated = await prisma.lead.update({
          where: { id: leadId },
          data: { assignedTo: agentId },
        });

        socket.emit("lead:assigned", updated);
        io!.to(`user:${agentId}`).emit("notification:new", {
          type: "LEAD_ASSIGNED",
          title: "Lead Assigned",
          body: "A new lead has been assigned to you.",
          payload: { leadId },
        });
      } catch (err) {
        console.error("[ws] lead:assign", err);
        socket.emit("lead:assign:error", { message: "Failed to assign lead" });
      }
    }
  );

  // Update lead status
  socket.on(
    "lead:status:update",
    async (payload: { leadId: string; status: string }) => {
      const { leadId, status } = payload ?? {};
      if (!leadId || !status) {
        socket.emit("lead:status:update:error", { message: "leadId and status are required" });
        return;
      }
      const VALID_STATUSES = ["NEW", "CONTACTED", "NEGOTIATING", "CLOSED", "REJECTED"];
      if (!VALID_STATUSES.includes(status.toUpperCase())) {
        socket.emit("lead:status:update:error", {
          message: `status must be one of: ${VALID_STATUSES.join(", ")}`,
        });
        return;
      }
      try {
        const lead = await prisma.lead.findUnique({
          where: { id: leadId },
          select: { assignedTo: true, listing: { select: { ownerId: true } } },
        });
        if (!lead) {
          socket.emit("lead:status:update:error", { leadId, message: "Lead not found" });
          return;
        }

        const canUpdate =
          userRole === "ADMIN" ||
          lead.assignedTo === userId ||
          lead.listing?.ownerId === userId;

        if (!canUpdate) {
          socket.emit("lead:status:update:error", { leadId, message: "Forbidden" });
          return;
        }

        const updated = await prisma.lead.update({
          where: { id: leadId },
          data: { status: status.toUpperCase() as never },
        });

        socket.emit("lead:status:updated", updated);
      } catch (err) {
        console.error("[ws] lead:status:update", err);
        socket.emit("lead:status:update:error", { message: "Failed to update lead status" });
      }
    }
  );
}

// ─── Contact handlers ──────────────────────────────────────────────────────────
// Event naming: contact:<resource>:<action>

function registerContactHandlers(socket: AuthSocket, userId: string) {
  // Reveal owner contact for a listing
  socket.on("contact:reveal", async (listingId: string) => {
    if (!listingId || typeof listingId !== "string") {
      socket.emit("contact:reveal:error", { message: "listingId is required" });
      return;
    }
    try {
      const listing = await prisma.listing.findUnique({
        where: { id: listingId },
        include: { owner: { select: { id: true, name: true, phone: true, email: true } } },
      });
      if (!listing) {
        socket.emit("contact:reveal:error", { listingId, message: "Listing not found" });
        return;
      }

      await prisma.contactEvent.create({
        data: { seekerId: userId, listingId, type: "REVEAL" },
      });

      socket.emit("contact:revealed", {
        listingId,
        owner: listing.owner,
      });
    } catch (err) {
      console.error("[ws] contact:reveal", err);
      socket.emit("contact:reveal:error", { message: "Failed to reveal contact" });
    }
  });

  // Send a contact / enquiry request
  socket.on(
    "contact:request",
    async (data: { listingId: string; message?: string }) => {
      if (await wsLeadLimit(userId)) {
        socket.emit("contact:request:error", { message: "Too many requests — slow down" });
        return;
      }
      const { listingId, message } = data ?? {};
      if (!listingId || typeof listingId !== "string") {
        socket.emit("contact:request:error", { message: "listingId is required" });
        return;
      }
      try {
        const listing = await prisma.listing.findUnique({
          where: { id: listingId },
          select: { id: true, ownerId: true, city: true, locality: true, type: true },
        });
        if (!listing) {
          socket.emit("contact:request:error", { message: "Listing not found" });
          return;
        }

        const lead = await prisma.lead.create({
          data: {
            listingId,
            buyerId: userId,
            status: "NEW" as never,
          },
        });

        socket.emit("contact:request:sent", { leadId: lead.id, listingId });

        io!.to(`user:${listing.ownerId}`).emit("notification:new", {
          type: "NEW_ENQUIRY",
          title: "New Enquiry",
          body: `Someone has sent an enquiry on your ${listing.type} in ${listing.locality}, ${listing.city}.`,
          payload: { leadId: lead.id, listingId },
        });
      } catch (err) {
        console.error("[ws] contact:request", err);
        socket.emit("contact:request:error", { message: "Failed to send contact request" });
      }
    }
  );

  // Get contact / enquiry history
  socket.on("contact:history:get", async () => {
    try {
      const [reveals, leads] = await Promise.all([
        prisma.contactEvent.findMany({
          where: { seekerId: userId, type: "REVEAL" },
          include: {
            listing: { select: { id: true, type: true, city: true, locality: true } },
          },
          orderBy: { revealedAt: "desc" },
          take: 50,
        }),
        prisma.lead.findMany({
          where: { buyerId: userId },
          include: {
            listing: { select: { id: true, type: true, city: true, locality: true } },
          },
          orderBy: { createdAt: "desc" },
          take: 50,
        }),
      ]);
      socket.emit("contact:history", { reveals, enquiries: leads });
    } catch (err) {
      console.error("[ws] contact:history:get", err);
      socket.emit("contact:history:error", { message: "Failed to fetch contact history" });
    }
  });
}

// ─── Admin handlers ────────────────────────────────────────────────────────────
// Event naming: admin:<resource>:<action>
// All handlers require ADMIN role (enforced in connection handler).

function registerAdminHandlers(socket: AuthSocket, userId: string) {
  socket.join("admin");
  socket.emit("admin:ready", { userId });

  // List all users
  socket.on(
    "admin:users:get",
    async (query?: { page?: number; limit?: number; role?: string; search?: string }) => {
      try {
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(100, Math.max(1, query?.limit ?? 20));
        const where: Record<string, unknown> = {};
        if (query?.role) where.role = query.role.toUpperCase();
        if (query?.search) {
          where.OR = [
            { name: { contains: query.search, mode: "insensitive" } },
            { email: { contains: query.search, mode: "insensitive" } },
          ];
        }

        const [users, total] = await Promise.all([
          prisma.user.findMany({
            where: where as never,
            select: {
              id: true, name: true, email: true, phone: true, role: true,
              plan: true, isVerified: true, isActive: true,
              avatar: true, createdAt: true,
            },
            orderBy: { createdAt: "desc" },
            skip: (page - 1) * limit,
            take: limit,
          }),
          prisma.user.count({ where: where as never }),
        ]);

        socket.emit("admin:users", {
          data: users,
          pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
        });
      } catch (err) {
        console.error("[ws] admin:users:get", err);
        socket.emit("admin:users:error", { message: "Failed to fetch users" });
      }
    }
  );

  // Get single user
  socket.on("admin:user:get", async (targetUserId: string) => {
    if (!targetUserId || typeof targetUserId !== "string") {
      socket.emit("admin:user:error", { message: "userId is required" });
      return;
    }
    try {
      const user = await prisma.user.findUnique({
        where: { id: targetUserId },
        include: {
          _count: { select: { listings: true } },
        },
      });
      if (!user) {
        socket.emit("admin:user:error", { targetUserId, message: "User not found" });
        return;
      }
      socket.emit("admin:user", user);
    } catch (err) {
      console.error("[ws] admin:user:get", err);
      socket.emit("admin:user:error", { message: "Failed to fetch user" });
    }
  });

  // Update user
  socket.on(
    "admin:user:update",
    async (payload: {
      targetUserId: string;
      data: { name?: string; role?: string; plan?: string };
    }) => {
      const { targetUserId, data } = payload ?? {};
      if (!targetUserId) {
        socket.emit("admin:user:update:error", { message: "targetUserId is required" });
        return;
      }
      try {
        const updated = await prisma.user.update({
          where: { id: targetUserId },
          data: {
            ...(data?.name !== undefined && { name: data.name }),
            ...(data?.role !== undefined && { role: data.role as never }),
          },
          select: {
            id: true, name: true, email: true, role: true, isActive: true,
          },
        });
        socket.emit("admin:user:updated", updated);
        io!.to("admin").emit("admin:users:refresh", { reason: "user_updated", userId: targetUserId });
      } catch (err) {
        console.error("[ws] admin:user:update", err);
        socket.emit("admin:user:update:error", { message: "Failed to update user" });
      }
    }
  );

  // Activate / deactivate user
  socket.on(
    "admin:user:status",
    async (payload: { targetUserId: string; active: boolean }) => {
      const { targetUserId, active } = payload ?? {};
      if (!targetUserId) {
        socket.emit("admin:user:status:error", { message: "targetUserId is required" });
        return;
      }
      try {
        const updated = await prisma.user.update({
          where: { id: targetUserId },
          data: { isActive: Boolean(active) },
          select: { id: true, isActive: true },
        });
        socket.emit("admin:user:status:updated", updated);
        io!.to(`user:${targetUserId}`).emit("notification:new", {
          type: "ACCOUNT_STATUS_CHANGED",
          title: active ? "Account Activated" : "Account Deactivated",
          body: active ? "Your account has been activated." : "Your account has been deactivated.",
        });
        io!.to("admin").emit("admin:users:refresh", { reason: "user_status_changed", userId: targetUserId });
      } catch (err) {
        console.error("[ws] admin:user:status", err);
        socket.emit("admin:user:status:error", { message: "Failed to update user status" });
      }
    }
  );

  // Feature flags
  socket.on("admin:feature-flags:get", async () => {
    try {
      const flags = await prisma.featureFlag.findMany({ orderBy: { key: "asc" } });
      socket.emit("admin:feature-flags", flags);
    } catch (err) {
      console.error("[ws] admin:feature-flags:get", err);
      socket.emit("admin:feature-flags:error", { message: "Failed to fetch feature flags" });
    }
  });

  socket.on("admin:feature-flag:get", async (key: string) => {
    if (!key || typeof key !== "string") {
      socket.emit("admin:feature-flag:error", { message: "key is required" });
      return;
    }
    try {
      const flag = await prisma.featureFlag.findUnique({ where: { key } });
      if (!flag) {
        socket.emit("admin:feature-flag:error", { key, message: "Feature flag not found" });
        return;
      }
      socket.emit("admin:feature-flag", flag);
    } catch (err) {
      console.error("[ws] admin:feature-flag:get", err);
      socket.emit("admin:feature-flag:error", { message: "Failed to fetch feature flag" });
    }
  });

  socket.on(
    "admin:feature-flag:update",
    async (payload: { key: string; enabled?: boolean; value?: unknown }) => {
      const { key, enabled, value } = payload ?? {};
      if (!key) {
        socket.emit("admin:feature-flag:update:error", { message: "key is required" });
        return;
      }
      try {
        const flag = await prisma.featureFlag.upsert({
          where: { key },
          update: {
            ...(enabled !== undefined && { enabled }),
            ...(value !== undefined && { value: value as never }),
            updatedBy: userId,
          },
          create: { key, enabled: enabled ?? false, value: (value ?? null) as never, updatedBy: userId },
        });
        socket.emit("admin:feature-flag:updated", flag);
        io!.to("admin").emit("admin:feature-flags:refresh", { reason: "flag_updated", key });
      } catch (err) {
        console.error("[ws] admin:feature-flag:update", err);
        socket.emit("admin:feature-flag:update:error", { message: "Failed to update feature flag" });
      }
    }
  );

  // Moderation queue
  socket.on(
    "admin:moderation:get",
    async (query?: { page?: number; limit?: number }) => {
      try {
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(100, Math.max(1, query?.limit ?? 20));
        const [items, total] = await Promise.all([
          prisma.moderationQueue.findMany({
            where: { status: "PENDING" },
            include: {
              reviewer: { select: { id: true, name: true, email: true } },
            },
            orderBy: { createdAt: "desc" },
            skip: (page - 1) * limit,
            take: limit,
          }),
          prisma.moderationQueue.count({ where: { status: "PENDING" } }),
        ]);
        socket.emit("admin:moderation", {
          data: items,
          pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
        });
      } catch (err) {
        console.error("[ws] admin:moderation:get", err);
        socket.emit("admin:moderation:error", { message: "Failed to fetch moderation queue" });
      }
    }
  );

  // Platform reports (all moderation items)
  socket.on(
    "admin:reports:get",
    async (query?: { page?: number; limit?: number; status?: string }) => {
      try {
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(100, Math.max(1, query?.limit ?? 20));
        const where = query?.status ? { status: query.status as never } : {};
        const [items, total] = await Promise.all([
          prisma.moderationQueue.findMany({
            where,
            include: {
              reviewer: { select: { id: true, name: true } },
            },
            orderBy: { createdAt: "desc" },
            skip: (page - 1) * limit,
            take: limit,
          }),
          prisma.moderationQueue.count({ where }),
        ]);
        socket.emit("admin:reports", {
          data: items,
          pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
        });
      } catch (err) {
        console.error("[ws] admin:reports:get", err);
        socket.emit("admin:reports:error", { message: "Failed to fetch reports" });
      }
    }
  );

  // Resolve a report
  socket.on(
    "admin:report:resolve",
    async (payload: { reportId: string; resolution?: string }) => {
      const { reportId, resolution } = payload ?? {};
      if (!reportId) {
        socket.emit("admin:report:resolve:error", { message: "reportId is required" });
        return;
      }
      try {
        const item = await prisma.moderationQueue.update({
          where: { id: reportId },
          data: { status: "RESOLVED" as never, note: resolution ?? null, reviewerId: userId },
        });
        socket.emit("admin:report:resolved", item);
        io!.to("admin").emit("admin:moderation:refresh", { reason: "report_resolved", reportId });
      } catch (err) {
        console.error("[ws] admin:report:resolve", err);
        socket.emit("admin:report:resolve:error", { message: "Failed to resolve report" });
      }
    }
  );

  // Platform stats
  socket.on("admin:stats:get", async () => {
    try {
      const [totalUsers, totalListings, listingsByStatus, usersByRole] = await Promise.all([
        prisma.user.count(),
        prisma.listing.count(),
        prisma.listing.groupBy({ by: ["status"], _count: { id: true } }),
        prisma.user.groupBy({ by: ["role"], _count: { id: true } }),
      ]);

      socket.emit("admin:stats", {
        totals: { users: totalUsers, listings: totalListings },
        listingsByStatus: Object.fromEntries(listingsByStatus.map((r) => [r.status, r._count.id])),
        usersByRole: Object.fromEntries(usersByRole.map((r) => [r.role, r._count.id])),
      });
    } catch (err) {
      console.error("[ws] admin:stats:get", err);
      socket.emit("admin:stats:error", { message: "Failed to fetch stats" });
    }
  });

  // Audit logs
  socket.on(
    "admin:audit-logs:get",
    async (query?: { page?: number; limit?: number; userId?: string; action?: string }) => {
      try {
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(100, Math.max(1, query?.limit ?? 20));
        const where: Record<string, unknown> = {};
        if (query?.userId) where.userId = query.userId;
        if (query?.action) where.action = { contains: query.action, mode: "insensitive" };

        const [logs, total] = await Promise.all([
          prisma.auditLog.findMany({
            where: where as never,
            include: { user: { select: { id: true, name: true, role: true } } },
            orderBy: { ts: "desc" },
            skip: (page - 1) * limit,
            take: limit,
          }),
          prisma.auditLog.count({ where: where as never }),
        ]);
        socket.emit("admin:audit-logs", {
          data: logs,
          pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
        });
      } catch (err) {
        console.error("[ws] admin:audit-logs:get", err);
        socket.emit("admin:audit-logs:error", { message: "Failed to fetch audit logs" });
      }
    }
  );

  // Admin dashboard
  socket.on("admin:dashboard:get", async () => {
    try {
      const now = new Date();
      const thirtyDaysAgo = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);

      const [
        totalUsers, newUsersThisMonth, totalListings, pendingListings,
        activeListings, pendingModeration, recentActivity,
      ] = await Promise.all([
        prisma.user.count(),
        prisma.user.count({ where: { createdAt: { gte: thirtyDaysAgo } } }),
        prisma.listing.count(),
        prisma.listing.count({ where: { status: "PENDING" } }),
        prisma.listing.count({ where: { status: "ACTIVE" } }),
        prisma.moderationQueue.count({ where: { status: "PENDING" } }),
        prisma.auditLog.findMany({ orderBy: { ts: "desc" }, take: 10 }),
      ]);

      socket.emit("admin:dashboard", {
        users: { total: totalUsers, newThisMonth: newUsersThisMonth },
        listings: { total: totalListings, pending: pendingListings, active: activeListings },
        moderation: { pendingReports: pendingModeration },
        recentActivity,
      });
    } catch (err) {
      console.error("[ws] admin:dashboard:get", err);
      socket.emit("admin:dashboard:error", { message: "Failed to fetch dashboard" });
    }
  });

  // Admin listings
  socket.on(
    "admin:listings:get",
    async (query?: { page?: number; limit?: number; status?: string; city?: string }) => {
      try {
        const page = Math.max(1, query?.page ?? 1);
        const limit = Math.min(100, Math.max(1, query?.limit ?? 20));
        const where: Record<string, unknown> = {};
        if (query?.status) where.status = query.status;
        if (query?.city) where.city = query.city;

        const [listings, total] = await Promise.all([
          prisma.listing.findMany({
            where: where as never,
            include: {
              owner: { select: { id: true, name: true, email: true } },
              media: { take: 1 },
            },
            orderBy: { createdAt: "desc" },
            skip: (page - 1) * limit,
            take: limit,
          }),
          prisma.listing.count({ where: where as never }),
        ]);
        socket.emit("admin:listings", {
          data: listings,
          pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
        });
      } catch (err) {
        console.error("[ws] admin:listings:get", err);
        socket.emit("admin:listings:error", { message: "Failed to fetch listings" });
      }
    }
  );

  // Approve listing
  socket.on("admin:listing:approve", async (listingId: string) => {
    if (!listingId || typeof listingId !== "string") {
      socket.emit("admin:listing:approve:error", { message: "listingId is required" });
      return;
    }
    try {
      const listing = await prisma.listing.update({
        where: { id: listingId },
        data: { status: "ACTIVE" as never },
        select: { id: true, status: true, ownerId: true, address: true },
      });
      socket.emit("admin:listing:approved", listing);
      await notifyListingApproved(listing.ownerId, listing.address);
      io!.to("admin").emit("admin:listings:refresh", { reason: "listing_approved", listingId });
    } catch (err) {
      console.error("[ws] admin:listing:approve", err);
      socket.emit("admin:listing:approve:error", { message: "Failed to approve listing" });
    }
  });

  // Reject listing
  socket.on(
    "admin:listing:reject",
    async (payload: { listingId: string; reason?: string }) => {
      const { listingId, reason } = payload ?? {};
      if (!listingId) {
        socket.emit("admin:listing:reject:error", { message: "listingId is required" });
        return;
      }
      try {
        const listing = await prisma.listing.update({
          where: { id: listingId },
          data: { status: "INACTIVE" as never },
          select: { id: true, status: true, ownerId: true, address: true },
        });
        socket.emit("admin:listing:rejected", listing);
        await notifyListingRejected(listing.ownerId, listing.address, reason);
        io!.to("admin").emit("admin:listings:refresh", { reason: "listing_rejected", listingId });
      } catch (err) {
        console.error("[ws] admin:listing:reject", err);
        socket.emit("admin:listing:reject:error", { message: "Failed to reject listing" });
      }
    }
  );
}

// ─── Internal cron handlers ────────────────────────────────────────────────────
// Event naming: internal:cron:<job>
// These are only wired up for ADMIN sockets and are meant for manual triggers.

function registerInternalHandlers(socket: AuthSocket) {
  // Expire inactive listings
  socket.on("internal:cron:expire-listings", async () => {
    try {
      const staleCount = await prisma.listing.updateMany({
        where: {
          status: "ACTIVE",
          updatedAt: { lt: new Date(Date.now() - 90 * 24 * 60 * 60 * 1000) },
        },
        data: { status: "INACTIVE" as never },
      });

      socket.emit("internal:cron:expire-listings:done", {
        listingsDeactivated: staleCount.count,
        ranAt: new Date().toISOString(),
      });
    } catch (err) {
      console.error("[ws] internal:cron:expire-listings", err);
      socket.emit("internal:cron:expire-listings:error", { message: "Cron job failed" });
    }
  });

  // Send reminders (site visit reminders)
  socket.on("internal:cron:send-reminders", async () => {
    try {
      const tomorrow = new Date(Date.now() + 24 * 60 * 60 * 1000);
      const dayAfter = new Date(Date.now() + 48 * 60 * 60 * 1000);

      const upcomingVisits = await prisma.siteVisit.findMany({
        where: {
          status: "SCHEDULED",
          scheduledAt: { gte: tomorrow, lte: dayAfter },
        },
        include: {
          listing: { select: { ownerId: true, address: true, city: true } },
        },
      });

      for (const visit of upcomingVisits) {
        const listing = (visit as typeof visit & { listing: { ownerId: string; address: string; city: string } }).listing;
        io!.to(`user:${visit.seekerId}`).emit("notification:new", {
          type: "SITE_VISIT_REMINDER",
          title: "Site Visit Tomorrow",
          body: `Reminder: You have a site visit scheduled tomorrow at ${listing.address}, ${listing.city}.`,
          payload: { visitId: visit.id },
        });
        io!.to(`user:${listing.ownerId}`).emit("notification:new", {
          type: "SITE_VISIT_REMINDER",
          title: "Site Visit Tomorrow",
          body: `A site visit is scheduled for tomorrow at your property.`,
          payload: { visitId: visit.id },
        });
      }

      socket.emit("internal:cron:send-reminders:done", {
        remindersSent: upcomingVisits.length,
        ranAt: new Date().toISOString(),
      });
    } catch (err) {
      console.error("[ws] internal:cron:send-reminders", err);
      socket.emit("internal:cron:send-reminders:error", { message: "Cron job failed" });
    }
  });

  // Generate platform reports
  socket.on("internal:cron:generate-reports", async () => {
    try {
      const now = new Date();
      const thirtyDaysAgo = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);

      const [
        newUsers, newListings, topCities, popularTypes,
      ] = await Promise.all([
        prisma.user.count({ where: { createdAt: { gte: thirtyDaysAgo } } }),
        prisma.listing.count({ where: { createdAt: { gte: thirtyDaysAgo } } }),
        prisma.listing.groupBy({
          by: ["city"],
          where: { status: "ACTIVE" },
          _count: { id: true },
          orderBy: { _count: { id: "desc" } },
          take: 5,
        }),
        prisma.listing.groupBy({
          by: ["type"],
          where: { status: "ACTIVE" },
          _count: { id: true },
          orderBy: { _count: { id: "desc" } },
        }),
      ]);

      const report = {
        period: { from: thirtyDaysAgo.toISOString(), to: now.toISOString() },
        newUsers,
        newListings,
        topCities: topCities.map((r) => ({ city: r.city, count: r._count.id })),
        popularTypes: popularTypes.map((r) => ({ type: r.type, count: r._count.id })),
        generatedAt: now.toISOString(),
      };

      socket.emit("internal:cron:generate-reports:done", report);
      io!.to("admin").emit("admin:reports:new", report);
    } catch (err) {
      console.error("[ws] internal:cron:generate-reports", err);
      socket.emit("internal:cron:generate-reports:error", { message: "Cron job failed" });
    }
  });
}

// ─── Server-side emit helpers (new modules) ────────────────────────────────────

/** Broadcast an admin notification to all connected admin sockets. */
export function emitAdminBroadcast(
  event: string,
  payload: Record<string, unknown>
): void {
  io?.to("admin").emit(event, payload);
}

/** Push a listing status change to all subscribers (used from REST routes). */
export function emitListingStatusChange(
  ownerId: string,
  payload: { listingId: string; status: string }
): void {
  io?.to(`user:${ownerId}`).emit("listing:status:updated", payload);
}

/** Push a new review notification to listing owner. */
export function emitNewReview(
  ownerId: string,
  review: Record<string, unknown>
): void {
  io?.to(`user:${ownerId}`).emit("review:new", review);
}

/** Push a lead assignment notification to agent. */
export function emitLeadAssigned(
  agentId: string,
  lead: Record<string, unknown>
): void {
  io?.to(`user:${agentId}`).emit("lead:assigned", lead);
  io?.to(`user:${agentId}`).emit("notification:new", {
    type: "LEAD_ASSIGNED",
    title: "Lead Assigned",
    body: "A new lead has been assigned to you.",
    lead,
  });
}

