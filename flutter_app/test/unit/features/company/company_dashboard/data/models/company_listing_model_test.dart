import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/company/data/models/company_listing_model.dart';
import 'package:flutter_app/features/company/domain/entities/company_listing_status.dart';

void main() {
  group('CompanyListingModel.fromJson', () {
    test('parses full flat JSON', () {
      final json = {
        '_id': 'l1',
        'title': 'Sea View Apartment',
        'locality': 'Bandra West',
        'city': 'Mumbai',
        'imageUrl': 'https://example.com/img.jpg',
        'price': 12500000.0,
        'bedrooms': 3,
        'interested_clients_count': 5,
        'status': 'approved',
        'isSponsored': true,
      };
      final model = CompanyListingModel.fromJson(json);
      expect(model.id, 'l1');
      expect(model.title, 'Sea View Apartment');
      expect(model.locality, 'Bandra West');
      expect(model.city, 'Mumbai');
      expect(model.imageUrl, 'https://example.com/img.jpg');
      expect(model.price, 12500000.0);
      expect(model.bedrooms, 3);
      expect(model.interestedClientsCount, 5);
      expect(model.status, CompanyListingStatus.approved);
      expect(model.isSponsored, isTrue);
    });

    test('accepts alternate field names (id, name, area, leads, sponsored)', () {
      final json = {
        'id': 'l2',
        'name': 'Garden Villa',
        'area': 'Koregaon Park',
        'location': 'Pune',
        'thumbnail': 'https://example.com/thumb.jpg',
        'asking_price': 8000000.0,
        'bhk': 2,
        'leads': 3,
        'status': 'pending',
        'sponsored': false,
      };
      final model = CompanyListingModel.fromJson(json);
      expect(model.id, 'l2');
      expect(model.title, 'Garden Villa');
      expect(model.locality, 'Koregaon Park');
      expect(model.city, 'Pune');
      expect(model.imageUrl, 'https://example.com/thumb.jpg');
      expect(model.price, 8000000.0);
      expect(model.bedrooms, 2);
      expect(model.interestedClientsCount, 3);
      expect(model.status, CompanyListingStatus.pending);
      expect(model.isSponsored, isFalse);
    });

    test('accepts cover_image and property_name fields', () {
      final json = {
        'id': 'l3',
        'property_name': 'Hill Crest',
        'neighbourhood': 'Powai',
        'city': 'Mumbai',
        'cover_image': 'https://img.example.com/cover.jpg',
        'lease_price': 3500000.0,
        'beds': 1,
        'inquiries_count': 10,
        'status': 'draft',
        'is_sponsored': true,
      };
      final model = CompanyListingModel.fromJson(json);
      expect(model.title, 'Hill Crest');
      expect(model.imageUrl, 'https://img.example.com/cover.jpg');
      expect(model.price, 3500000.0);
      expect(model.bedrooms, 1);
      expect(model.interestedClientsCount, 10);
      expect(model.status, CompanyListingStatus.draft);
      expect(model.isSponsored, isTrue);
    });

    test('defaults unknown status to draft', () {
      final json = {
        'id': 'l4',
        'title': 'Unknown Status',
        'locality': 'X',
        'city': 'Y',
        'imageUrl': '',
        'price': 1000.0,
        'bedrooms': 1,
        'interested_clients_count': 0,
        'status': 'garbage_value',
        'isSponsored': false,
      };
      final model = CompanyListingModel.fromJson(json);
      expect(model.status, CompanyListingStatus.draft);
    });

    test('parses flagged and leased statuses', () {
      for (final entry in {
        'flagged': CompanyListingStatus.flagged,
        'leased': CompanyListingStatus.leased,
        'approved': CompanyListingStatus.approved,
      }.entries) {
        final json = {
          'id': 'l',
          'title': 'T',
          'locality': 'L',
          'city': 'C',
          'imageUrl': '',
          'price': 0.0,
          'bedrooms': 0,
          'interested_clients_count': 0,
          'status': entry.key,
          'isSponsored': false,
        };
        expect(CompanyListingModel.fromJson(json).status, entry.value,
            reason: 'failed for ${entry.key}');
      }
    });

    test('defaults to zero values when numeric fields absent', () {
      final json = {
        'id': 'l5',
        'title': 'Minimal',
        'locality': 'X',
        'city': 'Y',
        'status': 'draft',
      };
      final model = CompanyListingModel.fromJson(json);
      expect(model.price, 0.0);
      expect(model.bedrooms, 0);
      expect(model.interestedClientsCount, 0);
      expect(model.isSponsored, isFalse);
    });

    test('price accepts integer JSON value (converts to double)', () {
      final json = {
        'id': 'l6',
        'title': 'T',
        'locality': 'L',
        'city': 'C',
        'imageUrl': '',
        'price': 5000000,
        'bedrooms': 2,
        'interested_clients_count': 0,
        'status': 'approved',
        'isSponsored': false,
      };
      final model = CompanyListingModel.fromJson(json);
      expect(model.price, 5000000.0);
    });
  });

  group('CompanyListingStatus', () {
    test('all labels are correct', () {
      expect(CompanyListingStatus.draft.label, 'Draft');
      expect(CompanyListingStatus.pending.label, 'Pending');
      expect(CompanyListingStatus.approved.label, 'Approved');
      expect(CompanyListingStatus.flagged.label, 'Flagged');
      expect(CompanyListingStatus.leased.label, 'Leased');
    });

    test('enum has all 5 values', () {
      expect(CompanyListingStatus.values, hasLength(5));
    });
  });

  group('CompanyListingEntity equality', () {
    const a = CompanyListingModel(
      id: 'l1',
      title: 'T',
      locality: 'L',
      city: 'C',
      imageUrl: '',
      price: 1000.0,
      bedrooms: 2,
      interestedClientsCount: 1,
      status: CompanyListingStatus.approved,
      isSponsored: false,
    );
    const b = CompanyListingModel(
      id: 'l1',
      title: 'T',
      locality: 'L',
      city: 'C',
      imageUrl: '',
      price: 1000.0,
      bedrooms: 2,
      interestedClientsCount: 1,
      status: CompanyListingStatus.approved,
      isSponsored: false,
    );
    const c = CompanyListingModel(
      id: 'l2',
      title: 'T',
      locality: 'L',
      city: 'C',
      imageUrl: '',
      price: 1000.0,
      bedrooms: 2,
      interestedClientsCount: 1,
      status: CompanyListingStatus.approved,
      isSponsored: false,
    );

    test('equal instances match', () => expect(a, b));
    test('different id does not match', () => expect(a, isNot(c)));
  });
}
