import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// Top-level handler required by Firebase for background messages.
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundMessageHandler(RemoteMessage message) async {
  // Background processing — no UI interaction here.
  debugPrint('[FCM background] ${message.notification?.title}');
}

class PushNotificationService {
  final Dio dio;

  PushNotificationService({required this.dio});

  /// Global navigator key — wire this into MaterialApp.navigatorKey so the
  /// service can push routes without a BuildContext.
  static final navigatorKey = GlobalKey<NavigatorState>();

  static final _localNotifications = FlutterLocalNotificationsPlugin();

  static const _androidChannel = AndroidNotificationChannel(
    'redsand_high_importance',
    'Redsand Notifications',
    description: 'Property alerts, IPO updates, and more',
    importance: Importance.high,
    playSound: true,
  );

  Future<void> init() async {
    FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundMessageHandler);

    // Request permission (iOS / Android 13+).
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      debugPrint('[FCM] permission denied');
      return;
    }

    // Set up local notifications for foreground display.
    await _initLocalNotifications();

    // Foreground messages — show a local notification since FCM suppresses UI.
    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification == null) return;
      _showLocalNotification(
        title: notification.title ?? '',
        body: notification.body ?? '',
        payload: _extractPayload(message.data),
      );
    });

    // App opened from a terminated state via notification tap.
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleMessageTap(initialMessage.data);
    }

    // App brought to foreground from background via notification tap.
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleMessageTap(message.data);
    });

    // Register token with backend.
    await _registerToken();

    // Refresh token when Firebase rotates it.
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      _sendTokenToBackend(newToken);
    });
  }

  /// Extracts a structured payload map from FCM data for navigation decisions.
  static Map<String, String?> _extractPayloadMap(Map<String, dynamic> data) {
    return {
      'listingId': data['listingId'] as String?,
      'screen': data['screen'] as String?,
      'roomId': data['roomId'] as String?,
      'leadId': data['leadId'] as String?,
      'ipoId': data['ipoId'] as String?,
      'action': data['action'] as String?,
      'type': data['type'] as String?,
    };
  }

  /// Legacy helper — keeps local-notification payload as a compact string.
  static String _extractPayload(Map<String, dynamic> data) {
    final map = _extractPayloadMap(data);

    final screen = map['screen'];
    if (screen == 'owner_dashboard') return 'owner:dashboard';

    final listingId = map['listingId'];
    if (listingId != null && listingId.isNotEmpty) {
      final action = map['action'];
      if (action == 'review') return 'owner:dashboard';
      return 'listing:$listingId';
    }

    final roomId = map['roomId'];
    if (roomId != null && roomId.isNotEmpty) return 'chat:$roomId';

    final leadId = map['leadId'];
    if (leadId != null && leadId.isNotEmpty) return 'lead:$leadId';

    final ipoId = map['ipoId'];
    if (ipoId != null && ipoId.isNotEmpty) return 'ipo:$ipoId';

    return '';
  }

  /// Navigates to the relevant screen based on the notification payload.
  static void _handleMessageTap(Map<String, dynamic> data) {
    final payload = _extractPayload(data);
    _navigateFromPayload(payload);
  }

  /// Called when the user taps a local (foreground) notification.
  static void _onLocalNotificationTap(NotificationResponse response) {
    final payload = response.payload ?? '';
    _navigateFromPayload(payload);
  }

  static void _navigateFromPayload(String payload) {
    if (payload.isEmpty) return;
    final nav = navigatorKey.currentState;
    if (nav == null) return;

    if (payload == 'owner:dashboard') {
      // Listing approved/rejected or admin review action — go to owner dashboard
      // and let the dashboard BLoC refresh to show the updated listing status.
      nav.pushNamedAndRemoveUntil(
        '/owner/dashboard',
        (route) => route.settings.name == '/',
      );
    } else if (payload.startsWith('listing:')) {
      // Deep-link to notifications page — full ListingEntity is not available
      // from the push payload alone; let the user tap through from there.
      nav.pushNamed('/user/notifications');
    } else if (payload.startsWith('chat:')) {
      nav.pushNamed('/user/conversations');
    } else if (payload.startsWith('lead:') || payload.startsWith('ipo:')) {
      nav.pushNamed('/user/notifications');
    } else {
      nav.pushNamed('/user/notifications');
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    // Create high-importance channel on Android.
    if (Platform.isAndroid) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_androidChannel);
    }
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String payload = '',
  }) async {
    final androidDetails = AndroidNotificationDetails(
      _androidChannel.id,
      _androidChannel.name,
      channelDescription: _androidChannel.description,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  Future<void> _registerToken() async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null) return;
    await _sendTokenToBackend(token);
  }

  Future<void> _sendTokenToBackend(String token) async {
    try {
      final platform = Platform.isIOS ? 'ios' : 'android';
      await dio.post(
        '/api/notifications/fcm-token',
        data: {'token': token, 'platform': platform},
      );
      debugPrint('[FCM] token registered: ${token.substring(0, 12)}...');
    } catch (e) {
      debugPrint('[FCM] token registration failed: $e');
    }
  }

  Future<void> unregisterToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      await dio.delete(
        '/api/notifications/fcm-token',
        data: {'token': token},
      );
      await FirebaseMessaging.instance.deleteToken();
      debugPrint('[FCM] token unregistered');
    } catch (e) {
      debugPrint('[FCM] token unregistration failed: $e');
    }
  }
}
