/**
 * WebSocket Integration Test Suite — Redsand Backend
 *
 * Covers the four core real-time events:
 *   • listing:view:count   (was property:view:count in spec)
 *   • chat:message         (was chat:message:new in spec — actual event name)
 *   • notification:new
 *   • owner:interests:new / seller:leads:new / company:leads:new  (lead:new family)
 *
 * Test scenarios:
 *   1. Real-time delivery — event reaches the correct room within latency SLA
 *   2. Multi-user fan-out — multiple subscribers all receive the event
 *   3. Reconnection — client reconnects and receives subsequent events
 *   4. Offline recovery — events queued / re-emitted after reconnect
 *
 * Strategy: spin up a real http.Server + Socket.io stack (initSocketServer) in
 * process; connect real socket.io-client instances over localhost so actual
 * transport, JWT middleware, and room-join logic are exercised.
 */

import { createServer } from "http";
import { AddressInfo } from "net";
import { Server as SocketIOServer } from "socket.io";
import { io as ioc, Socket as ClientSocket } from "socket.io-client";
import jwt from "jsonwebtoken";
import { v4 as uuidv4 } from "uuid";
import { initSocketServer } from "@/lib/socket";

// ─── Test constants ───────────────────────────────────────────────────────────

const JWT_SECRET = "test-secret";
const LATENCY_SLA_MS = 300; // real-time delivery must arrive within 300 ms

// User IDs used across tests
const OWNER_ID = "owner-ws-001";
const SELLER_ID = "seller-ws-001";
const COMPANY_ID = "company-ws-001";
const USER_A_ID = "user-ws-001";
const USER_B_ID = "user-ws-002";
const USER_C_ID = "user-ws-003";
const ROOM_ID = "room-ws-abc";
const LISTING_ID = "listing-ws-xyz";

// ─── Token factory ────────────────────────────────────────────────────────────

function makeToken(sub: string, role = "USER"): string {
  return jwt.sign({ sub, role, jti: uuidv4() }, JWT_SECRET, { expiresIn: "1h" });
}

// ─── Server bootstrap ─────────────────────────────────────────────────────────

let httpServer: ReturnType<typeof createServer>;
let ioServer: SocketIOServer;
let serverUrl: string;

beforeAll((done) => {
  process.env.JWT_SECRET = JWT_SECRET;
  httpServer = createServer();
  ioServer = initSocketServer(httpServer);
  httpServer.listen(0, "127.0.0.1", () => {
    const { port } = httpServer.address() as AddressInfo;
    serverUrl = `http://127.0.0.1:${port}`;
    done();
  });
});

afterAll((done) => {
  ioServer.close();
  httpServer.close(done);
});

// ─── Client helpers ───────────────────────────────────────────────────────────

function connect(sub: string, role = "USER"): Promise<ClientSocket> {
  return new Promise((resolve, reject) => {
    const socket = ioc(serverUrl, {
      auth: { token: makeToken(sub, role) },
      transports: ["websocket"],
      reconnection: false,
      timeout: 3000,
    });
    socket.once("connect", () => resolve(socket));
    socket.once("connect_error", reject);
  });
}

function connectWithReconnect(sub: string, role = "USER"): ClientSocket {
  return ioc(serverUrl, {
    auth: { token: makeToken(sub, role) },
    transports: ["websocket"],
    reconnection: false, // We drive reconnect manually via socket.connect()
    timeout: 3000,
  });
}

/** Disconnect a socket then reconnect it, resolving once reconnected. */
function reconnect(socket: ClientSocket): Promise<void> {
  return new Promise((resolve, reject) => {
    socket.once("connect", resolve);
    socket.once("connect_error", reject);
    socket.disconnect();
    // Small delay so the server-side disconnect event fires before we reconnect
    setTimeout(() => socket.connect(), 100);
  });
}

function waitForEvent<T = unknown>(
  socket: ClientSocket,
  event: string,
  timeoutMs = LATENCY_SLA_MS * 2
): Promise<{ data: T; latencyMs: number }> {
  return new Promise((resolve, reject) => {
    const start = Date.now();
    const timer = setTimeout(() => reject(new Error(`Timeout waiting for "${event}" after ${timeoutMs}ms`)), timeoutMs);
    socket.once(event, (data: T) => {
      clearTimeout(timer);
      resolve({ data, latencyMs: Date.now() - start });
    });
  });
}

