part of 'seller_dashboard_bloc.dart';

enum SellerDashboardStatus { initial, loading, loaded, failure }

const _unset = Object();

class SellerDashboardState extends Equatable {
  final SellerDashboardStatus status;
  final List<SellerListingEntity> listings;
  final List<SellerBuyerInquiryEntity> inquiries;
  final SellerAnalyticsEntity? analytics;
  final SellerListingStatus? selectedStatus;
  final Set<String> featuringListingIds;
  final String? message;

  const SellerDashboardState({
    required this.status,
    required this.listings,
    required this.inquiries,
    required this.analytics,
    required this.selectedStatus,
    required this.featuringListingIds,
    required this.message,
  });

  const SellerDashboardState.initial()
      : status = SellerDashboardStatus.initial,
        listings = const [],
        inquiries = const [],
        analytics = null,
        selectedStatus = null,
        featuringListingIds = const {},
        message = null;

  bool get isLoading => status == SellerDashboardStatus.loading;

  bool get hasData =>
      listings.isNotEmpty || inquiries.isNotEmpty || analytics != null;

  List<SellerListingEntity> get filteredListings {
    if (selectedStatus == null) return listings;
    return listings
        .where((l) => l.status == selectedStatus)
        .toList(growable: false);
  }

  SellerDashboardState copyWith({
    SellerDashboardStatus? status,
    List<SellerListingEntity>? listings,
    List<SellerBuyerInquiryEntity>? inquiries,
    Object? analytics = _unset,
    Object? selectedStatus = _unset,
    Set<String>? featuringListingIds,
    Object? message = _unset,
  }) {
    return SellerDashboardState(
      status: status ?? this.status,
      listings: listings ?? this.listings,
      inquiries: inquiries ?? this.inquiries,
      analytics: analytics == _unset
          ? this.analytics
          : analytics as SellerAnalyticsEntity?,
      selectedStatus: selectedStatus == _unset
          ? this.selectedStatus
          : selectedStatus as SellerListingStatus?,
      featuringListingIds: featuringListingIds ?? this.featuringListingIds,
      message: message == _unset ? this.message : message as String?,
    );
  }

  @override
  List<Object?> get props => [
        status,
        listings,
        inquiries,
        analytics,
        selectedStatus,
        featuringListingIds,
        message,
      ];
}
