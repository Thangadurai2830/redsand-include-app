/**
 * Unit tests for POST /api/owner/listings/[id]/media
 */

import { NextRequest } from "next/server";
import { POST } from "@/app/api/owner/listings/[id]/media/route";
import { mockOwner } from "../../../helpers/mockOwner";
import { makeAuthHeader } from "../../../helpers/jwt";
import path from "path";

jest.mock("jsonwebtoken", () => ({
  sign: jest.fn((payload) => `mock-jwt-${payload.sub}-${payload.role}`),
  verify: jest.fn((token, secret) => {
    if (token === "invalid") {
      throw new Error("Invalid token");
    }
    const parts = token.split("-");
    if (parts.length >= 5 && parts[0] === "mock" && parts[1] === "jwt") {
      return { sub: `${parts[2]}-${parts[3]}`, role: parts[4], jti: "mock-jti" };
    }
    throw new Error("Invalid token");
  }),
}));

jest.mock("../../../helpers/jwt", () => {
  const jwt = require("jsonwebtoken");
  return {
    makeAuthHeader: (sub: string, role = "USER") =>
      `Bearer ${jwt.sign({ sub, role, jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`,
    TEST_JWT_SECRET: "test-secret",
  };
});

import jwt from "jsonwebtoken";

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: {
      findUnique: jest.fn(),
    },
    listingMedia: {
      create: jest.fn(),
    },
  },
}));

jest.mock("fs/promises", () => ({
  writeFile: jest.fn(),
  mkdir: jest.fn(),
}));

jest.mock("crypto", () => ({
  randomUUID: jest.fn(),
}));

import { prisma } from "@/lib/prisma";
import { writeFile, mkdir } from "fs/promises";
import { randomUUID } from "crypto";

const mockFindUnique = prisma.listing.findUnique as jest.Mock;
const mockCreate = prisma.listingMedia.create as jest.Mock;
const mockWriteFile = writeFile as jest.Mock;
const mockMkdir = mkdir as jest.Mock;
const mockRandomUUID = randomUUID as jest.Mock;

function createMockFile(name: string, type: string, size: number = 1024): File {
  const buffer = new Uint8Array(size);
  return new File([buffer], name, { type });
}

function buildRequest(formData: FormData, authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/owner/listings/listing-123/media", {
    method: "POST",
    headers: authHeader ? { authorization: authHeader } : {},
    body: formData,
  });
}

