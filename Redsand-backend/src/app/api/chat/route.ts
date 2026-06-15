import { NextResponse } from "next/server";

export async function GET() {
  return NextResponse.json({
    success: true,
    message: "Chat API",
    endpoints: [
      "GET  /api/chat/rooms",
      "POST /api/chat/rooms",
      "GET  /api/chat/rooms/[roomId]",
      "GET  /api/chat/rooms/[roomId]/messages",
      "POST /api/chat/rooms/[roomId]/messages",
      "POST /api/chat/rooms/[roomId]/read",
      "GET  /api/chat/conversations",
      "POST /api/chat/block",
      "DELETE /api/chat/block/[userId]",
      "POST /api/chat/upload-media",
    ],
  });
}
