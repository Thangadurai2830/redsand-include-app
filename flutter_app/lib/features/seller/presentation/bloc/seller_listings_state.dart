part of 'seller_listings_bloc.dart';

enum SellerListingsStatus { initial, loading, success, failure }

enum SellerListingDetailStatus { initial, loading, success, failure }

enum SellerListingMutationStatus { idle, saving, success, failure }

class SellerListingsState extends Equatable {
  final SellerListingsStatus status;
  final SellerListingDetailStatus detailStatus;
  final SellerListingMutationStatus mutationStatus;
  final List<SellerListingEntity> listings;
  final SellerListingDetailEntity? selectedDetail;
  final SellerListingStatus? selectedStatus;
  final Set<String> deletingListingIds;
  final String? message;

  const SellerListingsState({
    required this.status,
    required this.detailStatus,
    required this.mutationStatus,
    required this.listings,
    required this.deletingListingIds,
    this.selectedDetail,
    this.selectedStatus,
    this.message,
  });

  const SellerListingsState.initial()
      : status = SellerListingsStatus.initial,
        detailStatus = SellerListingDetailStatus.initial,
        mutationStatus = SellerListingMutationStatus.idle,
        listings = const [],
        selectedDetail = null,
        selectedStatus = null,
        deletingListingIds = const {},
        message = null;

  List<SellerListingEntity> get filteredListings {
    if (selectedStatus == null) return listings;
    return listings.where((l) => l.status == selectedStatus).toList();
  }

  SellerListingsState copyWith({
    SellerListingsStatus? status,
    SellerListingDetailStatus? detailStatus,
    SellerListingMutationStatus? mutationStatus,
    List<SellerListingEntity>? listings,
    SellerListingDetailEntity? selectedDetail,
    SellerListingStatus? selectedStatus,
    Set<String>? deletingListingIds,
    String? message,
    bool clearMessage = false,
    bool clearDetail = false,
    bool clearSelectedStatus = false,
  }) {
    return SellerListingsState(
      status: status ?? this.status,
      detailStatus: detailStatus ?? this.detailStatus,
      mutationStatus: mutationStatus ?? this.mutationStatus,
      listings: listings ?? this.listings,
      selectedDetail: clearDetail ? null : (selectedDetail ?? this.selectedDetail),
      selectedStatus: clearSelectedStatus ? null : (selectedStatus ?? this.selectedStatus),
      deletingListingIds: deletingListingIds ?? this.deletingListingIds,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [
        status,
        detailStatus,
        mutationStatus,
        listings,
        selectedDetail,
        selectedStatus,
        deletingListingIds,
        message,
      ];
}
