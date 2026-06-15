import { prisma } from "@/lib/prisma";
import { admin } from "@/lib/firebase";
import { sendMail, baseHtml } from "@/lib/mailer";
import { emitNotification } from "@/lib/socket";
import { NotificationChannel, NotificationType } from "@prisma/client";

// ─── Types ────────────────────────────────────────────────────────────────────

export interface SendNotificationInput {
  userId: string;
  type: NotificationType;
  title: string;
  body: string;
  payload?: Record<string, unknown>;
  channels?: NotificationChannel[];
}

// ─── Core dispatcher ─────────────────────────────────────────────────────────

export async function sendNotification(input: SendNotificationInput): Promise<void> {
  const {
    userId,
    type,
    title,
    body,
    payload,
    channels = ["IN_APP"],
  } = input;

  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: { email: true, phone: true, name: true },
  });

  // Save in-app notification and emit via socket for real-time delivery
  if (channels.includes("IN_APP")) {
    const saved = await prisma.notification.create({
      data: { userId, type, channel: "IN_APP", title, body, payload: (payload ?? {}) as any },
    });
    emitNotification(userId, {
      id: saved.id,
      userId: saved.userId,
      type: saved.type,
      channel: saved.channel,
      title: saved.title,
      body: saved.body,
      payload: saved.payload,
      readAt: saved.readAt,
      createdAt: saved.createdAt,
    });
  }

  // Email
  if (channels.includes("EMAIL") && user?.email) {
    sendEmailNotification(user.email, title, body).catch(() => {});
  }

  // SMS via Twilio
  if (channels.includes("SMS") && user?.phone) {
    sendSmsNotification(user.phone, `${title}: ${body}`).catch(() => {});
  }

  // Firebase push
  if (channels.includes("PUSH")) {
    sendPushNotification(userId, title, body, payload).catch(() => {});
  }

  // WhatsApp
  if (channels.includes("WHATSAPP") && user?.phone) {
    sendWhatsAppNotification(user.phone, `${title}\n\n${body}`).catch(() => {});
  }
}

// ─── Email ────────────────────────────────────────────────────────────────────

async function sendEmailNotification(to: string, subject: string, body: string): Promise<void> {
  const bodyHtml = body
    .split("\n")
    .map((line) => `<p>${line}</p>`)
    .join("");
  await sendMail({ to, subject, html: baseHtml(subject, bodyHtml) });
}

// ─── SMS (Twilio) ─────────────────────────────────────────────────────────────

export async function sendSmsNotification(phone: string, message: string): Promise<void> {
  const sid = process.env.TWILIO_ACCOUNT_SID;
  const token = process.env.TWILIO_AUTH_TOKEN;
  const from = process.env.TWILIO_PHONE_NUMBER;

  if (!sid || !token || !from) {
    console.log(`[SMS dev] to ${phone}: ${message}`);
    return;
  }

  const url = `https://api.twilio.com/2010-04-01/Accounts/${sid}/Messages.json`;
  const body = new URLSearchParams({ From: from, To: phone, Body: message });

  const res = await fetch(url, {
    method: "POST",
    headers: {
      Authorization: `Basic ${Buffer.from(`${sid}:${token}`).toString("base64")}`,
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body,
  });

  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(`Twilio SMS error: ${JSON.stringify(err)}`);
  }
}

// ─── Firebase FCM push ────────────────────────────────────────────────────────

export async function sendPushNotification(
  userId: string,
  title: string,
  body: string,
  data?: Record<string, unknown>,
): Promise<void> {
  const tokens = await prisma.fcmToken.findMany({
    where: { userId },
    select: { token: true },
  });

  if (tokens.length === 0) return;

  const stringData = data
    ? Object.fromEntries(Object.entries(data).map(([k, v]) => [k, String(v)]))
    : {};

  const tokenList = tokens.map((t) => t.token);

  try {
    const response = await admin.messaging().sendEachForMulticast({
      tokens: tokenList,
      notification: { title, body },
      data: stringData,
      android: { priority: "high" },
      apns: { payload: { aps: { sound: "default", badge: 1 } } },
    });

    // Remove tokens that are no longer valid.
    const staleTokens: string[] = [];
    response.responses.forEach((res, idx) => {
      if (!res.success) {
        const code = res.error?.code;
        if (
          code === "messaging/invalid-registration-token" ||
          code === "messaging/registration-token-not-registered"
        ) {
          staleTokens.push(tokenList[idx]);
        }
      }
    });

    if (staleTokens.length > 0) {
      await prisma.fcmToken.deleteMany({ where: { token: { in: staleTokens } } });
    }
  } catch (err) {
    console.error("[FCM] sendEachForMulticast error:", err);
  }
}