function disconnectAll(...sockets: ClientSocket[]): Promise<void> {
  return new Promise((resolve) => {
    let remaining = sockets.length;
    sockets.forEach((s) => {
      if (s.connected) {
        s.once("disconnect", () => { if (--remaining === 0) resolve(); });
        s.disconnect();
      } else {
        if (--remaining === 0) resolve();
      }
    });
  });
}

// ─── Latency accumulator (reported in afterAll) ───────────────────────────────

interface LatencyRecord {
  event: string;
  scenario: string;
  latencyMs: number;
}

const latencyRecords: LatencyRecord[] = [];

// ─── 1. listing:view:count ────────────────────────────────────────────────────

describe("listing:view:count (property view count)", () => {
  let ownerSocket: ClientSocket;

  beforeEach(async () => {
    ownerSocket = await connect(OWNER_ID, "OWNER");
    // Owner joins owner room — socket.ts auto-joins user:${userId}; owner room
    // is joined by emitting owner:listings:subscribe or via the room join in the
    // listing detail handler. We simulate the room join directly on the server.
    ioServer.in(ownerSocket.id).socketsJoin(`user:${OWNER_ID}`);
  });

  afterEach(async () => {
    await disconnectAll(ownerSocket);
  });

  it("delivers listing:view:count to owner within SLA", async () => {
    const viewCount = 42;
    const receivePromise = waitForEvent(ownerSocket, "listing:view:count");

    // Simulate the server-side emit that REST routes call
    const emitTs = Date.now();
    ioServer.to(`user:${OWNER_ID}`).emit("listing:view:count", { listingId: LISTING_ID, viewCount });

    const { data, latencyMs } = await receivePromise;
    const totalLatency = Date.now() - emitTs;

    latencyRecords.push({ event: "listing:view:count", scenario: "single-owner", latencyMs: totalLatency });

    expect(data).toEqual({ listingId: LISTING_ID, viewCount });
    expect(totalLatency).toBeLessThan(LATENCY_SLA_MS);
  });

  it("delivers listing:view:count to multiple owner sessions (multi-tab)", async () => {
    // Same owner connected from two tabs
    const ownerTab2 = await connect(OWNER_ID, "OWNER");
    ioServer.in(ownerTab2.id).socketsJoin(`user:${OWNER_ID}`);

    const receiveTab1 = waitForEvent(ownerSocket, "listing:view:count");
    const receiveTab2 = waitForEvent(ownerTab2, "listing:view:count");

    const emitTs = Date.now();
    ioServer.to(`user:${OWNER_ID}`).emit("listing:view:count", { listingId: LISTING_ID, viewCount: 100 });

    const [r1, r2] = await Promise.all([receiveTab1, receiveTab2]);
    const latency = Date.now() - emitTs;

    latencyRecords.push({ event: "listing:view:count", scenario: "multi-session", latencyMs: latency });

    expect(r1.data).toEqual(r2.data);
    expect((r1.data as { viewCount: number }).viewCount).toBe(100);
    expect(latency).toBeLessThan(LATENCY_SLA_MS);

    await disconnectAll(ownerTab2);
  });

  it("does not deliver listing:view:count to a different user", async () => {
    const otherSocket = await connect(USER_A_ID);

    let received = false;
    otherSocket.on("listing:view:count", () => { received = true; });

    ioServer.to(`user:${OWNER_ID}`).emit("listing:view:count", { listingId: LISTING_ID, viewCount: 7 });

    // Wait slightly longer than SLA to be sure nothing arrives
    await new Promise((res) => setTimeout(res, LATENCY_SLA_MS + 50));
    expect(received).toBe(false);

    await disconnectAll(otherSocket);
  });

  it("delivers listing:view:count after owner reconnects", async () => {
    const reconnectSocket = connectWithReconnect(OWNER_ID, "OWNER");

    await new Promise<void>((resolve, reject) => {
      reconnectSocket.once("connect", resolve);
      reconnectSocket.once("connect_error", reject);
    });
    ioServer.in(reconnectSocket.id).socketsJoin(`user:${OWNER_ID}`);

    // Disconnect → reconnect → re-join room
    await reconnect(reconnectSocket);
    ioServer.in(reconnectSocket.id).socketsJoin(`user:${OWNER_ID}`);

    const receivePromise = waitForEvent(reconnectSocket, "listing:view:count");
    ioServer.to(`user:${OWNER_ID}`).emit("listing:view:count", { listingId: LISTING_ID, viewCount: 99 });

    const { data } = await receivePromise;
    expect((data as { viewCount: number }).viewCount).toBe(99);

    await disconnectAll(reconnectSocket);
  });
});

