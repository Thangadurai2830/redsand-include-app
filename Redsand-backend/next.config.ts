import type { NextConfig } from "next";

const isProd = process.env.NODE_ENV === "production";

// In production, restrict CORS to the explicitly allowed origins.
// Set ALLOWED_ORIGINS=https://app.redsand.in,https://www.redsand.in in your env.
const allowedOrigins = process.env.ALLOWED_ORIGINS
  ? process.env.ALLOWED_ORIGINS.split(",").map((o) => o.trim())
  : ["http://localhost:3000", "http://localhost:3001"];

const nextConfig: NextConfig = {
  reactStrictMode: true,
  output: "standalone",

  // allowedDevOrigins is only relevant in dev; cleared in production automatically.
  ...(isProd ? {} : { allowedDevOrigins: [] }),

  experimental: {
    serverActions: {
      bodySizeLimit: "50mb",
    },
  },

  outputFileTracingRoot: require("path").join(__dirname, "../../"),

  serverExternalPackages: [
    "puppeteer",
    "bullmq",
    "winston",
    "firebase-admin",
    "socket.io",
  ],

  async headers() {
    const origin = isProd ? allowedOrigins.join(",") : "*";
    return [
      {
        source: "/api/:path*",
        headers: [
          { key: "Access-Control-Allow-Origin", value: origin },
          { key: "Access-Control-Allow-Methods", value: "GET,POST,PUT,PATCH,DELETE,OPTIONS" },
          { key: "Access-Control-Allow-Headers", value: "Content-Type, Authorization" },
          { key: "Access-Control-Allow-Credentials", value: "true" },
          // Security headers
          { key: "X-XSS-Protection", value: "0" },
          { key: "X-Content-Type-Options", value: "nosniff" },
          { key: "X-Frame-Options", value: "DENY" },
          { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
          { key: "Content-Security-Policy", value: "default-src 'self'; script-src 'self'; object-src 'none'; base-uri 'self'; frame-ancestors 'none';" },
          { key: "Strict-Transport-Security", value: "max-age=31536000; includeSubDomains; preload" },
        ],
      },
    ];
  },
};

export default nextConfig;
