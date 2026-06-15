import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { uploadRateLimit } from "@/middleware/rateLimit";
import path from "path";
import fs from "fs";
import { randomUUID } from "crypto";

// MIME type → file extension mapping (single source of truth)
const ALLOWED_MIME_EXT: Record<string, string> = {
  "image/jpeg": "jpg",
  "image/png":  "png",
  "image/webp": "webp",
  "image/gif":  "gif",
  "video/mp4":  "mp4",
};

const MAX_SIZE = 10 * 1024 * 1024; // 10 MB

// Verify actual file magic bytes against the declared MIME type.
// Returns the real MIME type detected from the buffer, or null if unrecognised.
function detectMimeFromBuffer(buf: Buffer): string | null {
  if (buf.length < 4) return null;
  const b = buf;

  // JPEG: FF D8 FF
  if (b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return "image/jpeg";
  // PNG: 89 50 4E 47
  if (b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47) return "image/png";
  // GIF: 47 49 46 38
  if (b[0] === 0x47 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x38) return "image/gif";
  // WEBP: RIFF????WEBP
  if (b[0] === 0x52 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x46 &&
      buf.length >= 12 && b[8] === 0x57 && b[9] === 0x45 && b[10] === 0x42 && b[11] === 0x50)
    return "image/webp";
  // MP4: ftyp box at offset 4
  if (buf.length >= 8 && b[4] === 0x66 && b[5] === 0x74 && b[6] === 0x79 && b[7] === 0x70)
    return "video/mp4";

  return null;
}

// POST /api/chat/upload-media — upload media for chat
export async function POST(req: NextRequest) {
  try {
    const limited = await uploadRateLimit(req);
    if (limited) return limited;

    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;

    const formData = await req.formData();
    const file = formData.get("file") as File | null;

    if (!file) {
      return NextResponse.json({ success: false, error: "File is required" }, { status: 400 });
    }

    if (file.size > MAX_SIZE) {
      return NextResponse.json(
        { success: false, error: "File too large. Maximum size is 10 MB" },
        { status: 413 }
      );
    }

    const bytes = await file.arrayBuffer();
    const buffer = Buffer.from(bytes);

    // Verify real content via magic bytes — client-supplied MIME is not trusted
    const detectedMime = detectMimeFromBuffer(buffer);
    if (!detectedMime || !ALLOWED_MIME_EXT[detectedMime]) {
      return NextResponse.json(
        { success: false, error: `Unsupported file type. Allowed: ${Object.keys(ALLOWED_MIME_EXT).join(", ")}` },
        { status: 415 }
      );
    }

    const uploadDir = path.join(process.cwd(), "public", "uploads", "chat");
    if (!fs.existsSync(uploadDir)) {
      fs.mkdirSync(uploadDir, { recursive: true });
    }

    // Extension derived from detected (real) MIME — never from client filename
    const ext = ALLOWED_MIME_EXT[detectedMime];
    const fileName = `${randomUUID()}.${ext}`;
    const fullPath = path.join(uploadDir, fileName);

    fs.writeFileSync(fullPath, buffer);

    const fileUrl = `/uploads/chat/${fileName}`;

    return NextResponse.json(
      { success: true, data: { url: fileUrl, type: detectedMime, size: file.size } },
      { status: 201 }
    );
  } catch (error) {
    console.error("[chat/upload-media POST]", error);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
