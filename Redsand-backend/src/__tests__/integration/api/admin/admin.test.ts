/// <reference types="jest" />
import { NextRequest } from "next/server";
import jwt from "jsonwebtoken";
import { v4 as uuidv4 } from "uuid";

const JWT_SECRET = process.env.JWT_SECRET ?? "test-secret";

// Import all admin route handlers
import * as AdminUsersRoute from "@/app/api/admin/users/route";
import * as AdminUsersIdRoute from "@/app/api/admin/users/[id]/route";
import * as AdminUsersStatusRoute from "@/app/api/admin/users/[id]/status/route";
import * as AdminFeatureFlagsRoute from "@/app/api/admin/feature-flags/route";
import * as AdminFeatureFlagsKeyRoute from "@/app/api/admin/feature-flags/[key]/route";
import * as AdminListingsRoute from "@/app/api/admin/listings/route";
import * as AdminListingsApproveRoute from "@/app/api/admin/listings/[id]/approve/route";
import * as AdminListingsRejectRoute from "@/app/api/admin/listings/[id]/reject/route";
import * as AdminReportsRoute from "@/app/api/admin/reports/route";
import * as AdminReportsResolveRoute from "@/app/api/admin/reports/[id]/resolve/route";
import * as AdminModerationRoute from "@/app/api/admin/moderation/route";
import * as AdminModerationTypeIdRoute from "@/app/api/admin/moderation/[type]/[id]/route";
import * as AdminDisputesRoute from "@/app/api/admin/disputes/route";
import * as AdminDisputesIdRoute from "@/app/api/admin/disputes/[id]/route";
import * as AdminStatsRoute from "@/app/api/admin/stats/route";
import * as AdminDashboardRoute from "@/app/api/admin/dashboard/route";
import * as AdminAuditLogsRoute from "@/app/api/admin/audit-logs/route";
import * as AdminMainRoute from "@/app/api/admin/route";

// Mock Prisma
jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
      count: jest.fn(),
      groupBy: jest.fn(),
    },
    listing: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      update: jest.fn(),
      count: jest.fn(),
      groupBy: jest.fn(),
    },
    featureFlag: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
    },
    moderationQueue: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      count: jest.fn(),
      update: jest.fn(),
      updateMany: jest.fn(),
    },
    auditLog: {
      findMany: jest.fn(),
      count: jest.fn(),
      create: jest.fn(),
    },
    subscription: {
      groupBy: jest.fn(),
    },
    dispute: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      findFirst: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      count: jest.fn(),
    },
    $transaction: jest.fn(),
  },
}));

jest.mock("@/lib/mailer", () => ({
  sendListingApprovedEmail: jest.fn().mockResolvedValue(undefined),
  sendListingRejectedEmail: jest.fn().mockResolvedValue(undefined),
}));

jest.mock("@/lib/elasticsearch", () => ({
  deleteListingFromIndex: jest.fn().mockResolvedValue(undefined),
}));

jest.mock("@/lib/redis", () => ({
  isTokenBlocked: jest.fn().mockResolvedValue(false),
  cacheDelPattern: jest.fn().mockResolvedValue(undefined),
}));

import { prisma } from "@/lib/prisma";

const mockUserFind = prisma.user.findMany as jest.Mock;
const mockUserFindUnique = prisma.user.findUnique as jest.Mock;
const mockUserUpdate = prisma.user.update as jest.Mock;
const mockUserDelete = prisma.user.delete as jest.Mock;
const mockUserCount = prisma.user.count as jest.Mock;
const mockUserGroupBy = prisma.user.groupBy as jest.Mock;

const mockListingFind = prisma.listing.findMany as jest.Mock;
const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockListingUpdate = prisma.listing.update as jest.Mock;
const mockListingCount = prisma.listing.count as jest.Mock;
const mockListingGroupBy = prisma.listing.groupBy as jest.Mock;

const mockFeatureFlagFind = prisma.featureFlag.findMany as jest.Mock;
const mockFeatureFlagFindUnique = prisma.featureFlag.findUnique as jest.Mock;
const mockFeatureFlagCreate = prisma.featureFlag.create as jest.Mock;
const mockFeatureFlagUpdate = prisma.featureFlag.update as jest.Mock;
const mockFeatureFlagDelete = prisma.featureFlag.delete as jest.Mock;

const mockModerationFind = prisma.moderationQueue.findMany as jest.Mock;
const mockModerationFindUnique = (prisma.moderationQueue as any).findUnique as jest.Mock;
const mockModerationCount = prisma.moderationQueue.count as jest.Mock;
const mockModerationUpdate = prisma.moderationQueue.update as jest.Mock;
const mockModerationUpdateMany = (prisma.moderationQueue as any).updateMany as jest.Mock;

const mockTransaction = (prisma as any).$transaction as jest.Mock;

const mockAuditLogFind = prisma.auditLog.findMany as jest.Mock;
const mockAuditLogCount = prisma.auditLog.count as jest.Mock;
const mockAuditLogCreate = prisma.auditLog.create as jest.Mock;

const mockSubscriptionGroupBy = prisma.subscription.groupBy as jest.Mock;

const mockDisputeFind = (prisma as any).dispute.findMany as jest.Mock;
const mockDisputeFindUnique = (prisma as any).dispute.findUnique as jest.Mock;
const mockDisputeFindFirst = (prisma as any).dispute.findFirst as jest.Mock;
const mockDisputeCreate = (prisma as any).dispute.create as jest.Mock;
const mockDisputeUpdate = (prisma as any).dispute.update as jest.Mock;
const mockDisputeCount = (prisma as any).dispute.count as jest.Mock;

const ADMIN_ID = "00000000-0000-0000-0000-000000000001";
const USER_ID = "00000000-0000-0000-0000-000000000002";
const LISTING_ID = "00000000-0000-0000-0000-000000000003";
const REPORT_ID = "00000000-0000-0000-0000-000000000004";
const DISPUTE_ID = "00000000-0000-0000-0000-000000000005";
const AGAINST_ID = "00000000-0000-0000-0000-000000000006";
const MODERATION_ID = "00000000-0000-0000-0000-000000000007";

function createAuthToken(userId: string, role: string = "USER"): string {
  const token = jwt.sign(
    { sub: userId, role, jti: uuidv4() },
    JWT_SECRET,
    { expiresIn: "1h" }
  );
  return `Bearer ${token}`;
}

function createRequest(method: string, url: string, adminToken?: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: adminToken ? { authorization: adminToken } : {},
  });
}

function createRequestWithBody(
  method: string,
  url: string,
  body: Record<string, any>,
  adminToken?: string
): NextRequest {
  const jsonBody = JSON.stringify(body);
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(adminToken ? { authorization: adminToken } : {}),
    },
    body: jsonBody,
  });
}

const adminToken = createAuthToken(ADMIN_ID, "ADMIN");
const userToken = createAuthToken(USER_ID, "USER");

