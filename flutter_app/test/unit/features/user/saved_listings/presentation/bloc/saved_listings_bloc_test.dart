import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/user/home/domain/entities/listing_entity.dart';
import 'package:flutter_app/features/user/saved_listings/domain/entities/saved_listing_entity.dart';
import 'package:flutter_app/features/user/saved_listings/domain/repositories/saved_listings_repository.dart';
import 'package:flutter_app/features/user/saved_listings/domain/usecases/add_saved_listing.dart';
import 'package:flutter_app/features/user/saved_listings/domain/usecases/get_saved_listings.dart';
import 'package:flutter_app/features/user/saved_listings/domain/usecases/remove_saved_listing.dart';
import 'package:flutter_app/features/user/saved_listings/presentation/bloc/saved_listings_bloc.dart';
import 'package:flutter_app/features/user/saved_listings/presentation/bloc/saved_listings_event.dart';
import 'package:flutter_app/features/user/saved_listings/presentation/bloc/saved_listings_state.dart';

class _FakeGetSavedListings implements GetSavedListings {
  final Either<Failure, List<SavedListingEntity>> result;
  _FakeGetSavedListings(this.result);

  @override
  Future<Either<Failure, List<SavedListingEntity>>> call() async => result;

  @override
  SavedListingsRepository get repository => throw UnimplementedError();
}

class _FakeAddSavedListing implements AddSavedListing {
  final Either<Failure, void> result;
  _FakeAddSavedListing(this.result);

  @override
  Future<Either<Failure, void>> call(String listingId) async => result;

  @override
  SavedListingsRepository get repository => throw UnimplementedError();
}

class _FakeRemoveSavedListing implements RemoveSavedListing {
  final Either<Failure, void> result;
  _FakeRemoveSavedListing(this.result);

  @override
  Future<Either<Failure, void>> call(String listingId) async => result;

  @override
  SavedListingsRepository get repository => throw UnimplementedError();
}

ListingEntity _rawListing(String id) => ListingEntity(
      id: id,
      title: 'Listing $id',
      locality: 'Area',
      city: 'City',
      price: 10000,
      type: 'apartment',
      listingFor: 'rent',
      imageUrl: '',
      isPremium: false,
      isBoosted: false,
      bedrooms: 2,
      areaSqft: 800,
    );

SavedListingEntity _saved(String id) => SavedListingEntity(
      id: 'saved-$id',
      listing: _rawListing(id),
    );

SavedListingsBloc _buildBloc({
  Either<Failure, List<SavedListingEntity>>? getSaved,
  Either<Failure, void>? add,
  Either<Failure, void>? remove,
}) {
  return SavedListingsBloc(
    getSavedListings:
        _FakeGetSavedListings(getSaved ?? Right([_saved('1'), _saved('2')])),
    addSavedListing: _FakeAddSavedListing(add ?? const Right(null)),
    removeSavedListing: _FakeRemoveSavedListing(remove ?? const Right(null)),
  );
}

