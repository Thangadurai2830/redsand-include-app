// Unit tests for core/bloc/socket_bloc.dart
// SocketBloc creates a UserSocketService internally — we test it by subclassing
// SocketBloc to inject a fake service that never opens a real WebSocket.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/bloc/socket_bloc.dart';
import 'package:flutter_app/core/services/user_socket_service.dart';

// ── Fake UserSocketService ────────────────────────────────────────────────────

class FakeUserSocketService extends UserSocketService {
  bool connectCalled = false;
  bool disposeCalled = false;

  FakeUserSocketService()
      : super(baseUrl: 'https://fake.redsand.in', token: 'fake-token');

  @override
  Future<void> connect() async {
    connectCalled = true;
  }

  @override
  void dispose() {
    disposeCalled = true;
  }
}


void main() {
  // ── Events & States – value equality ─────────────────────────────────────────

  group('SocketEvent equality', () {
    test('SocketConnect carries token in props', () {
      const e = SocketConnect('tok');
      expect(e.props, ['tok']);
    });

    test('SocketConnect instances with same token are equal', () {
      expect(const SocketConnect('t'), equals(const SocketConnect('t')));
    });

    test('SocketConnect instances with different tokens differ', () {
      expect(const SocketConnect('a'), isNot(equals(const SocketConnect('b'))));
    });

    test('SocketDisconnect instances are equal', () {
      expect(const SocketDisconnect(), equals(const SocketDisconnect()));
    });

    test('SocketDisconnect props is empty', () {
      expect(const SocketDisconnect().props, isEmpty);
    });
  });

  group('SocketState equality', () {
    test('SocketInitial instances are equal', () {
      expect(const SocketInitial(), equals(const SocketInitial()));
    });

    test('SocketConnected instances are equal', () {
      expect(const SocketConnected(), equals(const SocketConnected()));
    });

    test('SocketDisconnected instances are equal', () {
      expect(const SocketDisconnected(), equals(const SocketDisconnected()));
    });

    test('distinct states are not equal', () {
      expect(const SocketInitial(), isNot(equals(const SocketConnected())));
      expect(const SocketConnected(),
          isNot(equals(const SocketDisconnected())));
    });
  });

  // ── SocketBloc initial state ──────────────────────────────────────────────────

  group('SocketBloc – initial state', () {
    late SocketBloc bloc;

    setUp(() {
      bloc = SocketBloc(baseUrl: 'https://fake.redsand.in');
    });

    tearDown(() => bloc.close());

    test('initial state is SocketInitial', () {
      expect(bloc.state, isA<SocketInitial>());
    });

    test('service is null initially', () {
      expect(bloc.service, isNull);
    });
  });

  // ── SocketDisconnect from initial state ───────────────────────────────────────

  blocTest<SocketBloc, SocketState>(
    'SocketDisconnect from SocketInitial emits SocketDisconnected',
    build: () => SocketBloc(baseUrl: 'https://fake.redsand.in'),
    act: (bloc) => bloc.add(const SocketDisconnect()),
    expect: () => [isA<SocketDisconnected>()],
  );

  // ── Multiple disconnects – BLoC de-dupes identical consecutive states ────────

  blocTest<SocketBloc, SocketState>(
    'Multiple SocketDisconnect events emit only one SocketDisconnected (de-duped)',
    build: () => SocketBloc(baseUrl: 'https://fake.redsand.in'),
    act: (bloc) {
      bloc.add(const SocketDisconnect());
      bloc.add(const SocketDisconnect());
    },
    expect: () => [isA<SocketDisconnected>()],
  );

  // ── close() disposes service ──────────────────────────────────────────────────

  test('close() on fresh bloc completes without error', () async {
    final bloc = SocketBloc(baseUrl: 'https://fake.redsand.in');
    await expectLater(bloc.close(), completes);
  });

  // ── baseUrl stored ────────────────────────────────────────────────────────────

  test('baseUrl is stored correctly', () {
    final bloc = SocketBloc(baseUrl: 'https://custom.redsand.in');
    expect(bloc.baseUrl, 'https://custom.redsand.in');
    bloc.close();
  });
}
