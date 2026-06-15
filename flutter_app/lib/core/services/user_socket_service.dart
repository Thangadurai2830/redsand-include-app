import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

// ANSI color helpers — only active in debug mode
// ignore: avoid_print
void _wsLog(String msg) {
  if (kDebugMode) print(msg);
}

const _r  = '\x1B[0m';    // reset
const _ts = '\x1B[33m';   // yellow  — timestamp
const _in = '\x1B[36m';   // cyan    — ← incoming (ping from server / pong received)
const _out= '\x1B[32m';   // green   — → outgoing (ping sent / pong reply)
const _dim= '\x1B[90m';   // gray    — meta (rtt, ts, uid)
const _err= '\x1B[31m';   // red     — disconnect / error

String _now() {
  final t = DateTime.now();
  String p(int v, [int w = 2]) => v.toString().padLeft(w, '0');
  return '${p(t.hour)}:${p(t.minute)}:${p(t.second)}.${p(t.millisecond, 3)}';
}

// Socket.io v4 packet types (EIO=4, transport=websocket):
//   "2"        → server ping        → reply "3"
//   "3"        → server pong ack
//   "40{...}"  → client CONNECT with auth payload
//   "41"       → client DISCONNECT
//   "42[e,d]"  → EVENT  (client → server or server → client)
//   "2"        → ENGINE ping  (reply "3" immediately)

typedef JsonMap = Map<String, dynamic>;

enum SocketConnectionState { disconnected, connecting, connected }

enum WsPingPongEvent { pingSent, pongReceived, disconnected }

class UserSocketService {
  final String baseUrl;
  final String token;

  UserSocketService({required this.baseUrl, required this.token});

  // ── Internal state ────────────────────────────────────────────────────────────

  WebSocket? _ws;
  bool _disposed = false;
  Timer? _heartbeatTimer;   // sends application-level ping every 20 s
  Timer? _reconnectTimer;
  Timer? _pongTimeoutTimer; // if no pong within 8 s → reconnect

  SocketConnectionState _state = SocketConnectionState.disconnected;
  SocketConnectionState get connectionState => _state;
  bool get isConnected => _state == SocketConnectionState.connected;

  // Fires whenever connection state changes.
  final _connectionStateController =
      StreamController<SocketConnectionState>.broadcast();
  Stream<SocketConnectionState> get onConnectionStateChange =>
      _connectionStateController.stream;

  // ── Event stream controllers ───────────────────────────────────────────────────

  final _profileController = StreamController<JsonMap>.broadcast();
  final _listingUpdatedController = StreamController<JsonMap>.broadcast();
  final _listingNewController = StreamController<JsonMap>.broadcast();
  final _listingSavedController = StreamController<JsonMap>.broadcast();
  final _listingUnsavedController = StreamController<JsonMap>.broadcast();
  final _propertyViewCountController = StreamController<JsonMap>.broadcast();
  final _propertyContactRevealedController = StreamController<JsonMap>.broadcast();
  final _reviewNewController = StreamController<JsonMap>.broadcast();
  final _siteVisitController = StreamController<JsonMap>.broadcast();
  final _savedSearchAlertController = StreamController<JsonMap>.broadcast();
  final _notificationController = StreamController<JsonMap>.broadcast();
  final _chatMessageNewController = StreamController<JsonMap>.broadcast();
  final _chatMessageReadController = StreamController<JsonMap>.broadcast();
  final _chatTypingController = StreamController<JsonMap>.broadcast();
  final _pingPongController = StreamController<WsPingPongEvent>.broadcast();

  // ── Public streams ────────────────────────────────────────────────────────────