void main() {
  group('SavedListingsBloc', () {
    test('initial state is SavedListingsState.initial', () {
      final bloc = _buildBloc();
      expect(bloc.state.status, SavedListingsStatus.initial);
      expect(bloc.state.listings, isEmpty);
      expect(bloc.state.selectedIds, isEmpty);
      expect(bloc.state.canCompare, isFalse);
      bloc.close();
    });

    group('SavedListingsLoadRequested', () {
      blocTest<SavedListingsBloc, SavedListingsState>(
        'emits [loading, loaded] with listings on success',
        build: _buildBloc,
        act: (b) => b.add(const SavedListingsLoadRequested()),
        expect: () => [
          predicate<SavedListingsState>(
              (s) => s.status == SavedListingsStatus.loading),
          predicate<SavedListingsState>((s) =>
              s.status == SavedListingsStatus.loaded && s.listings.length == 2),
        ],
      );

      blocTest<SavedListingsBloc, SavedListingsState>(
        'emits failure on error',
        build: () => _buildBloc(getSaved: const Left(CacheFailure())),
        act: (b) => b.add(const SavedListingsLoadRequested()),
        expect: () => [
          predicate<SavedListingsState>(
              (s) => s.status == SavedListingsStatus.loading),
          predicate<SavedListingsState>((s) =>
              s.status == SavedListingsStatus.failure && s.message != null),
        ],
      );
    });

    group('SavedListingsRefreshRequested', () {
      blocTest<SavedListingsBloc, SavedListingsState>(
        'reloads and emits loaded',
        build: _buildBloc,
        act: (b) => b.add(const SavedListingsRefreshRequested()),
        expect: () => [
          predicate<SavedListingsState>((s) =>
              s.status == SavedListingsStatus.loaded && s.listings.length == 2),
        ],
      );
    });

    group('SavedListingsToggleSelectionRequested', () {
      blocTest<SavedListingsBloc, SavedListingsState>(
        'does nothing in initial state',
        build: _buildBloc,
        act: (b) => b.add(const SavedListingsToggleSelectionRequested('1')),
        expect: () => [],
      );

      blocTest<SavedListingsBloc, SavedListingsState>(
        'adds listing to selection after load',
        build: _buildBloc,
        act: (b) async {
          b.add(const SavedListingsLoadRequested());
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(const SavedListingsToggleSelectionRequested('1'));
        },
        verify: (b) {
          expect(b.state.selectedIds.contains('1'), isTrue);
        },
      );

      blocTest<SavedListingsBloc, SavedListingsState>(
        'removes listing from selection when already selected',
        build: _buildBloc,
        act: (b) async {
          b.add(const SavedListingsLoadRequested());
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(const SavedListingsToggleSelectionRequested('1'));
          b.add(const SavedListingsToggleSelectionRequested('1'));
        },
        verify: (b) {
          expect(b.state.selectedIds.contains('1'), isFalse);
        },
      );

      blocTest<SavedListingsBloc, SavedListingsState>(
        'limits selection to 3 and emits message',
        build: () => _buildBloc(
          getSaved: Right([_saved('1'), _saved('2'), _saved('3'), _saved('4')]),
        ),
        act: (b) async {
          b.add(const SavedListingsLoadRequested());
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(const SavedListingsToggleSelectionRequested('1'));
          b.add(const SavedListingsToggleSelectionRequested('2'));
          b.add(const SavedListingsToggleSelectionRequested('3'));
          b.add(const SavedListingsToggleSelectionRequested('4'));
        },
        verify: (b) {
          expect(b.state.selectedIds.length, 3);
          expect(b.state.message, isNotNull);
        },
      );
    });

    group('canCompare getter', () {
      test('is true when 2+ listings selected', () async {
        final bloc = _buildBloc();
        bloc.add(const SavedListingsLoadRequested());
        await Future.delayed(const Duration(milliseconds: 20));
        bloc.add(const SavedListingsToggleSelectionRequested('1'));
        bloc.add(const SavedListingsToggleSelectionRequested('2'));
        await Future.delayed(const Duration(milliseconds: 10));
        expect(bloc.state.canCompare, isTrue);
        await bloc.close();
      });
    });

    group('SavedListingsRemoveRequested', () {
      blocTest<SavedListingsBloc, SavedListingsState>(
        'removes listing and emits success message',
        build: _buildBloc,
        act: (b) async {
          b.add(const SavedListingsLoadRequested());
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(const SavedListingsRemoveRequested('1'));
        },
        verify: (b) {
          expect(b.state.listings.every((e) => e.listing.id != '1'), isTrue);
          expect(b.state.message, isNotNull);
        },
      );

      blocTest<SavedListingsBloc, SavedListingsState>(
        'emits failure message on remove error',
        build: () => _buildBloc(remove: const Left(NetworkFailure())),
        act: (b) async {
          b.add(const SavedListingsLoadRequested());
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(const SavedListingsRemoveRequested('1'));
        },
        verify: (b) {
          expect(b.state.message, isNotNull);
        },
      );
    });

    group('SavedListingsClearMessageRequested', () {
      blocTest<SavedListingsBloc, SavedListingsState>(
        'clears message',
        build: _buildBloc,
        seed: () => const SavedListingsState(
          status: SavedListingsStatus.loaded,
          listings: [],
          selectedIds: {},
          removingIds: {},
          message: 'some message',
        ),
        act: (b) => b.add(const SavedListingsClearMessageRequested()),
        expect: () => [
          predicate<SavedListingsState>((s) => s.message == null),
        ],
      );
    });

    group('SavedListingsClearSelectionRequested', () {
      blocTest<SavedListingsBloc, SavedListingsState>(
        'clears selected IDs',
        build: _buildBloc,
        seed: () => const SavedListingsState(
          status: SavedListingsStatus.loaded,
          listings: [],
          selectedIds: {'1', '2'},
          removingIds: {},
        ),
        act: (b) => b.add(const SavedListingsClearSelectionRequested()),
        expect: () => [
          predicate<SavedListingsState>((s) => s.selectedIds.isEmpty),
        ],
      );
    });
  });
}
