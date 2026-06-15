import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/user/home/domain/entities/listing_entity.dart';
import 'package:flutter_app/features/user/property_details/domain/entities/nearby_place_entity.dart';
import 'package:flutter_app/features/user/property_details/domain/entities/price_history_point_entity.dart';
import 'package:flutter_app/features/user/property_details/domain/entities/property_details_entity.dart';
import 'package:flutter_app/features/user/property_details/domain/entities/property_owner_entity.dart';
import 'package:flutter_app/features/user/property_details/domain/entities/property_review_entity.dart';
import 'package:flutter_app/features/user/property_details/domain/repositories/property_details_repository.dart';
import 'package:flutter_app/features/user/property_details/domain/usecases/get_property_details.dart';
import 'package:flutter_app/features/user/property_details/domain/usecases/save_listing.dart';
import 'package:flutter_app/features/user/property_details/domain/usecases/reveal_contact.dart';
import 'package:flutter_app/features/user/property_details/presentation/bloc/property_details_bloc.dart';
import 'package:flutter_app/features/user/property_details/presentation/bloc/property_details_event.dart';
import 'package:flutter_app/features/user/property_details/presentation/bloc/property_details_state.dart';

// ── Fake repository ───────────────────────────────────────────────────────────

class FakePropertyDetailsRepository implements PropertyDetailsRepository {
  Either<Failure, PropertyDetailsEntity>? detailsResult;
  Either<Failure, void> saveResult = const Right(null);
  Either<Failure, void> revealResult = const Right(null);

  @override
  Future<Either<Failure, PropertyDetailsEntity>> getPropertyDetails(
      ListingEntity listing) async {
    return detailsResult ?? Right(_buildDetails(listing));
  }

  @override
  Future<Either<Failure, void>> saveListing(String listingId) async =>
      saveResult;

  @override
  Future<Either<Failure, void>> revealContact(String listingId) async =>
      revealResult;
}

// ── Helpers ───────────────────────────────────────────────────────────────────

const _owner = PropertyOwnerEntity(
  name: 'Aarav Mehta',
  company: 'Mehta Realty',
  phoneNumber: '+91 98765 43210',
  whatsappNumber: '+91 98765 43210',
  isVerified: true,
  rating: 4.8,
  responseTime: 'Replies within 15 mins',
);

PropertyDetailsEntity _buildDetails(ListingEntity listing) =>
    PropertyDetailsEntity(
      listing: listing,
      owner: _owner,
      galleryImages: const ['https://example.com/img1.png'],
      floorPlanSections: const ['Living Room', 'Bedroom'],
      nearbyPlaces: const [
        NearbyPlaceEntity(
            name: 'Metro',
            category: 'Transit',
            distanceKm: 1.2,
            travelTimeMins: 6),
      ],
      reviews: const [
        PropertyReviewEntity(
            reviewerName: 'Nivedita S.',
            rating: 4.9,
            dateLabel: '2 weeks ago',
            comment: 'Great location!'),
      ],
      similarListings: const [],
      priceHistory: const [
        PriceHistoryPointEntity(label: 'Jan', price: 32000),
      ],
    );

ListingEntity _listing({String id = 'l-1'}) => ListingEntity(
      id: id,
      title: 'Spacious 2BHK',
      locality: 'Indiranagar',
      city: 'Bangalore',
      price: 25000,
      type: 'apartment',
      listingFor: 'rent',
      imageUrl: 'https://example.com/img.png',
      isPremium: false,
      isBoosted: false,
      bedrooms: 2,
      areaSqft: 950,
    );

