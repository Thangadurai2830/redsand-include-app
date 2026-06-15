/**
 * Unit tests for POST /api/leads/assign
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
    lead: { findUnique: jest.fn(), update: jest.fn() },
    user: { findUnique: jest.fn() },
  },
}));

import { POST } from "@/app/api/leads/assign/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

const mockLeadFindUnique = prisma.lead.findUnique as jest.Mock;
const mockLeadUpdate     = prisma.lead.update as jest.Mock;
const mockUserFindUnique = prisma.user.findUnique as jest.Mock;

const OWNER_ID  = "owner-111";
const AGENT_ID  = "agent-222";
const BUYER_ID  = "buyer-333";
const ADMIN_ID  = "admin-444";
const LEAD_ID   = "aaaaaaaa-bbbb-cccc-dddd-000000000001";
const AGENT_UUID = "aaaaaaaa-bbbb-cccc-dddd-000000000002";

const ownerAuth = makeAuthHeader(OWNER_ID, "OWNER");
const adminAuth = makeAuthHeader(ADMIN_ID, "ADMIN");
const buyerAuth = makeAuthHeader(BUYER_ID, "USER");

const mockLead = {
  id: LEAD_ID,
  status: "NEW",
  assignedTo: null,
  listing: { ownerId: OWNER_ID },
};

const mockAgent = { id: AGENT_UUID, name: "Test Agent", role: "SELLER", isActive: true };

const updatedLead = {
  id: LEAD_ID,
  status: "NEW",
  score: "COLD",
  assignedTo: AGENT_UUID,
  listingId: "listing-xxx",
  updatedAt: new Date(),
  assignee: { id: AGENT_UUID, name: "Test Agent", email: "agent@test.com" },
};

function buildRequest(body: unknown, auth?: string): NextRequest {
  return new NextRequest("http://localhost/api/leads/assign", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(auth ? { authorization: auth } : {}),
    },
    body: JSON.stringify(body),
  });
}

describe("POST /api/leads/assign", () => {
  beforeEach(() => jest.clearAllMocks());

  describe("Authentication", () => {
    it("returns 401 without auth", async () => {
      expect((await POST(buildRequest({}))).status).toBe(401);
    });

    it("returns 401 for invalid token", async () => {
      expect((await POST(buildRequest({}, "Bearer bad.token"))).status).toBe(401);
    });
  });

  describe("Validation", () => {
    it("returns 400 for invalid JSON", async () => {
      const req = new NextRequest("http://localhost/api/leads/assign", {
        method: "POST",
        headers: { authorization: ownerAuth },
        body: "not-json",
      });
      expect((await POST(req)).status).toBe(400);
    });

    it("returns 422 when leadId is missing", async () => {
      const res = await POST(buildRequest({ agentId: AGENT_UUID }, ownerAuth));
      expect(res.status).toBe(422);
      expect((await res.json()).details.leadId).toBeDefined();
    });

    it("returns 422 when agentId is not a valid UUID", async () => {
      const res = await POST(buildRequest({ leadId: LEAD_ID, agentId: "bad-id" }, ownerAuth));
      expect(res.status).toBe(422);
    });
  });

  describe("Authorization", () => {
    it("returns 404 when lead not found", async () => {
      mockLeadFindUnique.mockResolvedValue(null);
      const res = await POST(buildRequest({ leadId: LEAD_ID, agentId: AGENT_UUID }, ownerAuth));
      expect(res.status).toBe(404);
      expect((await res.json()).error).toBe("Lead not found");
    });

    it("returns 403 when caller is not owner or admin", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      const res = await POST(buildRequest({ leadId: LEAD_ID, agentId: AGENT_UUID }, buyerAuth));
      expect(res.status).toBe(403);
      expect((await res.json()).error).toContain("only the listing owner or admin");
    });

    it("returns 404 when assignee user not found", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      mockUserFindUnique.mockResolvedValue(null);
      const res = await POST(buildRequest({ leadId: LEAD_ID, agentId: AGENT_UUID }, ownerAuth));
      expect(res.status).toBe(404);
      expect((await res.json()).error).toBe("Assignee user not found");
    });

    it("returns 400 when assignee is inactive", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      mockUserFindUnique.mockResolvedValue({ ...mockAgent, isActive: false });
      const res = await POST(buildRequest({ leadId: LEAD_ID, agentId: AGENT_UUID }, ownerAuth));
      expect(res.status).toBe(400);
      expect((await res.json()).error).toBe("Assignee account is inactive");
    });
  });

  describe("Success", () => {
    it("owner can assign lead and returns 200", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      mockUserFindUnique.mockResolvedValue(mockAgent);
      mockLeadUpdate.mockResolvedValue(updatedLead);

      const res = await POST(buildRequest({ leadId: LEAD_ID, agentId: AGENT_UUID }, ownerAuth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data.assignee.name).toBe("Test Agent");
      expect(body.message).toContain("Test Agent");
    });

    it("admin can assign lead regardless of listing ownership", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      mockUserFindUnique.mockResolvedValue(mockAgent);
      mockLeadUpdate.mockResolvedValue(updatedLead);

      const res = await POST(buildRequest({ leadId: LEAD_ID, agentId: AGENT_UUID }, adminAuth));
      expect(res.status).toBe(200);
    });
  });

  describe("Error handling", () => {
    it("returns 500 on database error", async () => {
      mockLeadFindUnique.mockRejectedValue(new Error("DB error"));
      expect((await POST(buildRequest({ leadId: LEAD_ID, agentId: AGENT_UUID }, ownerAuth))).status).toBe(500);
    });
  });
});
