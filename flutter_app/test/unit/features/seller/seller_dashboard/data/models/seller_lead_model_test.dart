import 'package:flutter_app/features/seller/data/models/seller_lead_model.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_lead_entity.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_fixtures.dart';

void main() {
  group('SellerLeadModel', () {
    group('fromJson', () {
      test('parses all fields from data-wrapped response', () {
        final model = SellerLeadModel.fromJson(getSampleSellerLeadJson());
        expect(model.id, 'lead-1');
        expect(model.buyerName, 'Ravi Kumar');
        expect(model.buyerEmail, 'ravi@buyer.com');
        expect(model.buyerPhone, '9988776655');
        expect(model.listingId, '1');
        expect(model.listingTitle, 'Modern 3BHK Apartment');
        expect(model.offerAmount, 4800000.0);
        expect(model.counterOfferAmount, isNull);
        expect(model.status, 'open');
        expect(model.message, 'I am interested in buying.');
        expect(model.createdAt, isNotNull);
        expect(model.createdAt!.year, 2024);
      });

      test('parses flat (non-wrapped) response', () {
        final model = SellerLeadModel.fromJson(const {
          '_id': 'lead-flat',
          'buyer_name': 'Flat Buyer',
          'buyer_email': 'flat@buyer.com',
          'buyer_phone': '1111111111',
          'listing_id': 'lst-1',
          'listing_title': 'Flat Listing',
          'offer_amount': 2000000.0,
          'counter_offer_amount': 2100000.0,
          'status': 'counter_offered',
          'message': 'Counter sent',
          'created_at': '2024-03-10T00:00:00.000Z',
        });
        expect(model.id, 'lead-flat');
        expect(model.counterOfferAmount, 2100000.0);
        expect(model.status, 'counter_offered');
      });

      test('parses integer offer_amount as double', () {
        final model = SellerLeadModel.fromJson(const {
          '_id': 'l',
          'offer_amount': 3000000,
        });
        expect(model.offerAmount, 3000000.0);
        expect(model.offerAmount, isA<double>());
      });

      test('accepts alternate key offerAmount (camelCase)', () {
        final model = SellerLeadModel.fromJson(const {
          '_id': 'l2',
          'offerAmount': 1500000.5,
        });
        expect(model.offerAmount, 1500000.5);
      });

      test('returns safe defaults for missing fields', () {
        final model = SellerLeadModel.fromJson(const {'_id': 'empty'});
        expect(model.buyerName, '');
        expect(model.offerAmount, 0.0);
        expect(model.counterOfferAmount, isNull);
        expect(model.status, 'open');
        expect(model.createdAt, isNull);
      });

      test('is subtype of SellerLeadEntity', () {
        final model = SellerLeadModel.fromJson(getSampleSellerLeadJson());
        expect(model, isA<SellerLeadEntity>());
      });
    });

    test('equality via Equatable', () {
      final a = getSampleSellerLeadModel();
      final b = getSampleSellerLeadModel();
      expect(a, equals(b));
    });

    test('not equal when offerAmount differs', () {
      final a = getSampleSellerLeadModel();
      final b = SellerLeadModel(
        id: a.id,
        buyerName: a.buyerName,
        buyerEmail: a.buyerEmail,
        buyerPhone: a.buyerPhone,
        listingId: a.listingId,
        listingTitle: a.listingTitle,
        offerAmount: 9999.0,
        counterOfferAmount: a.counterOfferAmount,
        status: a.status,
        message: a.message,
        createdAt: a.createdAt,
      );
      expect(a, isNot(equals(b)));
    });
  });
}
