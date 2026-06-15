import { NextResponse } from "next/server";

export interface ApiSuccess<T = unknown> {
  success: true;
  data: T;
  message?: string;
  meta?: PaginationMeta;
}

export interface ApiError {
  success: false;
  error: string;
  code?: string;
}

export interface PaginationMeta {
  page: number;
  limit: number;
  total: number;
  totalPages: number;
}

// ─── Success responses ─────────────────────────────────────────────────────────

export function ok<T>(data: T, message?: string, status = 200): NextResponse<ApiSuccess<T>> {
  return NextResponse.json({ success: true, data, ...(message && { message }) }, { status });
}

export function created<T>(data: T, message?: string): NextResponse<ApiSuccess<T>> {
  return ok(data, message, 201);
}

export function paginated<T>(
  data: T,
  meta: PaginationMeta,
  message?: string,
): NextResponse<ApiSuccess<T> & { meta: PaginationMeta }> {
  return NextResponse.json({
    success: true,
    data,
    meta,
    ...(message && { message }),
  });
}

export function noContent(): NextResponse {
  return new NextResponse(null, { status: 204 });
}

// ─── Error responses ───────────────────────────────────────────────────────────

export function badRequest(error: string, code?: string): NextResponse<ApiError> {
  return NextResponse.json({ success: false, error, ...(code && { code }) }, { status: 400 });
}

export function unauthorized(error = "Unauthorized"): NextResponse<ApiError> {
  return NextResponse.json({ success: false, error }, { status: 401 });
}

export function forbidden(error = "Forbidden"): NextResponse<ApiError> {
  return NextResponse.json({ success: false, error }, { status: 403 });
}

export function notFound(error = "Not found"): NextResponse<ApiError> {
  return NextResponse.json({ success: false, error }, { status: 404 });
}

export function conflict(error: string, code?: string): NextResponse<ApiError> {
  return NextResponse.json({ success: false, error, ...(code && { code }) }, { status: 409 });
}

export function unprocessable(error: string): NextResponse<ApiError> {
  return NextResponse.json({ success: false, error }, { status: 422 });
}

export function tooManyRequests(error = "Too many requests"): NextResponse<ApiError> {
  return NextResponse.json({ success: false, error }, { status: 429 });
}

export function serverError(error = "Internal server error"): NextResponse<ApiError> {
  return NextResponse.json({ success: false, error }, { status: 500 });
}

// ─── Generic error handler ─────────────────────────────────────────────────────
// Pass any caught error — maps known status codes to proper responses.

export function fromError(err: unknown, context?: string): NextResponse<ApiError> {
  if (context) console.error(`[${context}]`, err);

  if (err instanceof Error) {
    const status = (err as any).status as number | undefined;
    const message = err.message ?? "Internal server error";

    if (status === 400) return badRequest(message);
    if (status === 401) return unauthorized(message);
    if (status === 403) return forbidden(message);
    if (status === 404) return notFound(message);
    if (status === 409) return conflict(message);
    if (status === 422) return unprocessable(message);
    if (status === 429) return tooManyRequests(message);
  }

  return serverError();
}
