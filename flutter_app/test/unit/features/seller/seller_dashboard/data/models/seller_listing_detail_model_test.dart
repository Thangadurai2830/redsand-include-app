import 'package:flutter_app/features/seller/data/models/seller_listing_detail_model.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_listing_detail_entity.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_listing_status.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_fixtures.dart';

void main() {
  group('SellerListingDetailModel', () {
    group('fromJson', () {
      test('parses all fields from data-wrapped response', () {
        final m = SellerListingDetailModel.fromJson(
            getSampleSellerListingDetailJson());
        expect(m.id, '1');
        expect(m.title, 'Modern 3BHK Apartment');
        expect(m.description, contains('spacious'));
        expect(m.locality, 'Banjara Hills');
        expect(m.city, 'Hyderabad');
        expect(m.state, 'Telangana');
        expect(m.price, 5000000.0);
        expect(m.bedrooms, 3);
        expect(m.bathrooms, 2);
        expect(m.areaSqFt, 1450.0);
        expect(m.propertyType, 'Apartment');
        expect(m.status, SellerListingStatus.approved);
        expect(m.isFeatured, isTrue);
        expect(m.media, hasLength(1));
        expect(m.media.first.id, 'm-1');
        expect(m.media.first.url, contains('example.com'));
        expect(m.media.first.type, 'image');
        expect(m.interestedBuyersCount, 5);
        expect(m.listedAt?.year, 2024);
        expect(m.updatedAt?.year, 2024);
      });

      test('parses flat (non-wrapped) response', () {
        final m = SellerListingDetailModel.fromJson(const {
          '_id': 'flat-1',
          'title': 'Flat Listing',
          'description': '',
          'locality': 'Gachibowli',
          'city': 'Hyderabad',
          'state': 'Telangana',
          'price': 2500000,
          'bedrooms': 2,
          'bathrooms': 1,
          'area_sq_ft': 900,
          'property_type': 'Villa',
          'status': 'draft',
          'is_featured': false,
          'media': [],
        });
        expect(m.id, 'flat-1');
        expect(m.status, SellerListingStatus.draft);
        expect(m.isFeatured, isFalse);
        expect(m.media, isEmpty);
      });

      test('status defaults to draft for unknown value', () {
        final m = SellerListingDetailModel.fromJson(const {
          '_id': 'x',
          'status': 'unknown_status_xyz',
        });
        expect(m.status, SellerListingStatus.draft);
      });

      test('media list parses multiple entries', () {
        final m = SellerListingDetailModel.fromJson(const {
          '_id': 'multi',
          'media': [
            {'_id': 'ma', 'url': 'https://cdn/a.jpg', 'type': 'image'},
            {'_id': 'mb', 'url': 'https://cdn/b.mp4', 'type': 'video'},
          ],
        });
        expect(m.media, hasLength(2));
        expect(m.media[1].type, 'video');
      });

      test('media uses images key as fallback', () {
        final m = SellerListingDetailModel.fromJson(const {
          '_id': 'img-key',
          'images': [
            {'_id': 'mi', 'url': 'https://cdn/img.jpg', 'type': 'image'},
          ],
        });
        expect(m.media, hasLength(1));
      });

      test('coverImageUrl returns first media url', () {
        final m = getSampleSellerListingDetailModel();
        expect(m.coverImageUrl, 'https://example.com/p1.jpg');
      });

      test('coverImageUrl is empty when no media', () {
        final m = SellerListingDetailModel.fromJson(const {'_id': 'no-media'});
        expect(m.coverImageUrl, '');
      });

      test('returns safe defaults for missing numeric fields', () {
        final m = SellerListingDetailModel.fromJson(const {'_id': 'min'});
        expect(m.price, 0.0);
        expect(m.bedrooms, 0);
        expect(m.bathrooms, 0);
        expect(m.areaSqFt, 0.0);
        expect(m.interestedBuyersCount, 0);
        expect(m.listedAt, isNull);
        expect(m.updatedAt, isNull);
      });

      test('is subtype of SellerListingDetailEntity', () {
        final m = SellerListingDetailModel.fromJson(
            getSampleSellerListingDetailJson());
        expect(m, isA<SellerListingDetailEntity>());
      });
    });

    group('SellerListingMediaModel', () {
      test('fromJson parses media fields', () {
        final media = SellerListingMediaModel.fromJson(const {
          '_id': 'm1',
          'url': 'https://cdn/photo.jpg',
          'type': 'image'
        });
        expect(media.id, 'm1');
        expect(media.url, 'https://cdn/photo.jpg');
        expect(media.type, 'image');
      });

      test('type defaults to image when missing', () {
        final media = SellerListingMediaModel.fromJson(
            const {'_id': 'm2', 'url': 'https://cdn/x.jpg'});
        expect(media.type, 'image');
      });
    });

    test('equality via Equatable', () {
      final a = getSampleSellerListingDetailModel();
      final b = getSampleSellerListingDetailModel();
      expect(a, equals(b));
    });
  });
}
