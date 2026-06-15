import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/usecases/usecase.dart';
import '../../domain/entities/seller_analytics_entity.dart';
import '../../domain/entities/seller_buyer_inquiry_entity.dart';
import '../../domain/entities/seller_listing_entity.dart';
import '../../domain/entities/seller_listing_status.dart';
import '../../domain/usecases/feature_seller_listing.dart';
import '../../domain/usecases/get_seller_analytics.dart';
import '../../domain/usecases/get_seller_inquiries.dart';
import '../../domain/usecases/get_seller_listings.dart';

part 'seller_dashboard_event.dart';
part 'seller_dashboard_state.dart';

class SellerDashboardBloc
    extends Bloc<SellerDashboardEvent, SellerDashboardState> {
  final GetSellerListings getSellerListings;
  final GetSellerInquiries getSellerInquiries;
  final GetSellerAnalytics getSellerAnalytics;
  final FeatureSellerListing featureSellerListing;

  SellerDashboardBloc({
    required this.getSellerListings,
    required this.getSellerInquiries,
    required this.getSellerAnalytics,
    required this.featureSellerListing,
  }) : super(const SellerDashboardState.initial()) {
    on<SellerDashboardStarted>(_onStarted);
    on<SellerDashboardRefreshed>(_onRefreshed);
    on<SellerDashboardStatusFilterChanged>(_onFilterChanged);
    on<SellerDashboardFeatureRequested>(_onFeatureRequested);
    on<SellerDashboardMessageCleared>(_onMessageCleared);
  }

  Future<void> _onStarted(
    SellerDashboardStarted event,
    Emitter<SellerDashboardState> emit,
  ) async {
    await _loadAll(emit, markLoading: true);
  }

  Future<void> _onRefreshed(
    SellerDashboardRefreshed event,
    Emitter<SellerDashboardState> emit,
  ) async {
    await _loadAll(emit, markLoading: false);
  }

  void _onFilterChanged(
    SellerDashboardStatusFilterChanged event,
    Emitter<SellerDashboardState> emit,
  ) {
    emit(state.copyWith(selectedStatus: event.status));
  }

  Future<void> _onFeatureRequested(
    SellerDashboardFeatureRequested event,
    Emitter<SellerDashboardState> emit,
  ) async {
    emit(state.copyWith(
      featuringListingIds: {...state.featuringListingIds, event.listingId},
      message: null,
    ));

    final result = await featureSellerListing(event.listingId);
    await result.fold(
      (_) async {
        emit(state.copyWith(
          featuringListingIds: {...state.featuringListingIds}
            ..remove(event.listingId),
          status: SellerDashboardStatus.failure,
          message: 'Unable to feature the listing right now.',
        ));
      },
      (_) async {
        emit(state.copyWith(
          featuringListingIds: {...state.featuringListingIds}
            ..remove(event.listingId),
          message: 'Listing feature request sent.',
        ));
        await _loadAll(emit, markLoading: false, keepMessage: true);
      },
    );
  }

  void _onMessageCleared(
    SellerDashboardMessageCleared event,
    Emitter<SellerDashboardState> emit,
  ) {
    emit(state.copyWith(message: null));
  }

  Future<void> _loadAll(
    Emitter<SellerDashboardState> emit, {
    required bool markLoading,
    bool keepMessage = false,
  }) async {
    if (markLoading) {
      emit(
          state.copyWith(status: SellerDashboardStatus.loading, message: null));
    }

    final listingsResult = await getSellerListings(const NoParams());
    final inquiriesResult = await getSellerInquiries(const NoParams());
    final analyticsResult = await getSellerAnalytics(const NoParams());

    final failures = [
      listingsResult.isLeft(),
      inquiriesResult.isLeft(),
      analyticsResult.isLeft(),
    ].where((failed) => failed).length;

    emit(state.copyWith(
      status: failures == 0
          ? SellerDashboardStatus.loaded
          : SellerDashboardStatus.failure,
      listings: listingsResult.getOrElse(() => const []),
      inquiries: inquiriesResult.getOrElse(() => const []),
      analytics: analyticsResult.fold((_) => null, (value) => value),
      message: keepMessage
          ? state.message
          : failures == 0
              ? 'Seller dashboard refreshed'
              : 'Some seller dashboard data could not be loaded.',
    ));
  }
}
