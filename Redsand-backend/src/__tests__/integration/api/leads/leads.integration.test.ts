/**
 * Integration tests for Leads API:
 *   POST /api/leads              — create a lead
 *   POST /api/leads/assign       — assign a lead to an agent
 *   PUT  /api/leads/{id}/status  — update lead status
 */

import { NextRequest } from "next/server";

jest.mock("../../../helpers/jwt", () => {
  const jwt = require("jsonwebtoken");
  return {
    makeAuthHeader: (sub: string, role = "USER") =>
      `Bearer ${jwt.sign({ sub, role, jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`,
  };
});

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: { findUnique: jest.fn() },
    lead:    { findUnique: jest.fn(), findFirst: jest.fn(), update: jest.fn() },
    user:    { findUnique: jest.fn() },
    $transaction: jest.fn(),
  },
}));

import { POST as createLead }  from "@/app/api/leads/route";
import { POST as assignLead }  from "@/app/api/leads/assign/route";
import { PUT  as updateStatus } from "@/app/api/leads/[id]/status/route";
import { makeAuthHeader }       from "../../../helpers/jwt";
import { prisma }               from "@/lib/prisma";

const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockLeadFindUnique    = prisma.lead.findUnique as jest.Mock;
const mockLeadFindFirst     = prisma.lead.findFirst as jest.Mock;
const mockLeadUpdate        = prisma.lead.update as jest.Mock;
const mockUserFindUnique    = prisma.user.findUnique as jest.Mock;
const mockTransaction       = prisma.$transaction as jest.Mock;

const BUYER_ID   = "buyer-integration-001";
const OWNER_ID   = "owner-integration-002";
const AGENT_ID   = "agent-integration-003";
const ADMIN_ID   = "admin-integration-004";
const LISTING_ID = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
const LEAD_ID    = "bbbbbbbb-cccc-dddd-eeee-ffffffffffff";
const AGENT_UUID = "cccccccc-dddd-eeee-ffff-aaaaaaaaaaaa";

const buyerAuth = makeAuthHeader(BUYER_ID, "USER");
const ownerAuth = makeAuthHeader(OWNER_ID, "OWNER");
const adminAuth = makeAuthHeader(ADMIN_ID, "ADMIN");

const activeListing = { id: LISTING_ID, ownerId: OWNER_ID, status: "ACTIVE", city: "Mumbai", locality: "Andheri" };
const createdLead   = { id: LEAD_ID, listingId: LISTING_ID, buyerId: BUYER_ID, status: "NEW", score: "COLD", assignedTo: null, createdAt: new Date() };
const activeAgent   = { id: AGENT_UUID, name: "Test Agent", role: "SELLER", isActive: true };
const mockLead      = { id: LEAD_ID, assignedTo: null, listing: { ownerId: OWNER_ID } };
const updatedLead   = { id: LEAD_ID, status: "CONTACTED", score: "WARM", assignedTo: null, listingId: LISTING_ID, buyerId: BUYER_ID, updatedAt: new Date() };
const assignedLead  = { id: LEAD_ID, status: "NEW", score: "COLD", assignedTo: AGENT_UUID, listingId: LISTING_ID, updatedAt: new Date(), assignee: { id: AGENT_UUID, name: "Test Agent", email: "agent@test.com" } };

