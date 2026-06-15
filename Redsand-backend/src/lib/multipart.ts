/**
 * Extracts the first "file" field from a multipart/form-data body.
 *
 * Why this exists: Swagger UI 5.x explicitly sets "Content-Type: multipart/form-data"
 * without the boundary parameter when executing requests in the browser. The native
 * req.formData() relies on the boundary being in the header and throws when absent.
 * This helper detects the boundary from the first line of the raw body instead.
 */

export interface MultipartFile {
  buffer: Buffer;
  mimeType: string;
}

export function parseMultipartBody(
  rawBody: Buffer,
  contentType: string
): MultipartFile | null {
  if (!rawBody.length) return null;

  // Try to extract boundary from Content-Type header first
  let boundary = contentType.match(/boundary=([^\s;,]+)/)?.[1]?.replace(/^"|"$/g, "");

  // Fallback: detect boundary from the first line of the body.
  // Multipart bodies always start with "--<boundary>\r\n"
  if (!boundary) {
    const firstCRLF = rawBody.indexOf("\r\n");
    if (firstCRLF === -1) return null;
    const firstLine = rawBody.subarray(0, firstCRLF).toString("ascii");
    if (!firstLine.startsWith("--")) return null;
    boundary = firstLine.slice(2);
  }

  if (!boundary) return null;

  const openBoundary = Buffer.from(`--${boundary}\r\n`);
  const endMarker    = Buffer.from(`\r\n--${boundary}`);

  let searchPos = 0;

  while (true) {
    const partStart = rawBody.indexOf(openBoundary, searchPos);
    if (partStart === -1) break;

    const headerStart = partStart + openBoundary.length;
    const headerEnd   = rawBody.indexOf("\r\n\r\n", headerStart);
    if (headerEnd === -1) break;

    const partHeaders = rawBody.subarray(headerStart, headerEnd).toString("utf8");

    if (/name="file"/i.test(partHeaders)) {
      const contentStart = headerEnd + 4; // skip \r\n\r\n
      const contentEnd   = rawBody.indexOf(endMarker, contentStart);

      const mimeMatch = partHeaders.match(/content-type:\s*([^\r\n]+)/i);
      const mimeType  = mimeMatch?.[1].trim() ?? "application/octet-stream";

      // If closing boundary is not found the body was likely truncated by a
      // request-size limit — still return whatever bytes arrived so the route
      // can apply size validation and give a meaningful 413 response.
      const buffer = contentEnd !== -1
        ? rawBody.subarray(contentStart, contentEnd)
        : rawBody.subarray(contentStart);

      return { buffer, mimeType };
    }

    // Not the "file" field — advance past this part
    const partEnd = rawBody.indexOf(endMarker, headerStart);
    if (partEnd === -1) break;
    searchPos = partEnd + endMarker.length;
    if (rawBody.subarray(searchPos, searchPos + 2).toString("ascii") === "--") break;
    searchPos += 2; // skip \r\n after delimiter
  }

  return null;
}