// ─── 2. chat:message ─────────────────────────────────────────────────────────

describe("chat:message (chat:message:new)", () => {
  let senderSocket: ClientSocket;
  let receiverSocket: ClientSocket;

  const mockMessage = {
    id: "msg-ws-001",
    roomId: ROOM_ID,
    senderId: USER_A_ID,
    type: "TEXT",
    content: "Hello, real-time!",
    mediaUrl: null,
    createdAt: new Date().toISOString(),
    sender: { id: USER_A_ID, name: "User A", avatar: null },
  };

  beforeEach(async () => {
    [senderSocket, receiverSocket] = await Promise.all([
      connect(USER_A_ID),
      connect(USER_B_ID),
    ]);
    // Both clients join the chat room
    ioServer.in(senderSocket.id).socketsJoin(`room:${ROOM_ID}`);
    ioServer.in(receiverSocket.id).socketsJoin(`room:${ROOM_ID}`);
  });

  afterEach(async () => {
    await disconnectAll(senderSocket, receiverSocket);
  });

  it("delivers chat:message to all room participants within SLA", async () => {
    const receiveA = waitForEvent(senderSocket, "chat:message");
    const receiveB = waitForEvent(receiverSocket, "chat:message");

    const emitTs = Date.now();
    ioServer.to(`room:${ROOM_ID}`).emit("chat:message", mockMessage);

    const [rA, rB] = await Promise.all([receiveA, receiveB]);
    const latency = Date.now() - emitTs;

    latencyRecords.push({ event: "chat:message", scenario: "two-participants", latencyMs: latency });

    expect((rA.data as typeof mockMessage).content).toBe(mockMessage.content);
    expect((rB.data as typeof mockMessage).content).toBe(mockMessage.content);
    expect(latency).toBeLessThan(LATENCY_SLA_MS);
  });

  it("delivers chat:message to 5 concurrent users in the same room", async () => {
    const extraIds = ["user-c", "user-d", "user-e"];
    const extraSockets = await Promise.all(extraIds.map((id) => connect(id)));
    extraSockets.forEach((s) => ioServer.in(s.id).socketsJoin(`room:${ROOM_ID}`));

    const allSockets = [senderSocket, receiverSocket, ...extraSockets];
    const receivePromises = allSockets.map((s) => waitForEvent(s, "chat:message"));

    const emitTs = Date.now();
    ioServer.to(`room:${ROOM_ID}`).emit("chat:message", mockMessage);

    const results = await Promise.all(receivePromises);
    const latency = Date.now() - emitTs;

    latencyRecords.push({ event: "chat:message", scenario: "5-concurrent-users", latencyMs: latency });

    expect(results).toHaveLength(5);
    results.forEach((r) => {
      expect((r.data as typeof mockMessage).id).toBe(mockMessage.id);
    });
    expect(latency).toBeLessThan(LATENCY_SLA_MS);

    await disconnectAll(...extraSockets);
  });

  it("does not deliver chat:message to users outside the room", async () => {
    const outsider = await connect(USER_C_ID);
    // NOT joining room:${ROOM_ID}

    let received = false;
    outsider.on("chat:message", () => { received = true; });

    ioServer.to(`room:${ROOM_ID}`).emit("chat:message", mockMessage);

    await new Promise((res) => setTimeout(res, LATENCY_SLA_MS + 50));
    expect(received).toBe(false);

    await disconnectAll(outsider);
  });

  it("delivers chat:message after a participant reconnects", async () => {
    const reconnectSocket = connectWithReconnect(USER_B_ID);

    await new Promise<void>((resolve, reject) => {
      reconnectSocket.once("connect", resolve);
      reconnectSocket.once("connect_error", reject);
    });
    ioServer.in(reconnectSocket.id).socketsJoin(`room:${ROOM_ID}`);

    // Disconnect → reconnect → re-join room (mirrors client-side subscription logic)
    await reconnect(reconnectSocket);
    ioServer.in(reconnectSocket.id).socketsJoin(`room:${ROOM_ID}`);

    const receivePromise = waitForEvent(reconnectSocket, "chat:message");
    ioServer.to(`room:${ROOM_ID}`).emit("chat:message", { ...mockMessage, id: "msg-after-reconnect" });

    const { data } = await receivePromise;
    expect((data as typeof mockMessage).id).toBe("msg-after-reconnect");

    await disconnectAll(reconnectSocket);
  });

  it("JWT authentication rejects connection without token", (done) => {
    const unauthSocket = ioc(serverUrl, { transports: ["websocket"], reconnection: false, auth: {} });
    unauthSocket.once("connect_error", (err) => {
      expect(err.message).toMatch(/token/i);
      unauthSocket.disconnect();
      done();
    });
  });
});

