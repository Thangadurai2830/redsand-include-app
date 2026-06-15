import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/services/user_socket_service.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../domain/usecases/block_user.dart';
import '../../domain/usecases/get_messages.dart';
import '../../domain/usecases/get_or_create_room.dart';
import '../../domain/usecases/mark_read.dart';
import '../../domain/usecases/send_message.dart';
import '../../domain/usecases/unblock_user.dart';
import '../../domain/usecases/upload_chat_media.dart';
import 'chat_event.dart';
import 'chat_state.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final GetOrCreateRoom getOrCreateRoom;
  final GetMessages getMessages;
  final SendMessage sendMessage;
  final MarkRead markRead;
  final BlockUser blockUser;
  final UnblockUser unblockUser;
  final UploadChatMedia uploadChatMedia;
  final UserSocketService socketService;
  final String currentUserId;

  StreamSubscription<Map<String, dynamic>>? _msgSub;
  StreamSubscription<Map<String, dynamic>>? _readSub;
  StreamSubscription<Map<String, dynamic>>? _typingSub;
  Timer? _typingResetTimer;

  ChatBloc({
    required this.getOrCreateRoom,
    required this.getMessages,
    required this.sendMessage,
    required this.markRead,
    required this.blockUser,
    required this.unblockUser,
    required this.uploadChatMedia,
    required this.socketService,
    required this.currentUserId,
  }) : super(const ChatState.initial()) {
    on<ChatRoomOpened>(_onRoomOpened);
    on<ChatRoomByIdOpened>(_onRoomByIdOpened);
    on<ChatRoomClosed>(_onRoomClosed);
    on<ChatMessageSent>(_onMessageSent);
    on<ChatMoreMessagesRequested>(_onMoreMessages);
    on<ChatMediaUploaded>(_onMediaUploaded);
    on<ChatTypingStarted>(_onTypingStarted);
    on<ChatUserBlocked>(_onUserBlocked);
    on<ChatUserUnblocked>(_onUserUnblocked);
    on<ChatSocketMessageReceived>(_onSocketMessage);
    on<ChatSocketMessagesRead>(_onSocketRead);
    on<ChatSocketTypingReceived>(_onSocketTyping);

    _subscribeSocket();
  }

  void _subscribeSocket() {
    _msgSub = socketService.onChatMessageNew.listen(
      (data) => add(ChatSocketMessageReceived(data: data)),
    );
    _readSub = socketService.onChatMessageRead.listen(
      (data) => add(ChatSocketMessagesRead(data: data)),
    );
    _typingSub = socketService.onChatTyping.listen(
      (data) => add(ChatSocketTypingReceived(data: data)),
    );
  }

  Future<void> _onRoomOpened(
      ChatRoomOpened event, Emitter<ChatState> emit) async {
    emit(state.copyWith(
      status: ChatStatus.loading,
      otherUserId: event.otherUserId,
      otherUserName: event.otherUserName,
      otherUserAvatar: event.otherUserAvatar,
      messages: const [],
      currentPage: 1,
      hasMore: true,
      clearError: true,
    ));

    final roomResult = await getOrCreateRoom(GetOrCreateRoomParams(
      otherUserId: event.otherUserId,
      listingId: event.listingId,
    ));

    await roomResult.fold(
      (failure) async => emit(state.copyWith(
        status: ChatStatus.error,
        errorMessage: 'Could not open chat room',
      )),
      (roomId) async {
        socketService.joinChatRoom(roomId);
        await _loadMessages(roomId, 1, emit);
        markRead(roomId);
      },
    );
  }

  Future<void> _onRoomByIdOpened(
      ChatRoomByIdOpened event, Emitter<ChatState> emit) async {
    emit(state.copyWith(
      status: ChatStatus.loading,
      roomId: event.roomId,
      otherUserId: event.otherUserId,
      otherUserName: event.otherUserName,
      otherUserAvatar: event.otherUserAvatar,
      messages: const [],
      currentPage: 1,
      hasMore: true,
      clearError: true,
    ));

    socketService.joinChatRoom(event.roomId);
    await _loadMessages(event.roomId, 1, emit);
    markRead(event.roomId);
  }

  Future<void> _loadMessages(
      String roomId, int page, Emitter<ChatState> emit) async {
    final result =
        await getMessages(GetMessagesParams(roomId: roomId, page: page));
    result.fold(
      (failure) => emit(state.copyWith(
        status: ChatStatus.error,
        errorMessage: 'Failed to load messages',
      )),
      (msgs) {
        // Backend returns newest-first; reverse so oldest is at top.
        final ordered = [...msgs.reversed];
        final merged =
            page == 1 ? ordered : [...ordered, ...state.messages];
        emit(state.copyWith(
          status: ChatStatus.loaded,
          roomId: roomId,
          messages: merged,
          currentPage: page,
          hasMore: msgs.length >= 50,
        ));
      },
    );
  }

  void _onRoomClosed(ChatRoomClosed event, Emitter<ChatState> emit) {
    final roomId = state.roomId;
    if (roomId != null) socketService.leaveChatRoom(roomId);
    emit(const ChatState.initial());
  }

  Future<void> _onMessageSent(
      ChatMessageSent event, Emitter<ChatState> emit) async {
    final roomId = state.roomId;
    if (roomId == null) return;

    emit(state.copyWith(status: ChatStatus.sending, clearError: true));

    final result = await sendMessage(SendMessageParams(
      roomId: roomId,
      content: event.content,
      type: event.type,
    ));

    result.fold(
      (failure) => emit(state.copyWith(
        status: ChatStatus.loaded,
        errorMessage: 'Failed to send message',
      )),
      (msg) => emit(state.copyWith(
        status: ChatStatus.loaded,
        messages: [...state.messages, msg],
      )),
    );
  }

  Future<void> _onMoreMessages(
      ChatMoreMessagesRequested event, Emitter<ChatState> emit) async {
    final roomId = state.roomId;
    if (roomId == null || !state.hasMore) return;
    if (state.status == ChatStatus.loading) return;

    emit(state.copyWith(status: ChatStatus.loading));
    await _loadMessages(roomId, state.currentPage + 1, emit);
  }

  Future<void> _onMediaUploaded(
      ChatMediaUploaded event, Emitter<ChatState> emit) async {
    final roomId = state.roomId;
    if (roomId == null) return;

    emit(state.copyWith(isUploading: true));

    final urlResult = await uploadChatMedia(event.filePath);
    await urlResult.fold(
      (failure) async => emit(state.copyWith(
        isUploading: false,
        errorMessage: 'Media upload failed',
      )),
      (url) async {
        emit(state.copyWith(isUploading: false));
        add(ChatMessageSent(content: url, type: MessageType.image));
      },
    );
  }

  void _onTypingStarted(ChatTypingStarted event, Emitter<ChatState> emit) {
    final roomId = state.roomId;
    if (roomId != null) socketService.sendTyping(roomId);
  }

  Future<void> _onUserBlocked(
      ChatUserBlocked event, Emitter<ChatState> emit) async {
    final result = await blockUser(event.userId);
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: 'Block failed')),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }

  Future<void> _onUserUnblocked(
      ChatUserUnblocked event, Emitter<ChatState> emit) async {
    final result = await unblockUser(event.userId);
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: 'Unblock failed')),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }

  // ── WebSocket handlers ──────────────────────────────────────────────────────

  void _onSocketMessage(
      ChatSocketMessageReceived event, Emitter<ChatState> emit) {
    final data = event.data;
    final incomingRoomId = data['roomId'] as String?;
    if (incomingRoomId == null || incomingRoomId != state.roomId) return;

    try {
      final msg = ChatMessageEntity(
        id: data['id'] as String? ?? '',
        roomId: incomingRoomId,
        senderId: data['senderId'] as String? ?? '',
        type: _parseType(data['type'] as String?),
        content: data['content'] as String? ?? '',
        mediaUrl: data['mediaUrl'] as String?,
        createdAt:
            DateTime.tryParse(data['createdAt'] as String? ?? '') ??
                DateTime.now(),
      );

      // Avoid duplicate if we already appended it from sendMessage response.
      if (state.messages.any((m) => m.id == msg.id)) return;

      emit(state.copyWith(
        status: ChatStatus.loaded,
        messages: [...state.messages, msg],
        isOtherTyping: false,
      ));

      final roomId = state.roomId;
      if (roomId != null) markRead(roomId);
    } catch (_) {}
  }

  void _onSocketRead(
      ChatSocketMessagesRead event, Emitter<ChatState> emit) {
    // Currently just a no-op at the message level; could add read receipts.
  }

  void _onSocketTyping(
      ChatSocketTypingReceived event, Emitter<ChatState> emit) {
    final roomId = event.data['roomId'] as String?;
    if (roomId != state.roomId) return;

    emit(state.copyWith(isOtherTyping: true));

    _typingResetTimer?.cancel();
    _typingResetTimer = Timer(const Duration(seconds: 3), () {
      if (!isClosed) add(const ChatSocketTypingReceived(data: {}));
    });
  }

  MessageType _parseType(String? raw) {
    switch (raw) {
      case 'IMAGE':
        return MessageType.image;
      case 'DOC':
        return MessageType.doc;
      default:
        return MessageType.text;
    }
  }

  @override
  Future<void> close() {
    _msgSub?.cancel();
    _readSub?.cancel();
    _typingSub?.cancel();
    _typingResetTimer?.cancel();
    return super.close();
  }
}
