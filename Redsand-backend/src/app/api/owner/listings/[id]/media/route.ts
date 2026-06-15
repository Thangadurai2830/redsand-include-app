import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { prisma } from "@/lib/prisma";
import { MediaType, Role } from "@prisma/client";
import { writeFile, mkdir } from "fs/promises";
import { join } from "path";
import { randomUUID } from "crypto";
import { emitNotification } from "@/lib/socket";
import { getOwnerListing } from "@/modules/owner/service";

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

// ── POST /api/owner/listings/{id}/media ───────────────────────────────────────
export async function POST(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    if (auth.role !== Role.OWNER && auth.role !== Role.ADMIN) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only owners can upload media" },
        { status: 403 }
      );
    }

    const { id: listingId } = await params;

    const listing = await prisma.listing.findUnique({
      where: { id: listingId },
      select: { ownerId: true },
    });

    if (!listing) {
      return NextResponse.json({ success: false, error: "Listing not found" }, { status: 404 });
    }
    if (listing.ownerId !== auth.userId) {
      return NextResponse.json(
        { success: false, error: "Forbidden: you do not own this listing" },
        { status: 403 }
      );
    }

    let formData: FormData;
    try {
      formData = await req.formData();
    } catch {
      return NextResponse.json({ success: false, error: "Invalid multipart form data" }, { status: 400 });
    }

    const file = formData.get("file") as File | null;
    if (!file || file.size === 0) {
      return NextResponse.json({ success: false, error: "No file uploaded" }, { status: 400 });
    }
    if (file.size > MAX_SIZE_BYTES) {
      return NextResponse.json(
        { success: false, error: "File too large. Maximum size is 10 MB" },
        { status: 413 }
      );
    }

    const mediaType = ALLOWED_MIME[file.type];
    if (!mediaType) {
      return NextResponse.json(
        {
          success: false,
          error: `Unsupported file type: ${file.type}. Allowed: JPEG, PNG, WEBP, GIF, MP4, WEBM, PDF`,
        },
        { status: 415 }
      );
    }

    const typeField = (formData.get("type") as string | null)?.toUpperCase();
    const resolvedType =
      typeField && Object.values(MediaType).includes(typeField as MediaType)
        ? (typeField as MediaType)
        : mediaType;

    const order = parseInt((formData.get("order") as string | null) ?? "0", 10);

    const ext = file.name.split(".").pop() ?? "bin";
    const fileName = `${randomUUID()}.${ext}`;
    const uploadDir = join(process.cwd(), "public", "uploads", listingId);
    await mkdir(uploadDir, { recursive: true });
    await writeFile(join(uploadDir, fileName), Buffer.from(await file.arrayBuffer()));

    const filePath = `/uploads/${listingId}/${fileName}`;

    const media = await prisma.listingMedia.create({
      data: {
        listingId,
        filePath,
        type: resolvedType,
        order: isNaN(order) ? 0 : order,
      },
      select: { id: true, listingId: true, filePath: true, type: true, order: true, createdAt: true },
    });

    emitNotification(auth.userId, {
      type: "MEDIA_UPLOADED",
      message: "Media uploaded successfully to your listing.",
      listingId,
      mediaId: media.id,
    });

    const listingResult = await getOwnerListing(auth.userId, listingId);
    const responseData = "data" in listingResult ? listingResult.data : media;

    return NextResponse.json(
      { success: true, data: responseData, message: "Media uploaded successfully" },
      { status: 201 }
    );
  } catch (err) {
    console.error("[owner/listings/:id/media POST]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