describe("POST /api/owner/listings/[id]/media", () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockRandomUUID.mockReturnValue("mock-uuid");
  });

  describe("Authentication", () => {
    it("returns 401 when no authorization header", async () => {
      const formData = new FormData();
      const res = await POST(buildRequest(formData), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Authorization token required");
    });

    it("returns 401 when invalid token", async () => {
      const formData = new FormData();
      const res = await POST(buildRequest(formData, "Bearer invalid"), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid or expired token");
    });

    it("returns 403 when user is not owner or admin", async () => {
      const formData = new FormData();
      const res = await POST(buildRequest(formData, makeAuthHeader("user-123", "USER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: only owners can upload media");
    });
  });

  describe("Listing Ownership", () => {
    beforeEach(() => {
      mockFindUnique.mockResolvedValue({ ownerId: mockOwner.id });
    });

    it("returns 404 when listing not found", async () => {
      mockFindUnique.mockResolvedValue(null);
      const formData = new FormData();
      formData.append("file", createMockFile("test.jpg", "image/jpeg"));

      const res = await POST(buildRequest(formData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "nonexistent" }) });
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Listing not found");
    });

    it("returns 403 when uploading to another owner's listing", async () => {
      mockFindUnique.mockResolvedValue({ ownerId: "other-owner-123" });
      const formData = new FormData();
      formData.append("file", createMockFile("test.jpg", "image/jpeg"));

      const res = await POST(buildRequest(formData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: you do not own this listing");
    });
  });

  describe("File Validation", () => {
    beforeEach(() => {
      mockFindUnique.mockResolvedValue({ ownerId: mockOwner.id });
    });

    it("returns 400 when no file uploaded", async () => {
      const formData = new FormData();

      const res = await POST(buildRequest(formData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(400);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("No file uploaded");
    });

    it("returns 413 when file too large", async () => {
      const largeFile = createMockFile("large.jpg", "image/jpeg", 15 * 1024 * 1024); // 15MB
      const formData = new FormData();
      formData.append("file", largeFile);

      const res = await POST(buildRequest(formData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(413);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("File too large. Maximum size is 10 MB");
    });

    it("returns 415 for unsupported file type", async () => {
      const unsupportedFile = createMockFile("test.exe", "application/x-msdownload");
      const formData = new FormData();
      formData.append("file", unsupportedFile);

      const res = await POST(buildRequest(formData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(415);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toContain("Unsupported file type");
    });
  });

  describe("Success Cases", () => {
    beforeEach(() => {
      mockFindUnique.mockResolvedValue({ ownerId: mockOwner.id });
    });

    it("uploads image successfully", async () => {
      const imageFile = createMockFile("test.jpg", "image/jpeg");
      const formData = new FormData();
      formData.append("file", imageFile);

      const mockMedia = {
        id: "media-123",
        listingId: "listing-123",
        filePath: "/uploads/listing-123/mock-uuid.jpg",
        type: "IMAGE",
        order: 0,
        createdAt: new Date(),
      };
      mockCreate.mockResolvedValue(mockMedia);

      const res = await POST(buildRequest(formData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(201);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data).toEqual(JSON.parse(JSON.stringify(mockMedia)));
      expect(json.message).toBe("Media uploaded successfully");

      expect(mockMkdir).toHaveBeenCalledWith(expect.stringContaining(path.join("public", "uploads", "listing-123")), { recursive: true });
      expect(mockWriteFile).toHaveBeenCalled();
      expect(mockCreate).toHaveBeenCalledWith({
        data: {
          listingId: "listing-123",
          filePath: "/uploads/listing-123/mock-uuid.jpg",
          type: "IMAGE",
          order: 0,
        },
        select: expect.any(Object),
      });
    });

    it("uploads video with custom order", async () => {
      const videoFile = createMockFile("test.mp4", "video/mp4");
      const formData = new FormData();
      formData.append("file", videoFile);
      formData.append("order", "5");

      const mockMedia = {
        id: "media-456",
        listingId: "listing-123",
        filePath: "/uploads/listing-123/mock-uuid.mp4",
        type: "VIDEO",
        order: 5,
        createdAt: new Date(),
      };
      mockCreate.mockResolvedValue(mockMedia);

      const res = await POST(buildRequest(formData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(201);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.data.order).toBe(5);
      expect(json.data.type).toBe("VIDEO");
    });

    it("overrides type when valid type provided", async () => {
      const imageFile = createMockFile("test.jpg", "image/jpeg");
      const formData = new FormData();
      formData.append("file", imageFile);
      formData.append("type", "DOCUMENT");

      const mockMedia = {
        id: "media-789",
        listingId: "listing-123",
        filePath: "/uploads/listing-123/mock-uuid.jpg",
        type: "DOCUMENT",
        order: 0,
        createdAt: new Date(),
      };
      mockCreate.mockResolvedValue(mockMedia);

      const res = await POST(buildRequest(formData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(201);
      expect(mockCreate).toHaveBeenCalledWith({
        data: expect.objectContaining({ type: "DOCUMENT" }),
        select: expect.any(Object),
      });
    });
  });

  describe("Error Handling", () => {
    beforeEach(() => {
      mockFindUnique.mockResolvedValue({ ownerId: mockOwner.id });
    });

    it("returns 500 on file system error", async () => {
      mockMkdir.mockRejectedValue(new Error("File system error"));
      const imageFile = createMockFile("test.jpg", "image/jpeg");
      const formData = new FormData();
      formData.append("file", imageFile);

      const res = await POST(buildRequest(formData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });

    it("returns 500 on database error", async () => {
      mockCreate.mockRejectedValue(new Error("Database error"));
      const imageFile = createMockFile("test.jpg", "image/jpeg");
      const formData = new FormData();
      formData.append("file", imageFile);

      const res = await POST(buildRequest(formData, makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123" }) });
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });
  });
});