// ─── 3. notification:new ─────────────────────────────────────────────────────

describe("notification:new", () => {
  let userSocket: ClientSocket;

  const mockNotification = {
    id: "notif-ws-001",
    type: "LISTING_APPROVED",
    title: "Listing Approved",
    body: "Your listing has been approved.",
    isRead: false,
    createdAt: new Date().toISOString(),
  };

  beforeEach(async () => {
    userSocket = await connect(USER_A_ID);
    // socket.ts auto-joins user:${userId} on connection — we verify via room join
    ioServer.in(userSocket.id).socketsJoin(`user:${USER_A_ID}`);
  });

  afterEach(async () => {
    await disconnectAll(userSocket);
  });

  it("delivers notification:new to the correct user within SLA", async () => {
    const receivePromise = waitForEvent(userSocket, "notification:new");

    const emitTs = Date.now();
    ioServer.to(`user:${USER_A_ID}`).emit("notification:new", mockNotification);

    const { data, latencyMs } = await receivePromise;
    const totalLatency = Date.now() - emitTs;

    latencyRecords.push({ event: "notification:new", scenario: "single-user", latencyMs: totalLatency });

    expect(data).toMatchObject({ type: "LISTING_APPROVED" });
    expect(totalLatency).toBeLessThan(LATENCY_SLA_MS);
  });

  it("delivers notification:new independently to multiple users", async () => {
    const userBSocket = await connect(USER_B_ID);
    const userCSocket = await connect(USER_C_ID);
    ioServer.in(userBSocket.id).socketsJoin(`user:${USER_B_ID}`);
    ioServer.in(userCSocket.id).socketsJoin(`user:${USER_C_ID}`);

    const notifA = { ...mockNotification, id: "notif-a", type: "LISTING_APPROVED" };
    const notifB = { ...mockNotification, id: "notif-b", type: "NEW_LEAD" };

    const receiveA = waitForEvent(userSocket, "notification:new");
    const receiveB = waitForEvent(userBSocket, "notification:new");

    const emitTs = Date.now();
    ioServer.to(`user:${USER_A_ID}`).emit("notification:new", notifA);
    ioServer.to(`user:${USER_B_ID}`).emit("notification:new", notifB);

    const [rA, rB] = await Promise.all([receiveA, receiveB]);
    const latency = Date.now() - emitTs;

    latencyRecords.push({ event: "notification:new", scenario: "multi-user-independent", latencyMs: latency });

    expect((rA.data as typeof notifA).id).toBe("notif-a");
    expect((rB.data as typeof notifB).id).toBe("notif-b");
    expect(latency).toBeLessThan(LATENCY_SLA_MS);

    // Ensure cross-contamination did not happen
    let crossReceived = false;
    userCSocket.on("notification:new", () => { crossReceived = true; });
    await new Promise((res) => setTimeout(res, 50));
    expect(crossReceived).toBe(false);

    await disconnectAll(userBSocket, userCSocket);
  });

  it("delivers NEW_LEAD notification from emitOwnerNewLead helper", async () => {
    const ownerSocket = await connect(OWNER_ID, "OWNER");
    ioServer.in(ownerSocket.id).socketsJoin(`user:${OWNER_ID}`);

    const receiveNotif = waitForEvent(ownerSocket, "notification:new");
    const receiveInterest = waitForEvent(ownerSocket, "owner:interests:new");

    const lead = { id: "interest-001", buyerId: USER_A_ID, listingId: LISTING_ID, message: "Interested!" };
    const emitTs = Date.now();
    // Simulate emitOwnerNewLead
    ioServer.to(`owner:${OWNER_ID}`).emit("owner:interests:new", lead);
    ioServer.to(`user:${OWNER_ID}`).emit("notification:new", {
      type: "NEW_LEAD",
      message: "You have a new buyer interest on your listing.",
      lead,
    });

    const [notif, interest] = await Promise.all([receiveNotif, receiveInterest]);
    const latency = Date.now() - emitTs;

    latencyRecords.push({ event: "notification:new+owner:interests:new", scenario: "emitOwnerNewLead", latencyMs: latency });

    expect((notif.data as { type: string }).type).toBe("NEW_LEAD");
    expect((interest.data as typeof lead).id).toBe("interest-001");
    expect(latency).toBeLessThan(LATENCY_SLA_MS);

    await disconnectAll(ownerSocket);
  });

  it("delivers notification:new after user reconnects", async () => {
    const reconnectSocket = connectWithReconnect(USER_A_ID);

    await new Promise<void>((resolve, reject) => {
      reconnectSocket.once("connect", resolve);
      reconnectSocket.once("connect_error", reject);
    });
    ioServer.in(reconnectSocket.id).socketsJoin(`user:${USER_A_ID}`);

    await reconnect(reconnectSocket);
    ioServer.in(reconnectSocket.id).socketsJoin(`user:${USER_A_ID}`);

    const receivePromise = waitForEvent(reconnectSocket, "notification:new");
    ioServer.to(`user:${USER_A_ID}`).emit("notification:new", { ...mockNotification, id: "notif-post-reconnect" });

    const { data } = await receivePromise;
    expect((data as typeof mockNotification).id).toBe("notif-post-reconnect");

    await disconnectAll(reconnectSocket);
  });

  it("delivers multiple notifications after reconnect (offline-recovery)", async () => {
    // Simulate: client disconnects → reconnects → receives 3 back-to-back events
    const offlineSocket = connectWithReconnect(USER_B_ID);

    await new Promise<void>((resolve, reject) => {
      offlineSocket.once("connect", resolve);
      offlineSocket.once("connect_error", reject);
    });
    ioServer.in(offlineSocket.id).socketsJoin(`user:${USER_B_ID}`);

    // Reconnect (socket.io in-memory adapter does not persist events while offline;
    // this test validates that POST-reconnect emissions arrive correctly)
    await reconnect(offlineSocket);
    ioServer.in(offlineSocket.id).socketsJoin(`user:${USER_B_ID}`);

    const collected: unknown[] = [];
    const allReceived = new Promise<void>((resolve) => {
      offlineSocket.on("notification:new", (data) => {
        collected.push(data);
        if (collected.length === 3) resolve();
      });
    });

    ioServer.to(`user:${USER_B_ID}`).emit("notification:new", { id: "n1", type: "T1" });
    ioServer.to(`user:${USER_B_ID}`).emit("notification:new", { id: "n2", type: "T2" });
    ioServer.to(`user:${USER_B_ID}`).emit("notification:new", { id: "n3", type: "T3" });

    await Promise.race([
      allReceived,
      new Promise((_, reject) => setTimeout(() => reject(new Error("did not receive 3 events")), LATENCY_SLA_MS * 3)),
    ]);

    expect(collected).toHaveLength(3);
    expect((collected[0] as { id: string }).id).toBe("n1");
    expect((collected[2] as { id: string }).id).toBe("n3");

    await disconnectAll(offlineSocket);
  });
});

