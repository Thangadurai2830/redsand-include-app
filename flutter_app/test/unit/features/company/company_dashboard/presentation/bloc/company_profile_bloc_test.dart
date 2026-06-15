import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/company/domain/entities/company_profile_entity.dart';
import 'package:flutter_app/features/company/domain/usecases/create_company_profile.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_profile.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_profile.dart';
import 'package:flutter_app/features/company/presentation/bloc/profile/company_profile_bloc.dart';

class MockGetCompanyProfile extends Mock implements GetCompanyProfile {}
class MockCreateCompanyProfile extends Mock implements CreateCompanyProfile {}
class MockUpdateCompanyProfile extends Mock implements UpdateCompanyProfile {}

const _tProfile = CompanyProfileEntity(
  id: 'p1', userId: 'u1', name: 'Acme', reraId: 'R1',
  logo: '', isVerified: false, createdAt: null,
);

const _failure = NetworkFailure(message: 'error');

void main() {
  late MockGetCompanyProfile mockGet;
  late MockCreateCompanyProfile mockCreate;
  late MockUpdateCompanyProfile mockUpdate;

  setUp(() {
    mockGet = MockGetCompanyProfile();
    mockCreate = MockCreateCompanyProfile();
    mockUpdate = MockUpdateCompanyProfile();
    registerFallbackValue(
      const CreateCompanyProfileParams(name: '', reraId: ''),
    );
    registerFallbackValue(const UpdateCompanyProfileParams());
  });

  CompanyProfileBloc build() => CompanyProfileBloc(
        getCompanyProfile: mockGet,
        createCompanyProfile: mockCreate,
        updateCompanyProfile: mockUpdate,
      );

  // ── initial state ──────────────────────────────────────────────────────────

  test('initial state is CompanyProfileState.initial', () {
    expect(build().state, const CompanyProfileState.initial());
  });

  test('initial state has correct values', () {
    final state = build().state;
    expect(state.status, CompanyProfileStatus.initial);
    expect(state.profile, isNull);
    expect(state.errorMessage, isNull);
    expect(state.isLoading, isFalse);
    expect(state.hasProfile, isFalse);
  });

  // ── CompanyProfileLoadRequested ────────────────────────────────────────────

  group('CompanyProfileLoadRequested', () {
    blocTest<CompanyProfileBloc, CompanyProfileState>(
      'emits [loading, loaded] on success',
      build: build,
      setUp: () => when(() => mockGet(const NoParams()))
          .thenAnswer((_) async => const Right(_tProfile)),
      act: (b) => b.add(const CompanyProfileLoadRequested()),
      expect: () => [
        const CompanyProfileState(
          status: CompanyProfileStatus.loading,
          profile: null,
          errorMessage: null,
          successMessage: null,
        ),
        const CompanyProfileState(
          status: CompanyProfileStatus.loaded,
          profile: _tProfile,
          errorMessage: null,
          successMessage: null,
        ),
      ],
    );

    blocTest<CompanyProfileBloc, CompanyProfileState>(
      'emits [loading, failure] on error',
      build: build,
      setUp: () => when(() => mockGet(const NoParams()))
          .thenAnswer((_) async => const Left(_failure)),
      act: (b) => b.add(const CompanyProfileLoadRequested()),
      expect: () => [
        isA<CompanyProfileState>()
            .having((s) => s.status, 'status', CompanyProfileStatus.loading),
        isA<CompanyProfileState>()
            .having((s) => s.status, 'status', CompanyProfileStatus.failure)
            .having((s) => s.errorMessage, 'errorMessage', isNotNull),
      ],
    );
  });

  // ── CompanyProfileCreateRequested ──────────────────────────────────────────

  group('CompanyProfileCreateRequested', () {
    blocTest<CompanyProfileBloc, CompanyProfileState>(
      'emits [saving, loaded] with successMessage on success',
      build: build,
      setUp: () => when(() => mockCreate(any()))
          .thenAnswer((_) async => const Right(_tProfile)),
      act: (b) => b.add(const CompanyProfileCreateRequested(
          name: 'Acme', reraId: 'R1')),
      expect: () => [
        isA<CompanyProfileState>()
            .having((s) => s.status, 'status', CompanyProfileStatus.saving),
        isA<CompanyProfileState>()
            .having((s) => s.status, 'status', CompanyProfileStatus.loaded)
            .having((s) => s.profile, 'profile', _tProfile)
            .having((s) => s.successMessage, 'successMessage', 'Profile created'),
      ],
    );

    blocTest<CompanyProfileBloc, CompanyProfileState>(
      'emits [saving, failure] on error',
      build: build,
      setUp: () => when(() => mockCreate(any()))
          .thenAnswer((_) async => const Left(_failure)),
      act: (b) => b.add(const CompanyProfileCreateRequested(
          name: 'Acme', reraId: 'R1')),
      expect: () => [
        isA<CompanyProfileState>()
            .having((s) => s.status, 'status', CompanyProfileStatus.saving),
        isA<CompanyProfileState>()
            .having((s) => s.status, 'status', CompanyProfileStatus.failure)
            .having((s) => s.errorMessage, 'errorMessage', isNotNull),
      ],
    );
  });

  // ── CompanyProfileUpdateRequested ──────────────────────────────────────────

  group('CompanyProfileUpdateRequested', () {
    blocTest<CompanyProfileBloc, CompanyProfileState>(
      'emits [saving, loaded] with successMessage on success',
      build: build,
      setUp: () => when(() => mockUpdate(any()))
          .thenAnswer((_) async => const Right(_tProfile)),
      act: (b) => b.add(const CompanyProfileUpdateRequested(name: 'New Name')),
      expect: () => [
        isA<CompanyProfileState>()
            .having((s) => s.status, 'status', CompanyProfileStatus.saving),
        isA<CompanyProfileState>()
            .having((s) => s.status, 'status', CompanyProfileStatus.loaded)
            .having((s) => s.successMessage, 'successMessage', 'Profile updated'),
      ],
    );

    blocTest<CompanyProfileBloc, CompanyProfileState>(
      'emits [saving, failure] on error',
      build: build,
      setUp: () => when(() => mockUpdate(any()))
          .thenAnswer((_) async => const Left(_failure)),
      act: (b) => b.add(const CompanyProfileUpdateRequested(name: 'X')),
      expect: () => [
        isA<CompanyProfileState>()
            .having((s) => s.status, 'status', CompanyProfileStatus.saving),
        isA<CompanyProfileState>()
            .having((s) => s.status, 'status', CompanyProfileStatus.failure),
      ],
    );
  });

  // ── state helpers ──────────────────────────────────────────────────────────

  group('CompanyProfileState helpers', () {
    test('isLoading is true when loading or saving', () {
      expect(
        const CompanyProfileState(
          status: CompanyProfileStatus.loading,
          profile: null,
          errorMessage: null,
          successMessage: null,
        ).isLoading,
        isTrue,
      );
      expect(
        const CompanyProfileState(
          status: CompanyProfileStatus.saving,
          profile: null,
          errorMessage: null,
          successMessage: null,
        ).isLoading,
        isTrue,
      );
    });

    test('hasProfile is true when profile is set', () {
      expect(
        const CompanyProfileState(
          status: CompanyProfileStatus.loaded,
          profile: _tProfile,
          errorMessage: null,
          successMessage: null,
        ).hasProfile,
        isTrue,
      );
    });
  });
}
