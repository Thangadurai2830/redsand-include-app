import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../../core/services/user_socket_service.dart';
import '../../domain/entities/notification_entity.dart';
import '../../domain/usecases/delete_notification.dart';
import '../../domain/usecases/get_notification_history.dart';
import '../../domain/usecases/get_notifications.dart';
import '../../domain/usecases/mark_all_notifications_read.dart';
import '../../domain/usecases/mark_notification_read.dart';
import 'notification_event.dart';
import 'notification_state.dart';

class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final GetNotifications getNotifications;
  final GetNotificationHistory getNotificationHistory;
  final MarkNotificationRead markNotificationRead;
  final MarkAllNotificationsRead markAllNotificationsRead;
  final DeleteNotification deleteNotification;

  StreamSubscription<JsonMap>? _socketSub;

  NotificationBloc({
    required this.getNotifications,
    required this.getNotificationHistory,
    required this.markNotificationRead,
    required this.markAllNotificationsRead,
    required this.deleteNotification,
    UserSocketService? socketService,
  }) : super(const NotificationState()) {
    on<NotificationsLoadRequested>(_onLoad);
    on<NotificationsRefreshRequested>(_onRefresh);
    on<NotificationsNextPageRequested>(_onNextPage);
    on<NotificationHistoryLoadRequested>(_onHistoryLoad);
    on<NotificationHistoryNextPageRequested>(_onHistoryNextPage);
    on<NotificationMarkReadRequested>(_onMarkRead);
    on<NotificationMarkAllReadRequested>(_onMarkAllRead);
    on<NotificationDeleteRequested>(_onDelete);
    on<NotificationReceivedFromSocket>(_onSocketNotification);

    if (socketService != null) {
      _socketSub = socketService.onNotification.listen(
        (data) => add(NotificationReceivedFromSocket(data)),
      );
    }
  }

  @override
  Future<void> close() async {
    await _socketSub?.cancel();
    return super.close();
  }

  Future<void> _onLoad(
      NotificationsLoadRequested event, Emitter<NotificationState> emit) async {
    if (state.inboxPage > 0) return; // already loaded
    emit(state.copyWith(status: NotificationStatus.loading));
    final result = await getNotifications(page: 1);
    result.fold(
      (failure) => emit(state.copyWith(
        status: NotificationStatus.failure,
        errorMessage: 'Failed to load notifications',
      )),
      (page) => emit(state.copyWith(
        status: NotificationStatus.success,
        notifications: page.items,
        inboxPage: 1,
        inboxHasMore: page.hasNextPage,
        unreadCount: page.unreadCount,
      )),
    );
  }

  Future<void> _onRefresh(NotificationsRefreshRequested event,
      Emitter<NotificationState> emit) async {
    emit(state.copyWith(status: NotificationStatus.loading));
    final result = await getNotifications(page: 1);
    result.fold(
      (failure) => emit(state.copyWith(
        status: NotificationStatus.failure,
        errorMessage: 'Failed to refresh notifications',
      )),
      (page) => emit(state.copyWith(
        status: NotificationStatus.success,
        notifications: page.items,
        inboxPage: 1,
        inboxHasMore: page.hasNextPage,
        unreadCount: page.unreadCount,
      )),
    );
  }

  Future<void> _onNextPage(NotificationsNextPageRequested event,
      Emitter<NotificationState> emit) async {
    if (!state.inboxHasMore ||
        state.status == NotificationStatus.loadingMore) {
      return;
    }
    emit(state.copyWith(status: NotificationStatus.loadingMore));
    final nextPage = state.inboxPage + 1;
    final result = await getNotifications(page: nextPage);
    result.fold(
      (failure) => emit(state.copyWith(status: NotificationStatus.success)),
      (page) => emit(state.copyWith(
        status: NotificationStatus.success,
        notifications: [...state.notifications, ...page.items],
        inboxPage: nextPage,
        inboxHasMore: page.hasNextPage,
        unreadCount: page.unreadCount,
      )),
    );
  }

  Future<void> _onHistoryLoad(NotificationHistoryLoadRequested event,
      Emitter<NotificationState> emit) async {
    if (state.historyPage > 0) return;
    emit(state.copyWith(status: NotificationStatus.loading));
    final result = await getNotificationHistory(page: 1);
    result.fold(
      (failure) => emit(state.copyWith(
        status: NotificationStatus.failure,
        errorMessage: 'Failed to load history',
      )),
      (page) => emit(state.copyWith(
        status: NotificationStatus.success,
        history: page.items,
        historyPage: 1,
        historyHasMore: page.hasNextPage,
      )),
    );
  }

  Future<void> _onHistoryNextPage(NotificationHistoryNextPageRequested event,
      Emitter<NotificationState> emit) async {
    if (!state.historyHasMore ||
        state.status == NotificationStatus.loadingMore) {
      return;
    }
    emit(state.copyWith(status: NotificationStatus.loadingMore));
    final nextPage = state.historyPage + 1;
    final result = await getNotificationHistory(page: nextPage);
    result.fold(
      (failure) => emit(state.copyWith(status: NotificationStatus.success)),
      (page) => emit(state.copyWith(
        status: NotificationStatus.success,
        history: [...state.history, ...page.items],
        historyPage: nextPage,
        historyHasMore: page.hasNextPage,
      )),
    );
  }

  Future<void> _onMarkRead(NotificationMarkReadRequested event,
      Emitter<NotificationState> emit) async {
    final result = await markNotificationRead(event.id);
    result.fold(
      (_) {},
      (updated) {
        final updatedList = state.notifications.map((n) {
          return n.id == updated.id ? updated : n;
        }).toList();
        final newUnread =
            (state.unreadCount - 1).clamp(0, state.unreadCount);
        emit(state.copyWith(
          notifications: updatedList,
          unreadCount: newUnread,
        ));
      },
    );
  }

  Future<void> _onMarkAllRead(NotificationMarkAllReadRequested event,
      Emitter<NotificationState> emit) async {
    final result = await markAllNotificationsRead();
    result.fold(
      (_) {},
      (_) {
        final updatedList = state.notifications
            .map((n) => _withReadAt(n))
            .toList();
        emit(state.copyWith(
          notifications: updatedList,
          unreadCount: 0,
          actionMessage: 'All notifications marked as read',
        ));
      },
    );
  }

  Future<void> _onDelete(NotificationDeleteRequested event,
      Emitter<NotificationState> emit) async {
    final result = await deleteNotification(event.id);
    result.fold(
      (_) {},
      (_) {
        final wasUnread =
            state.notifications.any((n) => n.id == event.id && !n.isRead);
        final updatedInbox =
            state.notifications.where((n) => n.id != event.id).toList();
        final updatedHistory =
            state.history.where((n) => n.id != event.id).toList();
        final newUnread = wasUnread
            ? (state.unreadCount - 1).clamp(0, state.unreadCount)
            : state.unreadCount;
        emit(state.copyWith(
          notifications: updatedInbox,
          history: updatedHistory,
          unreadCount: newUnread,
          actionMessage: 'Notification deleted',
        ));
      },
    );
  }

  void _onSocketNotification(
      NotificationReceivedFromSocket event, Emitter<NotificationState> emit) {
    // Build a minimal entity from the socket payload and prepend to inbox.
    // The payload shape from emitNotification() is: {id, userId, type, channel,
    // title, body, payload, readAt, createdAt} — same structure as the REST response.
    try {
      final d = event.data;
      final id = d['id'] as String?;
      if (id == null) return; // raw socket push without a DB id — skip

      final entity = NotificationEntity(
        id: id,
        userId: d['userId'] as String? ?? '',
        type: _parseType(d['type'] as String? ?? ''),
        channel: _parseChannel(d['channel'] as String? ?? ''),
        title: d['title'] as String? ?? '',
        body: d['body'] as String? ?? '',
        payload: d['payload'] as Map<String, dynamic>?,
        readAt: d['readAt'] != null
            ? DateTime.tryParse(d['readAt'] as String)
            : null,
        createdAt:
            DateTime.tryParse(d['createdAt'] as String? ?? '') ?? DateTime.now(),
      );

      // Deduplicate — don't add if already present.
      if (state.notifications.any((n) => n.id == entity.id)) return;

      emit(state.copyWith(
        notifications: [entity, ...state.notifications],
        unreadCount: state.unreadCount + 1,
      ));
    } catch (_) {
      // Malformed payload — discard silently.
    }
  }

  static NotificationType _parseType(String raw) {
    switch (raw) {
      case 'NEW_INTEREST':
        return NotificationType.newInterest;
      case 'MESSAGE':
        return NotificationType.message;
      case 'SITE_VISIT':
        return NotificationType.siteVisit;
      case 'LISTING_APPROVED':
        return NotificationType.listingApproved;
      case 'LISTING_REJECTED':
        return NotificationType.listingRejected;
      case 'COUNTER_OFFER':
        return NotificationType.counterOffer;
      case 'OTP':
        return NotificationType.otp;
      case 'PRICE_DROP':
        return NotificationType.priceDrop;
      case 'IPO_ALERT':
        return NotificationType.ipoAlert;
      case 'NEW_PROPERTY':
        return NotificationType.newProperty;
      default:
        return NotificationType.unknown;
    }
  }

  static NotificationChannel _parseChannel(String raw) {
    switch (raw) {
      case 'EMAIL':
        return NotificationChannel.email;
      case 'SMS':
        return NotificationChannel.sms;
      case 'PUSH':
        return NotificationChannel.push;
      case 'IN_APP':
        return NotificationChannel.inApp;
      case 'WHATSAPP':
        return NotificationChannel.whatsApp;
      default:
        return NotificationChannel.unknown;
    }
  }

  NotificationEntity _withReadAt(NotificationEntity n) {
    if (n.isRead) return n;
    // Return same entity with readAt set — we use the model layer trick:
    // cast to reconstruct with readAt = now.
    return NotificationEntity(
      id: n.id,
      userId: n.userId,
      type: n.type,
      channel: n.channel,
      title: n.title,
      body: n.body,
      payload: n.payload,
      readAt: DateTime.now(),
      createdAt: n.createdAt,
    );
  }
}