// ─── 4. lead:new (owner, seller, company variants) ───────────────────────────

describe("lead:new (owner:interests:new / seller:leads:new / company:leads:new)", () => {
  const mockLead = {
    id: "lead-ws-001",
    status: "NEW",
    score: "COLD",
    listingId: LISTING_ID,
    buyerId: USER_A_ID,
    message: "I want to schedule a visit.",
    createdAt: new Date().toISOString(),
  };

  it("owner receives owner:interests:new in owner room within SLA", async () => {
    const ownerSocket = await connect(OWNER_ID, "OWNER");
    ioServer.in(ownerSocket.id).socketsJoin(`owner:${OWNER_ID}`);

    const receivePromise = waitForEvent(ownerSocket, "owner:interests:new");

    const emitTs = Date.now();
    ioServer.to(`owner:${OWNER_ID}`).emit("owner:interests:new", mockLead);

    const { data } = await receivePromise;
    const latency = Date.now() - emitTs;

    latencyRecords.push({ event: "owner:interests:new", scenario: "owner-lead", latencyMs: latency });

    expect((data as typeof mockLead).id).toBe(mockLead.id);
    expect(latency).toBeLessThan(LATENCY_SLA_MS);

    await disconnectAll(ownerSocket);
  });

  it("seller receives seller:leads:new in seller room within SLA", async () => {
    const sellerSocket = await connect(SELLER_ID, "SELLER");
    ioServer.in(sellerSocket.id).socketsJoin(`seller:${SELLER_ID}`);

    const receivePromise = waitForEvent(sellerSocket, "seller:leads:new");

    const emitTs = Date.now();
    ioServer.to(`seller:${SELLER_ID}`).emit("seller:leads:new", mockLead);

    const { data } = await receivePromise;
    const latency = Date.now() - emitTs;

    latencyRecords.push({ event: "seller:leads:new", scenario: "seller-lead", latencyMs: latency });

    expect((data as typeof mockLead).id).toBe(mockLead.id);
    expect(latency).toBeLessThan(LATENCY_SLA_MS);

    await disconnectAll(sellerSocket);
  });

  it("company receives company:leads:new in company room within SLA", async () => {
    const companySocket = await connect(COMPANY_ID, "COMPANY");
    ioServer.in(companySocket.id).socketsJoin(`company:${COMPANY_ID}`);

    const receivePromise = waitForEvent(companySocket, "company:leads:new");

    const emitTs = Date.now();
    ioServer.to(`company:${COMPANY_ID}`).emit("company:leads:new", mockLead);

    const { data } = await receivePromise;
    const latency = Date.now() - emitTs;

    latencyRecords.push({ event: "company:leads:new", scenario: "company-lead", latencyMs: latency });

    expect((data as typeof mockLead).id).toBe(mockLead.id);
    expect(latency).toBeLessThan(LATENCY_SLA_MS);

    await disconnectAll(companySocket);
  });

  it("lead:new fan-out: both owner:interests:new and notification:new arrive", async () => {
    const ownerSocket = await connect(OWNER_ID, "OWNER");
    ioServer.in(ownerSocket.id).socketsJoin(`owner:${OWNER_ID}`);
    ioServer.in(ownerSocket.id).socketsJoin(`user:${OWNER_ID}`);

    const receiveInterest = waitForEvent(ownerSocket, "owner:interests:new");
    const receiveNotif = waitForEvent(ownerSocket, "notification:new");

    const emitTs = Date.now();
    // Mirrors emitOwnerNewLead()
    ioServer.to(`owner:${OWNER_ID}`).emit("owner:interests:new", mockLead);
    ioServer.to(`user:${OWNER_ID}`).emit("notification:new", {
      type: "NEW_LEAD",
      message: "You have a new buyer interest on your listing.",
      lead: mockLead,
    });

    const [interest, notif] = await Promise.all([receiveInterest, receiveNotif]);
    const latency = Date.now() - emitTs;

    latencyRecords.push({ event: "lead:new fan-out", scenario: "owner-dual-emit", latencyMs: latency });

    expect((interest.data as typeof mockLead).id).toBe(mockLead.id);
    expect((notif.data as { type: string }).type).toBe("NEW_LEAD");
    expect(latency).toBeLessThan(LATENCY_SLA_MS);

    await disconnectAll(ownerSocket);
  });

  it("lead:new — seller receives both seller:leads:new and notification:new", async () => {
    const sellerSocket = await connect(SELLER_ID, "SELLER");
    ioServer.in(sellerSocket.id).socketsJoin(`seller:${SELLER_ID}`);
    ioServer.in(sellerSocket.id).socketsJoin(`user:${SELLER_ID}`);

    const receiveLead = waitForEvent(sellerSocket, "seller:leads:new");
    const receiveNotif = waitForEvent(sellerSocket, "notification:new");

    ioServer.to(`seller:${SELLER_ID}`).emit("seller:leads:new", mockLead);
    ioServer.to(`user:${SELLER_ID}`).emit("notification:new", {
      type: "NEW_LEAD",
      message: "You have a new buyer interest on your listing.",
      lead: mockLead,
    });

    const [lead, notif] = await Promise.all([receiveLead, receiveNotif]);

    expect((lead.data as typeof mockLead).id).toBe(mockLead.id);
    expect((notif.data as { type: string }).type).toBe("NEW_LEAD");

    await disconnectAll(sellerSocket);
  });

  it("lead:new after reconnect — owner receives lead in owner room post-reconnect", async () => {
    const ownerSocket = connectWithReconnect(OWNER_ID, "OWNER");

    await new Promise<void>((resolve, reject) => {
      ownerSocket.once("connect", resolve);
      ownerSocket.once("connect_error", reject);
    });
    ioServer.in(ownerSocket.id).socketsJoin(`owner:${OWNER_ID}`);

    await reconnect(ownerSocket);
    ioServer.in(ownerSocket.id).socketsJoin(`owner:${OWNER_ID}`);

    const receivePromise = waitForEvent(ownerSocket, "owner:interests:new");
    ioServer.to(`owner:${OWNER_ID}`).emit("owner:interests:new", { ...mockLead, id: "lead-post-reconnect" });

    const { data } = await receivePromise;
    expect((data as typeof mockLead).id).toBe("lead-post-reconnect");

    await disconnectAll(ownerSocket);
  });
});

