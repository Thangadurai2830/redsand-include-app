import path from "path";
import fs from "fs/promises";
import { v4 as uuidv4 } from "uuid";

const UPLOAD_ROOT = path.join(process.cwd(), "public", "uploads");

export type UploadFolder = "images" | "videos" | "documents" | "avatars" | "chat";

export interface UploadedFile {
  fileName: string;
  filePath: string;   // absolute path on disk
  publicUrl: string;  // URL-accessible path (e.g. /uploads/images/xyz.jpg)
  mimeType: string;
  sizeBytes: number;
}

// Allowed MIME types per folder
const ALLOWED_MIME: Record<UploadFolder, string[]> = {
  images:    ["image/jpeg", "image/png", "image/webp", "image/gif"],
  videos:    ["video/mp4", "video/quicktime", "video/webm"],
  documents: ["application/pdf", "application/msword",
              "application/vnd.openxmlformats-officedocument.wordprocessingml.document"],
  avatars:   ["image/jpeg", "image/png", "image/webp"],
  chat:      ["image/jpeg", "image/png", "image/webp", "image/gif",
              "video/mp4", "application/pdf"],
};

// Max sizes in bytes
const MAX_SIZE: Record<UploadFolder, number> = {
  images:    10 * 1024 * 1024,   // 10 MB
  videos:    200 * 1024 * 1024,  // 200 MB
  documents: 20 * 1024 * 1024,   // 20 MB
  avatars:   5 * 1024 * 1024,    // 5 MB
  chat:      50 * 1024 * 1024,   // 50 MB
};

function extFromMime(mimeType: string): string {
  const map: Record<string, string> = {
    "image/jpeg": ".jpg",
    "image/png": ".png",
    "image/webp": ".webp",
    "image/gif": ".gif",
    "video/mp4": ".mp4",
    "video/quicktime": ".mov",
    "video/webm": ".webm",
    "application/pdf": ".pdf",
    "application/msword": ".doc",
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document": ".docx",
  };
  return map[mimeType] ?? "";
}

// ─── Validate buffer before saving ────────────────────────────────────────────

export function validateUpload(
  buffer: Buffer,
  mimeType: string,
  folder: UploadFolder,
): void {
  if (!ALLOWED_MIME[folder].includes(mimeType)) {
    throw Object.assign(
      new Error(`File type ${mimeType} is not allowed in ${folder}`),
      { status: 415 },
    );
  }
  if (buffer.length > MAX_SIZE[folder]) {
    const mb = (MAX_SIZE[folder] / 1024 / 1024).toFixed(0);
    throw Object.assign(new Error(`File exceeds the ${mb} MB limit`), { status: 413 });
  }
}

// ─── Save buffer to disk ───────────────────────────────────────────────────────

export async function saveFile(
  buffer: Buffer,
  mimeType: string,
  folder: UploadFolder,
): Promise<UploadedFile> {
  const dir = path.join(UPLOAD_ROOT, folder);
  await fs.mkdir(dir, { recursive: true });

  const ext = extFromMime(mimeType);
  const fileName = `${uuidv4()}${ext}`;
  const filePath = path.join(dir, fileName);

  await fs.writeFile(filePath, buffer);

  return {
    fileName,
    filePath,
    publicUrl: `/uploads/${folder}/${fileName}`,
    mimeType,
    sizeBytes: buffer.length,
  };
}

// ─── Validate + save in one step ──────────────────────────────────────────────

export async function uploadFile(
  buffer: Buffer,
  mimeType: string,
  folder: UploadFolder,
): Promise<UploadedFile> {
  validateUpload(buffer, mimeType, folder);
  return saveFile(buffer, mimeType, folder);
}

// ─── Delete a file by its public URL ──────────────────────────────────────────

export async function deleteFile(publicUrl: string): Promise<void> {
  const relativePath = publicUrl.replace(/^\/uploads\//, "");
  const fullPath = path.join(UPLOAD_ROOT, relativePath);
  await fs.unlink(fullPath).catch(() => {}); // silently ignore if already gone
}

// ─── Check whether a public URL resolves to an existing file ──────────────────

export async function fileExists(publicUrl: string): Promise<boolean> {
  const relativePath = publicUrl.replace(/^\/uploads\//, "");
  const fullPath = path.join(UPLOAD_ROOT, relativePath);
  try {
    await fs.access(fullPath);
    return true;
  } catch {
    return false;
  }
}
