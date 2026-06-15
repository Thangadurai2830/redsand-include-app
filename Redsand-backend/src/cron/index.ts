import cron from "node-cron";

const BASE_URL = process.env.NEXT_PUBLIC_APP_URL ?? "http://localhost:3000";
const CRON_SECRET = process.env.CRON_SECRET ?? "";

async function callCronEndpoint(path: string): Promise<void> {
  const url = `${BASE_URL}/api/internal/cron/${path}`;
  try {
    const res = await fetch(url, {
      method: "POST",
      headers: {
        "x-cron-secret": CRON_SECRET,
        "Content-Type": "application/json",
      },
    });
    const data = await res.json();
    console.log(`[cron] ${path}:`, data.message ?? data.error ?? res.status);
  } catch (err: any) {
    console.error(`[cron] ${path} failed:`, err.message);
  }
}

export function startCronJobs(): void {
  // Site visit reminders — every day at 8 AM IST (2:30 AM UTC)
  cron.schedule("30 2 * * *", async () => {
    console.log("[cron] running send-reminders");
    await callCronEndpoint("send-reminders");
  });

  // Expire stale PENDING listings — every day at midnight UTC
  cron.schedule("0 0 * * *", async () => {
    console.log("[cron] running expire-listings");
    await callCronEndpoint("expire-listings");
  });

  // Generate daily reports — every day at 1 AM UTC
  cron.schedule("0 1 * * *", async () => {
    console.log("[cron] running generate-reports");
    await callCronEndpoint("generate-reports");
  });

  console.log("[cron] scheduled: send-reminders, expire-listings, generate-reports");
}
