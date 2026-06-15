// Unit tests for core/error/failures.dart and core/error/error_handler.dart
// Covers: all Failure subclasses, equality, props, dioFailure(), parseFailure()

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/error/error_handler.dart';

void main() {
  // ── CacheFailure ─────────────────────────────────────────────────────────────

  group('CacheFailure', () {
    test('two instances are equal', () {
      expect(const CacheFailure(), equals(const CacheFailure()));
    });

    test('props is empty', () {
      expect(const CacheFailure().props, isEmpty);
    });

    test('is a Failure', () {
      expect(const CacheFailure(), isA<Failure>());
    });
  });

  // ── TokenExpiredFailure ───────────────────────────────────────────────────────

  group('TokenExpiredFailure', () {
    test('two instances are equal', () {
      expect(const TokenExpiredFailure(), equals(const TokenExpiredFailure()));
    });

    test('props is empty', () {
      expect(const TokenExpiredFailure().props, isEmpty);
    });

    test('is a Failure', () {
      expect(const TokenExpiredFailure(), isA<Failure>());
    });
  });

  // ── NoTokenFailure ────────────────────────────────────────────────────────────

  group('NoTokenFailure', () {
    test('two instances are equal', () {
      expect(const NoTokenFailure(), equals(const NoTokenFailure()));
    });

    test('props is empty', () {
      expect(const NoTokenFailure().props, isEmpty);
    });

    test('is a Failure', () {
      expect(const NoTokenFailure(), isA<Failure>());
    });
  });

  // ── NetworkFailure ────────────────────────────────────────────────────────────

  group('NetworkFailure', () {
    test('default message is "Network error"', () {
      expect(const NetworkFailure().message, 'Network error');
    });

    test('custom message is stored', () {
      const f = NetworkFailure(message: 'Timeout');
      expect(f.message, 'Timeout');
    });

    test('equality based on message', () {
      expect(
        const NetworkFailure(message: 'err'),
        equals(const NetworkFailure(message: 'err')),
      );
    });

    test('different messages are not equal', () {
      expect(
        const NetworkFailure(message: 'a'),
        isNot(equals(const NetworkFailure(message: 'b'))),
      );
    });

    test('props contains message', () {
      expect(const NetworkFailure(message: 'x').props, ['x']);
    });
  });

  // ── ServerFailure ─────────────────────────────────────────────────────────────

  group('ServerFailure', () {
    test('default values', () {
      const f = ServerFailure();
      expect(f.message, 'Server error');
      expect(f.statusCode, isNull);
    });

    test('custom values stored', () {
      const f = ServerFailure(message: 'Not Found', statusCode: 404);
      expect(f.message, 'Not Found');
      expect(f.statusCode, 404);
    });

    test('equality uses message and statusCode', () {
      expect(
        const ServerFailure(message: 'err', statusCode: 500),
        equals(const ServerFailure(message: 'err', statusCode: 500)),
      );
    });

    test('different statusCode breaks equality', () {
      expect(
        const ServerFailure(message: 'err', statusCode: 400),
        isNot(equals(const ServerFailure(message: 'err', statusCode: 500))),
      );
    });

    test('props contains message and statusCode', () {
      expect(
        const ServerFailure(message: 'e', statusCode: 503).props,
        ['e', 503],
      );
    });

    test('null statusCode in props', () {
      expect(const ServerFailure().props, ['Server error', null]);
    });
  });

  // ── ParseFailure ──────────────────────────────────────────────────────────────

  group('ParseFailure', () {
    test('default message', () {
      expect(const ParseFailure().message, 'Failed to parse response');
    });

    test('custom message', () {
      const f = ParseFailure(message: 'bad json');
      expect(f.message, 'bad json');
    });

    test('equality', () {
      expect(
        const ParseFailure(message: 'x'),
        equals(const ParseFailure(message: 'x')),
      );
    });

    test('props contains message', () {
      expect(const ParseFailure(message: 'y').props, ['y']);
    });
  });

  // ── Distinct types are not equal ──────────────────────────────────────────────

  group('Cross-type inequality', () {
    test('CacheFailure != TokenExpiredFailure', () {
      expect(const CacheFailure(), isNot(equals(const TokenExpiredFailure())));
    });

    test('NetworkFailure != ServerFailure even with same message', () {
      expect(
        const NetworkFailure(message: 'error'),
        isNot(equals(const ServerFailure(message: 'error'))),
      );
    });
  });

  // ── dioFailure() ──────────────────────────────────────────────────────────────

  group('dioFailure()', () {
    DioException makeDio({
      int? statusCode,
      dynamic data,
      String? message,
    }) {
      return DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: statusCode == null
            ? null
            : Response(
                requestOptions: RequestOptions(path: '/test'),
                statusCode: statusCode,
                data: data,
              ),
        message: message,
      );
    }

    test('extracts "error" key from response body', () {
      final e = makeDio(
        statusCode: 400,
        data: {'error': 'Bad request'},
      );
      final f = dioFailure(e);
      expect(f.message, 'Bad request');
    });

    test('extracts "message" key when "error" absent', () {
      final e = makeDio(
        statusCode: 500,
        data: {'message': 'Internal error'},
      );
      final f = dioFailure(e);
      expect(f.message, 'Internal error');
    });

    test('extracts "msg" key as last fallback in body', () {
      final e = makeDio(
        statusCode: 422,
        data: {'msg': 'Validation failed'},
      );
      final f = dioFailure(e);
      expect(f.message, 'Validation failed');
    });

    test('falls back to DioException.message when no body map', () {
      final e = makeDio(message: 'Connection timeout');
      final f = dioFailure(e);
      expect(f.message, 'Connection timeout');
    });

    test('falls back to "Network error" when both body and message are null',
        () {
      final e = DioException(
        requestOptions: RequestOptions(path: '/test'),
      );
      final f = dioFailure(e);
      expect(f.message, 'Network error');
    });

    test('ignores non-map body and uses DioException.message', () {
      final e = makeDio(statusCode: 200, data: 'plain string', message: 'err');
      final f = dioFailure(e);
      expect(f.message, 'err');
    });

    test('returns NetworkFailure type', () {
      final e = makeDio();
      expect(dioFailure(e), isA<NetworkFailure>());
    });
  });

  // ── parseFailure() ────────────────────────────────────────────────────────────

  group('parseFailure()', () {
    test('default message when called with no args', () {
      final f = parseFailure();
      expect(f.message, 'Failed to parse response');
    });

    test('uses toString() of the exception', () {
      final f = parseFailure(Exception('bad json'));
      expect(f.message, contains('bad json'));
    });

    test('uses string passed directly', () {
      final f = parseFailure('type mismatch');
      expect(f.message, 'type mismatch');
    });

    test('returns ParseFailure type', () {
      expect(parseFailure(), isA<ParseFailure>());
    });
  });
}