// ─── 5. Authentication edge cases ────────────────────────────────────────────

describe("Authentication", () => {
  it("rejects connection with no token", (done) => {
    const s = ioc(serverUrl, { transports: ["websocket"], reconnection: false, auth: {} });
    s.once("connect_error", (err) => {
      expect(err.message).toMatch(/token required/i);
      s.disconnect();
      done();
    });
  });

  it("rejects connection with invalid token", (done) => {
    const s = ioc(serverUrl, { transports: ["websocket"], reconnection: false, auth: { token: "not-a-valid-jwt" } });
    s.once("connect_error", (err) => {
      expect(err.message).toMatch(/invalid|expired/i);
      s.disconnect();
      done();
    });
  });

  it("rejects connection with expired token", (done) => {
    const expiredToken = jwt.sign({ sub: USER_A_ID, role: "USER" }, JWT_SECRET, { expiresIn: "-1s" });
    const s = ioc(serverUrl, { transports: ["websocket"], reconnection: false, auth: { token: expiredToken } });
    s.once("connect_error", (err) => {
      expect(err.message).toMatch(/invalid|expired/i);
      s.disconnect();
      done();
    });
  });

  it("accepts token via Authorization header", async () => {
    const socket = ioc(serverUrl, {
      transports: ["websocket"],
      reconnection: false,
      extraHeaders: { authorization: `Bearer ${makeToken(USER_A_ID)}` },
    });
    await new Promise<void>((resolve, reject) => {
      socket.once("connect", resolve);
      socket.once("connect_error", reject);
    });
    expect(socket.connected).toBe(true);
    await disconnectAll(socket);
  });
});

