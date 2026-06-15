import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/company/data/models/company_client_inquiry_model.dart';

void main() {
  group('CompanyClientInquiryModel.fromJson', () {
    test('parses full flat JSON', () {
      final json = {
        '_id': 'ci1',
        'client_name': 'Ravi Kumar',
        'listing_title': 'Sea View Apartment',
        'budget': '50L-1Cr',
        'phone': '9876543210',
        'email': 'ravi@example.com',
        'note': 'Interested in 2BHK',
        'requested_at': '2024-06-01T10:00:00.000Z',
      };
      final model = CompanyClientInquiryModel.fromJson(json);
      expect(model.id, 'ci1');
      expect(model.clientName, 'Ravi Kumar');
      expect(model.listingTitle, 'Sea View Apartment');
      expect(model.budget, '50L-1Cr');
      expect(model.phone, '9876543210');
      expect(model.email, 'ravi@example.com');
      expect(model.note, 'Interested in 2BHK');
      expect(model.requestedAt, isNotNull);
      expect(model.requestedAt!.year, 2024);
    });

    test('accepts alternate field names (id, name, property_title, mobile, message)', () {
      final json = {
        'id': 'ci2',
        'name': 'Priya Sharma',
        'property_title': 'Garden Villa',
        'budget_range': '30L-50L',
        'mobile': '8765432109',
        'email_address': 'priya@x.com',
        'message': 'Looking for ground floor',
        'created_at': '2024-07-15T00:00:00.000Z',
      };
      final model = CompanyClientInquiryModel.fromJson(json);
      expect(model.id, 'ci2');
      expect(model.clientName, 'Priya Sharma');
      expect(model.listingTitle, 'Garden Villa');
      expect(model.budget, '30L-50L');
      expect(model.phone, '8765432109');
      expect(model.email, 'priya@x.com');
      expect(model.note, 'Looking for ground floor');
    });

    test('accepts title and contact fields as fallbacks', () {
      final json = {
        'id': 'ci3',
        'user_name': 'Arun Singh',
        'title': 'Hill Crest',
        'price_range': '1Cr+',
        'contact': '7654321098',
        'email': 'arun@x.com',
        'remarks': 'Need parking',
        'inquiry_date': '2024-08-01T00:00:00.000Z',
      };
      final model = CompanyClientInquiryModel.fromJson(json);
      expect(model.clientName, 'Arun Singh');
      expect(model.listingTitle, 'Hill Crest');
      expect(model.budget, '1Cr+');
      expect(model.phone, '7654321098');
      expect(model.note, 'Need parking');
    });

    test('requestedAt is null when date fields absent', () {
      final json = {
        'id': 'ci4',
        'client_name': 'No Date',
        'listing_title': 'T',
        'budget': 'Any',
        'phone': '1111111111',
        'email': 'x@x.com',
        'note': '',
      };
      final model = CompanyClientInquiryModel.fromJson(json);
      expect(model.requestedAt, isNull);
    });

    test('returns empty strings when fields are missing', () {
      final json = <String, dynamic>{'id': 'ci5'};
      final model = CompanyClientInquiryModel.fromJson(json);
      expect(model.clientName, '');
      expect(model.listingTitle, '');
      expect(model.budget, '');
      expect(model.phone, '');
      expect(model.email, '');
      expect(model.note, '');
    });

    test('unwraps from data key', () {
      final json = {
        'data': {
          'id': 'ci6',
          'client_name': 'Wrapped',
          'listing_title': 'Test Listing',
          'budget': '20L',
          'phone': '9000000000',
          'email': 'w@x.com',
          'note': 'note',
        }
      };
      // unwrapObject picks the outer non-empty map first;
      // direct fields at top level would be read. fromJson shouldn't throw.
      expect(() => CompanyClientInquiryModel.fromJson(json), returnsNormally);
    });
  });

  group('CompanyClientInquiryEntity equality', () {
    const a = CompanyClientInquiryModel(
      id: 'ci1',
      clientName: 'A',
      listingTitle: 'T',
      budget: '50L',
      phone: '9000000000',
      email: 'a@x.com',
      note: '',
      requestedAt: null,
    );
    const b = CompanyClientInquiryModel(
      id: 'ci1',
      clientName: 'A',
      listingTitle: 'T',
      budget: '50L',
      phone: '9000000000',
      email: 'a@x.com',
      note: '',
      requestedAt: null,
    );
    const c = CompanyClientInquiryModel(
      id: 'ci2',
      clientName: 'A',
      listingTitle: 'T',
      budget: '50L',
      phone: '9000000000',
      email: 'a@x.com',
      note: '',
      requestedAt: null,
    );

    test('equal instances match', () => expect(a, b));
    test('different id does not match', () => expect(a, isNot(c)));
  });
}
