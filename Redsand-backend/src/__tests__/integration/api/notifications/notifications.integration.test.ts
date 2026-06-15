/**
 * Integration tests for Notification API routes:
 *   GET    /api/notifications                    — get notifications
 *   POST   /api/notifications/[id]/read          — mark as read
 *   POST   /api/notifications/read-all           — mark all as read
 *   DELETE /api/notifications/[id]               — delete notification
 */

import { NextRequest } from "next/server";

// ── Mocks (Jest hoists these above imports) ───────────────────────────────────

jest.mock("../../../helpers/jwt", () => {
  const jwt = require("jsonwebtoken");
  return {
    makeAuthHeader: (sub: string, role = "USER") =>
      `Bearer ${jwt.sign({ sub, role, jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`,
    TEST_JWT_SECRET: "test-secret",
  };
});

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: {
      findUnique: jest.fn(),
    },
    notification: {
      findMany: jest.fn(),
      count: jest.fn(),
      findFirst: jest.fn(),
      update: jest.fn(),
      updateMany: jest.fn(),
      delete: jest.fn(),
    },
  },
}));

// ── Route imports ─────────────────────────────────────────────────────────────

import { GET as getNotifications } from "@/app/api/notifications/route";
import { POST as markRead } from "@/app/api/notifications/[id]/read/route";
import { POST as markAllRead } from "@/app/api/notifications/read-all/route";
import { DELETE as deleteNotification } from "@/app/api/notifications/[id]/route";

import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

// ── Typed mock aliases ────────────────────────────────────────────────────────

const mockUserFindUnique = prisma.user.findUnique as jest.Mock;
const mockFindMany = prisma.notification.findMany as jest.Mock;
const mockCount = prisma.notification.count as jest.Mock;
const mockFindFirst = prisma.notification.findFirst as jest.Mock;
const mockUpdate = prisma.notification.update as jest.Mock;
const mockUpdateMany = prisma.notification.updateMany as jest.Mock;
const mockDelete = prisma.notification.delete as jest.Mock;

// ── Shared test data ──────────────────────────────────────────────────────────

const USER_ID = "user-test-123";
const NOTIFICATION_ID = "notif-001";

const user = {
  id: USER_ID,
  email: "test@example.com",
  name: "Test User",
  role: "USER",
  isActive: true,
};

const mockNotification = {
  id: NOTIFICATION_ID,
  userId: USER_ID,
  type: "NEW_INTEREST",
  channel: "IN_APP",
  title: "New Interest",
  body: "Someone is interested in your listing",
  payload: {},
  readAt: null,
  createdAt: new Date("2026-04-01T00:00:00.000Z"),
};

// ── Request builder helpers ───────────────────────────────────────────────────

