import 'package:equatable/equatable.dart';

import 'seller_listing_status.dart';

class SellerAnalyticsEntity extends Equatable {
  final int totalListings;
  final int totalInquiries;
  final int totalViews;
  final int totalLeads;
  final double leadConversionRate;
  final int featuredListings;
  final int averageResponseMinutes;
  final Map<SellerListingStatus, int> statusBreakdown;

  const SellerAnalyticsEntity({
    required this.totalListings,
    required this.totalInquiries,
    required this.totalViews,
    required this.totalLeads,
    required this.leadConversionRate,
    required this.featuredListings,
    required this.averageResponseMinutes,
    required this.statusBreakdown,
  });

  int get approvedCount => statusBreakdown[SellerListingStatus.approved] ?? 0;
  int get draftCount => statusBreakdown[SellerListingStatus.draft] ?? 0;
  int get pendingCount => statusBreakdown[SellerListingStatus.pending] ?? 0;
  int get flaggedCount => statusBreakdown[SellerListingStatus.flagged] ?? 0;
  int get soldCount => statusBreakdown[SellerListingStatus.sold] ?? 0;
  double get displayLeadConversionRate =>
      leadConversionRate <= 1 ? leadConversionRate * 100 : leadConversionRate;

  @override
  List<Object?> get props => [
        totalListings,
        totalInquiries,
        totalViews,
        totalLeads,
        leadConversionRate,
        featuredListings,
        averageResponseMinutes,
        statusBreakdown,
      ];
}
