import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/company/data/models/company_lead_model.dart';
import 'package:flutter_app/features/company/domain/entities/lead_status.dart';

void main() {
  group('CompanyLeadModel.fromJson', () {
    test('parses nested listing and buyer objects', () {
      final json = {
        'id': 'l1',
        'status': 'contacted',
        'score': 'hot',
        'assignedTo': 'agent1',
        'createdAt': '2024-05-01T00:00:00.000Z',
        'listing': {
          'id': 'lst1',
          'address': '42 Main St',
          'city': 'Mumbai',
        },
        'buyer': {
          'id': 'b1',
          'name': 'Ravi Kumar',
          'email': 'ravi@example.com',
          'phone': '9876543210',
        },
      };
      final model = CompanyLeadModel.fromJson(json);
      expect(model.id, 'l1');
      expect(model.listingId, 'lst1');
      expect(model.listingAddress, '42 Main St');
      expect(model.listingCity, 'Mumbai');
      expect(model.buyerId, 'b1');
      expect(model.buyerName, 'Ravi Kumar');
      expect(model.buyerEmail, 'ravi@example.com');
      expect(model.buyerPhone, '9876543210');
      expect(model.status, LeadStatus.contacted);
      expect(model.score, LeadScore.hot);
      expect(model.assignedTo, 'agent1');
    });

    test('parses flat JSON without nested objects', () {
      final json = {
        'id': 'l2',
        'listingId': 'lst2',
        'listing_title': 'Sea View Apartment',
        'city': 'Pune',
        'buyerId': 'b2',
        'buyer_name': 'Priya Sharma',
        'email': 'priya@x.com',
        'mobile': '8765432109',
        'status': 'site_visit',
        'score': 'warm',
      };
      final model = CompanyLeadModel.fromJson(json);
      expect(model.listingAddress, 'Sea View Apartment');
      expect(model.status, LeadStatus.siteVisit);
      expect(model.score, LeadScore.warm);
    });

    test('assignedTo is null when absent or non-string', () {
      final json = {
        'id': 'l3',
        'status': 'new',
        'score': 'cold',
        'listing': const <String, dynamic>{},
        'buyer': const <String, dynamic>{},
      };
      final model = CompanyLeadModel.fromJson(json);
      expect(model.assignedTo, isNull);
    });

    test('defaults status to newLead for unknown', () {
      final json = {
        'id': 'l4',
        'status': 'unknown',
        'score': 'cold',
      };
      final model = CompanyLeadModel.fromJson(json);
      expect(model.status, LeadStatus.newLead);
    });

    test('defaults score to cold for unknown', () {
      final json = {
        'id': 'l5',
        'status': 'new',
        'score': 'blazing',
      };
      final model = CompanyLeadModel.fromJson(json);
      expect(model.score, LeadScore.cold);
    });
  });

  group('LeadStatus.fromString', () {
    test('parses all known statuses', () {
      expect(LeadStatus.fromString('new'), LeadStatus.newLead);
      expect(LeadStatus.fromString('contacted'), LeadStatus.contacted);
      expect(LeadStatus.fromString('site_visit'), LeadStatus.siteVisit);
      expect(LeadStatus.fromString('sitevisit'), LeadStatus.siteVisit);
      expect(LeadStatus.fromString('negotiation'), LeadStatus.negotiation);
      expect(LeadStatus.fromString('closed'), LeadStatus.closed);
      expect(LeadStatus.fromString('lost'), LeadStatus.lost);
    });

    test('falls back to newLead for unknown', () {
      expect(LeadStatus.fromString('garbage'), LeadStatus.newLead);
    });

    test('labels are correct', () {
      expect(LeadStatus.newLead.label, 'New');
      expect(LeadStatus.siteVisit.label, 'Site Visit');
      expect(LeadStatus.negotiation.label, 'Negotiation');
    });
  });

  group('LeadScore.fromString', () {
    test('parses all scores', () {
      expect(LeadScore.fromString('hot'), LeadScore.hot);
      expect(LeadScore.fromString('warm'), LeadScore.warm);
      expect(LeadScore.fromString('cold'), LeadScore.cold);
    });

    test('falls back to cold', () {
      expect(LeadScore.fromString('unknown'), LeadScore.cold);
    });

    test('labels are correct', () {
      expect(LeadScore.hot.label, 'Hot');
      expect(LeadScore.warm.label, 'Warm');
      expect(LeadScore.cold.label, 'Cold');
    });
  });
}