// ─── FCM token management ─────────────────────────────────────────────────────

export async function registerFcmToken(
  userId: string,
  token: string,
  platform: string,
): Promise<void> {
  await prisma.fcmToken.upsert({
    where: { token },
    update: { userId, platform, updatedAt: new Date() },
    create: { userId, token, platform },
  });
}

export async function unregisterFcmToken(token: string): Promise<void> {
  await prisma.fcmToken.deleteMany({ where: { token } });
}

// ─── WhatsApp (Meta Cloud API) ────────────────────────────────────────────────

export async function sendWhatsAppNotification(phone: string, message: string): Promise<void> {
  const waToken = process.env.META_WHATSAPP_TOKEN;
  const phoneNumberId = process.env.META_WHATSAPP_PHONE_NUMBER_ID;

  if (!waToken || !phoneNumberId) {
    console.log(`[WhatsApp dev] to ${phone}: ${message}`);
    return;
  }

  // Normalize: strip non-digits; if already has country code (starts with +) keep as-is,
  // else assume Indian mobile (10 digits starting with 6-9) and prepend 91.
  const digits = phone.replace(/\D/g, "");
  const to = phone.startsWith("+") ? digits : digits.length === 10 ? `91${digits}` : digits;

  const url = `https://graph.facebook.com/v18.0/${phoneNumberId}/messages`;

  const res = await fetch(url, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${waToken}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      messaging_product: "whatsapp",
      to,
      type: "text",
      text: { body: message },
    }),
  });

  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(`WhatsApp API error: ${JSON.stringify(err)}`);
  }
}

// ─── Notification queries ─────────────────────────────────────────────────────

export async function getUserNotifications(userId: string, page = 1, limit = 20) {
  const skip = (page - 1) * limit;
  const [notifications, total, unreadCount] = await Promise.all([
    prisma.notification.findMany({
      where: { userId },
      orderBy: { createdAt: "desc" },
      skip,
      take: limit,
    }),
    prisma.notification.count({ where: { userId } }),
    prisma.notification.count({ where: { userId, readAt: null } }),
  ]);
  return {
    notifications,
    total,
    unreadCount,
    page,
    limit,
    totalPages: Math.ceil(total / limit),
  };
}

export async function markNotificationRead(userId: string, notificationId: string): Promise<void> {
  await prisma.notification.updateMany({
    where: { id: notificationId, userId },
    data: { readAt: new Date() },
  });
}

export async function markAllNotificationsRead(userId: string): Promise<void> {
  await prisma.notification.updateMany({
    where: { userId, readAt: null },
    data: { readAt: new Date() },
  });
}

// ─── Bulk event helpers (used by jobs/cron) ───────────────────────────────────

export async function notifyListingApproved(ownerId: string, listingAddress: string, listingId?: string): Promise<void> {
  await sendNotification({
    userId: ownerId,
    type: "LISTING_APPROVED",
    title: "Your listing is live!",
    body: `Your property at ${listingAddress} has been approved and is now visible to seekers.`,
    payload: { listingId, screen: "owner_dashboard" },
    channels: ["IN_APP", "EMAIL", "PUSH"],
  });
}

export async function notifyListingRejected(ownerId: string, listingAddress: string, reason?: string, listingId?: string): Promise<void> {
  await sendNotification({
    userId: ownerId,
    type: "LISTING_REJECTED",
    title: "Listing needs attention",
    body: `Your property at ${listingAddress} was not approved.${reason ? ` Reason: ${reason}` : ""}`,
    payload: { listingId, screen: "owner_dashboard" },
    channels: ["IN_APP", "EMAIL", "PUSH"],
  });
}

