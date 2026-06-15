/**
 * Unit tests for PUT /api/leads/{id}/status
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
  },
}));

import { PUT } from "@/app/api/leads/[id]/status/route";
import { makeAuthHeader } from "../../../helpers/jwt";
import { prisma } from "@/lib/prisma";

const mockLeadFindUnique = prisma.lead.findUnique as jest.Mock;
const mockLeadUpdate     = prisma.lead.update as jest.Mock;

const OWNER_ID    = "owner-111";
const AGENT_ID    = "agent-222";
const STRANGER_ID = "stranger-333";
const ADMIN_ID    = "admin-444";
const LEAD_ID     = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";

const ownerAuth    = makeAuthHeader(OWNER_ID, "OWNER");
const agentAuth    = makeAuthHeader(AGENT_ID, "SELLER");
const strangerAuth = makeAuthHeader(STRANGER_ID, "USER");
const adminAuth    = makeAuthHeader(ADMIN_ID, "ADMIN");

const mockLead = {
  id: LEAD_ID,
  assignedTo: AGENT_ID,
  listing: { ownerId: OWNER_ID },
};

const updatedLead = {
  id: LEAD_ID,
  status: "CONTACTED",
  score: "WARM",
  assignedTo: AGENT_ID,
  listingId: "listing-xxx",
  buyerId: "buyer-yyy",
  updatedAt: new Date(),
};

function buildRequest(id: string, body: unknown, auth?: string): [NextRequest, { params: Promise<{ id: string }> }] {
  return [
    new NextRequest(`http://localhost/api/leads/${id}/status`, {
      method: "PUT",
      headers: {
        "Content-Type": "application/json",
        ...(auth ? { authorization: auth } : {}),
      },
      body: JSON.stringify(body),
    }),
    { params: Promise.resolve({ id }) },
  ];
}

describe("PUT /api/leads/{id}/status", () => {
  beforeEach(() => jest.clearAllMocks());

  describe("Authentication", () => {
    it("returns 401 without auth", async () => {
      const [req, ctx] = buildRequest(LEAD_ID, { status: "CONTACTED" });
      expect((await PUT(req, ctx)).status).toBe(401);
    });
  });

  describe("Validation", () => {
    it("returns 422 for invalid status value", async () => {
      const [req, ctx] = buildRequest(LEAD_ID, { status: "INVALID_STATUS" }, ownerAuth);
      expect((await PUT(req, ctx)).status).toBe(422);
    });

    it("returns 422 for invalid score value", async () => {
      const [req, ctx] = buildRequest(LEAD_ID, { status: "NEW", score: "INVALID" }, ownerAuth);
      expect((await PUT(req, ctx)).status).toBe(422);
    });

    it("returns 400 for invalid JSON", async () => {
      const req = new NextRequest(`http://localhost/api/leads/${LEAD_ID}/status`, {
        method: "PUT",
        headers: { authorization: ownerAuth },
        body: "not-json",
      });
      expect((await PUT(req, { params: Promise.resolve({ id: LEAD_ID }) })).status).toBe(400);
    });
  });

  describe("Authorization", () => {
    it("returns 404 when lead not found", async () => {
      mockLeadFindUnique.mockResolvedValue(null);
      const [req, ctx] = buildRequest(LEAD_ID, { status: "CONTACTED" }, ownerAuth);
      expect((await PUT(req, ctx)).status).toBe(404);
    });

    it("returns 403 when caller is not owner, assignee or admin", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      const [req, ctx] = buildRequest(LEAD_ID, { status: "CONTACTED" }, strangerAuth);
      const res = await PUT(req, ctx);
      expect(res.status).toBe(403);
      expect((await res.json()).error).toContain("owner");
    });
  });

  describe("Success", () => {
    it("owner can update status and returns 200", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      mockLeadUpdate.mockResolvedValue(updatedLead);

      const [req, ctx] = buildRequest(LEAD_ID, { status: "CONTACTED", score: "WARM" }, ownerAuth);
      const res = await PUT(req, ctx);
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.data.status).toBe("CONTACTED");
      expect(body.message).toBe("Lead status updated successfully");
    });

    it("assigned agent can update status", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      mockLeadUpdate.mockResolvedValue(updatedLead);

      const [req, ctx] = buildRequest(LEAD_ID, { status: "SITE_VISIT" }, agentAuth);
      expect((await PUT(req, ctx)).status).toBe(200);
    });

    it("admin can update status", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      mockLeadUpdate.mockResolvedValue(updatedLead);

      const [req, ctx] = buildRequest(LEAD_ID, { status: "CLOSED" }, adminAuth);
      expect((await PUT(req, ctx)).status).toBe(200);
    });

    it("updates with score when provided", async () => {
      mockLeadFindUnique.mockResolvedValue(mockLead);
      mockLeadUpdate.mockResolvedValue(updatedLead);

      const [req, ctx] = buildRequest(LEAD_ID, { status: "NEGOTIATION", score: "HOT" }, ownerAuth);
      await PUT(req, ctx);

      expect(mockLeadUpdate).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({ status: "NEGOTIATION", score: "HOT" }),
        })
      );
    });
  });

  describe("Error handling", () => {
    it("returns 500 on database error", async () => {
      mockLeadFindUnique.mockRejectedValue(new Error("DB error"));
      const [req, ctx] = buildRequest(LEAD_ID, { status: "CONTACTED" }, ownerAuth);
      expect((await PUT(req, ctx)).status).toBe(500);
    });
  });
});
