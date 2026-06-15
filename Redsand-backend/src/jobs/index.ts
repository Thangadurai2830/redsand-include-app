import { Queue, Worker, QueueEvents, Job } from "bullmq";
import { redis } from "@/lib/redis";
import { sendMail } from "@/lib/mailer";
import { sendSmsNotification, sendWhatsAppNotification } from "@/modules/notifications/service";
import { prisma } from "@/lib/prisma";

const connection = redis;

// ─── Queue definitions ────────────────────────────────────────────────────────

export const emailQueue = new Queue("email", { connection });
export const smsQueue = new Queue("sms", { connection });
export const whatsappQueue = new Queue("whatsapp", { connection });
export const notificationQueue = new Queue("notification", { connection });
export const indexListingQueue = new Queue("index-listing", { connection });

// ─── Job data types ───────────────────────────────────────────────────────────

export interface EmailJobData {
  to: string;
  subject: string;
  html: string;
  text?: string;
}

export interface SmsJobData {
  phone: string;
  message: string;
}

export interface WhatsAppJobData {
  phone: string;
  message: string;
}

export interface NotificationJobData {
  userId: string;
  type: string;
  title: string;
  body: string;
  payload?: Record<string, unknown>;
  channels: string[];
}

export interface IndexListingJobData {
  listingId: string;
  action: "index" | "delete";
}

// ─── Enqueue helpers ──────────────────────────────────────────────────────────

export async function enqueueEmail(data: EmailJobData, delayMs = 0): Promise<void> {
  await emailQueue.add("send-email", data, { delay: delayMs, attempts: 3, backoff: { type: "exponential", delay: 5000 } });
}

export async function enqueueSms(data: SmsJobData, delayMs = 0): Promise<void> {
  await smsQueue.add("send-sms", data, { delay: delayMs, attempts: 3, backoff: { type: "exponential", delay: 5000 } });
}

export async function enqueueWhatsApp(data: WhatsAppJobData, delayMs = 0): Promise<void> {
  await whatsappQueue.add("send-whatsapp", data, { delay: delayMs, attempts: 2, backoff: { type: "fixed", delay: 10000 } });
}

export async function enqueueNotification(data: NotificationJobData): Promise<void> {
  await notificationQueue.add("send-notification", data, { attempts: 3, backoff: { type: "exponential", delay: 2000 } });
}

export async function enqueueListingIndex(data: IndexListingJobData): Promise<void> {
  await indexListingQueue.add("index-listing", data, { attempts: 3, backoff: { type: "exponential", delay: 2000 } });
}

// ─── Workers ──────────────────────────────────────────────────────────────────

let workersStarted = false;

export function startWorkers(): void {
  if (workersStarted) return;
  workersStarted = true;

  // Email worker
  new Worker<EmailJobData>(
    "email",
    async (job: Job<EmailJobData>) => {
      await sendMail(job.data);
    },
    { connection, concurrency: 5 },
  );

  // SMS worker
  new Worker<SmsJobData>(
    "sms",
    async (job: Job<SmsJobData>) => {
      await sendSmsNotification(job.data.phone, job.data.message);
    },
    { connection, concurrency: 3 },
  );

  // WhatsApp worker
  new Worker<WhatsAppJobData>(
    "whatsapp",
    async (job: Job<WhatsAppJobData>) => {
      await sendWhatsAppNotification(job.data.phone, job.data.message);
    },
    { connection, concurrency: 2 },
  );

  // Notification dispatch worker
  new Worker<NotificationJobData>(
    "notification",
    async (job: Job<NotificationJobData>) => {
      const { userId, type, title, body, channels = ["IN_APP"] } = job.data;

      const user = await prisma.user.findUnique({
        where: { id: userId },
        select: { email: true, phone: true },
      });

      if (channels.includes("IN_APP")) {
        await prisma.notification.create({
          data: {
            userId,
            type: type as any,
            channel: "IN_APP",
            title,
            body,
            payload: (job.data.payload ?? {}) as any,
          },
        });
      }

      if (channels.includes("EMAIL") && user?.email) {
        await enqueueEmail({ to: user.email, subject: title, html: `<p>${body}</p>` });
      }

      if (channels.includes("SMS") && user?.phone) {
        await enqueueSms({ phone: user.phone, message: `${title}: ${body}` });
      }

      if (channels.includes("WHATSAPP") && user?.phone) {
        await enqueueWhatsApp({ phone: user.phone, message: `${title}\n\n${body}` });
      }
    },
    { connection, concurrency: 10 },
  );

  // Elasticsearch listing indexing worker
  new Worker<IndexListingJobData>(
    "index-listing",
    async (job: Job<IndexListingJobData>) => {
      const { indexListingById } = await import("@/modules/search/service");
      const { deleteListingFromIndex } = await import("@/lib/elasticsearch");

      if (job.data.action === "index") {
        await indexListingById(job.data.listingId);
      } else {
        await deleteListingFromIndex(job.data.listingId);
      }
    },
    { connection, concurrency: 5 },
  );

  console.log("[bullmq] workers started: email, sms, whatsapp, notification, index-listing");
}
