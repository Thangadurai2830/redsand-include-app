/**
 * Unit tests for DELETE /api/owner/listings/[id]/media/[mediaId]
 */

import { NextRequest } from "next/server";
import { DELETE } from "@/app/api/owner/listings/[id]/media/[mediaId]/route";
import { mockOwner } from "../../../helpers/mockOwner";
import { makeAuthHeader } from "../../../helpers/jwt";
import path from "path";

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
    listing: {
      findUnique: jest.fn(),
    },
    listingMedia: {
      findFirst: jest.fn(),
      delete: jest.fn(),
    },
  },
}));

jest.mock("fs/promises", () => ({
  unlink: jest.fn(),
}));

import { prisma } from "@/lib/prisma";
import { unlink } from "fs/promises";

const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockMediaFindFirst = prisma.listingMedia.findFirst as jest.Mock;
const mockMediaDelete = prisma.listingMedia.delete as jest.Mock;
const mockUnlink = unlink as jest.Mock;

function buildRequest(authHeader?: string): NextRequest {
  return new NextRequest("http://localhost/api/owner/listings/listing-123/media/media-456", {
    method: "DELETE",
    headers: authHeader ? { authorization: authHeader } : {},
  });
}

describe("DELETE /api/owner/listings/[id]/media/[mediaId]", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("Authentication", () => {
    it("returns 401 when no authorization header", async () => {
      const res = await DELETE(buildRequest(), { params: Promise.resolve({ id: "listing-123", mediaId: "media-456" }) });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Authorization token required");
    });

    it("returns 401 when invalid token", async () => {
      const res = await DELETE(buildRequest("Bearer invalid"), { params: Promise.resolve({ id: "listing-123", mediaId: "media-456" }) });
      expect(res.status).toBe(401);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Invalid or expired token");
    });

    it("returns 403 when user is not owner or admin", async () => {
      const res = await DELETE(buildRequest(makeAuthHeader("user-123", "USER")), { params: Promise.resolve({ id: "listing-123", mediaId: "media-456" }) });
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: only owners can delete media");
    });
  });

  describe("Listing Ownership", () => {
    it("returns 404 when listing not found", async () => {
      mockListingFindUnique.mockResolvedValue(null);

      const res = await DELETE(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "nonexistent", mediaId: "media-456" }) });
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Listing not found");
    });

    it("returns 403 when deleting from another owner's listing", async () => {
      mockListingFindUnique.mockResolvedValue({ ownerId: "other-owner-123" });

      const res = await DELETE(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123", mediaId: "media-456" }) });
      expect(res.status).toBe(403);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Forbidden: you do not own this listing");
    });
  });

  describe("Media Validation", () => {
    beforeEach(() => {
      mockListingFindUnique.mockResolvedValue({ ownerId: mockOwner.id });
    });

    it("returns 404 when media not found", async () => {
      mockMediaFindFirst.mockResolvedValue(null);

      const res = await DELETE(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123", mediaId: "nonexistent" }) });
      expect(res.status).toBe(404);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Media not found");
    });
  });

  describe("Success Cases", () => {
    beforeEach(() => {
      mockListingFindUnique.mockResolvedValue({ ownerId: mockOwner.id });
    });

    it("deletes media successfully", async () => {
      const mockMedia = {
        id: "media-456",
        filePath: "/uploads/listing-123/image.jpg",
      };
      mockMediaFindFirst.mockResolvedValue(mockMedia);
      mockMediaDelete.mockResolvedValue({});

      const res = await DELETE(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123", mediaId: "media-456" }) });
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.message).toBe("Media deleted successfully");

      expect(mockUnlink).toHaveBeenCalledWith(path.join(process.cwd(), "public", "uploads", "listing-123", "image.jpg"));
      expect(mockMediaDelete).toHaveBeenCalledWith({ where: { id: "media-456" } });
    });

    it("continues if file deletion fails", async () => {
      const mockMedia = {
        id: "media-456",
        filePath: "/uploads/listing-123/image.jpg",
      };
      mockMediaFindFirst.mockResolvedValue(mockMedia);
      mockUnlink.mockRejectedValue(new Error("File not found"));
      mockMediaDelete.mockResolvedValue({});

      const res = await DELETE(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123", mediaId: "media-456" }) });
      expect(res.status).toBe(200);
      const json = await res.json();
      expect(json.success).toBe(true);
      expect(json.message).toBe("Media deleted successfully");

      // Should still delete from database even if file deletion fails
      expect(mockMediaDelete).toHaveBeenCalledWith({ where: { id: "media-456" } });
    });
  });

  describe("Error Handling", () => {
    beforeEach(() => {
      mockListingFindUnique.mockResolvedValue({ ownerId: mockOwner.id });
    });

    it("returns 500 on database error during listing check", async () => {
      mockListingFindUnique.mockRejectedValue(new Error("Database error"));

      const res = await DELETE(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123", mediaId: "media-456" }) });
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });

    it("returns 500 on database error during media check", async () => {
      mockMediaFindFirst.mockRejectedValue(new Error("Database error"));

      const res = await DELETE(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123", mediaId: "media-456" }) });
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });

    it("returns 500 on database error during delete", async () => {
      const mockMedia = {
        id: "media-456",
        filePath: "/uploads/listing-123/image.jpg",
      };
      mockMediaFindFirst.mockResolvedValue(mockMedia);
      mockMediaDelete.mockRejectedValue(new Error("Database error"));

      const res = await DELETE(buildRequest(makeAuthHeader(mockOwner.id, "OWNER")), { params: Promise.resolve({ id: "listing-123", mediaId: "media-456" }) });
      expect(res.status).toBe(500);
      const json = await res.json();
      expect(json.success).toBe(false);
      expect(json.error).toBe("Internal server error");
    });
  });
});
