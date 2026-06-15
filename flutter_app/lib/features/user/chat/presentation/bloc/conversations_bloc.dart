import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/services/user_socket_service.dart';
import '../../../../../core/usecases/usecase.dart';
import '../../domain/entities/conversation_entity.dart';
import '../../domain/usecases/get_conversations.dart';
import 'conversations_event.dart';
import 'conversations_state.dart';

class ConversationsBloc
    extends Bloc<ConversationsEvent, ConversationsState> {
  final GetConversations getConversations;
  final UserSocketService socketService;

  StreamSubscription<Map<String, dynamic>>? _msgSub;

  ConversationsBloc({
    required this.getConversations,
    required this.socketService,
  }) : super(const ConversationsState.initial()) {
    on<ConversationsLoadRequested>(_onLoad);
    on<ConversationsRefreshRequested>(_onRefresh);
    on<ConversationsSocketMessageReceived>(_onSocketMessage);

    _msgSub = socketService.onChatMessageNew.listen(
      (data) => add(ConversationsSocketMessageReceived(data: data)),
    );
  }

  Future<void> _onLoad(
      ConversationsLoadRequested event, Emitter<ConversationsState> emit) async {
    emit(state.copyWith(
        status: ConversationsStatus.loading, clearError: true));
    final result = await getConversations(const NoParams());
    result.fold(
      (failure) => emit(state.copyWith(
        status: ConversationsStatus.error,
        errorMessage: 'Failed to load conversations',
      )),
      (convos) => emit(state.copyWith(
        status: ConversationsStatus.loaded,
        conversations: convos,
      )),
    );
  }

  Future<void> _onRefresh(ConversationsRefreshRequested event,
      Emitter<ConversationsState> emit) async {
    final result = await getConversations(const NoParams());
    result.fold(
      (failure) => emit(state.copyWith(
        errorMessage: 'Could not refresh',
      )),
      (convos) => emit(state.copyWith(
        status: ConversationsStatus.loaded,
        conversations: convos,
      )),
    );
  }

  void _onSocketMessage(ConversationsSocketMessageReceived event,
      Emitter<ConversationsState> emit) {
    final data = event.data;
    final roomId = data['roomId'] as String?;
    if (roomId == null) return;

    // Bump the conversation to the top with an incremented unread count.
    final convos = List<ConversationEntity>.from(state.conversations);
    final idx = convos.indexWhere((c) => c.roomId == roomId);
    if (idx == -1) {
      // Unknown room — refresh list to fetch it properly.
      add(const ConversationsRefreshRequested());
      return;
    }

    final existing = convos[idx];
    final updated = ConversationEntity(
      roomId: existing.roomId,
      otherUserId: existing.otherUserId,
      otherUserName: existing.otherUserName,
      otherUserAvatar: existing.otherUserAvatar,
      lastMessage: existing.lastMessage,
      unreadCount: existing.unreadCount + 1,
      updatedAt: DateTime.now(),
    );

    convos
      ..removeAt(idx)
      ..insert(0, updated);

    emit(state.copyWith(conversations: convos));
  }

  @override
  Future<void> close() {
    _msgSub?.cancel();
    return super.close();
  }
}
