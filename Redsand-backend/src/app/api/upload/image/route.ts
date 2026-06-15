import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { writeFile, mkdir } from "fs/promises";
import { join } from "path";
import { randomUUID } from "crypto";
import { parseMultipartBody } from "@/lib/multipart";

const ALLOWED_MIME: Record<string, string> = {
  "image/jpeg": "jpg",
  "image/jpg":  "jpg",
  "image/png":  "png",
  "image/webp": "webp",
  "image/gif":  "gif",
};

const MAX_SIZE = 10 * 1024 * 1024; // 10 MB

export async function POST(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    const contentType = req.headers.get("content-type") ?? "";

    if (!contentType.includes("multipart/form-data")) {
      return NextResponse.json(
        { success: false, error: "Invalid multipart form data" },
        { status: 400 }
      );
    }

    let rawBody: Buffer;
    try {
      rawBody = Buffer.from(await req.arrayBuffer());
    } catch {
      return NextResponse.json(
        { success: false, error: "Invalid multipart form data" },
        { status: 400 }
      );
    }

    const parsed = parseMultipartBody(rawBody, contentType);

    if (!parsed || !parsed.buffer.length) {
      return NextResponse.json(
        { success: false, error: "No file uploaded. Send file in form-data field 'file'." },
        { status: 400 }
      );
    }

    if (parsed.buffer.length > MAX_SIZE) {
      return NextResponse.json(
        { success: false, error: "File too large. Maximum size is 10 MB." },
        { status: 413 }
      );
    }

    const ext = ALLOWED_MIME[parsed.mimeType];
    if (!ext) {
      return NextResponse.json(
        {
          success: false,
          error: `Unsupported file type: ${parsed.mimeType}. Allowed: JPEG, PNG, WEBP, GIF`,
        },
        { status: 415 }
      );
    }

    const fileName  = `${randomUUID()}.${ext}`;
    const uploadDir = join(process.cwd(), "public", "uploads", "images");
    await mkdir(uploadDir, { recursive: true });
    await writeFile(join(uploadDir, fileName), parsed.buffer);

    const url = `/uploads/images/${fileName}`;

    return NextResponse.json({
      success: true,
      url,
      message: "Image uploaded successfully",
    });
  } catch {
    return NextResponse.json(
      { success: false, error: "Internal server error" },
      { status: 500 }
    );
  }
}
