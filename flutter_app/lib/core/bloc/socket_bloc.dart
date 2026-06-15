import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../services/user_socket_service.dart';

// ── Events ────────────────────────────────────────────────────────────────────

abstract class SocketEvent extends Equatable {
  const SocketEvent();
  @override
  List<Object?> get props => [];
}

/// Connect using [token]. Call this after a successful login.
class SocketConnect extends SocketEvent {
  final String token;
  const SocketConnect(this.token);
  @override
  List<Object?> get props => [token];
}

/// Disconnect and release resources. Call this on logout.
class SocketDisconnect extends SocketEvent {
  const SocketDisconnect();
}

// ── States ────────────────────────────────────────────────────────────────────

abstract class SocketState extends Equatable {
  const SocketState();
  @override
  List<Object?> get props => [];
}

class SocketInitial extends SocketState {
  const SocketInitial();
}

class SocketConnected extends SocketState {
  const SocketConnected();
}

class SocketDisconnected extends SocketState {
  const SocketDisconnected();
}

// ── BLoC ──────────────────────────────────────────────────────────────────────

/// Manages the lifecycle of [UserSocketService] and re-exposes its streams
/// so downstream BLoCs can subscribe without depending on the service directly.
///
/// Usage in downstream BLoC constructors:
///
///   HomeBloc({required UserSocketService socketService, ...}) {
///     _subs.add(socketService.onListingUpdated.listen(
///       (data) => add(HomeListingUpdatedSocket(data)),
///     ));
///   }
///
/// The [SocketBloc] owns the service instance and disposes it on disconnect.
class SocketBloc extends Bloc<SocketEvent, SocketState> {
  final String baseUrl;

  UserSocketService? _service;

  // Expose the service so dependent BLoCs can subscribe.
  UserSocketService? get service => _service;

  SocketBloc({required this.baseUrl}) : super(const SocketInitial()) {
    on<SocketConnect>(_onConnect);
    on<SocketDisconnect>(_onDisconnect);
  }

  Future<void> _onConnect(
      SocketConnect event, Emitter<SocketState> emit) async {
    // Tear down any existing connection before creating a new one.
    _service?.dispose();

    _service = UserSocketService(baseUrl: baseUrl, token: event.token);
    await _service!.connect();
    emit(const SocketConnected());
  }

  Future<void> _onDisconnect(
      SocketDisconnect event, Emitter<SocketState> emit) async {
    _service?.dispose();
    _service = null;
    emit(const SocketDisconnected());
  }

  @override
  Future<void> close() {
    _service?.dispose();
    return super.close();
  }
}
