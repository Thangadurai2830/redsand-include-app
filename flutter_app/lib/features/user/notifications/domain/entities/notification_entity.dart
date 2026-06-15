import 'package:equatable/equatable.dart';

enum NotificationType {
  newInterest,
  message,
  siteVisit,
  listingApproved,
  listingRejected,
  counterOffer,
  otp,
  priceDrop,
  ipoAlert,
  newProperty,
  unknown,
}

enum NotificationChannel { email, sms, push, inApp, whatsApp, unknown }

class NotificationEntity extends Equatable {
  final String id;
  final String userId;
  final NotificationType type;
  final NotificationChannel channel;
  final String title;
  final String body;
  final Map<String, dynamic>? payload;
  final DateTime? readAt;
  final DateTime createdAt;

  const NotificationEntity({
    required this.id,
    required this.userId,
    required this.type,
    required this.channel,
    required this.title,
    required this.body,
    this.payload,
    this.readAt,
    required this.createdAt,
  });

  bool get isRead => readAt != null;

  @override
  List<Object?> get props =>
      [id, userId, type, channel, title, body, payload, readAt, createdAt];
}

class NotificationPage extends Equatable {
  final List<NotificationEntity> items;
  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final int unreadCount;

  const NotificationPage({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
    this.unreadCount = 0,
  });

  bool get hasNextPage => page < totalPages;

  @override
  List<Object?> get props =>
      [items, page, limit, total, totalPages, unreadCount];
}