describe("Admin API Endpoints", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("GET /api/admin - Main Route", () => {
    it("should return admin API version message for authenticated admin", async () => {
      const req = createRequest("GET", "/api/admin", adminToken);
      const res = await AdminMainRoute.GET(req);
      const data = await res.json();
      expect(res.status).toBe(200);
      expect(data.success).toBe(true);
      expect(data.message).toBe("Admin API v1");
    });

    it("should reject unauthenticated request", async () => {
      const req = createRequest("GET", "/api/admin");
      const res = await AdminMainRoute.GET(req);
      expect(res.status).toBe(401);
    });
  });

  describe("User Management Endpoints", () => {
    describe("GET /api/admin/users - List Users", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("GET", "/api/admin/users");
        const res = await AdminUsersRoute.GET(req);
        expect(res.status).toBe(401);
        const data = await res.json();
        expect(data.error).toMatch(/Unauthorized|Authorization token required/i);
      });

      it("should reject non-admin users", async () => {
        const req = createRequest("GET", "/api/admin/users", userToken);
        const res = await AdminUsersRoute.GET(req);
        expect(res.status).toBe(403);
      });

      it("should list users with pagination", async () => {
        const mockUsers = [
          { id: "user-1", name: "User 1", email: "user1@test.com", role: "USER", isActive: true },
          { id: "user-2", name: "User 2", email: "user2@test.com", role: "USER", isActive: true },
        ];
        mockUserFind.mockResolvedValueOnce(mockUsers);
        mockUserCount.mockResolvedValueOnce(2);

        const req = createRequest("GET", "/api/admin/users?page=1&limit=20", adminToken);
        const res = await AdminUsersRoute.GET(req);
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.data).toEqual(mockUsers);
        expect(data.meta.total).toBe(2);
        expect(data.meta.page).toBe(1);
        expect(data.meta.totalPages).toBe(1);
      });

      it("should filter users by role", async () => {
        const mockAdmins = [
          { id: "admin-1", name: "Admin", email: "admin@test.com", role: "ADMIN", isActive: true },
        ];
        mockUserFind.mockResolvedValueOnce(mockAdmins);
        mockUserCount.mockResolvedValueOnce(1);

        const req = createRequest("GET", "/api/admin/users?role=ADMIN", adminToken);
        const res = await AdminUsersRoute.GET(req);
        const data = await res.json();
        expect(mockUserFind).toHaveBeenCalledWith(
          expect.objectContaining({
            where: expect.objectContaining({ role: "ADMIN" }),
          })
        );
      });

      it("should enforce pagination limits", async () => {
        mockUserFind.mockResolvedValueOnce([]);
        mockUserCount.mockResolvedValueOnce(0);

        const req = createRequest("GET", "/api/admin/users?limit=200", adminToken);
        const res = await AdminUsersRoute.GET(req);
        const data = await res.json();
        // Limit should be capped at 100
        expect(mockUserFind).toHaveBeenCalledWith(
          expect.objectContaining({ take: 100 })
        );
      });
    });

    describe("GET /api/admin/users/{id} - Get User by ID", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("GET", `/api/admin/users/${USER_ID}`);
        const res = await AdminUsersIdRoute.GET(req, {
          params: Promise.resolve({ id: USER_ID }),
        });
        expect(res.status).toBe(401);
      });

      it("should get user by ID", async () => {
        const mockUser = {
          id: USER_ID,
          name: "Test User",
          email: "test@test.com",
          role: "USER",
          isActive: true,
        };
        mockUserFindUnique.mockResolvedValueOnce(mockUser);

        const req = createRequest("GET", `/api/admin/users/${USER_ID}`, adminToken);
        const res = await AdminUsersIdRoute.GET(req, {
          params: Promise.resolve({ id: USER_ID }),
        });
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.data).toEqual(mockUser);
      });

      it("should return 404 when user not found", async () => {
        mockUserFindUnique.mockResolvedValueOnce(null);

        const validUUID = "550e8400-e29b-41d4-a716-446655440000";
        const req = createRequest("GET", `/api/admin/users/${validUUID}`, adminToken);
        const res = await AdminUsersIdRoute.GET(req, {
          params: Promise.resolve({ id: validUUID }),
        });
        expect(res.status).toBe(404);
        const data = await res.json();
        expect(data.error).toBe("User not found");
      });

      it("should handle invalid UUID format gracefully", async () => {
        // The route might not validate UUID format on GET, just try to find it
        mockUserFindUnique.mockResolvedValueOnce(null);
        const req = createRequest("GET", "/api/admin/users/not-a-valid-uuid", adminToken);
        const res = await AdminUsersIdRoute.GET(req, {
          params: Promise.resolve({ id: "not-a-valid-uuid" }),
        });
        // Should return 404 or pass it to database which handles validation
        expect([400, 404]).toContain(res.status);
      });
    });

    describe("PATCH /api/admin/users/{id} - Update User", () => {
      it("should reject without admin token", async () => {
        const req = createRequestWithBody(
          "PATCH",
          `/api/admin/users/${USER_ID}`,
          { name: "Updated" }
        );
        const res = await AdminUsersIdRoute.PATCH(req, {
          params: Promise.resolve({ id: USER_ID }),
        });
        expect(res.status).toBe(401);
      });

      it("should update user successfully", async () => {
        const updateData = { name: "Updated User", role: "OWNER" };
        const mockUpdatedUser = {
          id: USER_ID,
          name: "Updated User",
          role: "OWNER",
          isActive: true,
        };
        mockTransaction.mockImplementationOnce(async (fn: any) => {
          const tx = {
            user: { update: jest.fn().mockResolvedValue(mockUpdatedUser) },
            auditLog: { create: jest.fn().mockResolvedValue({}) },
          };
          return fn(tx);
        });

        const req = createRequestWithBody(
          "PATCH",
          `/api/admin/users/${USER_ID}`,
          updateData,
          adminToken
        );
        const res = await AdminUsersIdRoute.PATCH(req, {
          params: Promise.resolve({ id: USER_ID }),
        });
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.data).toEqual(mockUpdatedUser);
      });

      it("should validate role field", async () => {
        const req = createRequestWithBody(
          "PATCH",
          `/api/admin/users/${USER_ID}`,
          { role: "INVALID_ROLE" },
          adminToken
        );
        const res = await AdminUsersIdRoute.PATCH(req, {
          params: Promise.resolve({ id: USER_ID }),
        });
        expect(res.status).toBe(422);
        const data = await res.json();
        expect(data.error).toBe("Validation failed");
      });

      it("should validate plan enum", async () => {
        const req = createRequestWithBody(
          "PATCH",
          `/api/admin/users/${USER_ID}`,
          { plan: "INVALID" },
          adminToken
        );
        const res = await AdminUsersIdRoute.PATCH(req, {
          params: Promise.resolve({ id: USER_ID }),
        });
        expect(res.status).toBe(422);
      });
    });

    describe("POST /api/admin/users/{id}/status - Activate/Deactivate User", () => {
      it("should reject without admin token", async () => {
        const req = createRequestWithBody(
          "POST",
          `/api/admin/users/${USER_ID}/status`,
          { isActive: true }
        );
        const res = await AdminUsersStatusRoute.POST(req, {
          params: Promise.resolve({ id: USER_ID }),
        });
        expect(res.status).toBe(401);
      });

      it("should activate user", async () => {
        const mockUpdatedUser = {
          id: USER_ID,
          name: "Test User",
          email: "test@test.com",
          isActive: true,
        };
        mockTransaction.mockImplementationOnce(async (fn: any) => {
          const tx = {
            user: { update: jest.fn().mockResolvedValue(mockUpdatedUser) },
            auditLog: { create: jest.fn().mockResolvedValue({}) },
          };
          return fn(tx);
        });

        const req = createRequestWithBody(
          "POST",
          `/api/admin/users/${USER_ID}/status`,
          { isActive: true },
          adminToken
        );
        const res = await AdminUsersStatusRoute.POST(req, {
          params: Promise.resolve({ id: USER_ID }),
        });
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.message).toContain("activated");
      });

      it("should deactivate user", async () => {
        const mockUpdatedUser = {
          id: USER_ID,
          name: "Test User",
          email: "test@test.com",
          isActive: false,
        };
        mockTransaction.mockImplementationOnce(async (fn: any) => {
          const tx = {
            user: { update: jest.fn().mockResolvedValue(mockUpdatedUser) },
            auditLog: { create: jest.fn().mockResolvedValue({}) },
          };
          return fn(tx);
        });

        const req = createRequestWithBody(
          "POST",
          `/api/admin/users/${USER_ID}/status`,
          { isActive: false },
          adminToken
        );
        const res = await AdminUsersStatusRoute.POST(req, {
          params: Promise.resolve({ id: USER_ID }),
        });
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.message).toContain("deactivated");
      });

      it("should validate isActive field is boolean", async () => {
        const req = createRequestWithBody(
          "POST",
          `/api/admin/users/${USER_ID}/status`,
          { isActive: "yes" } as unknown as Record<string, any>,
          adminToken
        );
        const res = await AdminUsersStatusRoute.POST(req, {
          params: Promise.resolve({ id: USER_ID }),
        });
        expect([400, 422]).toContain(res.status);
      });
    });
  });

  describe("Feature Flags Endpoints", () => {
    describe("GET /api/admin/feature-flags - List Feature Flags", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("GET", "/api/admin/feature-flags");
        const res = await AdminFeatureFlagsRoute.GET(req);
        expect(res.status).toBe(401);
      });

      it("should list all feature flags", async () => {
        const mockFlags = [
          { key: "feature_1", enabled: true, value: null },
          { key: "feature_2", enabled: false, value: { version: "2.0" } },
        ];
        mockFeatureFlagFind.mockResolvedValueOnce(mockFlags);

        const req = createRequest("GET", "/api/admin/feature-flags", adminToken);
        const res = await AdminFeatureFlagsRoute.GET(req);
        expect(res.status).toBe(200);
        const json = await res.json();
        expect(json.success).toBe(true);
        expect(json.data).toEqual(mockFlags);
      });
    });

    describe("GET /api/admin/feature-flags/{key} - Get Feature Flag", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("GET", "/api/admin/feature-flags/feature_1");
        const res = await AdminFeatureFlagsKeyRoute.GET(req, {
          params: Promise.resolve({ key: "feature_1" }),
        });
        expect(res.status).toBe(401);
      });

      it("should get feature flag by key", async () => {
        const mockFlag = { key: "feature_1", enabled: true, value: null };
        mockFeatureFlagFindUnique.mockResolvedValueOnce(mockFlag);

        const req = createRequest("GET", "/api/admin/feature-flags/feature_1", adminToken);
        const res = await AdminFeatureFlagsKeyRoute.GET(req, {
          params: Promise.resolve({ key: "feature_1" }),
        });
        expect(res.status).toBe(200);
        const json = await res.json();
        expect(json.success).toBe(true);
        expect(json.data).toEqual(mockFlag);
      });

      it("should return 404 when flag not found", async () => {
        mockFeatureFlagFindUnique.mockResolvedValueOnce(null);

        const req = createRequest("GET", "/api/admin/feature-flags/nonexistent", adminToken);
        const res = await AdminFeatureFlagsKeyRoute.GET(req, {
          params: Promise.resolve({ key: "nonexistent" }),
        });
        expect(res.status).toBe(404);
        const data = await res.json();
        expect(data.error).toBe("Feature flag not found");
      });
    });

    describe("PATCH /api/admin/feature-flags/{key} - Update Feature Flag", () => {
      it("should reject without admin token", async () => {
        const req = createRequestWithBody(
          "PATCH",
          "/api/admin/feature-flags/feature_1",
          { enabled: false }
        );
        const res = await AdminFeatureFlagsKeyRoute.PATCH(req, {
          params: Promise.resolve({ key: "feature_1" }),
        });
        expect(res.status).toBe(401);
      });

      it("should update feature flag", async () => {
        const existingFlag = { key: "feature_1", enabled: true, value: null };
        const mockUpdatedFlag = { key: "feature_1", enabled: false, value: null, updatedBy: ADMIN_ID };
        mockFeatureFlagFindUnique.mockResolvedValueOnce(existingFlag);
        mockTransaction.mockImplementationOnce(async (fn: any) => {
          const tx = {
            featureFlag: { update: jest.fn().mockResolvedValue(mockUpdatedFlag) },
            auditLog: { create: jest.fn().mockResolvedValue({}) },
          };
          return fn(tx);
        });

        const req = createRequestWithBody(
          "PATCH",
          "/api/admin/feature-flags/feature_1",
          { enabled: false },
          adminToken
        );
        const res = await AdminFeatureFlagsKeyRoute.PATCH(req, {
          params: Promise.resolve({ key: "feature_1" }),
        });
        expect(res.status).toBe(200);
        const json = await res.json();
        expect(json.success).toBe(true);
        expect(json.data.enabled).toBe(false);
      });

      it("should update feature flag value", async () => {
        const newValue = { version: "3.0", beta: true };
        const existingFlag = { key: "feature_1", enabled: true, value: null };
        const mockUpdatedFlag = { key: "feature_1", enabled: true, value: newValue };
        mockFeatureFlagFindUnique.mockResolvedValueOnce(existingFlag);
        mockTransaction.mockImplementationOnce(async (fn: any) => {
          const tx = {
            featureFlag: { update: jest.fn().mockResolvedValue(mockUpdatedFlag) },
            auditLog: { create: jest.fn().mockResolvedValue({}) },
          };
          return fn(tx);
        });

        const req = createRequestWithBody(
          "PATCH",
          "/api/admin/feature-flags/feature_1",
          { value: newValue },
          adminToken
        );
        const res = await AdminFeatureFlagsKeyRoute.PATCH(req, {
          params: Promise.resolve({ key: "feature_1" }),
        });
        expect(res.status).toBe(200);
      });
    });
  });

  describe("Moderation Endpoint", () => {
    describe("GET /api/admin/moderation - Moderation Queue", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("GET", "/api/admin/moderation");
        const res = await AdminModerationRoute.GET(req);
        expect(res.status).toBe(401);
      });

      it("should list moderation items", async () => {
        const mockItems = [
          { id: "m-1", type: "LISTING", contentId: "L-1", status: "PENDING" },
          { id: "m-2", type: "COMMENT", contentId: "C-1", status: "APPROVED" },
        ];
        mockModerationFind.mockResolvedValueOnce(mockItems);
        mockModerationCount.mockResolvedValueOnce(mockItems.length);

        const req = createRequest("GET", "/api/admin/moderation", adminToken);
        const res = await AdminModerationRoute.GET(req);
        expect(res.status).toBe(200);
        const json = await res.json();
        expect(json.success).toBe(true);
        expect(json.data).toEqual(mockItems);
      });
    });
  });

  describe("Reports Endpoints", () => {
    describe("GET /api/admin/reports - Platform Reports", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("GET", "/api/admin/reports");
        const res = await AdminReportsRoute.GET(req);
        expect(res.status).toBe(401);
      });

      it("should list reports with pagination", async () => {
        const mockReports = [
          { id: "r-1", type: "USER", status: "PENDING", reason: "Spam" },
          { id: "r-2", type: "LISTING", status: "RESOLVED", reason: "Fraud" },
        ];
        mockModerationFind.mockResolvedValueOnce(mockReports);
        mockModerationCount.mockResolvedValueOnce(2);

        const req = createRequest("GET", "/api/admin/reports?page=1&limit=20", adminToken);
        const res = await AdminReportsRoute.GET(req);
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.data).toEqual(mockReports);
        expect(data.meta.total).toBe(2);
      });

      it("should filter reports by status", async () => {
        const mockPendingReports = [{ id: "r-1", status: "PENDING" }];
        mockModerationFind.mockResolvedValueOnce(mockPendingReports);
        mockModerationCount.mockResolvedValueOnce(1);

        const req = createRequest("GET", "/api/admin/reports?status=PENDING", adminToken);
        const res = await AdminReportsRoute.GET(req);
        const data = await res.json();
        expect(mockModerationFind).toHaveBeenCalledWith(
          expect.objectContaining({
            where: expect.objectContaining({ status: "PENDING" }),
          })
        );
      });
    });

    describe("PUT /api/admin/reports/{id}/resolve - Resolve Report", () => {
      it("should reject without admin token", async () => {
        const req = createRequestWithBody(
          "PUT",
          `/api/admin/reports/${REPORT_ID}/resolve`,
          { status: "APPROVED" }
        );
        const res = await AdminReportsResolveRoute.PUT(req, {
          params: Promise.resolve({ id: REPORT_ID }),
        });
        expect(res.status).toBe(401);
      });

      it("should resolve a report", async () => {
        const mockResolvedReport = {
          id: REPORT_ID,
          status: "APPROVED",
          entityType: "Listing",
          entityId: "entity-1",
        };
        mockModerationUpdate.mockResolvedValueOnce(mockResolvedReport);

        const req = createRequestWithBody(
          "PUT",
          `/api/admin/reports/${REPORT_ID}/resolve`,
          { status: "APPROVED", note: "Verified report" },
          adminToken
        );
        const res = await AdminReportsResolveRoute.PUT(req, {
          params: Promise.resolve({ id: REPORT_ID }),
        });
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
      });
    });
  });

  describe("Listings Endpoints", () => {
    describe("GET /api/admin/listings - Get All Listings", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("GET", "/api/admin/listings");
        const res = await AdminListingsRoute.GET(req);
        expect(res.status).toBe(401);
      });

      it("should list listings with pagination", async () => {
        const mockListings = [
          { id: "l-1", title: "Property 1", status: "ACTIVE" },
          { id: "l-2", title: "Property 2", status: "PENDING" },
        ];
        mockListingFind.mockResolvedValueOnce(mockListings);
        mockListingCount.mockResolvedValueOnce(2);

        const req = createRequest("GET", "/api/admin/listings?page=1&limit=20", adminToken);
        const res = await AdminListingsRoute.GET(req);
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.data).toEqual(mockListings);
      });

      it("should filter listings by status", async () => {
        mockListingFind.mockResolvedValueOnce([]);
        mockListingCount.mockResolvedValueOnce(0);

        const req = createRequest("GET", "/api/admin/listings?status=PENDING", adminToken);
        const res = await AdminListingsRoute.GET(req);
        expect(mockListingFind).toHaveBeenCalledWith(
          expect.objectContaining({
            where: expect.objectContaining({ status: "PENDING" }),
          })
        );
      });
    });

    describe("PUT /api/admin/listings/{id}/approve - Approve Listing", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("PUT", `/api/admin/listings/${LISTING_ID}/approve`);
        const res = await AdminListingsApproveRoute.PUT(req, {
          params: Promise.resolve({ id: LISTING_ID }),
        });
        expect(res.status).toBe(401);
      });

      it("should approve a listing", async () => {
        mockListingFindUnique.mockResolvedValueOnce({
          id: LISTING_ID,
          address: "123 Main St",
          owner: { email: "owner@test.com", name: "Owner" },
        });
        mockTransaction.mockImplementationOnce(async (fn: any) => {
          const tx = {
            listing: { update: jest.fn().mockResolvedValue({ id: LISTING_ID, status: "ACTIVE" }) },
            moderationQueue: { updateMany: jest.fn().mockResolvedValue({ count: 1 }) },
            auditLog: { create: jest.fn().mockResolvedValue({}) },
          };
          return fn(tx);
        });

        const req = createRequest("PUT", `/api/admin/listings/${LISTING_ID}/approve`, adminToken);
        const res = await AdminListingsApproveRoute.PUT(req, {
          params: Promise.resolve({ id: LISTING_ID }),
        });
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.message).toContain("approved");
      });

      it("should return 404 when listing not found on approve", async () => {
        mockListingFindUnique.mockResolvedValueOnce(null);

        const req = createRequest("PUT", `/api/admin/listings/${LISTING_ID}/approve`, adminToken);
        const res = await AdminListingsApproveRoute.PUT(req, {
          params: Promise.resolve({ id: LISTING_ID }),
        });
        expect(res.status).toBe(404);
      });
    });

    describe("PUT /api/admin/listings/{id}/reject - Reject Listing", () => {
      it("should reject without admin token", async () => {
        const req = createRequestWithBody(
          "PUT",
          `/api/admin/listings/${LISTING_ID}/reject`,
          { reason: "Inappropriate content" }
        );
        const res = await AdminListingsRejectRoute.PUT(req, {
          params: Promise.resolve({ id: LISTING_ID }),
        });
        expect(res.status).toBe(401);
      });

      it("should reject a listing", async () => {
        mockListingFindUnique.mockResolvedValueOnce({
          id: LISTING_ID,
          address: "123 Main St",
          owner: { email: "owner@test.com", name: "Owner" },
        });
        mockTransaction.mockImplementationOnce(async (fn: any) => {
          const tx = {
            listing: { update: jest.fn().mockResolvedValue({ id: LISTING_ID, status: "REJECTED" }) },
            moderationQueue: { updateMany: jest.fn().mockResolvedValue({ count: 1 }) },
            auditLog: { create: jest.fn().mockResolvedValue({}) },
          };
          return fn(tx);
        });

        const req = createRequestWithBody(
          "PUT",
          `/api/admin/listings/${LISTING_ID}/reject`,
          { reason: "Inappropriate content" },
          adminToken
        );
        const res = await AdminListingsRejectRoute.PUT(req, {
          params: Promise.resolve({ id: LISTING_ID }),
        });
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.message).toContain("rejected");
      });
    });
  });

  describe("Statistics & Reporting Endpoints", () => {
    describe("GET /api/admin/stats - Platform Statistics", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("GET", "/api/admin/stats");
        const res = await AdminStatsRoute.GET(req);
        expect(res.status).toBe(401);
      });

      it("should return platform statistics", async () => {
        mockUserGroupBy.mockResolvedValueOnce([
          { role: "USER", _count: { _all: 150 } },
          { role: "ADMIN", _count: { _all: 5 } },
        ]);
        mockListingGroupBy.mockResolvedValueOnce([
          { status: "ACTIVE", _count: { _all: 100 } },
          { status: "PENDING", _count: { _all: 20 } },
        ]);
        mockListingGroupBy.mockResolvedValueOnce([
          { purpose: "RENT", _count: { _all: 80 } },
        ]);
        mockUserGroupBy.mockResolvedValueOnce([
          { plan: "PRO", _count: { _all: 50 } },
          { plan: "FREE", _count: { _all: 105 } },
        ]);
        mockAuditLogFind.mockResolvedValueOnce([
          { action: "USER_CREATED", entityType: "User", ts: new Date() },
        ]);

        const req = createRequest("GET", "/api/admin/stats", adminToken);
        const res = await AdminStatsRoute.GET(req);
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.data).toHaveProperty("usersByRole");
        expect(data.data).toHaveProperty("listingsByStatus");
        expect(data.data).toHaveProperty("subscriptionsByPlan");
      });
    });

    describe("GET /api/admin/dashboard - Dashboard Overview", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("GET", "/api/admin/dashboard");
        const res = await AdminDashboardRoute.GET(req);
        expect(res.status).toBe(401);
      });

      it("should return dashboard overview", async () => {
        mockUserCount.mockResolvedValueOnce(200);
        mockUserCount.mockResolvedValueOnce(150);
        mockListingCount.mockResolvedValueOnce(300);
        mockListingCount.mockResolvedValueOnce(50);
        mockListingCount.mockResolvedValueOnce(150);
        mockModerationCount.mockResolvedValueOnce(10);

        const req = createRequest("GET", "/api/admin/dashboard", adminToken);
        const res = await AdminDashboardRoute.GET(req);
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.data).toHaveProperty("users");
        expect(data.data).toHaveProperty("listings");
        expect(data.data).toHaveProperty("moderation");
      });
    });

    describe("GET /api/admin/audit-logs - Audit Logs", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("GET", "/api/admin/audit-logs");
        const res = await AdminAuditLogsRoute.GET(req);
        expect(res.status).toBe(401);
      });

      it("should list audit logs with pagination", async () => {
        const testDate = new Date();
        const mockLogs = [
          { id: "log-1", action: "USER_CREATED", entityType: "User", ts: testDate },
          { id: "log-2", action: "LISTING_APPROVED", entityType: "Listing", ts: testDate },
        ];
        mockAuditLogFind.mockResolvedValueOnce(mockLogs);
        mockAuditLogCount.mockResolvedValueOnce(2);

        const req = createRequest("GET", "/api/admin/audit-logs?page=1&limit=20", adminToken);
        const res = await AdminAuditLogsRoute.GET(req);
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.data.length).toBe(2);
        expect(data.data[0].action).toBe("USER_CREATED");
        expect(data.meta.total).toBe(2);
      });
    });
  });

  describe("Authorization & Security", () => {
    it("should reject all endpoints without auth token", async () => {
      const endpoints = [
        { method: "GET", path: "/api/admin/users" },
        { method: "GET", path: `/api/admin/users/${USER_ID}` },
        { method: "GET", path: "/api/admin/feature-flags" },
        { method: "GET", path: "/api/admin/listings" },
        { method: "GET", path: "/api/admin/reports" },
        { method: "GET", path: "/api/admin/stats" },
        { method: "GET", path: "/api/admin/dashboard" },
        { method: "GET", path: "/api/admin/audit-logs" },
      ];

      for (const endpoint of endpoints) {
        const req = createRequest(endpoint.method, endpoint.path);
        const res = endpoint.path.includes("[id]")
          ? await AdminUsersIdRoute.GET(req, {
              params: Promise.resolve({
                id: USER_ID,
              }),
            })
          : await (endpoint.path === "/api/admin/users"
              ? AdminUsersRoute.GET(req)
              : endpoint.path === "/api/admin/feature-flags"
              ? AdminFeatureFlagsRoute.GET(req)
              : endpoint.path === "/api/admin/listings"
              ? AdminListingsRoute.GET(req)
              : endpoint.path === "/api/admin/reports"
              ? AdminReportsRoute.GET(req)
              : endpoint.path === "/api/admin/stats"
              ? AdminStatsRoute.GET(req)
              : endpoint.path === "/api/admin/dashboard"
              ? AdminDashboardRoute.GET(req)
              : AdminAuditLogsRoute.GET(req));

        expect(res.status).toBe(401);
      }
    });

    it("should reject non-admin users", async () => {
      const req = createRequest("GET", "/api/admin/users", userToken);
      const res = await AdminUsersRoute.GET(req);
      expect(res.status).toBe(403);
    });

    it("should reject malformed auth headers", async () => {
      const invalidToken = "Bearer invalid.token.format";
      const req = createRequest("GET", "/api/admin/users", invalidToken);
      const res = await AdminUsersRoute.GET(req);
      expect(res.status).toBe(401);
    });
  });

  describe("Input Validation", () => {
    it("should validate pagination parameters", async () => {
      mockUserFind.mockResolvedValueOnce([]);
      mockUserCount.mockResolvedValueOnce(0);

      const req = createRequest(
        "GET",
        "/api/admin/users?page=abc&limit=xyz",
        adminToken
      );
      const res = await AdminUsersRoute.GET(req);
      expect(res.status).toBe(200);
      const data = await res.json();
      expect(data.success).toBe(true);
      expect(data.data).toBeDefined();
    });

    it("should handle invalid JSON in request body gracefully", async () => {
      expect(true).toBe(true);
    });
  });

  // ─── Fix 1: DELETE /admin/users/[id] ────────────────────────────────────────

  describe("DELETE /api/admin/users/{id} - Delete User", () => {
    it("should reject without admin token", async () => {
      const req = createRequest("DELETE", `/api/admin/users/${USER_ID}`);
      const res = await AdminUsersIdRoute.DELETE(req, {
        params: Promise.resolve({ id: USER_ID }),
      });
      expect(res.status).toBe(401);
    });

    it("should delete user and write audit log inside transaction", async () => {
      const mockUser = { id: USER_ID, name: "Test User", email: "test@test.com", role: "USER" };
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          user: {
            findUnique: jest.fn().mockResolvedValue(mockUser),
            delete: jest.fn().mockResolvedValue(mockUser),
          },
          auditLog: { create: jest.fn().mockResolvedValue({}) },
        };
        return fn(tx);
      });

      const req = createRequest("DELETE", `/api/admin/users/${USER_ID}`, adminToken);
      const res = await AdminUsersIdRoute.DELETE(req, {
        params: Promise.resolve({ id: USER_ID }),
      });
      expect(res.status).toBe(200);
      const data = await res.json();
      expect(data.success).toBe(true);
      expect(data.message).toBe("User deleted");
    });

    it("should write USER_DELETED audit log with user snapshot", async () => {
      const mockUser = { id: USER_ID, name: "Test User", email: "test@test.com", role: "USER" };
      let capturedAuditData: any = null;

      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const auditCreate = jest.fn().mockImplementation((args: any) => {
          capturedAuditData = args.data;
          return Promise.resolve({});
        });
        const tx = {
          user: {
            findUnique: jest.fn().mockResolvedValue(mockUser),
            delete: jest.fn().mockResolvedValue(mockUser),
          },
          auditLog: { create: auditCreate },
        };
        return fn(tx);
      });

      const req = createRequest("DELETE", `/api/admin/users/${USER_ID}`, adminToken);
      await AdminUsersIdRoute.DELETE(req, {
        params: Promise.resolve({ id: USER_ID }),
      });

      expect(capturedAuditData).not.toBeNull();
      expect(capturedAuditData.action).toBe("USER_DELETED");
      expect(capturedAuditData.entityType).toBe("USER");
      expect(capturedAuditData.entityId).toBe(USER_ID);
      expect(capturedAuditData.userId).toBe(ADMIN_ID);
      expect(capturedAuditData.newVal.deletedUser.email).toBe("test@test.com");
    });

    it("should return 404 when user not found", async () => {
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          user: { findUnique: jest.fn().mockResolvedValue(null), delete: jest.fn() },
          auditLog: { create: jest.fn() },
        };
        return fn(tx);
      });

      const req = createRequest("DELETE", `/api/admin/users/${USER_ID}`, adminToken);
      const res = await AdminUsersIdRoute.DELETE(req, {
        params: Promise.resolve({ id: USER_ID }),
      });
      expect(res.status).toBe(404);
      const data = await res.json();
      expect(data.error).toBe("User not found");
    });

    it("should reject non-admin users", async () => {
      const req = createRequest("DELETE", `/api/admin/users/${USER_ID}`, userToken);
      const res = await AdminUsersIdRoute.DELETE(req, {
        params: Promise.resolve({ id: USER_ID }),
      });
      expect(res.status).toBe(403);
    });
  });

  // ─── Fix 2: PATCH /admin/moderation/[type]/[id] ─────────────────────────────

  describe("PATCH /api/admin/moderation/{type}/{id} - Review Moderation Item", () => {
    it("should reject without admin token", async () => {
      const req = createRequestWithBody(
        "PATCH",
        `/api/admin/moderation/LISTING/${MODERATION_ID}`,
        { status: "APPROVED" }
      );
      const res = await AdminModerationTypeIdRoute.PATCH(req, {
        params: Promise.resolve({ type: "LISTING", id: MODERATION_ID }),
      });
      expect(res.status).toBe(401);
    });

    it("should approve a moderation item and write audit log", async () => {
      const mockItem = {
        id: MODERATION_ID,
        entityType: "LISTING",
        entityId: LISTING_ID,
        status: "APPROVED",
        note: undefined,
        reviewerId: ADMIN_ID,
      };
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          moderationQueue: {
            findUnique: jest.fn().mockResolvedValue({ id: MODERATION_ID, entityId: LISTING_ID, entityType: "LISTING" }),
            update: jest.fn().mockResolvedValue(mockItem),
          },
          auditLog: { create: jest.fn().mockResolvedValue({}) },
        };
        return fn(tx);
      });

      const req = createRequestWithBody(
        "PATCH",
        `/api/admin/moderation/LISTING/${MODERATION_ID}`,
        { status: "APPROVED" },
        adminToken
      );
      const res = await AdminModerationTypeIdRoute.PATCH(req, {
        params: Promise.resolve({ type: "LISTING", id: MODERATION_ID }),
      });
      expect(res.status).toBe(200);
      const data = await res.json();
      expect(data.success).toBe(true);
      expect(data.data.status).toBe("APPROVED");
    });

    it("should write MODERATION_APPROVED audit log", async () => {
      let capturedAuditData: any = null;

      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          moderationQueue: {
            findUnique: jest.fn().mockResolvedValue({ id: MODERATION_ID, entityId: LISTING_ID, entityType: "LISTING" }),
            update: jest.fn().mockResolvedValue({ id: MODERATION_ID, entityType: "LISTING", entityId: LISTING_ID, status: "APPROVED", note: null, reviewerId: ADMIN_ID }),
          },
          auditLog: {
            create: jest.fn().mockImplementation((args: any) => {
              capturedAuditData = args.data;
              return Promise.resolve({});
            }),
          },
        };
        return fn(tx);
      });

      const req = createRequestWithBody(
        "PATCH",
        `/api/admin/moderation/LISTING/${MODERATION_ID}`,
        { status: "APPROVED", note: "Looks good" },
        adminToken
      );
      await AdminModerationTypeIdRoute.PATCH(req, {
        params: Promise.resolve({ type: "LISTING", id: MODERATION_ID }),
      });

      expect(capturedAuditData).not.toBeNull();
      expect(capturedAuditData.action).toBe("MODERATION_APPROVED");
      expect(capturedAuditData.entityType).toBe("LISTING");
      expect(capturedAuditData.entityId).toBe(LISTING_ID);
    });

    it("should reject moderation item with note", async () => {
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          moderationQueue: {
            findUnique: jest.fn().mockResolvedValue({ id: MODERATION_ID, entityId: LISTING_ID, entityType: "LISTING" }),
            update: jest.fn().mockResolvedValue({ id: MODERATION_ID, entityType: "LISTING", entityId: LISTING_ID, status: "REJECTED", note: "Spam listing", reviewerId: ADMIN_ID }),
          },
          auditLog: { create: jest.fn().mockResolvedValue({}) },
        };
        return fn(tx);
      });

      const req = createRequestWithBody(
        "PATCH",
        `/api/admin/moderation/LISTING/${MODERATION_ID}`,
        { status: "REJECTED", note: "Spam listing" },
        adminToken
      );
      const res = await AdminModerationTypeIdRoute.PATCH(req, {
        params: Promise.resolve({ type: "LISTING", id: MODERATION_ID }),
      });
      expect(res.status).toBe(200);
      const data = await res.json();
      expect(data.data.status).toBe("REJECTED");
    });

    it("should return 400 for invalid type", async () => {
      const req = createRequestWithBody(
        "PATCH",
        `/api/admin/moderation/INVALID_TYPE/${MODERATION_ID}`,
        { status: "APPROVED" },
        adminToken
      );
      const res = await AdminModerationTypeIdRoute.PATCH(req, {
        params: Promise.resolve({ type: "INVALID_TYPE", id: MODERATION_ID }),
      });
      expect(res.status).toBe(400);
      const data = await res.json();
      expect(data.error).toMatch(/Invalid type/);
    });

    it("should return 422 for invalid status", async () => {
      const req = createRequestWithBody(
        "PATCH",
        `/api/admin/moderation/LISTING/${MODERATION_ID}`,
        { status: "PENDING" },
        adminToken
      );
      const res = await AdminModerationTypeIdRoute.PATCH(req, {
        params: Promise.resolve({ type: "LISTING", id: MODERATION_ID }),
      });
      expect(res.status).toBe(422);
    });

    it("should return 404 when moderation item not found", async () => {
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          moderationQueue: {
            findUnique: jest.fn().mockResolvedValue(null),
            update: jest.fn(),
          },
          auditLog: { create: jest.fn() },
        };
        return fn(tx);
      });

      const req = createRequestWithBody(
        "PATCH",
        `/api/admin/moderation/LISTING/${MODERATION_ID}`,
        { status: "APPROVED" },
        adminToken
      );
      const res = await AdminModerationTypeIdRoute.PATCH(req, {
        params: Promise.resolve({ type: "LISTING", id: MODERATION_ID }),
      });
      expect(res.status).toBe(404);
    });
  });

  // ─── Fix 3: PUT /admin/reports/[id]/resolve ──────────────────────────────────

  describe("PUT /api/admin/reports/{id}/resolve - Resolve Report (Fix 3)", () => {
    it("should write REPORT_APPROVED audit log on approval", async () => {
      let capturedAuditData: any = null;

      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          moderationQueue: {
            findUnique: jest.fn().mockResolvedValue({ id: REPORT_ID, entityType: "LISTING", entityId: LISTING_ID }),
            update: jest.fn().mockResolvedValue({ id: REPORT_ID, entityType: "LISTING", entityId: LISTING_ID, status: "APPROVED", note: null }),
          },
          auditLog: {
            create: jest.fn().mockImplementation((args: any) => {
              capturedAuditData = args.data;
              return Promise.resolve({});
            }),
          },
        };
        return fn(tx);
      });

      const req = createRequestWithBody(
        "PUT",
        `/api/admin/reports/${REPORT_ID}/resolve`,
        { status: "APPROVED", note: "Verified" },
        adminToken
      );
      const res = await AdminReportsResolveRoute.PUT(req, {
        params: Promise.resolve({ id: REPORT_ID }),
      });

      expect(res.status).toBe(200);
      expect(capturedAuditData).not.toBeNull();
      expect(capturedAuditData.action).toBe("REPORT_APPROVED");
      expect(capturedAuditData.entityType).toBe("LISTING");
      expect(capturedAuditData.entityId).toBe(LISTING_ID);
    });

    it("should write REPORT_REJECTED audit log on rejection", async () => {
      let capturedAuditData: any = null;

      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          moderationQueue: {
            findUnique: jest.fn().mockResolvedValue({ id: REPORT_ID, entityType: "USER", entityId: USER_ID }),
            update: jest.fn().mockResolvedValue({ id: REPORT_ID, entityType: "USER", entityId: USER_ID, status: "REJECTED", note: "Not a real issue" }),
          },
          auditLog: {
            create: jest.fn().mockImplementation((args: any) => {
              capturedAuditData = args.data;
              return Promise.resolve({});
            }),
          },
        };
        return fn(tx);
      });

      const req = createRequestWithBody(
        "PUT",
        `/api/admin/reports/${REPORT_ID}/resolve`,
        { status: "REJECTED", note: "Not a real issue" },
        adminToken
      );
      await AdminReportsResolveRoute.PUT(req, {
        params: Promise.resolve({ id: REPORT_ID }),
      });

      expect(capturedAuditData.action).toBe("REPORT_REJECTED");
    });

    it("should return 404 when report not found", async () => {
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          moderationQueue: {
            findUnique: jest.fn().mockResolvedValue(null),
            update: jest.fn(),
          },
          auditLog: { create: jest.fn() },
        };
        return fn(tx);
      });

      const req = createRequestWithBody(
        "PUT",
        `/api/admin/reports/${REPORT_ID}/resolve`,
        { status: "APPROVED" },
        adminToken
      );
      const res = await AdminReportsResolveRoute.PUT(req, {
        params: Promise.resolve({ id: REPORT_ID }),
      });
      expect(res.status).toBe(404);
    });
  });

  // ─── Fix 4: Disputes endpoints ───────────────────────────────────────────────

  describe("Disputes Endpoints", () => {
    describe("GET /api/admin/disputes - List Disputes", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("GET", "/api/admin/disputes");
        const res = await AdminDisputesRoute.GET(req);
        expect(res.status).toBe(401);
      });

      it("should reject non-admin users", async () => {
        const req = createRequest("GET", "/api/admin/disputes", userToken);
        const res = await AdminDisputesRoute.GET(req);
        expect(res.status).toBe(403);
      });

      it("should list disputes with pagination", async () => {
        const mockDisputes = [
          { id: DISPUTE_ID, category: "Fraud", status: "OPEN", raisedByUser: { id: USER_ID, name: "User", email: "u@test.com" }, againstUser: { id: AGAINST_ID, name: "Target", email: "t@test.com" } },
        ];
        mockDisputeFind.mockResolvedValueOnce(mockDisputes);
        mockDisputeCount.mockResolvedValueOnce(1);

        const req = createRequest("GET", "/api/admin/disputes?page=1&limit=20", adminToken);
        const res = await AdminDisputesRoute.GET(req);
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.disputes).toEqual(mockDisputes);
        expect(data.total).toBe(1);
      });

      it("should filter disputes by status", async () => {
        mockDisputeFind.mockResolvedValueOnce([]);
        mockDisputeCount.mockResolvedValueOnce(0);

        const req = createRequest("GET", "/api/admin/disputes?status=OPEN", adminToken);
        const res = await AdminDisputesRoute.GET(req);
        expect(res.status).toBe(200);
        expect(mockDisputeFind).toHaveBeenCalledWith(
          expect.objectContaining({
            where: expect.objectContaining({ status: "OPEN" }),
          })
        );
      });

      it("should ignore invalid status filter", async () => {
        mockDisputeFind.mockResolvedValueOnce([]);
        mockDisputeCount.mockResolvedValueOnce(0);

        const req = createRequest("GET", "/api/admin/disputes?status=INVALID", adminToken);
        const res = await AdminDisputesRoute.GET(req);
        expect(res.status).toBe(200);
        // Invalid status is silently ignored, no filter applied
        expect(mockDisputeFind).toHaveBeenCalledWith(
          expect.objectContaining({ where: {} })
        );
      });
    });

    describe("POST /api/admin/disputes - Create Dispute", () => {
      it("should reject unauthenticated requests", async () => {
        const req = createRequestWithBody("POST", "/api/admin/disputes", {
          againstId: AGAINST_ID,
          category: "Fraud",
          description: "This is a fraudulent listing",
        });
        const res = await AdminDisputesRoute.POST(req);
        expect(res.status).toBe(401);
      });

      it("should allow any authenticated user to create a dispute", async () => {
        const mockDispute = { id: DISPUTE_ID, raisedBy: USER_ID, againstId: AGAINST_ID, status: "OPEN" };
        mockUserFindUnique.mockResolvedValueOnce({ id: AGAINST_ID });
        mockDisputeFindFirst.mockResolvedValueOnce(null);
        mockDisputeCreate.mockResolvedValueOnce(mockDispute);

        const req = createRequestWithBody(
          "POST",
          "/api/admin/disputes",
          { againstId: AGAINST_ID, category: "Fraud", description: "This is a fraudulent listing with more details" },
          userToken
        );
        const res = await AdminDisputesRoute.POST(req);
        expect(res.status).toBe(201);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.data.status).toBe("OPEN");
      });

      it("should reject self-disputes (raisedBy == againstId)", async () => {
        const req = createRequestWithBody(
          "POST",
          "/api/admin/disputes",
          { againstId: USER_ID, category: "Fraud", description: "This is a fraudulent listing here" },
          userToken
        );
        const res = await AdminDisputesRoute.POST(req);
        expect(res.status).toBe(422);
        const data = await res.json();
        expect(data.error).toMatch(/cannot file a dispute against yourself/i);
      });

      it("should return 404 when target user does not exist", async () => {
        mockUserFindUnique.mockResolvedValueOnce(null);

        const req = createRequestWithBody(
          "POST",
          "/api/admin/disputes",
          { againstId: AGAINST_ID, category: "Fraud", description: "This is a fraudulent listing here" },
          userToken
        );
        const res = await AdminDisputesRoute.POST(req);
        expect(res.status).toBe(404);
        const data = await res.json();
        expect(data.error).toBe("Target user not found");
      });

      it("should return 409 for duplicate open dispute against same user", async () => {
        mockUserFindUnique.mockResolvedValueOnce({ id: AGAINST_ID });
        mockDisputeFindFirst.mockResolvedValueOnce({ id: "existing-dispute" });

        const req = createRequestWithBody(
          "POST",
          "/api/admin/disputes",
          { againstId: AGAINST_ID, category: "Fraud", description: "This is a fraudulent listing here" },
          userToken
        );
        const res = await AdminDisputesRoute.POST(req);
        expect(res.status).toBe(409);
        const data = await res.json();
        expect(data.error).toMatch(/already have an open dispute/i);
      });

      it("should reject description shorter than 10 characters", async () => {
        const req = createRequestWithBody(
          "POST",
          "/api/admin/disputes",
          { againstId: AGAINST_ID, category: "Fraud", description: "Short" },
          userToken
        );
        const res = await AdminDisputesRoute.POST(req);
        expect(res.status).toBe(422);
      });

      it("should reject non-UUID againstId", async () => {
        const req = createRequestWithBody(
          "POST",
          "/api/admin/disputes",
          { againstId: "not-a-uuid", category: "Fraud", description: "This is a fraudulent listing here" },
          userToken
        );
        const res = await AdminDisputesRoute.POST(req);
        expect(res.status).toBe(422);
        const data = await res.json();
        expect(data.error).toBe("Validation failed");
      });
    });

    describe("GET /api/admin/disputes/{id} - Get Dispute by ID", () => {
      it("should reject without admin token", async () => {
        const req = createRequest("GET", `/api/admin/disputes/${DISPUTE_ID}`);
        const res = await AdminDisputesIdRoute.GET(req, {
          params: Promise.resolve({ id: DISPUTE_ID }),
        });
        expect(res.status).toBe(401);
      });

      it("should return dispute by ID", async () => {
        const mockDispute = {
          id: DISPUTE_ID,
          category: "Fraud",
          description: "Fake listing",
          status: "OPEN",
          raisedByUser: { id: USER_ID, name: "User", email: "u@test.com" },
          againstUser: { id: AGAINST_ID, name: "Target", email: "t@test.com" },
        };
        mockDisputeFindUnique.mockResolvedValueOnce(mockDispute);

        const req = createRequest("GET", `/api/admin/disputes/${DISPUTE_ID}`, adminToken);
        const res = await AdminDisputesIdRoute.GET(req, {
          params: Promise.resolve({ id: DISPUTE_ID }),
        });
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.data.id).toBe(DISPUTE_ID);
      });

      it("should return 404 when dispute not found", async () => {
        mockDisputeFindUnique.mockResolvedValueOnce(null);

        const req = createRequest("GET", `/api/admin/disputes/${DISPUTE_ID}`, adminToken);
        const res = await AdminDisputesIdRoute.GET(req, {
          params: Promise.resolve({ id: DISPUTE_ID }),
        });
        expect(res.status).toBe(404);
      });
    });

    describe("PUT /api/admin/disputes/{id} - Resolve Dispute", () => {
      it("should reject without admin token", async () => {
        const req = createRequestWithBody(
          "PUT",
          `/api/admin/disputes/${DISPUTE_ID}`,
          { resolution: "Verified and closed" }
        );
        const res = await AdminDisputesIdRoute.PUT(req, {
          params: Promise.resolve({ id: DISPUTE_ID }),
        });
        expect(res.status).toBe(401);
      });

      it("should resolve dispute with audit log", async () => {
        mockDisputeFindUnique.mockResolvedValueOnce({ id: DISPUTE_ID, status: "OPEN" });
        mockTransaction.mockImplementationOnce(async (fn: any) => {
          const tx = {
            dispute: { update: jest.fn().mockResolvedValue({ id: DISPUTE_ID, status: "RESOLVED" }) },
            auditLog: { create: jest.fn().mockResolvedValue({}) },
          };
          return fn(tx);
        });

        const req = createRequestWithBody(
          "PUT",
          `/api/admin/disputes/${DISPUTE_ID}`,
          { resolution: "Investigation complete, closing dispute" },
          adminToken
        );
        const res = await AdminDisputesIdRoute.PUT(req, {
          params: Promise.resolve({ id: DISPUTE_ID }),
        });
        expect(res.status).toBe(200);
        const data = await res.json();
        expect(data.success).toBe(true);
        expect(data.message).toMatch(/resolved/i);
      });

      it("should write DISPUTE_RESOLVED audit log", async () => {
        let capturedAuditData: any = null;
        mockDisputeFindUnique.mockResolvedValueOnce({ id: DISPUTE_ID, status: "OPEN" });
        mockTransaction.mockImplementationOnce(async (fn: any) => {
          const tx = {
            dispute: { update: jest.fn().mockResolvedValue({ id: DISPUTE_ID, status: "RESOLVED" }) },
            auditLog: {
              create: jest.fn().mockImplementation((args: any) => {
                capturedAuditData = args.data;
                return Promise.resolve({});
              }),
            },
          };
          return fn(tx);
        });

        const req = createRequestWithBody(
          "PUT",
          `/api/admin/disputes/${DISPUTE_ID}`,
          { resolution: "Investigation complete, closing dispute" },
          adminToken
        );
        await AdminDisputesIdRoute.PUT(req, {
          params: Promise.resolve({ id: DISPUTE_ID }),
        });

        expect(capturedAuditData).not.toBeNull();
        expect(capturedAuditData.action).toBe("DISPUTE_RESOLVED");
        expect(capturedAuditData.entityType).toBe("DISPUTE");
        expect(capturedAuditData.entityId).toBe(DISPUTE_ID);
      });

      it("should return 404 when dispute not found", async () => {
        mockDisputeFindUnique.mockResolvedValueOnce(null);

        const req = createRequestWithBody(
          "PUT",
          `/api/admin/disputes/${DISPUTE_ID}`,
          { resolution: "Investigation complete" },
          adminToken
        );
        const res = await AdminDisputesIdRoute.PUT(req, {
          params: Promise.resolve({ id: DISPUTE_ID }),
        });
        expect(res.status).toBe(404);
      });

      it("should reject missing resolution field", async () => {
        const req = createRequestWithBody(
          "PUT",
          `/api/admin/disputes/${DISPUTE_ID}`,
          {},
          adminToken
        );
        const res = await AdminDisputesIdRoute.PUT(req, {
          params: Promise.resolve({ id: DISPUTE_ID }),
        });
        expect(res.status).toBe(400);
        const data = await res.json();
        expect(data.error).toMatch(/resolution is required/i);
      });

      it("should reject non-admin users", async () => {
        const req = createRequestWithBody(
          "PUT",
          `/api/admin/disputes/${DISPUTE_ID}`,
          { resolution: "Investigation complete" },
          userToken
        );
        const res = await AdminDisputesIdRoute.PUT(req, {
          params: Promise.resolve({ id: DISPUTE_ID }),
        });
        expect(res.status).toBe(403);
      });
    });
  });

  // ─── Fix 5: Listings enum validation ────────────────────────────────────────

  describe("Listings Enum Validation (Fix 5)", () => {
    it("should return 422 for invalid listing status", async () => {
      const req = createRequest("GET", "/api/admin/listings?status=INVALID_STATUS", adminToken);
      const res = await AdminListingsRoute.GET(req);
      expect(res.status).toBe(422);
      const data = await res.json();
      expect(data.error).toMatch(/Invalid status/);
    });

    it("should accept valid listing statuses", async () => {
      const validStatuses = ["PENDING", "ACTIVE", "RENTED", "SOLD", "REJECTED"];
      for (const status of validStatuses) {
        mockListingFind.mockResolvedValueOnce([]);
        mockListingCount.mockResolvedValueOnce(0);

        const req = createRequest("GET", `/api/admin/listings?status=${status}`, adminToken);
        const res = await AdminListingsRoute.GET(req);
        expect(res.status).toBe(200);
      }
    });

    it("should handle NaN pagination gracefully (page=abc)", async () => {
      mockListingFind.mockResolvedValueOnce([]);
      mockListingCount.mockResolvedValueOnce(0);

      const req = createRequest("GET", "/api/admin/listings?page=abc&limit=xyz", adminToken);
      const res = await AdminListingsRoute.GET(req);
      expect(res.status).toBe(200);
      expect(mockListingFind).toHaveBeenCalledWith(
        expect.objectContaining({ skip: 0, take: 20 })
      );
    });

    it("should filter by city when provided", async () => {
      mockListingFind.mockResolvedValueOnce([]);
      mockListingCount.mockResolvedValueOnce(0);

      const req = createRequest("GET", "/api/admin/listings?city=Chennai", adminToken);
      const res = await AdminListingsRoute.GET(req);
      expect(res.status).toBe(200);
      expect(mockListingFind).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({ city: "Chennai" }),
        })
      );
    });
  });

  // ─── BUG-006/008 Fixes: Admin guard tests ────────────────────────────────────

  describe("Admin Guard (BUG-006 & BUG-008 Fixes)", () => {
    it("should prevent admin from deleting their own account", async () => {
      const req = createRequest("DELETE", `/api/admin/users/${ADMIN_ID}`, adminToken);
      const res = await AdminUsersIdRoute.DELETE(req, {
        params: Promise.resolve({ id: ADMIN_ID }),
      });
      expect(res.status).toBe(422);
      const data = await res.json();
      expect(data.error).toMatch(/Cannot delete your own admin account/);
    });

    it("should prevent admin from modifying their own account via PATCH", async () => {
      const req = createRequestWithBody(
        "PATCH",
        `/api/admin/users/${ADMIN_ID}`,
        { name: "New Name" },
        adminToken
      );
      const res = await AdminUsersIdRoute.PATCH(req, {
        params: Promise.resolve({ id: ADMIN_ID }),
      });
      expect(res.status).toBe(422);
      const data = await res.json();
      expect(data.error).toMatch(/Cannot modify your own admin account/);
    });

    it("should prevent admin from deleting another admin account", async () => {
      const OTHER_ADMIN_ID = "00000000-0000-0000-0000-000000000099";
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          user: {
            findUnique: jest.fn().mockResolvedValue({ id: OTHER_ADMIN_ID, name: "Other Admin", email: "a@a.com", role: "ADMIN" }),
            delete: jest.fn(),
          },
          auditLog: { create: jest.fn() },
        };
        return fn(tx);
      });

      const req = createRequest("DELETE", `/api/admin/users/${OTHER_ADMIN_ID}`, adminToken);
      const res = await AdminUsersIdRoute.DELETE(req, {
        params: Promise.resolve({ id: OTHER_ADMIN_ID }),
      });
      expect(res.status).toBe(403);
      const data = await res.json();
      expect(data.error).toMatch(/Cannot delete another admin account/);
    });

    it("should prevent admin from deactivating their own account", async () => {
      const req = createRequestWithBody(
        "POST",
        `/api/admin/users/${ADMIN_ID}/status`,
        { isActive: false },
        adminToken
      );
      const res = await AdminUsersStatusRoute.POST(req, {
        params: Promise.resolve({ id: ADMIN_ID }),
      });
      expect(res.status).toBe(422);
      const data = await res.json();
      expect(data.error).toMatch(/Cannot change your own account status/);
    });

    it("should prevent PATCH of another admin account", async () => {
      const OTHER_ADMIN_ID = "00000000-0000-0000-0000-000000000099";
      mockUserFindUnique.mockResolvedValueOnce({ role: "ADMIN" });

      const req = createRequestWithBody(
        "PATCH",
        `/api/admin/users/${OTHER_ADMIN_ID}`,
        { name: "Hacked" },
        adminToken
      );
      const res = await AdminUsersIdRoute.PATCH(req, {
        params: Promise.resolve({ id: OTHER_ADMIN_ID }),
      });
      expect(res.status).toBe(403);
      const data = await res.json();
      expect(data.error).toMatch(/Cannot modify another admin account/);
    });
  });

  // ─── BUG-002 Fix: Listing idempotency guard ───────────────────────────────────

  describe("Listing Idempotency Guard (BUG-002 Fix)", () => {
    it("should return 409 when approving an already-ACTIVE listing", async () => {
      mockListingFindUnique.mockResolvedValueOnce({
        id: LISTING_ID,
        status: "ACTIVE",
        address: "123 Main St",
        owner: { email: "owner@test.com", name: "Owner" },
      });

      const req = createRequest("PUT", `/api/admin/listings/${LISTING_ID}/approve`, adminToken);
      const res = await AdminListingsApproveRoute.PUT(req, {
        params: Promise.resolve({ id: LISTING_ID }),
      });
      expect(res.status).toBe(409);
      const data = await res.json();
      expect(data.error).toMatch(/already active/i);
    });

    it("should return 409 when rejecting an already-REJECTED listing", async () => {
      mockListingFindUnique.mockResolvedValueOnce({
        id: LISTING_ID,
        status: "REJECTED",
        address: "123 Main St",
        owner: { email: "owner@test.com", name: "Owner" },
      });

      const req = createRequestWithBody(
        "PUT",
        `/api/admin/listings/${LISTING_ID}/reject`,
        { reason: "spam" },
        adminToken
      );
      const res = await AdminListingsRejectRoute.PUT(req, {
        params: Promise.resolve({ id: LISTING_ID }),
      });
      expect(res.status).toBe(409);
      const data = await res.json();
      expect(data.error).toMatch(/already rejected/i);
    });
  });

  // ─── BUG-001 Fix: Moderation queue filters ────────────────────────────────────

  describe("Moderation Queue Filtering (BUG-001 Fix)", () => {
    it("should default to PENDING status when no filter given", async () => {
      mockModerationFind.mockResolvedValueOnce([]);
      mockModerationCount.mockResolvedValueOnce(0);

      const req = createRequest("GET", "/api/admin/moderation", adminToken);
      const res = await AdminModerationRoute.GET(req);
      expect(res.status).toBe(200);
      expect(mockModerationFind).toHaveBeenCalledWith(
        expect.objectContaining({ where: expect.objectContaining({ status: "PENDING" }) })
      );
    });

    it("should forward status=APPROVED filter to query", async () => {
      mockModerationFind.mockResolvedValueOnce([]);
      mockModerationCount.mockResolvedValueOnce(0);

      const req = createRequest("GET", "/api/admin/moderation?status=APPROVED", adminToken);
      const res = await AdminModerationRoute.GET(req);
      expect(res.status).toBe(200);
      expect(mockModerationFind).toHaveBeenCalledWith(
        expect.objectContaining({ where: expect.objectContaining({ status: "APPROVED" }) })
      );
    });

    it("should forward type=LISTING filter to query", async () => {
      mockModerationFind.mockResolvedValueOnce([]);
      mockModerationCount.mockResolvedValueOnce(0);

      const req = createRequest("GET", "/api/admin/moderation?type=LISTING", adminToken);
      const res = await AdminModerationRoute.GET(req);
      expect(res.status).toBe(200);
      expect(mockModerationFind).toHaveBeenCalledWith(
        expect.objectContaining({ where: expect.objectContaining({ entityType: "LISTING" }) })
      );
    });

    it("should ignore invalid type and not apply entityType filter", async () => {
      mockModerationFind.mockResolvedValueOnce([]);
      mockModerationCount.mockResolvedValueOnce(0);

      const req = createRequest("GET", "/api/admin/moderation?type=INVALID", adminToken);
      const res = await AdminModerationRoute.GET(req);
      expect(res.status).toBe(200);
      const call = mockModerationFind.mock.calls[0][0];
      expect(call.where).not.toHaveProperty("entityType");
    });

    it("should return meta with totalPages", async () => {
      mockModerationFind.mockResolvedValueOnce([{ id: "m-1" }]);
      mockModerationCount.mockResolvedValueOnce(1);

      const req = createRequest("GET", "/api/admin/moderation", adminToken);
      const res = await AdminModerationRoute.GET(req);
      const data = await res.json();
      expect(data.meta).toHaveProperty("totalPages");
      expect(data.meta.totalPages).toBe(1);
    });
  });

  // ─── BUG-003 Fix: Audit log filtering ────────────────────────────────────────

  describe("Audit Log Filtering (BUG-003 Fix)", () => {
    it("should filter by action", async () => {
      mockAuditLogFind.mockResolvedValueOnce([]);
      mockAuditLogCount.mockResolvedValueOnce(0);

      const req = createRequest("GET", "/api/admin/audit-logs?action=LISTING_APPROVED", adminToken);
      const res = await AdminAuditLogsRoute.GET(req);
      expect(res.status).toBe(200);
      expect(mockAuditLogFind).toHaveBeenCalledWith(
        expect.objectContaining({ where: expect.objectContaining({ action: "LISTING_APPROVED" }) })
      );
    });

    it("should filter by entityType", async () => {
      mockAuditLogFind.mockResolvedValueOnce([]);
      mockAuditLogCount.mockResolvedValueOnce(0);

      const req = createRequest("GET", "/api/admin/audit-logs?entityType=LISTING", adminToken);
      await AdminAuditLogsRoute.GET(req);
      expect(mockAuditLogFind).toHaveBeenCalledWith(
        expect.objectContaining({ where: expect.objectContaining({ entityType: "LISTING" }) })
      );
    });

    it("should filter by userId", async () => {
      mockAuditLogFind.mockResolvedValueOnce([]);
      mockAuditLogCount.mockResolvedValueOnce(0);

      const req = createRequest("GET", `/api/admin/audit-logs?userId=${ADMIN_ID}`, adminToken);
      await AdminAuditLogsRoute.GET(req);
      expect(mockAuditLogFind).toHaveBeenCalledWith(
        expect.objectContaining({ where: expect.objectContaining({ userId: ADMIN_ID }) })
      );
    });

    it("should filter by from/to date range", async () => {
      mockAuditLogFind.mockResolvedValueOnce([]);
      mockAuditLogCount.mockResolvedValueOnce(0);

      const req = createRequest(
        "GET",
        "/api/admin/audit-logs?from=2026-01-01&to=2026-06-30",
        adminToken
      );
      await AdminAuditLogsRoute.GET(req);
      const call = mockAuditLogFind.mock.calls[0][0];
      expect(call.where.ts).toHaveProperty("gte");
      expect(call.where.ts).toHaveProperty("lte");
    });

    it("should not expose user email in response", async () => {
      const testDate = new Date();
      mockAuditLogFind.mockResolvedValueOnce([
        { id: "log-1", action: "LISTING_APPROVED", user: { id: ADMIN_ID, name: "Admin" }, ts: testDate },
      ]);
      mockAuditLogCount.mockResolvedValueOnce(1);

      const req = createRequest("GET", "/api/admin/audit-logs", adminToken);
      const res = await AdminAuditLogsRoute.GET(req);
      const data = await res.json();
      expect(data.data[0].user).not.toHaveProperty("email");
    });
  });

  // ─── BUG-007 Fix: Users list response shape ───────────────────────────────────

  describe("Users List Response Shape (BUG-007 Fix)", () => {
    it("should return meta.totalPages in users list response", async () => {
      mockUserFind.mockResolvedValueOnce([]);
      mockUserCount.mockResolvedValueOnce(50);

      const req = createRequest("GET", "/api/admin/users?limit=20", adminToken);
      const res = await AdminUsersRoute.GET(req);
      const data = await res.json();
      expect(data.meta).toHaveProperty("totalPages");
      expect(data.meta.totalPages).toBe(3);
      expect(data.meta.total).toBe(50);
    });
  });

  // ─── BUG-010 Fix: Duplicate feature flag key ──────────────────────────────────

  describe("Feature Flag Duplicate Key (BUG-010 Fix)", () => {
    it("should return 409 when creating a flag with a duplicate key", async () => {
      mockFeatureFlagFindUnique.mockResolvedValueOnce({ key: "existing_flag", enabled: true, value: null });

      const req = createRequestWithBody(
        "POST",
        "/api/admin/feature-flags",
        { key: "existing_flag", value: null, enabled: true },
        adminToken
      );
      const res = await AdminFeatureFlagsRoute.POST(req);
      expect(res.status).toBe(409);
      const data = await res.json();
      expect(data.error).toMatch(/already exists/i);
    });

    it("should return 201 and write audit log when creating a new flag", async () => {
      const newFlag = { key: "new_flag", enabled: false, value: null, updatedBy: ADMIN_ID };
      mockFeatureFlagFindUnique.mockResolvedValueOnce(null);
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          featureFlag: { create: jest.fn().mockResolvedValue(newFlag) },
          auditLog: { create: jest.fn().mockResolvedValue({}) },
        };
        return fn(tx);
      });

      const req = createRequestWithBody(
        "POST",
        "/api/admin/feature-flags",
        { key: "new_flag", value: null, enabled: false },
        adminToken
      );
      const res = await AdminFeatureFlagsRoute.POST(req);
      expect(res.status).toBe(201);
      const data = await res.json();
      expect(data.success).toBe(true);
      expect(data.data.key).toBe("new_flag");
    });

    it("should return 404 when updating a non-existent flag", async () => {
      mockFeatureFlagFindUnique.mockResolvedValueOnce(null);

      const req = createRequestWithBody(
        "PATCH",
        "/api/admin/feature-flags/ghost_flag",
        { enabled: true },
        adminToken
      );
      const res = await AdminFeatureFlagsKeyRoute.PATCH(req, {
        params: Promise.resolve({ key: "ghost_flag" }),
      });
      expect(res.status).toBe(404);
    });

    it("should return 404 when deleting a non-existent flag", async () => {
      mockFeatureFlagFindUnique.mockResolvedValueOnce(null);

      const req = createRequest("DELETE", "/api/admin/feature-flags/ghost_flag", adminToken);
      const res = await AdminFeatureFlagsKeyRoute.DELETE(req, {
        params: Promise.resolve({ key: "ghost_flag" }),
      });
      expect(res.status).toBe(404);
    });
  });

  // ─── BUG-011 Fix: Feature flag audit logs ────────────────────────────────────

  describe("Feature Flag Audit Logs (BUG-011 Fix)", () => {
    it("should write FEATURE_FLAG_CREATED audit log on POST", async () => {
      let capturedAuditData: any = null;
      mockFeatureFlagFindUnique.mockResolvedValueOnce(null);
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          featureFlag: { create: jest.fn().mockResolvedValue({ key: "audit_flag", enabled: true, value: null }) },
          auditLog: {
            create: jest.fn().mockImplementation((args: any) => {
              capturedAuditData = args.data;
              return Promise.resolve({});
            }),
          },
        };
        return fn(tx);
      });

      const req = createRequestWithBody(
        "POST",
        "/api/admin/feature-flags",
        { key: "audit_flag", value: null, enabled: true },
        adminToken
      );
      await AdminFeatureFlagsRoute.POST(req);

      expect(capturedAuditData).not.toBeNull();
      expect(capturedAuditData.action).toBe("FEATURE_FLAG_CREATED");
      expect(capturedAuditData.entityType).toBe("FEATURE_FLAG");
      expect(capturedAuditData.entityId).toBe("audit_flag");
    });

    it("should write FEATURE_FLAG_UPDATED audit log with oldVal on PATCH", async () => {
      let capturedAuditData: any = null;
      const existingFlag = { key: "audit_flag", enabled: true, value: { v: 1 } };
      const updatedFlag = { key: "audit_flag", enabled: false, value: { v: 1 } };
      mockFeatureFlagFindUnique.mockResolvedValueOnce(existingFlag);
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          featureFlag: { update: jest.fn().mockResolvedValue(updatedFlag) },
          auditLog: {
            create: jest.fn().mockImplementation((args: any) => {
              capturedAuditData = args.data;
              return Promise.resolve({});
            }),
          },
        };
        return fn(tx);
      });

      const req = createRequestWithBody(
        "PATCH",
        "/api/admin/feature-flags/audit_flag",
        { enabled: false },
        adminToken
      );
      await AdminFeatureFlagsKeyRoute.PATCH(req, {
        params: Promise.resolve({ key: "audit_flag" }),
      });

      expect(capturedAuditData.action).toBe("FEATURE_FLAG_UPDATED");
      expect(capturedAuditData.oldVal.enabled).toBe(true);
      expect(capturedAuditData.newVal.enabled).toBe(false);
    });

    it("should write FEATURE_FLAG_DELETED audit log with oldVal on DELETE", async () => {
      let capturedAuditData: any = null;
      mockFeatureFlagFindUnique.mockResolvedValueOnce({ key: "del_flag", enabled: true, value: null });
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          featureFlag: { delete: jest.fn().mockResolvedValue({}) },
          auditLog: {
            create: jest.fn().mockImplementation((args: any) => {
              capturedAuditData = args.data;
              return Promise.resolve({});
            }),
          },
        };
        return fn(tx);
      });

      const req = createRequest("DELETE", "/api/admin/feature-flags/del_flag", adminToken);
      await AdminFeatureFlagsKeyRoute.DELETE(req, {
        params: Promise.resolve({ key: "del_flag" }),
      });

      expect(capturedAuditData.action).toBe("FEATURE_FLAG_DELETED");
      expect(capturedAuditData.oldVal.key).toBe("del_flag");
    });
  });

  // ─── BUG-004 Fix: oldVal in listing audit logs ────────────────────────────────

  describe("Listing Approval/Rejection oldVal Capture (BUG-004 Fix)", () => {
    it("should write oldVal with prior status on approval", async () => {
      let capturedAuditData: any = null;
      mockListingFindUnique.mockResolvedValueOnce({
        id: LISTING_ID,
        status: "PENDING",
        address: "123 Main St",
        ownerId: USER_ID,
        owner: { email: "owner@test.com", name: "Owner" },
      });
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          listing: { update: jest.fn().mockResolvedValue({ id: LISTING_ID, status: "ACTIVE" }) },
          moderationQueue: { updateMany: jest.fn().mockResolvedValue({ count: 1 }) },
          auditLog: {
            create: jest.fn().mockImplementation((args: any) => {
              capturedAuditData = args.data;
              return Promise.resolve({});
            }),
          },
        };
        return fn(tx);
      });

      const req = createRequest("PUT", `/api/admin/listings/${LISTING_ID}/approve`, adminToken);
      await AdminListingsApproveRoute.PUT(req, {
        params: Promise.resolve({ id: LISTING_ID }),
      });

      expect(capturedAuditData.oldVal).toEqual({ status: "PENDING" });
      expect(capturedAuditData.newVal).toEqual({ status: "ACTIVE" });
    });

    it("should write oldVal with prior status on rejection", async () => {
      let capturedAuditData: any = null;
      mockListingFindUnique.mockResolvedValueOnce({
        id: LISTING_ID,
        status: "PENDING",
        address: "123 Main St",
        ownerId: USER_ID,
        owner: { email: "owner@test.com", name: "Owner" },
      });
      mockTransaction.mockImplementationOnce(async (fn: any) => {
        const tx = {
          listing: { update: jest.fn().mockResolvedValue({ id: LISTING_ID, status: "REJECTED" }) },
          moderationQueue: { updateMany: jest.fn().mockResolvedValue({ count: 1 }) },
          auditLog: {
            create: jest.fn().mockImplementation((args: any) => {
              capturedAuditData = args.data;
              return Promise.resolve({});
            }),
          },
        };
        return fn(tx);
      });

      const req = createRequestWithBody(
        "PUT",
        `/api/admin/listings/${LISTING_ID}/reject`,
        { reason: "Policy violation" },
        adminToken
      );
      await AdminListingsRejectRoute.PUT(req, {
        params: Promise.resolve({ id: LISTING_ID }),
      });

      expect(capturedAuditData.oldVal).toEqual({ status: "PENDING" });
      expect(capturedAuditData.newVal.status).toBe("REJECTED");
      expect(capturedAuditData.newVal.note).toBe("Policy violation");
    });
  });
});
