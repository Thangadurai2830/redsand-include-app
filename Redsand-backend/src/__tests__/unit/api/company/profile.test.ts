import { NextRequest } from "next/server";
import { GET, POST, PUT } from "@/app/api/company/route";
import { COMPANY_USER_ID, mockCompanyRow } from "../../../helpers/mockCompany";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: { findUnique: jest.fn() },
    company: { findUnique: jest.fn(), upsert: jest.fn(), update: jest.fn() },
  },
}));

import { prisma } from "@/lib/prisma";

const jwt = require("jsonwebtoken");
const companyAuth = `Bearer ${jwt.sign({ sub: COMPANY_USER_ID, role: "COMPANY", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
const ownerAuth = `Bearer ${jwt.sign({ sub: "owner-456", role: "OWNER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;

const mockUserFindUnique = prisma.user.findUnique as jest.Mock;
const mockCompanyUpsert = prisma.company.upsert as jest.Mock;
const mockCompanyFindUnique = prisma.company.findUnique as jest.Mock;
const mockCompanyUpdate = prisma.company.update as jest.Mock;

const activeUser = { isActive: true, name: "Shree" };

function req(method: string, body?: unknown) {
  return new NextRequest("http://localhost/api/company", {
    method,
    headers: {
      "Content-Type": "application/json",
      authorization: companyAuth,
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

function reqNoAuth(method = "GET") {
  return new NextRequest("http://localhost/api/company", { method });
}

function reqWrongRole(method = "GET", body?: unknown) {
  return new NextRequest("http://localhost/api/company", {
    method,
    headers: { "Content-Type": "application/json", authorization: ownerAuth },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

// ── GET /api/company ──────────────────────────────────────────────────────────
describe("GET /api/company", () => {
  beforeEach(() => {
    mockUserFindUnique.mockResolvedValue(activeUser);
    mockCompanyUpsert.mockResolvedValue({});
    mockCompanyFindUnique.mockResolvedValue(mockCompanyRow);
  });

  it("returns 401 when no auth header", async () => {
    const res = await GET(reqNoAuth());
    expect(res.status).toBe(401);
  });

  it("returns 401 for invalid token", async () => {
    const r = new NextRequest("http://localhost/api/company", {
      headers: { authorization: "Bearer bad-token" },
    });
    const res = await GET(r);
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await GET(reqWrongRole());
    expect(res.status).toBe(403);
  });

  it("returns 404 when user not found", async () => {
    mockUserFindUnique.mockResolvedValue(null);
    const res = await GET(req("GET"));
    expect(res.status).toBe(404);
  });

  it("returns 403 when account is disabled", async () => {
    mockUserFindUnique.mockResolvedValue({ isActive: false, name: "Shree" });
    const res = await GET(req("GET"));
    expect(res.status).toBe(403);
    const json = await res.json();
    expect(json.error).toBe("Account is disabled");
  });

  it("returns 200 with company data", async () => {
    const res = await GET(req("GET"));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.data.id).toBe(mockCompanyRow.id);
    expect(json.data.name).toBe(mockCompanyRow.name);
    expect(json.data.reraId).toBe(mockCompanyRow.reraId);
    expect(json.data.user.email).toBe(mockCompanyRow.user.email);
    expect(json.data._count).toEqual(mockCompanyRow._count);
  });

  it("auto-upserts company row on GET", async () => {
    await GET(req("GET"));
    expect(mockCompanyUpsert).toHaveBeenCalledWith(
      expect.objectContaining({ where: { userId: COMPANY_USER_ID } })
    );
  });

  it("returns 500 on db error", async () => {
    mockUserFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await GET(req("GET"));
    expect(res.status).toBe(500);
  });
});

// ── POST /api/company ─────────────────────────────────────────────────────────
describe("POST /api/company", () => {
  beforeEach(() => {
    mockUserFindUnique.mockResolvedValue(activeUser);
    mockCompanyUpsert.mockResolvedValue(mockCompanyRow);
  });

  it("returns 401 when no auth header", async () => {
    const res = await POST(reqNoAuth("POST"));
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await POST(reqWrongRole("POST", {}));
    expect(res.status).toBe(403);
  });

  it("returns 422 for invalid logo URL", async () => {
    const res = await POST(req("POST", { name: "Shree Builders", logo: "not-a-url" }));
    expect(res.status).toBe(422);
    const json = await res.json();
    expect(json.error).toBe("Validation failed");
  });

  it("returns 201 and creates company profile", async () => {
    const res = await POST(req("POST", { name: "Shree Builders", reraId: "RERA12345" }));
    expect(res.status).toBe(201);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.message).toBe("Company profile saved successfully");
  });

  it("returns 500 on db error", async () => {
    mockUserFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await POST(req("POST", { name: "Shree Builders" }));
    expect(res.status).toBe(500);
  });
});

// ── PUT /api/company ──────────────────────────────────────────────────────────
describe("PUT /api/company", () => {
  beforeEach(() => {
    mockUserFindUnique.mockResolvedValue({ isActive: true });
    mockCompanyFindUnique.mockResolvedValue(mockCompanyRow);
    mockCompanyUpdate.mockResolvedValue({ ...mockCompanyRow, name: "Updated Builders" });
  });

  it("returns 401 when no auth header", async () => {
    const res = await PUT(reqNoAuth("PUT"));
    expect(res.status).toBe(401);
  });

  it("returns 403 for non-COMPANY role", async () => {
    const res = await PUT(reqWrongRole("PUT", {}));
    expect(res.status).toBe(403);
  });

  it("returns 404 when company profile does not exist", async () => {
    mockCompanyFindUnique.mockResolvedValue(null);
    const res = await PUT(req("PUT", { name: "New Name" }));
    expect(res.status).toBe(404);
  });

  it("returns 200 and updates company profile", async () => {
    const res = await PUT(req("PUT", { name: "Updated Builders" }));
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.success).toBe(true);
    expect(json.message).toBe("Company profile updated successfully");
  });

  it("returns 500 on db error", async () => {
    mockUserFindUnique.mockRejectedValue(new Error("DB error"));
    const res = await PUT(req("PUT", { name: "X" }));
    expect(res.status).toBe(500);
  });
});