export async function notifyAccountStatusChanged(userId: string, isActive: boolean): Promise<void> {
  await sendNotification({
    userId,
    type: isActive ? "ACCOUNT_ACTIVATED" : "ACCOUNT_DEACTIVATED",
    title: isActive ? "Your account has been activated" : "Your account has been deactivated",
    body: isActive
      ? "Your account is now active. You can log in and use the platform."
      : "Your account has been deactivated by an administrator. Please contact support if you believe this is an error.",
    channels: ["IN_APP", "EMAIL"],
  });
}

export async function notifyNewInterest(ownerId: string, seekerName: string, listingAddress: string): Promise<void> {
  await sendNotification({
    userId: ownerId,
    type: "NEW_INTEREST",
    title: "New interest in your property",
    body: `${seekerName} is interested in ${listingAddress}.`,
    channels: ["IN_APP", "EMAIL", "SMS", "PUSH"],
  });
}

export async function notifySiteVisitScheduled(
  ownerId: string,
  seekerName: string,
  scheduledAt: Date,
  address: string,
): Promise<void> {
  await sendNotification({
    userId: ownerId,
    type: "SITE_VISIT",
    title: "Site visit scheduled",
    body: `${seekerName} has scheduled a visit to ${address} on ${scheduledAt.toLocaleString("en-IN")}.`,
    channels: ["IN_APP", "EMAIL", "PUSH"],
  });
}

export async function notifyChatMessage(
  recipientId: string,
  senderName: string,
  preview: string,
  roomId: string,
): Promise<void> {
  const body = preview.length > 60 ? `${preview.slice(0, 60)}…` : preview;
  await sendNotification({
    userId: recipientId,
    type: "MESSAGE",
    title: `New message from ${senderName}`,
    body,
    payload: { roomId },
    channels: ["IN_APP", "PUSH"],
  });
}

export async function notifyReviewSubmitted(
  ownerId: string,
  rating: number,
  listingId: string,
  reviewId: string,
): Promise<void> {
  await sendNotification({
    userId: ownerId,
    type: "NEW_REVIEW",
    title: "New review on your listing",
    body: `Someone left a ${rating}-star review on your listing.`,
    payload: { reviewId, listingId },
    channels: ["IN_APP", "PUSH"],
  });
}

export async function notifyCounterOffer(
  buyerId: string,
  counterPrice: number,
  leadId: string,
  message?: string,
): Promise<void> {
  await sendNotification({
    userId: buyerId,
    type: "COUNTER_OFFER",
    title: "Counter Offer Received",
    body: message || `Counter offer of ₹${counterPrice.toLocaleString("en-IN")} received`,
    payload: { leadId, counterPrice },
    channels: ["IN_APP", "PUSH"],
  });
}

export async function notifyIpoAlert(
  userId: string,
  ipoName: string,
  details: string,
  payload?: Record<string, unknown>,
): Promise<void> {
  await sendNotification({
    userId,
    type: "IPO_ALERT",
    title: `IPO Alert: ${ipoName}`,
    body: details,
    payload,
    channels: ["IN_APP", "PUSH"],
  });
}

export async function notifyNewProperty(
  userId: string,
  address: string,
  listingId: string,
): Promise<void> {
  await sendNotification({
    userId,
    type: "NEW_PROPERTY",
    title: "New property added",
    body: `A new property has been listed at ${address}.`,
    payload: { listingId },
    channels: ["IN_APP", "PUSH"],
  });
}

// ─── Bulk broadcast helpers ───────────────────────────────────────────────────

export async function broadcastIpoAlertToAllUsers(
  ipoName: string,
  details: string,
  payload?: Record<string, unknown>,
): Promise<void> {
  const users = await prisma.user.findMany({
    where: { isActive: true },
    select: { id: true },
  });
  await Promise.allSettled(
    users.map((u) => notifyIpoAlert(u.id, ipoName, details, payload)),
  );
}

export async function broadcastNewPropertyToInterestedUsers(
  userIds: string[],
  address: string,
  listingId: string,
): Promise<void> {
  await Promise.allSettled(
    userIds.map((id) => notifyNewProperty(id, address, listingId)),
  );
}
