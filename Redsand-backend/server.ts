// Must run before any Next.js imports to set globalThis.AsyncLocalStorage (Node 24+)
import "next/dist/server/node-environment-baseline";
import { createServer } from "http";
import { parse } from "url";
import next from "next";
import { initSocketServer } from "./src/lib/socket";

const dev = process.env.NODE_ENV !== "production";
const port = parseInt(process.env.PORT ?? "3000", 10);
const hostname = process.env.HOSTNAME ?? "0.0.0.0";

async function main() {
  const app = next({ dev, hostname, port });
  const handle = app.getRequestHandler();

  await app.prepare();

  const httpServer = createServer((req, res) => {
    const parsedUrl = parse(req.url || "/", true);
    handle(req, res, parsedUrl);
  });

  const io = initSocketServer(httpServer);

  httpServer.listen(port, hostname, () => {
    console.log(
      `> HTTP  ready on http://${hostname === "0.0.0.0" ? "localhost" : hostname}:${port} [${dev ? "dev" : "prod"}]`
    );
    console.log(
      `> WS    ready on ws://${hostname === "0.0.0.0" ? "localhost" : hostname}:${port}`
    );
  });

  // ── Graceful shutdown ──────────────────────────────────────────────────────
  const shutdown = (signal: string) => {
    console.log(`\n[server] received ${signal} — shutting down gracefully`);

    io.close(() => {
      console.log("[server] Socket.io closed");
    });

    httpServer.close(() => {
      console.log("[server] HTTP server closed");
      process.exit(0);
    });

    // Force-exit after 10 s if connections are still open
    setTimeout(() => {
      console.error("[server] force exit after timeout");
      process.exit(1);
    }, 10_000).unref();
  };

  process.on("SIGTERM", () => shutdown("SIGTERM"));
  process.on("SIGINT", () => shutdown("SIGINT"));

  process.on("uncaughtException", (err) => {
    console.error("[server] uncaughtException", err);
  });

  process.on("unhandledRejection", (reason) => {
    console.error("[server] unhandledRejection", reason);
  });
}

main().catch((err) => {
  console.error("[server] failed to start", err);
  process.exit(1);
});
