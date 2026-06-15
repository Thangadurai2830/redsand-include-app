import nodemailer, { Transporter } from "nodemailer";

let _transporter: Transporter | null = null;

function getTransporter(): Transporter {
  if (!_transporter) {
    _transporter = nodemailer.createTransport({
      host: process.env.SMTP_HOST ?? "smtp.mailtrap.io",
      port: parseInt(process.env.SMTP_PORT ?? "587"),
      secure: (process.env.SMTP_PORT ?? "587") === "465",
      auth: {
        user: process.env.SMTP_USER ?? "",
        pass: process.env.SMTP_PASS ?? "",
      },
    });
  }
  return _transporter;
}

const FROM = process.env.EMAIL_FROM ?? "noreply@redsand.in";

// ─── Base send ────────────────────────────────────────────────────────────────

interface MailOptions {
  to: string;
  subject: string;
  html: string;
  text?: string;
}

export async function sendMail(opts: MailOptions): Promise<void> {
  if (!process.env.SMTP_USER) {
    console.log(`[mailer] SMTP not configured — would send to ${opts.to}: ${opts.subject}`);
    return;
  }
  await getTransporter().sendMail({ from: FROM, ...opts });
}

// ─── Email templates ──────────────────────────────────────────────────────────

export function baseHtml(title: string, body: string): string {
  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>${title}</title>
  <style>
    body { margin:0; padding:0; background:#f8f9fc; font-family:'Inter',Arial,sans-serif; color:#1e293b; }
    .wrap { max-width:600px; margin:40px auto; background:#fff; border-radius:12px; overflow:hidden; box-shadow:0 2px 8px rgba(0,0,0,.08); }
    .header { background:#ef4444; padding:28px 32px; }
    .header h1 { margin:0; color:#fff; font-size:22px; font-weight:700; letter-spacing:-0.3px; }
    .header p { margin:4px 0 0; color:#fecaca; font-size:12px; }
    .body { padding:32px; }
    .body h2 { margin:0 0 12px; font-size:18px; font-weight:600; color:#0f172a; }
    .body p { margin:0 0 16px; font-size:14px; line-height:1.6; color:#475569; }
    .btn { display:inline-block; padding:12px 28px; background:#ef4444; color:#fff; text-decoration:none; border-radius:8px; font-size:14px; font-weight:600; }
    .divider { border:none; border-top:1px solid #f1f5f9; margin:24px 0; }
    .footer { background:#f8f9fc; padding:20px 32px; font-size:11px; color:#94a3b8; text-align:center; }
  </style>
</head>
<body>
  <div class="wrap">
    <div class="header">
      <h1>🏠 Redsand</h1>
      <p>Direct Owner-to-Tenant · Buyer-to-Seller Platform</p>
    </div>
    <div class="body">${body}</div>
    <div class="footer">© ${new Date().getFullYear()} Redsand — redsand.in · You received this because you have an account with us.</div>
  </div>
</body>
</html>`;
}

export async function sendOtpEmail(to: string, otp: string, name?: string): Promise<void> {
  const body = `
    <h2>Your OTP Code</h2>
    <p>Hi ${name ?? "there"},</p>
    <p>Use the code below to verify your account. It expires in <strong>10 minutes</strong>.</p>
    <div style="background:#f8f9fc;border-radius:8px;padding:20px;text-align:center;margin:20px 0;">
      <span style="font-size:36px;font-weight:700;letter-spacing:12px;color:#ef4444;">${otp}</span>
    </div>
    <p style="font-size:12px;color:#94a3b8;">If you didn't request this, you can safely ignore this email.</p>`;
  await sendMail({ to, subject: "Your Redsand OTP Code", html: baseHtml("OTP Code", body) });
}

export async function sendWelcomeEmail(to: string, name: string): Promise<void> {
  const body = `
    <h2>Welcome to Redsand, ${name}!</h2>
    <p>Your account is ready. Start searching for your perfect property or list yours today — no brokers, no middlemen.</p>
    <p><a class="btn" href="${process.env.NEXT_PUBLIC_APP_URL ?? "https://redsand.in"}">Browse Properties</a></p>
    <hr class="divider" />
    <p>Have questions? Reply to this email and we'll get back to you.</p>`;
  await sendMail({ to, subject: "Welcome to Redsand! 🏠", html: baseHtml("Welcome", body) });
}

export async function sendListingApprovedEmail(to: string, listingAddress: string): Promise<void> {
  const body = `
    <h2>Your listing is live!</h2>
    <p>Great news — your property at <strong>${listingAddress}</strong> has been approved and is now visible to seekers.</p>
    <p><a class="btn" href="${process.env.NEXT_PUBLIC_APP_URL}/dashboard/owner">View Dashboard</a></p>`;
  await sendMail({
    to,
    subject: "Your Redsand listing is approved ✅",
    html: baseHtml("Listing Approved", body),
  });
}

export async function sendListingRejectedEmail(
  to: string,
  listingAddress: string,
  reason?: string,
): Promise<void> {
  const body = `
    <h2>Listing review update</h2>
    <p>Your property at <strong>${listingAddress}</strong> could not be approved at this time.</p>
    ${reason ? `<p><strong>Reason:</strong> ${reason}</p>` : ""}
    <p>Please update your listing and resubmit. If you have questions, contact our support team.</p>
    <p><a class="btn" href="${process.env.NEXT_PUBLIC_APP_URL}/dashboard/owner">Edit Listing</a></p>`;
  await sendMail({
    to,
    subject: "Action required on your Redsand listing",
    html: baseHtml("Listing Rejected", body),
  });
}

export async function sendSiteVisitConfirmationEmail(
  to: string,
  name: string,
  address: string,
  scheduledAt: Date,
): Promise<void> {
  const dateStr = scheduledAt.toLocaleString("en-IN", {
    weekday: "long",
    day: "numeric",
    month: "long",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
  });
  const body = `
    <h2>Site Visit Confirmed</h2>
    <p>Hi ${name},</p>
    <p>Your site visit is confirmed:</p>
    <ul>
      <li><strong>Property:</strong> ${address}</li>
      <li><strong>Date & Time:</strong> ${dateStr}</li>
    </ul>
    <p>Please arrive on time. You can manage your visits from your dashboard.</p>
    <p><a class="btn" href="${process.env.NEXT_PUBLIC_APP_URL}/dashboard">View Dashboard</a></p>`;
  await sendMail({
    to,
    subject: "Site Visit Confirmed — Redsand",
    html: baseHtml("Site Visit Confirmed", body),
  });
}

export async function sendNewLeadEmail(
  to: string,
  ownerName: string,
  buyerName: string,
  listingAddress: string,
): Promise<void> {
  const body = `
    <h2>New Lead Received!</h2>
    <p>Hi ${ownerName},</p>
    <p><strong>${buyerName}</strong> has shown interest in your property at <strong>${listingAddress}</strong>.</p>
    <p><a class="btn" href="${process.env.NEXT_PUBLIC_APP_URL}/dashboard/owner">View Lead</a></p>`;
  await sendMail({
    to,
    subject: `New lead for your property — Redsand`,
    html: baseHtml("New Lead", body),
  });
}

export async function sendPasswordResetEmail(to: string, name: string, resetLink: string): Promise<void> {
  const body = `
    <h2>Reset Your Password</h2>
    <p>Hi ${name},</p>
    <p>Click the button below to reset your password. This link expires in <strong>1 hour</strong>.</p>
    <p><a class="btn" href="${resetLink}">Reset Password</a></p>
    <p style="font-size:12px;color:#94a3b8;">If you didn't request a password reset, ignore this email — your account is safe.</p>`;
  await sendMail({
    to,
    subject: "Reset your Redsand password",
    html: baseHtml("Password Reset", body),
  });
}

