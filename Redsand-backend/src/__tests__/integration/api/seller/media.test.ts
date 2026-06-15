/// <reference types="jest" />
import { NextRequest } from "next/server";
import { POST } from "@/app/api/seller/listings/[id]/media/route";
import { makeAuthHeader } from "@/__tests__/helpers/jwt";
//add
jest.mock("@prisma/client", () => ({
  MediaType: { IMAGE: "IMAGE", VIDEO: "VIDEO", DOCUMENT: "DOCUMENT" },
  PrismaClient: jest.fn(),
}));

jest.mock("@/lib/prisma", () => ({
  prisma: {
    listing: { findUnique: jest.fn() },
    listingMedia: { create: jest.fn() },
  },
}));

jest.mock("fs", () => ({
  ...jest.requireActual("fs"),
  existsSync: jest.fn().mockReturnValue(true),
  mkdirSync: jest.fn(),
  writeFileSync: jest.fn(),
  readFileSync: jest.fn().mockReturnValue(""),
}));

import { prisma } from "@/lib/prisma";
import fs from "fs";

const mockListingFindUnique = prisma.listing.findUnique as jest.Mock;
const mockListingMediaCreate = prisma.listingMedia.create as jest.Mock;
const mockExistsSync = fs.existsSync as jest.Mock;
const mockWriteFileSync = fs.writeFileSync as jest.Mock;

const SELLER_ID = "seller-123";
const LISTING_ID = "listing-456";

function createMockFile(name: string, type: string, size = 1024): File {
  return new File([new Uint8Array(size)], name, { type });
}

function buildRequest(formData: FormData, authHeader?: string): NextRequest {
  return new NextRequest(
    `http://localhost/api/seller/listings/${LISTING_ID}/media`,
    {
      method: "POST",
      headers: authHeader ? { authorization: authHeader } : {},
      body: formData,
    }
  );
}

describe("Upload Media", () => {
  describe("Authentication", () => {
    it("should reject without auth", async () => {
      const res = await POST(buildRequest(new FormData()), {
        params: Promise.resolve({ id: LISTING_ID }),
      });
      expect(res.status).toBe(401);
      expect((await res.json()).error).toMatch(/Unauthorized|Authorization token required/i);
    });
  });

  describe("Listing ownership", () => {
    it("should return 404 when listing not found", async () => {
      mockListingFindUnique.mockResolvedValueOnce(null);
      const formData = new FormData();
      formData.append("file", createMockFile("test.jpg", "image/jpeg"));

      const res = await POST(buildRequest(formData, makeAuthHeader(SELLER_ID)), {
        params: Promise.resolve({ id: LISTING_ID }),
      });
      expect(res.status).toBe(404);
    });

    it("should return 403 when seller does not own the listing", async () => {
      mockListingFindUnique.mockResolvedValueOnce({ ownerId: "other-seller" });
      const formData = new FormData();
      formData.append("file", createMockFile("test.jpg", "image/jpeg"));

      const res = await POST(buildRequest(formData, makeAuthHeader(SELLER_ID)), {
        params: Promise.resolve({ id: LISTING_ID }),
      });
      expect(res.status).toBe(403);
    });
  });

  describe("File upload", () => {
    beforeEach(() => {
      mockListingFindUnique.mockResolvedValue({ ownerId: SELLER_ID });
    });

    it("should return 400 when no file attached", async () => {
      const res = await POST(buildRequest(new FormData(), makeAuthHeader(SELLER_ID)), {
        params: Promise.resolve({ id: LISTING_ID }),
      });
      expect(res.status).toBe(400);
      expect((await res.json()).error).toBe("File is required");
    });

    it("should upload file successfully", async () => {
      const mockMedia = {
        id: "media-123",
        filePath: "/uploads/test.jpg",
        type: "IMAGE",
        order: 0,
        createdAt: new Date("2024-01-01"),
      };
      mockListingMediaCreate.mockResolvedValueOnce(mockMedia);

      const formData = new FormData();
      formData.append("file", createMockFile("test.jpg", "image/jpeg"));

      const res = await POST(buildRequest(formData, makeAuthHeader(SELLER_ID)), {
        params: Promise.resolve({ id: LISTING_ID }),
      });
      const result = await res.json();

      expect(res.status).toBe(201);
      expect(result.success).toBe(true);
      expect(result.data.type).toBe("IMAGE");
      expect(mockWriteFileSync).toHaveBeenCalled();
      expect(mockListingMediaCreate).toHaveBeenCalled();
    });

    it("should create upload directory when it does not exist", async () => {
      mockExistsSync.mockReturnValueOnce(false);
      mockListingMediaCreate.mockResolvedValueOnce({
        id: "media-456",
        filePath: "/uploads/test.jpg",
        type: "IMAGE",
        order: 0,
        createdAt: new Date("2024-01-01"),
      });

      const formData = new FormData();
      formData.append("file", createMockFile("test.jpg", "image/jpeg"));

      const res = await POST(buildRequest(formData, makeAuthHeader(SELLER_ID)), {
        params: Promise.resolve({ id: LISTING_ID }),
      });

      expect(res.status).toBe(201);
      expect(fs.mkdirSync).toHaveBeenCalledWith(
        expect.stringContaining("uploads"),
        { recursive: true }
      );
    });
  });
});
 