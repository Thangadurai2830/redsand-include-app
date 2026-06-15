import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import path from "path";
import fs from "fs";
import { MediaType } from "@prisma/client";
import { addSellerListingMedia, getSellerListing } from "@/modules/seller/service";
import { prisma } from "@/lib/prisma";

const ALLOWED_MIME: Record<string, MediaType> = {
  "image/jpeg": MediaType.IMAGE,
  "image/jpg": MediaType.IMAGE,
  "image/png": MediaType.IMAGE,
  "image/webp": MediaType.IMAGE,
  "image/gif": MediaType.IMAGE,
  "video/mp4": MediaType.VIDEO,
  "video/webm": MediaType.VIDEO,
  "application/pdf": MediaType.DOCUMENT,
};

const MAX_SIZE_BYTES = 10 * 1024 * 1024; // 10 MB

export async function POST(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const { id } = await params;
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    let formData: FormData;
    try {
      formData = await req.formData();
    } catch {
      return NextResponse.json({ success: false, error: "Invalid multipart form data" }, { status: 400 });
    }

    const file = formData.get("file") as File | null;
    if (!file || file.size === 0) {
      return NextResponse.json({ success: false, error: "File is required" }, { status: 400 });
    }

    if (file.size > MAX_SIZE_BYTES) {
      return NextResponse.json(
        { success: false, error: "File too large. Maximum size is 10 MB" },
        { status: 413 }
      );
    }

    const resolvedMediaType = ALLOWED_MIME[file.type];
    if (!resolvedMediaType) {
      return NextResponse.json(
        {
          success: false,
          error: `Unsupported file type: ${file.type}. Allowed: JPEG, PNG, WEBP, GIF, MP4, WEBM, PDF`,
        },
        { status: 415 }
      );
    }

    const typeParam = (formData.get("type") as string | null)?.toUpperCase();
    const mediaType =
      typeParam && Object.values(MediaType).includes(typeParam as MediaType)
        ? (typeParam as MediaType)
        : resolvedMediaType;
    const order = parseInt((formData.get("order") as string | null) ?? "0", 10) || 0;

    const bytes = await file.arrayBuffer();
    const buffer = Buffer.from(bytes);

    const uploadDir = path.join(process.cwd(), "public/uploads");
    if (!fs.existsSync(uploadDir)) {
      fs.mkdirSync(uploadDir, { recursive: true });
    }

    const ext = file.name.split(".").pop()?.replace(/[^a-zA-Z0-9]/g, "") ?? "bin";
    const fileName = `${Date.now()}-${userId.slice(0, 8)}.${ext}`;
    fs.writeFileSync(path.join(uploadDir, fileName), buffer);
    const filePath = `/uploads/${fileName}`;

    const result = await addSellerListingMedia(userId, id, filePath, mediaType, order);
    if ("error" in result) {
      if (result.error === "not_found") {
        return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
      }
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    const listingResult = await getSellerListing(userId, id);
    const responseData = "data" in listingResult ? listingResult.data : result.data;

    return NextResponse.json({ success: true, data: responseData }, { status: 201 });
  } catch (err) {
    console.error("[seller] POST /api/seller/listings/[id]/media", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const { id } = await params;
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    const userId = auth.userId;

    const listing = await prisma.listing.findUnique({
      where: { id },
      select: { ownerId: true },
    });
    if (!listing) {
      return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
    }
    if (listing.ownerId !== userId) {
      return NextResponse.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    const media = await prisma.listingMedia.findMany({
      where: { listingId: id },
      select: { id: true, filePath: true, type: true, order: true, createdAt: true },
      orderBy: { order: "asc" },
    });

    return NextResponse.json({ success: true, data: media });
  } catch (err) {
    console.error("[seller] GET /api/seller/listings/[id]/media", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
