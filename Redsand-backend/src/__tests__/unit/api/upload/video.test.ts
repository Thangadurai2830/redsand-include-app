import { NextRequest } from "next/server";

jest.mock("fs/promises", () => ({
  writeFile: jest.fn(),
  mkdir:     jest.fn(),
}));

jest.mock("crypto", () => ({
  ...jest.requireActual("crypto"),
  randomUUID: jest.fn(),
}));

import { POST } from "@/app/api/upload/video/route";
import { writeFile, mkdir } from "fs/promises";
import { randomUUID } from "crypto";

const mockWriteFile  = writeFile  as jest.Mock;
const mockMkdir      = mkdir      as jest.Mock;
const mockRandomUUID = randomUUID as jest.Mock;

const USER_ID    = "user-vid-001";
const USER_TOKEN = `Bearer ${require("jsonwebtoken").sign({ sub: USER_ID, role: "USER", jti: "test-jti-vid-001" }, "test-secret", { expiresIn: "1h" })}`;
const MB = 1024 * 1024;

function mockFile(name: string, type: string, size = 1024): File {
  return new File([new Uint8Array(size)], name, { type });
}

function buildReq(fd: FormData, auth?: string): NextRequest {
  return new NextRequest("http://localhost/api/upload/video", {
    method: "POST",
    headers: auth ? { authorization: auth } : {},
    body: fd,
  });
}

describe("POST /api/upload/video", () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockRandomUUID.mockReturnValue("uuid-vid-5678");
    mockMkdir.mockResolvedValue(undefined);
    mockWriteFile.mockResolvedValue(undefined);
  });

  describe("Authentication", () => {
    it("returns 401 without auth header", async () => {
      const res = await POST(buildReq(new FormData()));
      expect(res.status).toBe(401);
      expect((await res.json()).error).toContain("Authorization token required");
    });

    it("returns 401 for invalid token", async () => {
      const res = await POST(buildReq(new FormData(), "Bearer bad.token.here"));
      expect(res.status).toBe(401);
      expect((await res.json()).error).toContain("Invalid or expired");
    });
  });

  describe("File validation", () => {
    it("returns 400 when no file is provided", async () => {
      const res = await POST(buildReq(new FormData(), USER_TOKEN));
      expect(res.status).toBe(400);
      expect((await res.json()).error).toContain("No file uploaded");
    });

    it("returns 413 when file exceeds 50 MB", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("large.mp4", "video/mp4", 51 * MB));
      const res = await POST(buildReq(fd, USER_TOKEN));
      expect(res.status).toBe(413);
      expect((await res.json()).error).toContain("50 MB");
    });

    it("returns 415 for unsupported MIME type", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("clip.avi", "video/avi"));
      const res = await POST(buildReq(fd, USER_TOKEN));
      expect(res.status).toBe(415);
      expect((await res.json()).error).toContain("Unsupported file type");
    });

    it.each([
      ["video/mp4",  "mp4"],
      ["video/webm", "webm"],
    ])("accepts MIME type %s → ext .%s", async (mimeType, ext) => {
      const fd = new FormData();
      fd.append("file", mockFile(`clip.${ext}`, mimeType));
      const res = await POST(buildReq(fd, USER_TOKEN));
      expect(res.status).toBe(200);
      expect((await res.json()).url).toContain(`.${ext}`);
    });

    it("accepts file at exactly 50 MB (boundary)", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("boundary.mp4", "video/mp4", 50 * MB));
      const res = await POST(buildReq(fd, USER_TOKEN));
      expect(res.status).toBe(200);
    });
  });

  describe("Success", () => {
    it("returns 200 with correct url and message", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("clip.mp4", "video/mp4"));
      const res = await POST(buildReq(fd, USER_TOKEN));
      const body = await res.json();

      expect(res.status).toBe(200);
      expect(body.success).toBe(true);
      expect(body.url).toBe("/uploads/videos/uuid-vid-5678.mp4");
      expect(body.message).toBe("Video uploaded successfully");
    });

    it("creates upload directory and writes file", async () => {
      const fd = new FormData();
      fd.append("file", mockFile("clip.webm", "video/webm"));
      await POST(buildReq(fd, USER_TOKEN));

      expect(mockMkdir).toHaveBeenCalledWith(
        expect.stringContaining("videos"),
        { recursive: true },
      );
      expect(mockWriteFile).toHaveBeenCalledTimes(1);
    });
  });

  describe("Error handling", () => {
    it("returns 500 on file system error", async () => {
      mockMkdir.mockRejectedValue(new Error("disk full"));
      const fd = new FormData();
      fd.append("file", mockFile("clip.mp4", "video/mp4"));
      const res = await POST(buildReq(fd, USER_TOKEN));
      expect(res.status).toBe(500);
      expect((await res.json()).error).toBe("Internal server error");
    });
  });
});
