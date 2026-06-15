import '../../domain/entities/notification_entity.dart';

class NotificationModel extends NotificationEntity {
  const NotificationModel({
    required super.id,
    required super.userId,
    required super.type,
    required super.channel,
    required super.title,
    required super.body,
    super.payload,
    super.readAt,
    required super.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as String,
      userId: json['userId'] as String,
      type: _parseType(json['type'] as String? ?? ''),
      channel: _parseChannel(json['channel'] as String? ?? ''),
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      payload: json['payload'] as Map<String, dynamic>?,
      readAt: json['readAt'] != null
          ? DateTime.tryParse(json['readAt'] as String)
          : null,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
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
}

class NotificationPageModel extends NotificationPage {
  const NotificationPageModel({
    required super.items,
    required super.page,
    required super.limit,
    required super.total,
    required super.totalPages,
    super.unreadCount,
  });

  factory NotificationPageModel.fromJson(Map<String, dynamic> json) {
    final pagination =
        json['pagination'] as Map<String, dynamic>? ?? const {};
    final rawList = json['data'];
    final items = rawList is List
        ? rawList
            .whereType<Map<String, dynamic>>()
            .map(NotificationModel.fromJson)
            .toList()
        : <NotificationModel>[];

    return NotificationPageModel(
      items: items,
      page: pagination['page'] as int? ?? 1,
      limit: pagination['limit'] as int? ?? 20,
      total: pagination['total'] as int? ?? 0,
      totalPages: pagination['totalPages'] as int? ?? 1,
      unreadCount: json['unreadCount'] as int? ?? 0,
    );
  }
}
