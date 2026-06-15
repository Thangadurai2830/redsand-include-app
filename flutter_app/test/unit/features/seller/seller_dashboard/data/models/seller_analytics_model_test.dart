import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/seller/data/models/seller_analytics_model.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_listing_status.dart';

import '../../test_fixtures.dart';

void main() {
  group('SellerAnalyticsModel', () {
    test('parses JSON with standard keys', () {
      final json = getSampleSellerAnalyticsJson();

      final model = SellerAnalyticsModel.fromJson(json);

      expect(model.totalListings, 10);
      expect(model.totalInquiries, 25);
      expect(model.totalViews, 150);
      expect(model.totalLeads, 15);
      expect(model.leadConversionRate, 0.6);
      expect(model.featuredListings, 3);
      expect(model.averageResponseMinutes, 45);
      expect(model.statusBreakdown, isNotEmpty);
    });

    test('calculates status breakdown correctly', () {
      final json = getSampleSellerAnalyticsJson();

      final model = SellerAnalyticsModel.fromJson(json);

      expect(model.approvedCount, 7);
      expect(model.draftCount, 2);
      expect(model.pendingCount, 1);
      expect(model.flaggedCount, 0);
      expect(model.soldCount, 0);
    });

    test('handles alternate status_breakdown key names', () {
      final json = {
        'data': {
          'total_listings': 5,
          'total_inquiries': 10,
          'total_views': 50,
          'total_leads': 3,
          'lead_conversion_rate': 0.3,
          'featured_listings': 1,
          'average_response_minutes': 60,
          'breakdown': {
            'approved': 3,
            'draft': 1,
            'pending': 1,
            'flagged': 0,
            'sold': 0,
          },
        }
      };

      final model = SellerAnalyticsModel.fromJson(json);

      expect(model.statusBreakdown[SellerListingStatus.approved], 3);
    });

    test('converts lead conversion rate to percentage', () {
      final json = {
        'data': {
          'total_listings': 10,
          'total_inquiries': 25,
          'total_views': 150,
          'total_leads': 15,
          'lead_conversion_rate': 0.6, // 60%
          'featured_listings': 3,
          'average_response_minutes': 45,
          'status_breakdown': {
            'approved': 7,
            'draft': 2,
            'pending': 1,
            'flagged': 0,
            'sold': 0,
          },
        }
      };

      final model = SellerAnalyticsModel.fromJson(json);

      expect(model.displayLeadConversionRate, 60.0);
    });

    test('handles conversion rate already in percentage', () {
      final json = {
        'data': {
          'total_listings': 10,
          'total_inquiries': 25,
          'total_views': 150,
          'total_leads': 15,
          'lead_conversion_rate': 60.0, // Already in percentage
          'featured_listings': 3,
          'average_response_minutes': 45,
          'status_breakdown': {
            'approved': 7,
            'draft': 2,
            'pending': 1,
            'flagged': 0,
            'sold': 0,
          },
        }
      };

      final model = SellerAnalyticsModel.fromJson(json);

      expect(model.displayLeadConversionRate, 60.0);
    });

    test('initializes all status values to 0 by default', () {
      final json = {
        'data': {
          'total_listings': 0,
          'total_inquiries': 0,
          'total_views': 0,
          'total_leads': 0,
          'lead_conversion_rate': 0.0,
          'featured_listings': 0,
          'average_response_minutes': 0,
          'status_breakdown': {},
        }
      };

      final model = SellerAnalyticsModel.fromJson(json);

      expect(model.approvedCount, 0);
      expect(model.draftCount, 0);
      expect(model.pendingCount, 0);
      expect(model.flaggedCount, 0);
      expect(model.soldCount, 0);
    });

    test('is equatable', () {
      final json = getSampleSellerAnalyticsJson();

      final model1 = SellerAnalyticsModel.fromJson(json);
      final model2 = SellerAnalyticsModel.fromJson(json);

      expect(model1, model2);
    });

    test('handles numeric values as strings', () {
      final json = {
        'data': {
          'total_listings': '10',
          'total_inquiries': '25',
          'total_views': '150',
          'total_leads': '15',
          'lead_conversion_rate': '0.6',
          'featured_listings': '3',
          'average_response_minutes': '45',
          'status_breakdown': {
            'approved': '7',
            'draft': '2',
            'pending': '1',
            'flagged': '0',
            'sold': '0',
          },
        }
      };

      final model = SellerAnalyticsModel.fromJson(json);

      expect(model.totalListings, 10);
      expect(model.totalInquiries, 25);
    });
  });
}
