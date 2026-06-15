import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/user/home/domain/entities/listing_entity.dart';
import 'package:flutter_app/features/user/property_details/data/datasources/property_details_remote_data_source.dart';
import 'package:flutter_app/features/user/property_details/data/repositories/property_details_repository_impl.dart';
import 'package:flutter_app/features/user/property_details/domain/entities/nearby_place_entity.dart';
import 'package:flutter_app/features/user/property_details/domain/entities/price_history_point_entity.dart';
import 'package:flutter_app/features/user/property_details/domain/entities/property_details_entity.dart';
import 'package:flutter_app/features/user/property_details/domain/entities/property_owner_entity.dart';
import 'package:flutter_app/features/user/property_details/domain/entities/property_review_entity.dart';

// ── Fakes ─────────────────────────────────────────────────────────────────────

class FakePropertyDetailsRemoteDataSource
    implements PropertyDetailsRemoteDataSource {
  bool throwOnGet = false;
  bool throwOnSave = false;
  bool throwOnReveal = false;
  bool saveCalledWith = false;
  bool revealCalledWith = false;

  @override
  Future<PropertyDetailsEntity> getPropertyDetails(
      ListingEntity listing) async {
    if (throwOnGet) throw Exception('network error');
    return _buildDetails(listing);
  }

  @override
  Future<void> saveListing(String listingId) async {
    saveCalledWith = true;
    if (throwOnSave) throw Exception('network error');
  }

  @override
  Future<void> revealContact(String listingId) async {
    revealCalledWith = true;
    if (throwOnReveal) throw Exception('network error');
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

const _owner = PropertyOwnerEntity(
  name: 'Test Owner',
  company: 'Test Realty',
  phoneNumber: '+91 99999 00000',
  whatsappNumber: '+91 99999 00000',
  isVerified: true,
  rating: 4.5,
  responseTime: 'Replies within 30 mins',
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
            distanceKm: 1.0,
            travelTimeMins: 5),
      ],
      reviews: const [
        PropertyReviewEntity(
            reviewerName: 'Alice',
            rating: 4.8,
            dateLabel: '1 week ago',
            comment: 'Great!'),
      ],
      similarListings: const [],
      priceHistory: const [
        PriceHistoryPointEntity(label: 'Jan', price: 30000),
      ],
    );

ListingEntity _listing({String id = 'l-1'}) => ListingEntity(
      id: id,
      title: 'Test Listing',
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

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  late FakePropertyDetailsRemoteDataSource remote;
  late PropertyDetailsRepositoryImpl repo;

  setUp(() {
    remote = FakePropertyDetailsRemoteDataSource();
    repo = PropertyDetailsRepositoryImpl(remoteDataSource: remote);
  });

  group('getPropertyDetails', () {
    test('returns Right(details) from remote on success', () async {
      final listing = _listing();
      final result = await repo.getPropertyDetails(listing);

      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'), (details) {
        expect(details.listing.id, listing.id);
        expect(details.owner.name, 'Test Owner');
        expect(details.galleryImages, isNotEmpty);
        expect(details.nearbyPlaces, isNotEmpty);
        expect(details.reviews, isNotEmpty);
      });
    });

    test('returns Left(ParseFailure) when remote throws', () async {
      remote.throwOnGet = true;
      final result = await repo.getPropertyDetails(_listing());

      expect(result.isLeft(), isTrue);
      result.fold(
        (f) => expect(f, isA<ParseFailure>()),
        (_) => fail('expected Left'),
      );
    });
  });

  group('saveListing', () {
    test('returns Right(null) on successful save', () async {
      final result = await repo.saveListing('l-1');
      expect(result, equals(const Right<Failure, void>(null)));
      expect(remote.saveCalledWith, isTrue);
    });

    test('returns Left when remote throws', () async {
      remote.throwOnSave = true;
      final result = await repo.saveListing('l-1');
      expect(result.isLeft(), isTrue);
    });
  });

  group('revealContact', () {
    test('returns Right(null) on successful reveal', () async {
      final result = await repo.revealContact('l-1');
      expect(result, equals(const Right<Failure, void>(null)));
      expect(remote.revealCalledWith, isTrue);
    });

    test('returns Left when remote throws', () async {
      remote.throwOnReveal = true;
      final result = await repo.revealContact('l-1');
      expect(result.isLeft(), isTrue);
    });
  });
}