  Stream<JsonMap> get onProfileUpdated => _profileController.stream;
  Stream<JsonMap> get onListingUpdated => _listingUpdatedController.stream;
  Stream<JsonMap> get onListingNew => _listingNewController.stream;
  Stream<JsonMap> get onListingSaved => _listingSavedController.stream;
  Stream<JsonMap> get onListingUnsaved => _listingUnsavedController.stream;
  Stream<JsonMap> get onPropertyViewCount => _propertyViewCountController.stream;
  Stream<JsonMap> get onPropertyContactRevealed =>
      _propertyContactRevealedController.stream;
  Stream<JsonMap> get onReviewNew => _reviewNewController.stream;
  Stream<JsonMap> get onSiteVisitUpdated => _siteVisitController.stream;
  Stream<JsonMap> get onSavedSearchAlert => _savedSearchAlertController.stream;
  Stream<JsonMap> get onNotification => _notificationController.stream;
  Stream<JsonMap> get onChatMessageNew => _chatMessageNewController.stream;
  Stream<JsonMap> get onChatMessageRead => _chatMessageReadController.stream;
  Stream<JsonMap> get onChatTyping => _chatTypingController.stream;
  Stream<WsPingPongEvent> get onPingPong => _pingPongController.stream;

  // ── Connection ─────────────────────────────────────────────────────────────────

  Future<void> connect() async {
    if (_disposed || _state == SocketConnectionState.connecting) return;

    _setState(SocketConnectionState.connecting);

    try {
      _ws = await WebSocket.connect(
        _buildUri().toString(),
        headers: {'Authorization': 'Bearer $token'},
      );

      _ws!.listen(
        _onData,
        onError: (_) => _handleDisconnect(),
        onDone: _handleDisconnect,
        cancelOnError: false,
      );

      // Socket.io v4 CONNECT packet with auth token.
      // State is set to connected only when server sends back "40" ack in _onData.
      _ws!.add('40${jsonEncode({'token': token})}');
    } catch (_) {
      _setState(SocketConnectionState.disconnected);
      _scheduleReconnect();
    }
  }

  // ── Heartbeat (application-level ping/pong) ────────────────────────────────────
  //
  // Every 20 s we emit a Socket.io "ping" event to the server.
  // The server replies with "pong". If no pong arrives within 8 s we treat the
  // connection as dead and reconnect.
  // Separately we reply to the EIO transport ping ("2") with "3" immediately.

