import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/seller/data/models/seller_buyer_inquiry_model.dart';

import '../../test_fixtures.dart';

void main() {
  group('SellerBuyerInquiryModel', () {
    test('parses JSON with standard keys', () {
      final json = {
        '_id': 'inq-1',
        'buyer_name': 'John Doe',
        'listing_title': 'Modern 3BHK Apartment',
        'budget': '50 Lakhs',
        'phone': '9876543210',
        'email': 'john@example.com',
        'note': 'Interested in viewing',
        'requestedAt': '2024-05-15T10:30:00.000Z',
      };

      final model = SellerBuyerInquiryModel.fromJson(json);

      expect(model.id, 'inq-1');
      expect(model.buyerName, 'John Doe');
      expect(model.listingTitle, 'Modern 3BHK Apartment');
      expect(model.budget, '50 Lakhs');
      expect(model.phone, '9876543210');
      expect(model.email, 'john@example.com');
      expect(model.note, 'Interested in viewing');
      expect(model.requestedAt, isNotNull);
    });

    test('parses JSON with alternate key names', () {
      final json = {
        'id': 'inq-2',
        'name': 'Jane Smith',
        'property_title': '2BHK Flat',
        'budget_range': '30-40 Lakhs',
        'mobile': '8765432109',
        'contact': 'jane@example.com',
      };

      final model = SellerBuyerInquiryModel.fromJson(json);

      expect(model.id, 'inq-2');
      expect(model.buyerName, 'Jane Smith');
      expect(model.listingTitle, '2BHK Flat');
      expect(model.budget, '30-40 Lakhs');
      expect(model.phone, '8765432109');
      expect(model.email, 'jane@example.com');
    });

    test('handles missing fields gracefully', () {
      final json = {
        '_id': 'inq-3',
        'buyer_name': 'Unknown',
      };

      final model = SellerBuyerInquiryModel.fromJson(json);

      expect(model.id, 'inq-3');
      expect(model.buyerName, 'Unknown');
      expect(model.listingTitle, '');
    });

    test('parses requestedAt timestamp', () {
      final json =
          getSampleSellerInquiryJson()['data'][0] as Map<String, dynamic>;

      final model = SellerBuyerInquiryModel.fromJson(json);

      expect(model.requestedAt, isNotNull);
    });

    test('is equatable', () {
      final model1 = getSampleSellerInquiryModel();
      final model2 = getSampleSellerInquiryModel();

      expect(model1, model2);
    });

    test('handles wrapped JSON data', () {
      final wrappedJson = getSampleSellerInquiryJson();

      final models = (wrappedJson['data'] as List)
          .map((json) =>
              SellerBuyerInquiryModel.fromJson(json as Map<String, dynamic>))
          .toList();

      expect(models, isNotEmpty);
      expect(models.first.buyerName, 'John Doe');
    });
  });
}
