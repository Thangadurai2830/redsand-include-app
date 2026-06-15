/**
 * Integration tests for Notification History API:
 *   GET    /api/notifications/history     — get notification history
 *   DELETE /api/notifications/history     — clear old notifications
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
      deleteMany: jest.fn(),
    },
  },
}));

// ── Route imports ─────────────────────────────────────────────────────────────

import { GET as getHistory, DELETE as clearHistory } from "@/app/api/notifications/history/route";

import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

// ── Typed mock aliases ────────────────────────────────────────────────────────

const mockUserFindUnique = prisma.user.findUnique as jest.Mock;
const mockFindMany = prisma.notification.findMany as jest.Mock;
const mockCount = prisma.notification.count as jest.Mock;
const mockDeleteMany = prisma.notification.deleteMany as jest.Mock;

// ── Shared test data ──────────────────────────────────────────────────────────

const USER_ID = "user-test-456";

const user = {
  id: USER_ID,
  email: "test@example.com",
  name: "Test User",
  role: "USER",
  isActive: true,
};

const readNotification = {
  id: "notif-read-001",
  userId: USER_ID,
  type: "NEW_INTEREST",
  channel: "IN_APP",
  title: "Read Notification",
  body: "This has been read",
  payload: {},
  readAt: new Date("2026-04-20T10:00:00.000Z"),
  createdAt: new Date("2026-04-19T10:00:00.000Z"),
};

const oldReadNotification = {
  ...readNotification,
  id: "notif-read-old",
  readAt: new Date("2026-03-01T10:00:00.000Z"),
  createdAt: new Date("2026-02-28T10:00:00.000Z"),
};

// ── Request builder helpers ───────────────────────────────────────────────────

function req(method: string, url: string, authHeader?: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

const userAuth = makeAuthHeader(USER_ID, "USER");

// ── Tests ─────────────────────────────────────────────────────────────────────

describe("Notification History API Integration", () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockUserFindUnique.mockResolvedValue(user);
  });

  describe("GET /api/notifications/history", () => {
    it("returns only read notifications within 30 days", async () => {
      mockFindMany.mockResolvedValueOnce([readNotification]);
      mockCount.mockResolvedValueOnce(1);

      const res = await getHistory(req("GET", "/api/notifications/history?page=1&limit=20", userAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data).toHaveLength(1);
      expect(body.data[0].readAt).not.toBeNull();
      expect(body.pagination.total).toBe(1);
      expect(body.filters.days).toBe(30);
    });

    it("includes older notifications when days parameter is increased", async () => {
      mockFindMany.mockResolvedValueOnce([readNotification, oldReadNotification]);
      mockCount.mockResolvedValueOnce(2);

      const res = await getHistory(req("GET", "/api/notifications/history?days=90", userAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data).toHaveLength(2);
      expect(body.filters.days).toBe(90);
    });

    it("returns empty array when no read notifications", async () => {
      mockFindMany.mockResolvedValueOnce([]);
      mockCount.mockResolvedValueOnce(0);

      const res = await getHistory(req("GET", "/api/notifications/history", userAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data).toEqual([]);
      expect(body.pagination.total).toBe(0);
    });

    it("respects pagination", async () => {
      mockFindMany.mockResolvedValueOnce([readNotification]);
      mockCount.mockResolvedValueOnce(5);

      const res = await getHistory(req("GET", "/api/notifications/history?page=1&limit=1", userAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.pagination.page).toBe(1);
      expect(body.pagination.limit).toBe(1);
      expect(body.pagination.total).toBe(5);
      expect(body.pagination.totalPages).toBe(5);
    });

    it("returns 401 without authentication", async () => {
      const res = await getHistory(req("GET", "/api/notifications/history"));
      expect(res.status).toBe(401);
    });
  });

  describe("DELETE /api/notifications/history", () => {
    it("deletes notifications older than 30 days", async () => {
      mockDeleteMany.mockResolvedValueOnce({ count: 2 });

      const res = await clearHistory(req("DELETE", "/api/notifications/history", userAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data.deletedCount).toBe(2);
    });

    it("returns 0 when no old notifications to delete", async () => {
      mockDeleteMany.mockResolvedValueOnce({ count: 0 });

      const res = await clearHistory(req("DELETE", "/api/notifications/history", userAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data.deletedCount).toBe(0);
    });

    it("returns 401 without authentication", async () => {
      const res = await clearHistory(req("DELETE", "/api/notifications/history"));
      expect(res.status).toBe(401);
    });
  });
});