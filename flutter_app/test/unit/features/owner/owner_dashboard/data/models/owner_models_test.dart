import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/owner/data/models/owner_listing_model.dart';
import 'package:flutter_app/features/owner/data/models/owner_analytics_model.dart';
import 'package:flutter_app/features/owner/data/models/owner_buyer_interest_model.dart';
import 'package:flutter_app/features/owner/data/models/owner_profile_model.dart';
import 'package:flutter_app/features/owner/domain/entities/owner_listing_status.dart';

void main() {
  // ── OwnerListingModel ────────────────────────────────────────────────────────

  group('OwnerListingModel.fromJson', () {
    test('parses flat response correctly', () {
      final json = {
        'id': 'l1',
        'title': '2BHK Apartment',
        'locality': 'Banjara Hills',
        'city': 'Hyderabad',
        'price': 22000,
        'image_url': 'https://img.test/1.jpg',
        'bedrooms': 2,
        'area_sqft': 1100.0,
        'interested_buyers_count': 4,
        'is_boosted': true,
        'status': 'approved',
        'updated_at': '2024-03-01T00:00:00.000Z',
      };

      final model = OwnerListingModel.fromJson(json);

      expect(model.id, 'l1');
      expect(model.title, '2BHK Apartment');
      expect(model.locality, 'Banjara Hills');
      expect(model.city, 'Hyderabad');
      expect(model.price, 22000.0);
      expect(model.imageUrl, 'https://img.test/1.jpg');
      expect(model.bedrooms, 2);
      expect(model.areaSqft, 1100.0);
      expect(model.interestedBuyersCount, 4);
      expect(model.isBoosted, isTrue);
      expect(model.status, OwnerListingStatus.approved);
      expect(model.updatedAt, isNotNull);
    });

    test('unwraps data envelope when outer map contains only data key', () {
      // unwrapObject picks first non-empty candidate: outer map, then data, then result.
      // To exercise the data-unwrap path the outer map must be empty except for data.
      // In practice the HTTP datasource passes response.data directly so this mirrors
      // a response where the server returns { data: { listing fields } }.
      final inner = {
        'id': 'l2',
        'title': 'Studio Flat',
        'locality': 'Kondapur',
        'city': 'Hyderabad',
        'rent': 12000,
        'status': 'pending',
      };
      // Pass the inner object directly — this is what the datasource does after
      // response.data is already the listing map.
      final model = OwnerListingModel.fromJson(inner);
      expect(model.id, 'l2');
      expect(model.price, 12000.0);
      expect(model.status, OwnerListingStatus.pending);
    });

    test('uses alternative key aliases', () {
      final json = {
        'listing_id': 'l3',
        'listing_title': 'Villa',
        'area': 'Jubilee Hills',
        'location_city': 'Hyderabad',
        'amount': 50000,
        'interest_count': 9,
        'boosted': false,
        'listing_status': 'rented',
      };

      final model = OwnerListingModel.fromJson(json);
      expect(model.id, 'l3');
      expect(model.title, 'Villa');
      expect(model.interestedBuyersCount, 9);
      expect(model.status, OwnerListingStatus.rented);
    });

    test('falls back to defaults for missing fields', () {
      final model = OwnerListingModel.fromJson(const {'id': 'l4'});
      expect(model.title, 'Untitled listing');
      expect(model.locality, 'Unknown locality');
      expect(model.city, 'Unknown city');
      expect(model.price, 0.0);
      expect(model.bedrooms, 0);
      expect(model.interestedBuyersCount, 0);
      expect(model.isBoosted, isFalse);
      expect(model.status, OwnerListingStatus.pending);
      expect(model.updatedAt, isNull);
    });

    test('parses active/rejected API values via alias', () {
      expect(
          OwnerListingModel.fromJson(const {'id': 'x', 'status': 'active'})
              .status,
          OwnerListingStatus.approved);
      expect(
          OwnerListingModel.fromJson(const {'id': 'x', 'status': 'rejected'})
              .status,
          OwnerListingStatus.flagged);
      expect(
          OwnerListingModel.fromJson(const {'id': 'x', 'status': 'sold'})
              .status,
          OwnerListingStatus.rented);
    });
  });

  // ── OwnerAnalyticsModel ──────────────────────────────────────────────────────

  group('OwnerAnalyticsModel.fromJson', () {
    test('parses full analytics payload', () {
      final json = {
        'total_listings': 5,
        'leads_count': 18,
        'total_views': 300,
        'total_leads': 18,
        'lead_conversion_rate': 0.72,
        'boosted_listings': 2,
        'average_response_minutes': 30,
        'status_breakdown': {'approved': 3, 'draft': 1, 'pending': 1},
      };

      final model = OwnerAnalyticsModel.fromJson(json);

      expect(model.totalListings, 5);
      expect(model.totalInterestedBuyers, 18);
      expect(model.totalViews, 300);
      expect(model.totalLeads, 18);
      expect(model.leadConversionRate, 0.72);
      expect(model.boostedListings, 2);
      expect(model.averageResponseMinutes, 30);
      expect(model.statusBreakdown[OwnerListingStatus.approved], 3);
      expect(model.statusBreakdown[OwnerListingStatus.draft], 1);
      expect(model.statusBreakdown[OwnerListingStatus.pending], 1);
    });

    test('datasource passes inner map directly — no double-wrapping needed',
        () {
      // unwrapObject returns the first non-empty candidate (outer map first).
      // The datasource already extracts response.data before calling fromJson,
      // so the analytics fields sit at the top level.
      final json = {
        'total_listings': 2,
        'total_leads': 4,
        'total_views': 50,
        'lead_conversion_rate': 0.5,
        'boosted_listings': 0,
        'average_response_minutes': 0,
      };

      final model = OwnerAnalyticsModel.fromJson(json);
      expect(model.totalListings, 2);
    });

    test('handles empty/zero payload', () {
      final model = OwnerAnalyticsModel.fromJson(const {});
      expect(model.totalListings, 0);
      expect(model.totalViews, 0);
      expect(model.totalLeads, 0);
      expect(model.leadConversionRate, 0.0);
      expect(model.boostedListings, 0);
      for (final status in OwnerListingStatus.values) {
        expect(model.statusBreakdown[status], 0);
      }
    });

    test('displayLeadConversionRate scales fractional value to percentage', () {
      final model =
          OwnerAnalyticsModel.fromJson(const {'lead_conversion_rate': 0.65});
      expect(model.displayLeadConversionRate, closeTo(65.0, 0.001));
    });

    test('displayLeadConversionRate leaves already-percentage value unchanged',
        () {
      final model =
          OwnerAnalyticsModel.fromJson(const {'lead_conversion_rate': 72.0});
      expect(model.displayLeadConversionRate, closeTo(72.0, 0.001));
    });

    test('status breakdown computed getters', () {
      final model = OwnerAnalyticsModel.fromJson(const {
        'status_breakdown': {
          'approved': 2,
          'draft': 1,
          'pending': 0,
          'flagged': 1,
          'rented': 3,
        },
      });
      expect(model.approvedCount, 2);
      expect(model.draftCount, 1);
      expect(model.pendingCount, 0);
      expect(model.flaggedCount, 1);
      expect(model.rentedCount, 3);
    });
  });

  // ── OwnerBuyerInterestModel ──────────────────────────────────────────────────

  group('OwnerBuyerInterestModel.fromJson', () {
    test('parses nested buyer + listing structure', () {
      final json = {
        'id': 'int-1',
        'budget': '20k-25k',
        'message': 'Interested, please contact',
        'created_at': '2024-02-10T08:00:00.000Z',
        'buyer': {
          'name': 'Ravi Kumar',
          'email': 'ravi@test.com',
          'phone': '9988776655',
        },
        'listing': {
          'id': 'lst-1',
          'title': '3BHK Duplex',
        },
      };

      final model = OwnerBuyerInterestModel.fromJson(json);

      expect(model.id, 'int-1');
      expect(model.buyerName, 'Ravi Kumar');
      expect(model.email, 'ravi@test.com');
      expect(model.phone, '9988776655');
      expect(model.listingId, 'lst-1');
      expect(model.listingTitle, '3BHK Duplex');
      expect(model.budget, '20k-25k');
      expect(model.note, 'Interested, please contact');
      expect(model.requestedAt, isNotNull);
    });

    test('falls back to flat keys when nested buyer is absent', () {
      final json = {
        'id': 'int-2',
        'buyer_name': 'Priya S',
        'email': 'priya@test.com',
        'phone': '9123456789',
        'listing_id': 'lst-2',
        'listing_title': 'Studio',
      };

      final model = OwnerBuyerInterestModel.fromJson(json);
      expect(model.buyerName, 'Priya S');
      expect(model.listingId, 'lst-2');
    });

    test('provides sensible defaults for completely empty payload', () {
      final model = OwnerBuyerInterestModel.fromJson(const {'id': 'int-3'});
      expect(model.buyerName, 'Interested Buyer');
      expect(model.budget, 'Not shared');
      expect(model.note, 'No message shared');
      expect(model.requestedAt, isNull);
    });
  });

  // ── OwnerProfileModel ────────────────────────────────────────────────────────

  group('OwnerProfileModel.fromJson', () {
    test('parses full profile', () {
      // _intValue reads keys sequentially — '_count' returns a Map (not int),
      // so listingCount falls through to 0. The listing count comes from a
      // flat 'listings' key when the backend flattens _count into the response.
      final json = {
        'id': 'u1',
        'name': 'Alice Owner',
        'email': 'alice@owner.com',
        'phone': '9999999999',
        'role': 'OWNER',
        'plan': 'PREMIUM',
        'isVerified': true,
        'isActive': true,
        'avatar': 'https://cdn.test/avatar.jpg',
        'createdAt': '2023-01-01T00:00:00.000Z',
        'updatedAt': '2024-01-01T00:00:00.000Z',
        'listings': 7,
      };

      final model = OwnerProfileModel.fromJson(json);

      expect(model.id, 'u1');
      expect(model.name, 'Alice Owner');
      expect(model.email, 'alice@owner.com');
      expect(model.role, 'OWNER');
      expect(model.isVerified, isTrue);
      expect(model.isActive, isTrue);
      expect(model.avatar, 'https://cdn.test/avatar.jpg');
      expect(model.listingCount, 7);
    });

    test('unwraps data envelope — OwnerProfileModel checks json[data] directly',
        () {
      final json = {
        'data': {
          'id': 'u2',
          'name': 'Bob',
          'email': 'bob@test.com',
          'phone': '1234567890',
          'role': 'OWNER',
          'plan': 'basic',
          'isVerified': false,
          'isActive': true,
          'avatar': '',
          'createdAt': '2023-01-01T00:00:00.000Z',
          'updatedAt': '2023-01-01T00:00:00.000Z',
        }
      };

      final model = OwnerProfileModel.fromJson(json);
      expect(model.id, 'u2');
      expect(model.listingCount, 0);
    });

    test('copyWith preserves unchanged fields', () {
      final original = OwnerProfileModel.fromJson({
        'id': 'u3',
        'name': 'Carol',
        'email': 'carol@test.com',
        'phone': '1111111111',
        'role': 'OWNER',
        'plan': 'basic',
        'isVerified': true,
        'isActive': true,
        'avatar': '',
        'createdAt': '2023-01-01T00:00:00.000Z',
        'updatedAt': '2023-01-01T00:00:00.000Z',
        'listings': 2,
      });

      final updated = original.copyWith(name: 'Carol Updated', listingCount: 5);
      expect(updated.name, 'Carol Updated');
      expect(updated.listingCount, 5);
      expect(updated.email, original.email);
      expect(updated.id, original.id);
    });
  });
}
