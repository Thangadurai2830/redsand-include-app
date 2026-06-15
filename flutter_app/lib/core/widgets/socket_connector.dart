import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../bloc/socket_bloc.dart';
import '../services/user_socket_service.dart';
import '../../features/user/home/presentation/bloc/home_bloc.dart';
import '../../features/user/home/presentation/bloc/home_event.dart';
import '../../features/user/property_details/presentation/bloc/property_details_bloc.dart';
import '../../features/user/property_details/presentation/bloc/property_details_event.dart';
import '../../features/user/saved_listings/presentation/bloc/saved_listings_bloc.dart';
import '../../features/user/saved_listings/presentation/bloc/saved_listings_event.dart';
import '../../features/user/saved_searches/presentation/bloc/saved_searches_bloc.dart';
import '../../features/user/saved_searches/presentation/bloc/saved_searches_event.dart';
import '../../features/user/schedule_visit/presentation/bloc/schedule_visit_bloc.dart';
import '../../features/user/schedule_visit/presentation/bloc/schedule_visit_event.dart';
import '../../features/user/reviews/presentation/bloc/reviews_bloc.dart';
import '../../features/user/reviews/presentation/bloc/reviews_event.dart';
import '../../features/user/search_result/presentation/bloc/search_result_bloc.dart';
import '../../features/user/search_result/presentation/bloc/search_result_event.dart';
import '../../features/shared/profile/presentation/bloc/profile_bloc.dart';
import '../../features/shared/profile/presentation/bloc/profile_event.dart';

// SocketConnector
//
// Wrap around your authenticated scaffold. On mount it:
//   1. Reads the stored JWT and fires SocketConnect.
//   2. Wires every stream → matching BLoC once connected.
//   3. Automatically re-wires subscriptions after a reconnect — the service
//      exposes onConnectionStateChange so we can detect when a dropped
//      connection comes back up.
//
// All BLoC lookups via context.read, so the BLoCs must already be provided
// above this widget in the tree.

class SocketConnector extends StatefulWidget {
  final Widget child;
  const SocketConnector({super.key, required this.child});

  @override
  State<SocketConnector> createState() => _SocketConnectorState();
}

class _SocketConnectorState extends State<SocketConnector> {
  final List<StreamSubscription<dynamic>> _eventSubs = [];
  StreamSubscription<SocketConnectionState>? _stateSub;
  UserSocketService? _service;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  // ── Bootstrap ─────────────────────────────────────────────────────────────────

  Future<void> _bootstrap() async {
    const secureStorage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true, resetOnError: true),
    );
    final raw = await secureStorage.read(key: 'auth_token');
    if (raw == null || !mounted) return;

    final String? token;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      token = map['access_token'] as String?;
    } catch (_) {
      return;
    }
    if (token == null || !mounted) return;

    final socketBloc = context.read<SocketBloc>();
    socketBloc.add(SocketConnect(token));

    // Wait for the initial connection (10 s max).
    final initialState = await socketBloc.stream
        .firstWhere((s) => s is SocketConnected || s is SocketDisconnected)
        .timeout(const Duration(seconds: 10),
            onTimeout: () => const SocketDisconnected());

    if (!mounted || initialState is! SocketConnected) return;

    _service = socketBloc.service;
    if (_service == null) return;

    _wireSubscriptions(_service!);
    _watchReconnects(_service!);

    // Tell the server this user is online.
    _service!.notifyOnline();
  }

  // ── Wire event streams → BLoC events ─────────────────────────────────────────

  void _wireSubscriptions(UserSocketService svc) {
    _cancelEventSubs();

    B? bloc<B extends StateStreamableSource<Object?>>() {
      try {
        return context.read<B>();
      } catch (_) {
        return null;
      }
    }

    // Profile
    _eventSubs.add(svc.onProfileUpdated.listen((data) {
      bloc<ProfileBloc>()?.add(ProfileUpdatedSocket(data));
    }));
    _eventSubs.add(svc.onSiteVisitUpdated.listen((data) {
      bloc<ProfileBloc>()?.add(ProfileSiteVisitUpdatedSocket(data));
      bloc<ScheduleVisitBloc>()?.add(ScheduleVisitUpdatedSocket(data));
    }));

    // Home / Listings
    _eventSubs.add(svc.onListingUpdated.listen((data) {
      bloc<HomeBloc>()?.add(HomeListingUpdatedSocket(data));
      bloc<SearchResultBloc>()?.add(SearchResultListingUpdatedSocket(data));
      bloc<PropertyDetailsBloc>()?.add(PropertyDetailsListingUpdatedSocket(data));
      bloc<SavedListingsBloc>()?.add(SavedListingUpdatedSocket(data));
    }));
    _eventSubs.add(svc.onListingNew.listen((data) {
      bloc<HomeBloc>()?.add(HomeListingNewSocket(data));
    }));
    _eventSubs.add(svc.onListingSaved.listen((data) {
      bloc<SavedListingsBloc>()?.add(SavedListingsSavedSocket(data));
    }));
    _eventSubs.add(svc.onListingUnsaved.listen((data) {
      final id = data['id'] as String?;
      if (id != null) {
        bloc<SavedListingsBloc>()?.add(SavedListingsUnsavedSocket(id));
      }
    }));

    // Property details
    _eventSubs.add(svc.onPropertyViewCount.listen((data) {
      final count = data['count'] as int?;
      if (count != null) {
        bloc<PropertyDetailsBloc>()?.add(PropertyDetailsViewCountSocket(count));
      }
    }));
    _eventSubs.add(svc.onPropertyContactRevealed.listen((_) {
      bloc<PropertyDetailsBloc>()
          ?.add(const PropertyDetailsContactRevealRequested());
    }));

    // Reviews
    _eventSubs.add(svc.onReviewNew.listen((data) {
      bloc<ReviewsBloc>()?.add(ReviewNewSocket(data));
      bloc<PropertyDetailsBloc>()?.add(PropertyDetailsReviewNewSocket(data));
    }));

    // Saved searches
    _eventSubs.add(svc.onSavedSearchAlert.listen((data) {
      bloc<SavedSearchesBloc>()?.add(SavedSearchAlertSocket(data));
    }));

    // Notifications — consumed; dedicated BLoC can be wired here later.
    _eventSubs.add(svc.onNotification.listen((_) {}));
  }

  // ── Watch for reconnects and re-wire subscriptions ────────────────────────────

  void _watchReconnects(UserSocketService svc) {
    _stateSub?.cancel();
    _stateSub = svc.onConnectionStateChange.listen((state) {
      if (!mounted) return;
      if (state == SocketConnectionState.connected) {
        // Re-wire after a reconnect so no events are missed.
        _wireSubscriptions(svc);
        svc.notifyOnline();
      }
    });
  }

  // ── Cleanup ───────────────────────────────────────────────────────────────────

  void _cancelEventSubs() {
    for (final sub in _eventSubs) {
      sub.cancel();
    }
    _eventSubs.clear();
  }

  @override
  void dispose() {
    _cancelEventSubs();
    _stateSub?.cancel();
    // SocketBloc owns the service lifetime — do not dispose it here.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
