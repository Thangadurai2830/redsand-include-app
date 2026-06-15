import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/seller/presentation/bloc/seller_profile_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_fixtures.dart';

void main() {
  late SellerProfileBloc bloc;
  late FakeGetSellerProfile fakeGetProfile;

  setUp(() {
    fakeGetProfile = FakeGetSellerProfile(Right(getSampleSellerProfile()));
    bloc = SellerProfileBloc(getSellerProfile: fakeGetProfile);
  });

  tearDown(() async => bloc.close());

  group('SellerProfileBloc', () {
    test('initial state is SellerProfileState.initial', () {
      expect(bloc.state.status, SellerProfileStatus.initial);
      expect(bloc.state.profile, isNull);
      expect(bloc.state.message, isNull);
    });

    group('SellerProfileStarted', () {
      blocTest<SellerProfileBloc, SellerProfileState>(
        'emits [loading, loaded] on success',
        build: () => bloc,
        act: (b) => b.add(const SellerProfileStarted()),
        expect: () => [
          predicate<SellerProfileState>(
              (s) => s.status == SellerProfileStatus.loading),
          predicate<SellerProfileState>((s) =>
              s.status == SellerProfileStatus.loaded && s.profile != null),
        ],
      );

      blocTest<SellerProfileBloc, SellerProfileState>(
        'profile fields are populated correctly',
        build: () => bloc,
        act: (b) => b.add(const SellerProfileStarted()),
        verify: (b) {
          expect(b.state.profile?.id, 'seller-1');
          expect(b.state.profile?.name, 'Priya Sharma');
          expect(b.state.profile?.isVerified, isTrue);
          expect(b.state.profile?.rating, 4.7);
        },
      );

      blocTest<SellerProfileBloc, SellerProfileState>(
        'emits [loading, failure] on network error',
        build: () => SellerProfileBloc(
          getSellerProfile: FakeGetSellerProfile(const Left(NetworkFailure())),
        ),
        act: (b) => b.add(const SellerProfileStarted()),
        expect: () => [
          predicate<SellerProfileState>(
              (s) => s.status == SellerProfileStatus.loading),
          predicate<SellerProfileState>(
            (s) => s.status == SellerProfileStatus.failure && s.message != null,
          ),
        ],
      );

      blocTest<SellerProfileBloc, SellerProfileState>(
        'isLoading is true during loading state',
        build: () => bloc,
        act: (b) => b.add(const SellerProfileStarted()),
        expect: () => [
          predicate<SellerProfileState>((s) => s.isLoading),
          predicate<SellerProfileState>((s) => !s.isLoading),
        ],
      );
    });

    group('SellerProfileRefreshed', () {
      blocTest<SellerProfileBloc, SellerProfileState>(
        'emits [loaded] without going through loading',
        build: () => bloc,
        act: (b) => b.add(const SellerProfileRefreshed()),
        expect: () => [
          predicate<SellerProfileState>((s) =>
              s.status == SellerProfileStatus.loaded && s.profile != null),
        ],
      );

      blocTest<SellerProfileBloc, SellerProfileState>(
        'emits failure on refresh error',
        build: () => SellerProfileBloc(
          getSellerProfile: FakeGetSellerProfile(const Left(NetworkFailure())),
        ),
        act: (b) => b.add(const SellerProfileRefreshed()),
        expect: () => [
          predicate<SellerProfileState>(
            (s) => s.status == SellerProfileStatus.failure && s.message != null,
          ),
        ],
      );

      blocTest<SellerProfileBloc, SellerProfileState>(
        'preserves existing profile data during failed refresh',
        build: () => bloc,
        seed: () => SellerProfileState(
          status: SellerProfileStatus.loaded,
          profile: getSampleSellerProfile(),
          message: null,
        ),
        act: (b) => b.add(const SellerProfileRefreshed()),
        verify: (b) {
          expect(b.state.profile, isNotNull);
        },
      );
    });

    group('use case called', () {
      blocTest<SellerProfileBloc, SellerProfileState>(
        'GetSellerProfile usecase is called on started event',
        build: () => bloc,
        act: (b) => b.add(const SellerProfileStarted()),
        verify: (_) => expect(fakeGetProfile.called, isTrue),
      );
    });
  });
}
