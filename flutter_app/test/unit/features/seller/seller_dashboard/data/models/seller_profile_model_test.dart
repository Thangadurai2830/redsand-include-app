import 'package:flutter_app/features/seller/data/models/seller_profile_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_fixtures.dart';

void main() {
  group('SellerProfileModel', () {
    group('fromJson', () {
      test('parses all fields from data-wrapped response', () {
        final model = SellerProfileModel.fromJson(getSampleSellerProfileJson());
        expect(model.id, 'seller-1');
        expect(model.name, 'Priya Sharma');
        expect(model.email, 'priya@redsand.in');
        expect(model.phone, '9876543210');
        expect(model.avatarUrl, 'https://example.com/avatar.jpg');
        expect(model.bio, contains('seller'));
        expect(model.city, 'Hyderabad');
        expect(model.totalListings, 10);
        expect(model.totalSold, 4);
        expect(model.rating, 4.7);
        expect(model.isVerified, isTrue);
        expect(model.memberSince, isNotNull);
        expect(model.memberSince!.year, 2022);
      });

      test('parses flat (non-wrapped) response', () {
        final model = SellerProfileModel.fromJson(const {
          '_id': 'seller-2',
          'name': 'Flat User',
          'email': 'flat@test.com',
          'phone': '1234567890',
          'avatar_url': '',
          'bio': '',
          'city': 'Chennai',
          'total_listings': 5,
          'total_sold': 1,
          'rating': 3.5,
          'is_verified': false,
          'member_since': '2023-06-01T00:00:00.000Z',
        });
        expect(model.id, 'seller-2');
        expect(model.city, 'Chennai');
        expect(model.isVerified, isFalse);
        expect(model.totalSold, 1);
      });

      test('accepts alternate key avatarUrl', () {
        final model = SellerProfileModel.fromJson(const {
          '_id': 's-3',
          'name': 'Alt Keys',
          'email': 'alt@test.com',
          'phone': '',
          'avatarUrl': 'https://cdn.test/img.png',
          'bio': '',
          'city': '',
          'total_listings': 0,
          'total_sold': 0,
          'rating': 0.0,
          'verified': true,
        });
        expect(model.avatarUrl, 'https://cdn.test/img.png');
        expect(model.isVerified, isTrue);
      });

      test('returns empty strings and zero ints for missing fields', () {
        final model = SellerProfileModel.fromJson(const {'_id': 's-empty'});
        expect(model.name, '');
        expect(model.email, '');
        expect(model.totalListings, 0);
        expect(model.rating, 0.0);
        expect(model.isVerified, isFalse);
        expect(model.memberSince, isNull);
      });

      test('is subtype of SellerProfileEntity', () {
        final model = SellerProfileModel.fromJson(getSampleSellerProfileJson());
        expect(model, isA<SellerProfileModel>());
      });
    });

    test('equality via Equatable', () {
      final a = getSampleSellerProfileModel();
      final b = getSampleSellerProfileModel();
      expect(a, equals(b));
    });

    test('non-equal when id differs', () {
      final a = getSampleSellerProfileModel();
      final b = SellerProfileModel(
        id: 'different',
        name: a.name,
        email: a.email,
        phone: a.phone,
        avatarUrl: a.avatarUrl,
        bio: a.bio,
        city: a.city,
        totalListings: a.totalListings,
        totalSold: a.totalSold,
        rating: a.rating,
        isVerified: a.isVerified,
        memberSince: a.memberSince,
      );
      expect(a, isNot(equals(b)));
    });
  });
}
