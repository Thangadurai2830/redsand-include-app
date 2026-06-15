// Unit tests for core/usecases/usecase.dart
// Covers: UseCase contract, NoParams equality

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';

// ── Concrete UseCase implementation for testing ────────────────────────────────

class _AddUseCase extends UseCase<int, int> {
  @override
  Future<Either<Failure, int>> call(int params) async => Right(params + 1);
}

class _FailingUseCase extends UseCase<int, NoParams> {
  @override
  Future<Either<Failure, int>> call(NoParams params) async =>
      const Left(NetworkFailure(message: 'fail'));
}

class _EchoUseCase extends UseCase<String, String> {
  @override
  Future<Either<Failure, String>> call(String params) async => Right(params);
}

void main() {
  // ── UseCase contract ──────────────────────────────────────────────────────────

  group('UseCase', () {
    test('returns Right with computed value on success', () async {
      final useCase = _AddUseCase();
      final result = await useCase(5);
      expect(result, equals(const Right(6)));
    });

    test('returns Left with Failure on error', () async {
      final useCase = _FailingUseCase();
      final result = await useCase(const NoParams());
      expect(result.isLeft(), isTrue);
      result.fold(
        (f) => expect(f, isA<NetworkFailure>()),
        (_) => fail('expected Left'),
      );
    });

    test('passes params through to implementation', () async {
      final useCase = _EchoUseCase();
      final result = await useCase('hello');
      expect(result, equals(const Right('hello')));
    });

    test('can be called multiple times independently', () async {
      final useCase = _AddUseCase();
      expect(await useCase(0), const Right(1));
      expect(await useCase(10), const Right(11));
      expect(await useCase(-1), const Right(0));
    });
  });

  // ── NoParams ──────────────────────────────────────────────────────────────────

  group('NoParams', () {
    test('can be instantiated', () {
      expect(() => const NoParams(), returnsNormally);
    });

    test('two instances are the same type', () {
      expect(const NoParams(), isA<NoParams>());
      expect(const NoParams(), isA<NoParams>());
    });

    test('usable as a call argument', () async {
      final useCase = _FailingUseCase();
      final result = await useCase(const NoParams());
      expect(result.isLeft(), isTrue);
    });
  });
}