function req(method: string, url: string, body?: unknown, auth?: string): NextRequest {
  return new NextRequest(`http://localhost${url}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(auth ? { authorization: auth } : {}),
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

const statusParams = (id: string) => ({ params: Promise.resolve({ id }) });

describe("Leads API Integration", () => {
  beforeEach(() => jest.clearAllMocks());

  // ── 1. Create lead ─────────────────────────────────────────────────────────

  describe("POST /api/leads", () => {
    it("buyer creates lead on active listing — returns 201", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockLeadFindFirst.mockResolvedValue(null);
      mockTransaction.mockImplementation(async (fn: any) =>
        fn({
          lead: { create: jest.fn().mockResolvedValue(createdLead) },
          notification: { create: jest.fn().mockResolvedValue({}) },
        })
      );

      const res = await createLead(req("POST", "/api/leads", { listingId: LISTING_ID }, buyerAuth));
      const body = await res.json();

      expect(res.status).toBe(201);
      expect(body.data.status).toBe("NEW");
      expect(body.data.score).toBe("COLD");
    });

    it("returns 400 when listing is PENDING", async () => {
      mockListingFindUnique.mockResolvedValue({ ...activeListing, status: "PENDING" });
      expect((await createLead(req("POST", "/api/leads", { listingId: LISTING_ID }, buyerAuth))).status).toBe(400);
    });

    it("returns 409 on duplicate lead", async () => {
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockLeadFindFirst.mockResolvedValue({ id: "existing-lead" });
      const res = await createLead(req("POST", "/api/leads", { listingId: LISTING_ID }, buyerAuth));
      expect(res.status).toBe(409);
      expect((await res.json()).data.leadId).toBe("existing-lead");
    });

    it("returns 401 without token", async () => {
      expect((await createLead(req("POST", "/api/leads", { listingId: LISTING_ID }))).status).toBe(401);
    });
  });

  // ── 2. Assign lead ─────────────────────────────────────────────────────────

  describe("POST /api/leads/assign", () => {
    it("owner assigns lead to agent — returns 200", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      mockUserFindUnique.mockResolvedValue(activeAgent);
      mockLeadUpdate.mockResolvedValue(assignedLead);

      const res = await assignLead(req("POST", "/api/leads/assign",
        { leadId: LEAD_ID, agentId: AGENT_UUID }, ownerAuth
      ));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data.assignee.name).toBe("Test Agent");
      expect(body.message).toContain("Test Agent");
    });

    it("admin assigns lead — returns 200", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      mockUserFindUnique.mockResolvedValue(activeAgent);
      mockLeadUpdate.mockResolvedValue(assignedLead);

      expect((await assignLead(req("POST", "/api/leads/assign",
        { leadId: LEAD_ID, agentId: AGENT_UUID }, adminAuth
      ))).status).toBe(200);
    });

    it("returns 403 when non-owner tries to assign", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      expect((await assignLead(req("POST", "/api/leads/assign",
        { leadId: LEAD_ID, agentId: AGENT_UUID }, buyerAuth
      ))).status).toBe(403);
    });

    it("returns 422 when leadId has trailing space", async () => {
      const res = await assignLead(req("POST", "/api/leads/assign",
        { leadId: `${LEAD_ID} `, agentId: AGENT_UUID }, ownerAuth
      ));
      expect(res.status).toBe(422);
    });
  });

  // ── 3. Update status ───────────────────────────────────────────────────────

  describe("PUT /api/leads/{id}/status", () => {
    it("owner updates status to CONTACTED — returns 200", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      mockLeadUpdate.mockResolvedValue(updatedLead);

      const res = await updateStatus(
        req("PUT", `/api/leads/${LEAD_ID}/status`, { status: "CONTACTED", score: "WARM" }, ownerAuth),
        statusParams(LEAD_ID)
      );
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.data.status).toBe("CONTACTED");
      expect(body.message).toBe("Lead status updated successfully");
    });

    it("returns 422 for invalid status value", async () => {
      const res = await updateStatus(
        req("PUT", `/api/leads/${LEAD_ID}/status`, { status: "FLYING" }, ownerAuth),
        statusParams(LEAD_ID)
      );
      expect(res.status).toBe(422);
    });

    it("returns 403 for unauthorized user", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      const stranger = makeAuthHeader("stranger-999", "USER");
      expect((await updateStatus(
        req("PUT", `/api/leads/${LEAD_ID}/status`, { status: "NEW" }, stranger),
        statusParams(LEAD_ID)
      )).status).toBe(403);
    });
  });

  // ── 4. Full workflow ───────────────────────────────────────────────────────

  describe("Full workflow: create → assign → progress status", () => {
    it("completes full lead lifecycle", async () => {
      // Create
      mockListingFindUnique.mockResolvedValue(activeListing);
      mockLeadFindFirst.mockResolvedValue(null);
      mockTransaction.mockImplementation(async (fn: any) =>
        fn({
          lead: { create: jest.fn().mockResolvedValue(createdLead) },
          notification: { create: jest.fn().mockResolvedValue({}) },
        })
      );
      expect((await createLead(req("POST", "/api/leads", { listingId: LISTING_ID }, buyerAuth))).status).toBe(201);

      jest.clearAllMocks();

      // Assign
      mockLeadFindUnique.mockResolvedValue(mockLead);
      mockUserFindUnique.mockResolvedValue(activeAgent);
      mockLeadUpdate.mockResolvedValue(assignedLead);
      expect((await assignLead(req("POST", "/api/leads/assign",
        { leadId: LEAD_ID, agentId: AGENT_UUID }, ownerAuth
      ))).status).toBe(200);

      jest.clearAllMocks();

      // Progress: NEW → CONTACTED → SITE_VISIT → CLOSED
      const statuses = ["CONTACTED", "SITE_VISIT", "CLOSED"];
      for (const status of statuses) {
        mockLeadFindUnique.mockResolvedValue(mockLead);
        mockLeadUpdate.mockResolvedValue({ ...updatedLead, status });
        expect((await updateStatus(
          req("PUT", `/api/leads/${LEAD_ID}/status`, { status }, ownerAuth),
          statusParams(LEAD_ID)
        )).status).toBe(200);
        jest.clearAllMocks();
      }
    });
  });

  // ── 5. Auth boundary ───────────────────────────────────────────────────────

  describe("Auth boundary — all routes require valid token", () => {
    it("POST /api/leads returns 401", async () => {
      expect((await createLead(req("POST", "/api/leads", { listingId: LISTING_ID }))).status).toBe(401);
    });
    it("POST /api/leads/assign returns 401", async () => {
      expect((await assignLead(req("POST", "/api/leads/assign", {}))).status).toBe(401);
    });
    it("PUT /api/leads/{id}/status returns 401", async () => {
      expect((await updateStatus(req("PUT", `/api/leads/${LEAD_ID}/status`, { status: "NEW" }), statusParams(LEAD_ID))).status).toBe(401);
    });
  });
});
