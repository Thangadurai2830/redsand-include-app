/**
 * Integration tests for Upload APIs:
 *   POST /api/upload/image — JPEG, PNG, WEBP, GIF (max 10 MB)
 *   POST /api/upload/video — MP4, WEBM (max 50 MB)
 */

import { NextRequest } from "next/server";
import jwt from "jsonwebtoken";

jest.mock("fs/promises", () => ({
  writeFile: jest.fn(),
  mkdir:     jest.fn(),
}));

jest.mock("crypto", () => ({
  ...jest.requireActual("crypto"),
  randomUUID: jest.fn(() => "integration-uuid"),
}));

import { POST as uploadImage } from "@/app/api/upload/image/route";
import { POST as uploadVideo } from "@/app/api/upload/video/route";
import { writeFile, mkdir } from "fs/promises";

const mockWriteFile = writeFile as jest.Mock;
const mockMkdir     = mkdir     as jest.Mock;

const USER_A = "user-upload-int-001";
const USER_B = "user-upload-int-002";

function makeToken(sub: string): string {
  return `Bearer ${jwt.sign({ sub, role: "USER", jti: require("uuid").v4() }, "test-secret", { expiresIn: "1h" })}`;
}

function mockFile(name: string, type: string, size = 2048): File {
  return new File([new Uint8Array(size)], name, { type });
}

function buildReq(url: string, formData: FormData, auth?: string): NextRequest {
  return new NextRequest(url, {
    method:  "POST",
    headers: auth ? { authorization: auth } : {},
    body:    formData,
  });
}

describe("Upload API Integration", () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockMkdir.mockResolvedValue(undefined);
    mockWriteFile.mockResolvedValue(undefined);
  });

  // ─── Image upload ───────────────────────────────────────────────────────────

  describe("POST /api/upload/image", () => {
    const url  = "http://localhost/api/upload/image";
    const auth = makeToken(USER_A);

    it("rejects unauthenticated requests", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("img.jpg", "image/jpeg"));
      const res = await uploadImage(buildReq(url, fd));
      expect(res.status).toBe(401);
    });

    it("rejects missing file", async () => {
      const res = await uploadImage(buildReq(url, new FormData(), auth));
      expect(res.status).toBe(400);
    });

    it("rejects file over 10 MB", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("big.jpg", "image/jpeg", 11 * 1024 * 1024));
      const res = await uploadImage(buildReq(url, fd, auth));
      expect(res.status).toBe(413);
    });

    it("rejects non-image MIME", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("doc.pdf", "application/pdf"));
      const res = await uploadImage(buildReq(url, fd, auth));
      expect(res.status).toBe(415);
    });

    it.each([
      ["image/jpeg", "jpg"],
      ["image/png",  "png"],
      ["image/webp", "webp"],
      ["image/gif",  "gif"],
    ])("accepts %s and stores to images directory", async (mime, ext) => {
      const fd = new FormData();
      fd.append("file", mockFile(`photo.${ext}`, mime));
      const res  = await uploadImage(buildReq(url, fd, auth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.url).toMatch(/^\/uploads\/images\//);
      expect(body.url).toMatch(new RegExp(`\\.${ext}$`));
      expect(mockMkdir).toHaveBeenCalledWith(
        expect.stringContaining("images"),
        { recursive: true }
      );
    });

    it("different users can upload independently", async () => {
      const fd1 = new FormData();
      fd1.append("file", mockFile("a.jpg", "image/jpeg"));
      const fd2 = new FormData();
      fd2.append("file", mockFile("b.png", "image/png"));

      const [r1, r2] = await Promise.all([
        uploadImage(buildReq(url, fd1, makeToken(USER_A))),
        uploadImage(buildReq(url, fd2, makeToken(USER_B))),
      ]);

      expect(r1.status).toBe(200);
      expect(r2.status).toBe(200);
    });
  });

  // ─── Video upload ────────────────────────────────────────────────────────────

  describe("POST /api/upload/video", () => {
    const url  = "http://localhost/api/upload/video";
    const auth = makeToken(USER_A);

    it("rejects unauthenticated requests", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("clip.mp4", "video/mp4"));
      const res = await uploadVideo(buildReq(url, fd));
      expect(res.status).toBe(401);
    });

    it("rejects missing file", async () => {
      const res = await uploadVideo(buildReq(url, new FormData(), auth));
      expect(res.status).toBe(400);
    });

    it("rejects file over 50 MB", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("huge.mp4", "video/mp4", 51 * 1024 * 1024));
      const res = await uploadVideo(buildReq(url, fd, auth));
      expect(res.status).toBe(413);
    });

    it("rejects non-video MIME (image/jpeg)", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("img.jpg", "image/jpeg"));
      const res = await uploadVideo(buildReq(url, fd, auth));
      expect(res.status).toBe(415);
    });

    it("accepts video/mp4", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("clip.mp4", "video/mp4"));
      const res  = await uploadVideo(buildReq(url, fd, auth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.url).toMatch(/^\/uploads\/videos\//);
      expect(body.url).toMatch(/\.mp4$/);
    });

    it("accepts video/webm", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("clip.webm", "video/webm"));
      const res  = await uploadVideo(buildReq(url, fd, auth));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.url).toMatch(/\.webm$/);
    });

    it("allows large file within 50 MB limit", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("large.mp4", "video/mp4", 50 * 1024 * 1024));
      const res = await uploadVideo(buildReq(url, fd, auth));
      expect(res.status).toBe(200);
    });
  });

  // ─── Cross-endpoint: each type saves to its own directory ───────────────────

  describe("Directory isolation", () => {
    it("each upload type writes to its own folder", async () => {
      const authA = makeToken(USER_A);

      const fdImg = new FormData();
      fdImg.append("file", mockFile("photo.jpg", "image/jpeg"));
      const imgRes = await uploadImage(buildReq("http://localhost/api/upload/image", fdImg, authA));

      const fdVid = new FormData();
      fdVid.append("file", mockFile("clip.mp4", "video/mp4"));
      const vidRes = await uploadVideo(buildReq("http://localhost/api/upload/video", fdVid, authA));

      expect(imgRes.status).toBe(200);
      expect(vidRes.status).toBe(200);

      const imgBody = await imgRes.json();
      const vidBody = await vidRes.json();

      expect(imgBody.url).toMatch(/\/uploads\/images\//);
      expect(vidBody.url).toMatch(/\/uploads\/videos\//);
    });
  });

  // ─── Error handling ──────────────────────────────────────────────────────────

  describe("File system error propagation", () => {
    it("image upload returns 500 on FS error", async () => {
      mockMkdir.mockRejectedValue(new Error("disk full"));
      const fd = new FormData();
      fd.append("file", mockFile("photo.jpg", "image/jpeg"));
      const res = await uploadImage(
        buildReq("http://localhost/api/upload/image", fd, makeToken(USER_A))
      );
      expect(res.status).toBe(500);
    });

    it("video upload returns 500 on FS error", async () => {
      mockWriteFile.mockRejectedValue(new Error("permission denied"));
      const fd = new FormData();
      fd.append("file", mockFile("clip.mp4", "video/mp4"));
      const res = await uploadVideo(
        buildReq("http://localhost/api/upload/video", fd, makeToken(USER_A))
      );
      expect(res.status).toBe(500);
    });

  });
});