function req(method: string, url: string, body?: unknown, authHeader?: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(authHeader ? { authorization: authHeader } : {}),
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

const userAuth = makeAuthHeader(USER_ID, "USER");
const notificationParams = { params: Promise.resolve({ id: NOTIFICATION_ID }) };
const notFoundParams = { params: Promise.resolve({ id: "nonexistent" }) };

// ── Tests ─────────────────────────────────────────────────────────────────────

describe("Notifications API Integration", () => {
  beforeEach(() => {
    jest.clearAllMocks();
    // Mock user exists
    mockUserFindUnique.mockResolvedValue(user);
  });

  // ── 1. Get Notifications ────────────────────────────────────────────────────

  describe("GET /api/notifications", () => {
    it("returns paginated notifications for authenticated user", async () => {
      mockFindMany.mockResolvedValueOnce([mockNotification]);
      mockCount.mockResolvedValueOnce(1);

      const res = await getNotifications(req("GET", "/api/notifications", undefined, userAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data).toHaveLength(1);
      expect(body.data[0].id).toBe(NOTIFICATION_ID);
      expect(body.pagination).toEqual({
        page: 1,
        limit: 20,
        total: 1,
        totalPages: 1,
      });
      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { userId: USER_ID },
          orderBy: { createdAt: "desc" },
          skip: 0,
          take: 20,
        })
      );
    });

    it("returns empty array when user has no notifications", async () => {
      mockFindMany.mockResolvedValueOnce([]);
      mockCount.mockResolvedValueOnce(0);

      const res = await getNotifications(req("GET", "/api/notifications", undefined, userAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data).toEqual([]);
      expect(body.pagination.total).toBe(0);
    });

    it("applies pagination correctly", async () => {
      mockFindMany.mockResolvedValueOnce([]);
      mockCount.mockResolvedValueOnce(0);

      await getNotifications(req("GET", "/api/notifications?page=2&limit=5", undefined, userAuth));

      expect(mockFindMany).toHaveBeenCalledWith(
        expect.objectContaining({ skip: 5, take: 5 })
      );
    });

    it("returns 401 without authentication", async () => {
      const res = await getNotifications(req("GET", "/api/notifications"));
      expect(res.status).toBe(401);
    });
  });

  // ── 2. Mark Notification as Read ────────────────────────────────────────────

  describe("POST /api/notifications/[id]/read", () => {
    it("marks notification as read and returns 200", async () => {
      const readAt = new Date();
      mockFindFirst.mockResolvedValueOnce(mockNotification);
      mockUpdate.mockResolvedValueOnce({ ...mockNotification, readAt });

      const res = await markRead(req("POST", `/api/notifications/${NOTIFICATION_ID}/read`, undefined, userAuth), notificationParams);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.message).toBe("Notification marked as read successfully");
      expect(body.data.readAt).not.toBeNull();
      expect(mockUpdate).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { id: NOTIFICATION_ID },
          data: { readAt: expect.any(Date) },
        })
      );
    });

    it("returns 404 when notification does not exist", async () => {
      mockFindFirst.mockResolvedValueOnce(null);

      const res = await markRead(req("POST", "/api/notifications/nonexistent/read", undefined, userAuth), notFoundParams);
      expect(res.status).toBe(404);
      expect((await res.json()).error).toBe("Notification not found");
    });

    it("returns 401 without authentication", async () => {
      const res = await markRead(req("POST", `/api/notifications/${NOTIFICATION_ID}/read`), notificationParams);
      expect(res.status).toBe(401);
    });
  });

  // ── 3. Mark All as Read ─────────────────────────────────────────────────────

  describe("POST /api/notifications/read-all", () => {
    it("marks all notifications as read and returns count", async () => {
      mockUpdateMany.mockResolvedValueOnce({ count: 5 });

      const res = await markAllRead(req("POST", "/api/notifications/read-all", undefined, userAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.message).toBe("5 notification(s) marked as read successfully");
      expect(body.data.count).toBe(5);
      expect(mockUpdateMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { userId: USER_ID, readAt: null },
          data: { readAt: expect.any(Date) },
        })
      );
    });

    it("returns zero count when no unread notifications", async () => {
      mockUpdateMany.mockResolvedValueOnce({ count: 0 });

      const res = await markAllRead(req("POST", "/api/notifications/read-all", undefined, userAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data.count).toBe(0);
    });

    it("returns 401 without authentication", async () => {
      const res = await markAllRead(req("POST", "/api/notifications/read-all"));
      expect(res.status).toBe(401);
    });
  });

  // ── 4. Delete Notification ──────────────────────────────────────────────────

  describe("DELETE /api/notifications/[id]", () => {
    it("deletes notification and returns 200", async () => {
      mockFindFirst.mockResolvedValueOnce(mockNotification);
      mockDelete.mockResolvedValueOnce({});

      const res = await deleteNotification(req("DELETE", `/api/notifications/${NOTIFICATION_ID}`, undefined, userAuth), notificationParams);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.message).toBe("Notification deleted successfully");
      expect(mockDelete).toHaveBeenCalledWith({ where: { id: NOTIFICATION_ID } });
    });

    it("returns 404 when notification does not exist", async () => {
      mockFindFirst.mockResolvedValueOnce(null);

      const res = await deleteNotification(req("DELETE", "/api/notifications/nonexistent", undefined, userAuth), notFoundParams);
      expect(res.status).toBe(404);
    });

    it("returns 401 without authentication", async () => {
      const res = await deleteNotification(req("DELETE", `/api/notifications/${NOTIFICATION_ID}`), notificationParams);
      expect(res.status).toBe(401);
    });
  });

  // ── 5. Authentication Boundary ──────────────────────────────────────────────

  describe("Authentication boundary — all routes require valid USER token", () => {
    it("GET /api/notifications returns 401 without token", async () => {
      expect((await getNotifications(req("GET", "/api/notifications"))).status).toBe(401);
    });

    it("POST /api/notifications/[id]/read returns 401 without token", async () => {
      expect((await markRead(req("POST", `/api/notifications/${NOTIFICATION_ID}/read`), notificationParams)).status).toBe(401);
    });

    it("POST /api/notifications/read-all returns 401 without token", async () => {
      expect((await markAllRead(req("POST", "/api/notifications/read-all"))).status).toBe(401);
    });

    it("DELETE /api/notifications/[id] returns 401 without token", async () => {
      expect((await deleteNotification(req("DELETE", `/api/notifications/${NOTIFICATION_ID}`), notificationParams)).status).toBe(401);
    });
  });

  // ── 6. Error Handling ───────────────────────────────────────────────────────

  describe("Error handling — database failures return 500", () => {
    it("GET /api/notifications returns 500 on DB error", async () => {
      mockFindMany.mockRejectedValueOnce(new Error("DB error"));
      const res = await getNotifications(req("GET", "/api/notifications", undefined, userAuth));
      expect(res.status).toBe(500);
    });

    it("POST /api/notifications/[id]/read returns 500 on DB error", async () => {
      mockFindFirst.mockRejectedValueOnce(new Error("DB error"));
      const res = await markRead(req("POST", `/api/notifications/${NOTIFICATION_ID}/read`, undefined, userAuth), notificationParams);
      expect(res.status).toBe(500);
    });

    it("POST /api/notifications/read-all returns 500 on DB error", async () => {
      mockUpdateMany.mockRejectedValueOnce(new Error("DB error"));
      const res = await markAllRead(req("POST", "/api/notifications/read-all", undefined, userAuth));
      expect(res.status).toBe(500);
    });

    it("DELETE /api/notifications/[id] returns 500 on DB error", async () => {
      mockFindFirst.mockRejectedValueOnce(new Error("DB error"));
      const res = await deleteNotification(req("DELETE", `/api/notifications/${NOTIFICATION_ID}`, undefined, userAuth), notificationParams);
      expect(res.status).toBe(500);
    });
  });
});