  void _startHeartbeat() {
    _stopHeartbeat();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_ws?.readyState == WebSocket.open) {
        final ts = DateTime.now().millisecondsSinceEpoch;
        emit('ping', {'ts': ts});
        _pingPongController.add(WsPingPongEvent.pingSent);
        _wsLog('$_ts${_now()}$_r  [ws] $_out→  ping$_r  $_dim ts=$ts$_r');
        _startPongTimeout();
      }
    });
  }

  void _startPongTimeout() {
    _pongTimeoutTimer?.cancel();
    _pongTimeoutTimer = Timer(const Duration(seconds: 8), () {
      // No pong received — connection is stale.
      _handleDisconnect();
    });
  }

  void _cancelPongTimeout() {
    _pongTimeoutTimer?.cancel();
    _pongTimeoutTimer = null;
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _cancelPongTimeout();
  }

  // ── Outbound emitters ─────────────────────────────────────────────────────────

  void emit(String event, [JsonMap? data]) {
    if (_ws?.readyState != WebSocket.open) return;
    final payload = data != null ? [event, data] : [event];
    _ws!.add('42${jsonEncode(payload)}');
  }

  void joinPropertyRoom(String listingId) =>
      emit('property:join', {'listingId': listingId});

  void leavePropertyRoom(String listingId) =>
      emit('property:leave', {'listingId': listingId});

  void joinChatRoom(String roomId) =>
      emit('chat:join', {'roomId': roomId});

  void leaveChatRoom(String roomId) =>
      emit('chat:leave', {'roomId': roomId});

  void sendTyping(String roomId) =>
      emit('chat:typing', {'roomId': roomId});

  void notifyOnline() => emit('presence:online');

  // ── Internal data handler ──────────────────────────────────────────────────────

  void _onData(dynamic raw) {
    if (raw is! String || raw.isEmpty) return;

    // EIO transport ping — reply immediately.
    if (raw == '2') {
      _ws?.add('3');
      return;
    }

    // Transport pong — ignore.
    if (raw == '3') return;

    // Socket.io CONNECT ack — server accepted the auth payload.
    if (raw.startsWith('40')) {
      if (_state != SocketConnectionState.connected) {
        _setState(SocketConnectionState.connected);
        _startHeartbeat();
        _wsLog('$_ts${_now()}$_r  [ws] $_out•  connected$_r');
      }
      return;
    }

    if (!raw.startsWith('42')) return;

    try {
      final decoded = jsonDecode(raw.substring(2));
      if (decoded is! List || decoded.isEmpty) return;

      final event = decoded[0] as String?;
      final data = decoded.length > 1 && decoded[1] is Map<String, dynamic>
          ? decoded[1] as JsonMap
          : <String, dynamic>{};

      switch (event) {
        // ── Application-level pong from server ─────────────────────────────────
        case 'pong':
          _cancelPongTimeout();
          _pingPongController.add(WsPingPongEvent.pongReceived);
          final sentTs = data['ts'] as int?;
          if (sentTs != null) {
            final rtt = DateTime.now().millisecondsSinceEpoch - sentTs;
            _wsLog('$_ts${_now()}$_r  [ws] $_in←  pong$_r  $_dim rtt=${rtt}ms$_r');
          } else {
            _wsLog('$_ts${_now()}$_r  [ws] $_in←  pong$_r');
          }

        // ── Profile ────────────────────────────────────────────────────────────
        case 'user:profile:updated':
          _profileController.add(data);

        // ── Listings / Home ────────────────────────────────────────────────────
        case 'listing:updated':
          _listingUpdatedController.add(data);
        case 'listing:new':
          _listingNewController.add(data);
        case 'listing:saved':
          _listingSavedController.add(data);
        case 'listing:unsaved':
          _listingUnsavedController.add(data);

        // ── Property details ───────────────────────────────────────────────────
        case 'property:view:count':
          _propertyViewCountController.add(data);
        case 'property:contact:revealed':
          _propertyContactRevealedController.add(data);

        // ── Reviews ────────────────────────────────────────────────────────────
        case 'review:new':
          _reviewNewController.add(data);

        // ── Site visits ────────────────────────────────────────────────────────
        case 'user:site-visit:updated':
          _siteVisitController.add(data);

        // ── Saved searches ─────────────────────────────────────────────────────
        case 'saved-search:alert':
          _savedSearchAlertController.add(data);

        // ── Notifications ──────────────────────────────────────────────────────
        case 'notification:new':
          _notificationController.add(data);

        // ── Chat ───────────────────────────────────────────────────────────────
        case 'chat:message:new':
          _chatMessageNewController.add(data);
        case 'chat:message:read':
          _chatMessageReadController.add(data);
        case 'chat:typing':
          _chatTypingController.add(data);
      }
    } catch (_) {
      // Malformed packet — discard silently.
    }
  }

  // ── Disconnect / reconnect ────────────────────────────────────────────────────

  void _handleDisconnect() {
    if (_disposed) return;
    _stopHeartbeat();
    _ws = null;
    if (_state != SocketConnectionState.disconnected) {
      _setState(SocketConnectionState.disconnected);
      _pingPongController.add(WsPingPongEvent.disconnected);
      _wsLog('$_ts${_now()}$_r  [ws] $_err•  disconnected — reconnecting in 5s$_r');
    }
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      if (!_disposed) connect();
    });
  }

  void _setState(SocketConnectionState next) {
    if (_state == next) return;
    _state = next;
    if (!_connectionStateController.isClosed) {
      _connectionStateController.add(_state);
    }
  }

  // ── URI builder ───────────────────────────────────────────────────────────────

  Uri _buildUri() {
    var url = baseUrl
        .replaceFirst(RegExp(r'^https://'), 'wss://')
        .replaceFirst(RegExp(r'^http://'), 'ws://');
    if (url.endsWith('/')) url = url.substring(0, url.length - 1);
    return Uri.parse('$url/socket.io/?EIO=4&transport=websocket');
  }

  // ── Dispose ───────────────────────────────────────────────────────────────────

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _stopHeartbeat();
    _reconnectTimer?.cancel();
    _ws?.close();
    _connectionStateController.close();
    _profileController.close();
    _listingUpdatedController.close();
    _listingNewController.close();
    _listingSavedController.close();
    _listingUnsavedController.close();
    _propertyViewCountController.close();
    _propertyContactRevealedController.close();
    _reviewNewController.close();
    _siteVisitController.close();
    _savedSearchAlertController.close();
    _notificationController.close();
    _chatMessageNewController.close();
    _chatMessageReadController.close();
    _chatTypingController.close();
    _pingPongController.close();
  }
}
