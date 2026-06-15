export const CHAT_USER_ID = "user-111";
export const CHAT_OTHER_ID = "user-222";
export const CHAT_ROOM_ID = "room-abc";

export const mockChatUser = {
  id: CHAT_USER_ID,
  name: "Test User",
  avatar: null,
};

export const mockChatOtherUser = {
  id: CHAT_OTHER_ID,
  name: "Other User",
  avatar: null,
  isActive: true,
};

export const mockChatRoom = {
  id: CHAT_ROOM_ID,
  roomKey: [CHAT_USER_ID, CHAT_OTHER_ID].sort().join("_"),
  createdAt: new Date("2024-01-01T10:00:00Z"),
  updatedAt: new Date("2024-01-01T10:00:00Z"),
  participants: [
    { userId: CHAT_USER_ID, lastReadAt: null, user: mockChatUser },
    { userId: CHAT_OTHER_ID, lastReadAt: null, user: mockChatOtherUser },
  ],
  messages: [],
};

export const mockChatMessage = {
  id: "msg-001",
  roomId: CHAT_ROOM_ID,
  senderId: CHAT_USER_ID,
  type: "TEXT",
  content: "hello",
  mediaUrl: null,
  createdAt: new Date("2024-01-01T10:00:00Z"),
  sender: { id: CHAT_USER_ID, name: "Test User", avatar: null },
};

export const mockChatParticipant = {
  roomId: CHAT_ROOM_ID,
  userId: CHAT_USER_ID,
  lastReadAt: null,
  joinedAt: new Date("2024-01-01T10:00:00Z"),
};