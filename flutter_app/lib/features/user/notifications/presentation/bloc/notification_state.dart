import 'package:equatable/equatable.dart';

import '../../domain/entities/notification_entity.dart';

enum NotificationStatus { initial, loading, success, failure, loadingMore }

class NotificationState extends Equatable {
  // inbox tab
  final List<NotificationEntity> notifications;
  final int inboxPage;
  final bool inboxHasMore;
  final int unreadCount;

  // history tab
  final List<NotificationEntity> history;
  final int historyPage;
  final bool historyHasMore;

  final NotificationStatus status;
  final String? errorMessage;
  final String? actionMessage;

  const NotificationState({
    this.notifications = const [],
    this.inboxPage = 0,
    this.inboxHasMore = true,
    this.unreadCount = 0,
    this.history = const [],
    this.historyPage = 0,
    this.historyHasMore = true,
    this.status = NotificationStatus.initial,
    this.errorMessage,
    this.actionMessage,
  });

  NotificationState copyWith({
    List<NotificationEntity>? notifications,
    int? inboxPage,
    bool? inboxHasMore,
    int? unreadCount,
    List<NotificationEntity>? history,
    int? historyPage,
    bool? historyHasMore,
    NotificationStatus? status,
    String? errorMessage,
    String? actionMessage,
    bool clearError = false,
    bool clearAction = false,
  }) {
    return NotificationState(
      notifications: notifications ?? this.notifications,
      inboxPage: inboxPage ?? this.inboxPage,
      inboxHasMore: inboxHasMore ?? this.inboxHasMore,
      unreadCount: unreadCount ?? this.unreadCount,
      history: history ?? this.history,
      historyPage: historyPage ?? this.historyPage,
      historyHasMore: historyHasMore ?? this.historyHasMore,
      status: status ?? this.status,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      actionMessage:
          clearAction ? null : actionMessage ?? this.actionMessage,
    );
  }

  @override
  List<Object?> get props => [
        notifications,
        inboxPage,
        inboxHasMore,
        unreadCount,
        history,
        historyPage,
        historyHasMore,
        status,
        errorMessage,
        actionMessage,
      ];
}