PropertyDetailsBloc _makeBloc({
  FakePropertyDetailsRepository? repo,
}) {
  final r = repo ?? FakePropertyDetailsRepository();
  return PropertyDetailsBloc(
    getPropertyDetails: GetPropertyDetails(r),
    saveListing: SaveListing(r),
    revealPropertyContact: RevealPropertyContact(r),
  );
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('PropertyDetailsBloc initial state', () {
    test('starts with PropertyDetailsState.initial', () {
      final bloc = _makeBloc();
      expect(bloc.state.status, PropertyDetailsStatus.initial);
      expect(bloc.state.details, isNull);
      expect(bloc.state.isSaved, isFalse);
      expect(bloc.state.contactUnlocked, isFalse);
      bloc.close();
    });
  });

  group('PropertyDetailsLoaded', () {
    test('emits loading then loaded with details on success', () async {
      final listing = _listing();
      final bloc = _makeBloc();

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<PropertyDetailsState>(
              (s) => s.status == PropertyDetailsStatus.loading),
          predicate<PropertyDetailsState>((s) =>
              s.status == PropertyDetailsStatus.loaded &&
              s.details != null &&
              s.details!.listing.id == 'l-1' &&
              s.details!.owner.name == 'Aarav Mehta'),
        ]),
      );

      bloc.add(PropertyDetailsLoaded(listing));
      await expectation;
      await bloc.close();
    });

    test('emits failure state when repository returns CacheFailure', () async {
      final repo = FakePropertyDetailsRepository()
        ..detailsResult = const Left(CacheFailure());
      final bloc = _makeBloc(repo: repo);

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<PropertyDetailsState>(
              (s) => s.status == PropertyDetailsStatus.loading),
          predicate<PropertyDetailsState>((s) =>
              s.status == PropertyDetailsStatus.failure &&
              s.message == 'Unable to load saved property data'),
        ]),
      );

      bloc.add(PropertyDetailsLoaded(_listing()));
      await expectation;
      await bloc.close();
    });

    test('emits generic failure message for non-cache failures', () async {
      final repo = FakePropertyDetailsRepository()
        ..detailsResult = const Left(NetworkFailure());
      final bloc = _makeBloc(repo: repo);

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<PropertyDetailsState>(
              (s) => s.status == PropertyDetailsStatus.loading),
          predicate<PropertyDetailsState>((s) =>
              s.status == PropertyDetailsStatus.failure &&
              s.message == 'Something went wrong. Please try again.'),
        ]),
      );

      bloc.add(PropertyDetailsLoaded(_listing()));
      await expectation;
      await bloc.close();
    });
  });

  group('PropertyDetailsSaveRequested', () {
    test('emits saving then loaded with isSaved=true on success', () async {
      final repo = FakePropertyDetailsRepository();
      final bloc = _makeBloc(repo: repo);

      // Load details first
      bloc.add(PropertyDetailsLoaded(_listing()));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<PropertyDetailsState>(
              (s) => s.status == PropertyDetailsStatus.saving),
          predicate<PropertyDetailsState>((s) =>
              s.status == PropertyDetailsStatus.loaded &&
              s.isSaved == true &&
              s.message == 'Listing saved to your account'),
        ]),
      );

      bloc.add(const PropertyDetailsSaveRequested());
      await expectation;
      await bloc.close();
    });

    test('emits failure message when save fails', () async {
      final repo = FakePropertyDetailsRepository()
        ..saveResult = const Left(NetworkFailure());
      final bloc = _makeBloc(repo: repo);

      bloc.add(PropertyDetailsLoaded(_listing()));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<PropertyDetailsState>(
              (s) => s.status == PropertyDetailsStatus.saving),
          predicate<PropertyDetailsState>((s) =>
              s.status == PropertyDetailsStatus.loaded &&
              s.isSaved == false &&
              s.message != null),
        ]),
      );

      bloc.add(const PropertyDetailsSaveRequested());
      await expectation;
      await bloc.close();
    });

    test('does nothing when details is null', () async {
      final bloc = _makeBloc();
      // No PropertyDetailsLoaded event — details is null

      final states = <PropertyDetailsState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(const PropertyDetailsSaveRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });

    test('does nothing when listing is already saved', () async {
      final repo = FakePropertyDetailsRepository();
      final bloc = _makeBloc(repo: repo);

      // Load and save
      bloc.add(PropertyDetailsLoaded(_listing()));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      bloc.add(const PropertyDetailsSaveRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.isSaved, isTrue);

      // Second save attempt — should be ignored
      final states = <PropertyDetailsState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const PropertyDetailsSaveRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });
  });

  group('PropertyDetailsContactRevealRequested', () {
    test('emits revealing then loaded with contactUnlocked=true on success',
        () async {
      final bloc = _makeBloc();

      bloc.add(PropertyDetailsLoaded(_listing()));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<PropertyDetailsState>(
              (s) => s.status == PropertyDetailsStatus.revealing),
          predicate<PropertyDetailsState>((s) =>
              s.status == PropertyDetailsStatus.loaded &&
              s.contactUnlocked == true &&
              s.message == 'Contact details unlocked'),
        ]),
      );

      bloc.add(const PropertyDetailsContactRevealRequested());
      await expectation;
      await bloc.close();
    });

    test('emits failure message when reveal fails', () async {
      final repo = FakePropertyDetailsRepository()
        ..revealResult = const Left(NetworkFailure());
      final bloc = _makeBloc(repo: repo);

      bloc.add(PropertyDetailsLoaded(_listing()));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<PropertyDetailsState>(
              (s) => s.status == PropertyDetailsStatus.revealing),
          predicate<PropertyDetailsState>((s) =>
              s.status == PropertyDetailsStatus.loaded &&
              s.contactUnlocked == false &&
              s.message != null),
        ]),
      );

      bloc.add(const PropertyDetailsContactRevealRequested());
      await expectation;
      await bloc.close();
    });

    test('does nothing when details is null', () async {
      final bloc = _makeBloc();

      final states = <PropertyDetailsState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const PropertyDetailsContactRevealRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });

    test('does nothing when contact is already unlocked', () async {
      final bloc = _makeBloc();

      bloc.add(PropertyDetailsLoaded(_listing()));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      bloc.add(const PropertyDetailsContactRevealRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.contactUnlocked, isTrue);

      final states = <PropertyDetailsState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const PropertyDetailsContactRevealRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });
  });

  group('PropertyDetailsState.copyWith', () {
    test('preserves unchanged fields', () {
      const initial = PropertyDetailsState.initial();
      final copy = initial.copyWith(isSaved: true);

      expect(copy.isSaved, isTrue);
      expect(copy.status, PropertyDetailsStatus.initial);
      expect(copy.contactUnlocked, isFalse);
    });

    test('message is overwritten to null when not provided', () {
      const s = PropertyDetailsState(
          status: PropertyDetailsStatus.loaded, message: 'old msg');
      final copy = s.copyWith(status: PropertyDetailsStatus.saving);
      // copyWith sets message: null when not provided (by design in the impl)
      expect(copy.message, isNull);
    });
  });
}