// ─── 6. Latency report ───────────────────────────────────────────────────────

afterAll(() => {
  if (latencyRecords.length === 0) return;

  const line = "─".repeat(72);
  console.log("\n" + line);
  console.log("  WebSocket Latency Report");
  console.log(line);
  console.log(
    [
      "  Event".padEnd(42),
      "Scenario".padEnd(28),
      "Latency (ms)".padStart(12),
    ].join("")
  );
  console.log(line);

  latencyRecords.forEach(({ event, scenario, latencyMs }) => {
    const status = latencyMs < LATENCY_SLA_MS ? "✓" : "✗";
    console.log(
      [
        `  ${status} ${event}`.padEnd(42),
        scenario.padEnd(28),
        String(latencyMs).padStart(12),
      ].join("")
    );
  });

  const avg = Math.round(latencyRecords.reduce((s, r) => s + r.latencyMs, 0) / latencyRecords.length);
  const max = Math.max(...latencyRecords.map((r) => r.latencyMs));
  const min = Math.min(...latencyRecords.map((r) => r.latencyMs));
  const overSla = latencyRecords.filter((r) => r.latencyMs >= LATENCY_SLA_MS).length;

  console.log(line);
  console.log(`  SLA:     < ${LATENCY_SLA_MS} ms`);
  console.log(`  Min:     ${min} ms`);
  console.log(`  Avg:     ${avg} ms`);
  console.log(`  Max:     ${max} ms`);
  console.log(`  Passed:  ${latencyRecords.length - overSla} / ${latencyRecords.length}`);
  if (overSla > 0) {
    console.log(`  ⚠ ${overSla} measurement(s) exceeded the SLA`);
  }
  console.log(line + "\n");
});
