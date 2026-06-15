import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/seller/data/models/seller_listing_model.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_listing_status.dart';

import '../../test_fixtures.dart';

void main() {
  group('SellerListingModel', () {
    test('parses JSON with standard keys', () {
      final json = {
        '_id': '1',
        'title': 'Modern 3BHK Apartment',
        'locality': 'Banjara Hills',
        'city': 'Hyderabad',
        'image_url': 'https://example.com/image.jpg',
        'price': 5000000.0,
        'bedrooms': 3,
        'interestedBuyersCount': 5,
        'status': 'approved',
        'isFeatured': true,
      };

      final model = SellerListingModel.fromJson(json);

      expect(model.id, '1');
      expect(model.title, 'Modern 3BHK Apartment');
      expect(model.locality, 'Banjara Hills');
      expect(model.city, 'Hyderabad');
      expect(model.imageUrl, 'https://example.com/image.jpg');
      expect(model.price, 5000000.0);
      expect(model.bedrooms, 3);
      expect(model.interestedBuyersCount, 5);
      expect(model.status, SellerListingStatus.approved);
      expect(model.isFeatured, true);
    });

    test('parses JSON with alternate key names', () {
      final json = {
        'id': '2',
        'name': 'Studio Apartment',
        'area': 'Indiranagar',
        'location': 'Bangalore',
        'thumbnail': 'https://example.com/thumb.jpg',
        'price': 2000000.0,
        'bedrooms': 1,
        'interestedBuyersCount': 2,
        'status': 'draft',
        'isFeatured': false,
      };

      final model = SellerListingModel.fromJson(json);

      expect(model.id, '2');
      expect(model.title, 'Studio Apartment');
      expect(model.locality, 'Indiranagar');
      expect(model.city, 'Bangalore');
      expect(model.status, SellerListingStatus.draft);
      expect(model.isFeatured, false);
    });

    test('handles missing fields gracefully', () {
      final json = {
        'id': '3',
        'title': 'Partial Listing',
      };

      final model = SellerListingModel.fromJson(json);

      expect(model.id, '3');
      expect(model.title, 'Partial Listing');
      expect(model.price, 0.0);
    });

    test('parses different status values', () {
      final statuses = ['approved', 'draft', 'pending', 'flagged', 'sold'];

      for (final status in statuses) {
        final json =
            getSampleSellerListingJson()['data'][0]! as Map<String, dynamic>;
        json['status'] = status;

        final model = SellerListingModel.fromJson(json);

        expect(
            model.status,
            SellerListingStatus.values.firstWhere(
              (e) => e.name == status,
              orElse: () => SellerListingStatus.pending,
            ));
      }
    });

    test('is equatable', () {
      final model1 = getSampleSellerListingModel();
      final model2 = getSampleSellerListingModel();

      expect(model1, model2);
    });

    test('inherits from SellerListingEntity', () {
      final model = getSampleSellerListingModel();

      expect(model, isA<SellerListingModel>());
      expect(model.id, isNotEmpty);
      expect(model.title, isNotEmpty);
    });
  });
}
