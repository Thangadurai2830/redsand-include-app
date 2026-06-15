import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/company/domain/entities/company_analytics_entity.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_analytics.dart';
import 'package:flutter_app/features/company/presentation/bloc/analytics/company_analytics_bloc.dart';

class MockGetCompanyAnalytics extends Mock implements GetCompanyAnalytics {}

const _tAnalytics = CompanyAnalyticsEntity(
  totalProjects: 5,
  upcomingProjects: 2,
  ongoingProjects: 2,
  completedProjects: 1,
  totalAgents: 3,
  activeAgents: 3,
  inactiveAgents: 0,
  totalUnits: 100,
  availableUnits: 40,
  soldUnits: 60,
);

const _failure = NetworkFailure(message: 'error');

void main() {
  late MockGetCompanyAnalytics mockGet;

  setUp(() => mockGet = MockGetCompanyAnalytics());

  CompanyAnalyticsBloc build() =>
      CompanyAnalyticsBloc(getCompanyAnalytics: mockGet);

  // ── initial state ──────────────────────────────────────────────────────────

  test('initial state has correct values', () {
    final state = build().state;
    expect(state.status, CompanyAnalyticsStatus.initial);
    expect(state.analytics, isNull);
    expect(state.isLoading, isFalse);
    expect(state.hasData, isFalse);
  });

  // ── CompanyAnalyticsLoadRequested ──────────────────────────────────────────

  group('CompanyAnalyticsLoadRequested', () {
    blocTest<CompanyAnalyticsBloc, CompanyAnalyticsState>(
      'emits [loading, loaded] with analytics on success',
      build: build,
      setUp: () => when(() => mockGet(const NoParams()))
          .thenAnswer((_) async => const Right(_tAnalytics)),
      act: (b) => b.add(const CompanyAnalyticsLoadRequested()),
      expect: () => [
        isA<CompanyAnalyticsState>()
            .having((s) => s.status, 'status', CompanyAnalyticsStatus.loading)
            .having((s) => s.isLoading, 'isLoading', isTrue),
        isA<CompanyAnalyticsState>()
            .having((s) => s.status, 'status', CompanyAnalyticsStatus.loaded)
            .having((s) => s.analytics, 'analytics', _tAnalytics)
            .having((s) => s.hasData, 'hasData', isTrue),
      ],
    );

    blocTest<CompanyAnalyticsBloc, CompanyAnalyticsState>(
      'emits [loading, failure] on error',
      build: build,
      setUp: () => when(() => mockGet(const NoParams()))
          .thenAnswer((_) async => const Left(_failure)),
      act: (b) => b.add(const CompanyAnalyticsLoadRequested()),
      expect: () => [
        isA<CompanyAnalyticsState>()
            .having((s) => s.status, 'status', CompanyAnalyticsStatus.loading),
        isA<CompanyAnalyticsState>()
            .having((s) => s.status, 'status', CompanyAnalyticsStatus.failure)
            .having((s) => s.errorMessage, 'errorMessage',
                'Failed to load analytics')
            .having((s) => s.analytics, 'analytics', isNull),
      ],
    );

    blocTest<CompanyAnalyticsBloc, CompanyAnalyticsState>(
      'preserves existing analytics when reload fails',
      build: build,
      seed: () => const CompanyAnalyticsState(
        status: CompanyAnalyticsStatus.loaded,
        analytics: _tAnalytics,
        errorMessage: null,
      ),
      setUp: () => when(() => mockGet(const NoParams()))
          .thenAnswer((_) async => const Left(_failure)),
      act: (b) => b.add(const CompanyAnalyticsLoadRequested()),
      expect: () => [
        isA<CompanyAnalyticsState>()
            .having((s) => s.status, 'status', CompanyAnalyticsStatus.loading),
        isA<CompanyAnalyticsState>()
            .having((s) => s.status, 'status', CompanyAnalyticsStatus.failure),
      ],
    );
  });

  // ── analytics computed properties ──────────────────────────────────────────

  group('CompanyAnalyticsEntity.unitSoldRate', () {
    test('60% sold rate', () {
      expect(_tAnalytics.unitSoldRate, 60.0);
    });

    test('0% when no units', () {
      const empty = CompanyAnalyticsEntity(
        totalProjects: 0, upcomingProjects: 0, ongoingProjects: 0,
        completedProjects: 0, totalAgents: 0, activeAgents: 0,
        inactiveAgents: 0, totalUnits: 0, availableUnits: 0, soldUnits: 0,
      );
      expect(empty.unitSoldRate, 0.0);
    });
  });
}
