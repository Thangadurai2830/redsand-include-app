import 'package:equatable/equatable.dart';

import '../../domain/entities/chat_message_entity.dart';

enum ChatStatus { initial, loading, loaded, sending, error }

class ChatState extends Equatable {
  final ChatStatus status;
  final String? roomId;
  final String? otherUserId;
  final String otherUserName;
  final String? otherUserAvatar;
  final List<ChatMessageEntity> messages;
  final bool hasMore;
  final int currentPage;
  final bool isOtherTyping;
  final bool isUploading;
  final String? errorMessage;

  const ChatState({
    this.status = ChatStatus.initial,
    this.roomId,
    this.otherUserId,
    this.otherUserName = '',
    this.otherUserAvatar,
    this.messages = const [],
    this.hasMore = true,
    this.currentPage = 1,
    this.isOtherTyping = false,
    this.isUploading = false,
    this.errorMessage,
  });

  const ChatState.initial() : this();

  ChatState copyWith({
    ChatStatus? status,
    String? roomId,
    String? otherUserId,
    String? otherUserName,
    String? otherUserAvatar,
    List<ChatMessageEntity>? messages,
    bool? hasMore,
    int? currentPage,
    bool? isOtherTyping,
    bool? isUploading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ChatState(
      status: status ?? this.status,
      roomId: roomId ?? this.roomId,
      otherUserId: otherUserId ?? this.otherUserId,
      otherUserName: otherUserName ?? this.otherUserName,
      otherUserAvatar: otherUserAvatar ?? this.otherUserAvatar,
      messages: messages ?? this.messages,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      isOtherTyping: isOtherTyping ?? this.isOtherTyping,
      isUploading: isUploading ?? this.isUploading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        roomId,
        otherUserId,
        otherUserName,
        otherUserAvatar,
        messages,
        hasMore,
        currentPage,
        isOtherTyping,
        isUploading,
        errorMessage,
      ];
}
