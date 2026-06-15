import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/owner/boost_listing/domain/entities/boost_listing_entity.dart';
import 'package:flutter_app/features/owner/boost_listing/domain/repositories/boost_listing_repository.dart';
import 'package:flutter_app/features/owner/boost_listing/domain/usecases/boost_listing.dart';
import 'package:flutter_app/features/owner/boost_listing/presentation/bloc/boost_listing_bloc.dart';

class _FakeBoostListing implements BoostListing {
  final Either<Failure, BoostResultEntity> result;
  BoostListingParams? lastParams;

  _FakeBoostListing(this.result);

  @override
  Future<Either<Failure, BoostResultEntity>> call(
      BoostListingParams params) async {
    lastParams = params;
    return result;
  }

  @override
  BoostListingRepository get repository => throw UnimplementedError();
}

BoostResultEntity _result() => BoostResultEntity(
      listingId: 'lst-1',
      plan: BoostPlan.featuredSlot,
      isBoosted: true,
      boostedUntil: DateTime(2025),
    );

BoostListingBloc _buildBloc({
  Either<Failure, BoostResultEntity>? boostResult,
}) {
  return BoostListingBloc(
    listingId: 'lst-1',
    boostListing: _FakeBoostListing(boostResult ?? Right(_result())),
  );
}

void main() {
  group('BoostListingBloc', () {
    test('initial state has correct listingId and idle status', () {
      final bloc = _buildBloc();
      expect(bloc.state.status, BoostListingStatus.initial);
      expect(bloc.state.listingId, 'lst-1');
      expect(bloc.state.isLoading, isFalse);
      expect(bloc.state.isSuccess, isFalse);
      bloc.close();
    });

    group('BoostListingPlanSelected', () {
      blocTest<BoostListingBloc, BoostListingState>(
        'updates selectedPlan',
        build: _buildBloc,
        act: (b) =>
            b.add(const BoostListingPlanSelected(BoostPlan.featuredSlot)),
        expect: () => [
          predicate<BoostListingState>(
              (s) => s.selectedPlan == BoostPlan.featuredSlot),
        ],
      );

      blocTest<BoostListingBloc, BoostListingState>(
        'can switch plan',
        build: _buildBloc,
        act: (b) {
          b.add(const BoostListingPlanSelected(BoostPlan.featuredSlot));
          b.add(const BoostListingPlanSelected(BoostPlan.boostedBadge));
        },
        expect: () => [
          predicate<BoostListingState>(
              (s) => s.selectedPlan == BoostPlan.featuredSlot),
          predicate<BoostListingState>(
              (s) => s.selectedPlan == BoostPlan.boostedBadge),
        ],
      );
    });

    group('BoostListingSubmitted', () {
      blocTest<BoostListingBloc, BoostListingState>(
        'does nothing when no plan selected',
        build: _buildBloc,
        act: (b) => b.add(const BoostListingSubmitted()),
        expect: () => [],
      );

      blocTest<BoostListingBloc, BoostListingState>(
        'emits [loading, success] on successful boost',
        build: _buildBloc,
        act: (b) {
          b.add(const BoostListingPlanSelected(BoostPlan.featuredSlot));
          b.add(const BoostListingSubmitted());
        },
        expect: () => [
          predicate<BoostListingState>(
              (s) => s.selectedPlan == BoostPlan.featuredSlot),
          predicate<BoostListingState>(
              (s) => s.status == BoostListingStatus.loading),
          predicate<BoostListingState>((s) =>
              s.status == BoostListingStatus.success &&
              s.isSuccess &&
              s.result != null &&
              s.message != null &&
              s.message!.contains('Featured Slot')),
        ],
      );

      blocTest<BoostListingBloc, BoostListingState>(
        'emits [loading, failure] on boost error',
        build: () => _buildBloc(boostResult: const Left(NetworkFailure())),
        act: (b) {
          b.add(const BoostListingPlanSelected(BoostPlan.homepagePlacement));
          b.add(const BoostListingSubmitted());
        },
        expect: () => [
          predicate<BoostListingState>((s) => s.selectedPlan != null),
          predicate<BoostListingState>(
              (s) => s.status == BoostListingStatus.loading),
          predicate<BoostListingState>((s) =>
              s.status == BoostListingStatus.failure && s.message != null),
        ],
      );
    });

    group('BoostListingMessageCleared', () {
      blocTest<BoostListingBloc, BoostListingState>(
        'clears message',
        build: _buildBloc,
        seed: () =>
            const BoostListingState.initial().copyWith(message: 'hello'),
        act: (b) => b.add(const BoostListingMessageCleared()),
        expect: () => [
          predicate<BoostListingState>((s) => s.message == null),
        ],
      );
    });
  });

  group('BoostPlan extensions', () {
    test('apiValue is snake_case', () {
      expect(BoostPlan.featuredSlot.apiValue, 'featuredSlot');
      expect(BoostPlan.homepagePlacement.apiValue, 'homepagePlacement');
      expect(BoostPlan.boostedBadge.apiValue, 'boostedBadge');
    });

    test('labels are human readable', () {
      expect(BoostPlan.featuredSlot.label, 'Featured Slot');
      expect(BoostPlan.homepagePlacement.label, 'Homepage Placement');
      expect(BoostPlan.boostedBadge.label, 'Boosted Badge');
    });

    test('descriptions are non-empty', () {
      for (final plan in BoostPlan.values) {
        expect(plan.description.isNotEmpty, isTrue);
      }
    });
  });
}
