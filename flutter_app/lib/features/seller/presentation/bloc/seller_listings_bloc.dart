import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/usecases/usecase.dart';
import '../../domain/entities/create_listing_params.dart';
import '../../domain/entities/seller_listing_detail_entity.dart';
import '../../domain/entities/seller_listing_entity.dart';
import '../../domain/entities/seller_listing_status.dart';
import '../../domain/usecases/create_seller_listing.dart';
import '../../domain/usecases/delete_seller_listing.dart';
import '../../domain/usecases/delete_seller_listing_media.dart';
import '../../domain/usecases/get_seller_listing_detail.dart';
import '../../domain/usecases/get_seller_listings.dart';
import '../../domain/usecases/update_seller_listing.dart';
import '../../domain/usecases/upload_seller_listing_media.dart';

part 'seller_listings_event.dart';
part 'seller_listings_state.dart';

class SellerListingsBloc
    extends Bloc<SellerListingsEvent, SellerListingsState> {
  final GetSellerListings getSellerListings;
  final CreateSellerListing createSellerListing;
  final GetSellerListingDetail getSellerListingDetail;
  final UpdateSellerListing updateSellerListing;
  final DeleteSellerListing deleteSellerListing;
  final UploadSellerListingMedia uploadSellerListingMedia;
  final DeleteSellerListingMedia deleteSellerListingMedia;

  SellerListingsBloc({
    required this.getSellerListings,
    required this.createSellerListing,
    required this.getSellerListingDetail,
    required this.updateSellerListing,
    required this.deleteSellerListing,
    required this.uploadSellerListingMedia,
    required this.deleteSellerListingMedia,
  }) : super(const SellerListingsState.initial()) {
    on<SellerListingsStarted>(_onStarted);
    on<SellerListingsRefreshed>(_onRefreshed);
    on<SellerListingsStatusFilterChanged>(_onFilterChanged);
    on<SellerListingDetailRequested>(_onDetailRequested);
    on<SellerListingCreateRequested>(_onCreateRequested);
    on<SellerListingUpdateRequested>(_onUpdateRequested);
    on<SellerListingDeleteRequested>(_onDeleteRequested);
    on<SellerListingMediaUploadRequested>(_onMediaUpload);
    on<SellerListingMediaDeleteRequested>(_onMediaDelete);
    on<SellerListingsMessageCleared>(_onMessageCleared);
  }

  Future<void> _onStarted(
      SellerListingsStarted event, Emitter<SellerListingsState> emit) async {
    emit(state.copyWith(status: SellerListingsStatus.loading));
    final result = await getSellerListings(const NoParams());
    result.fold(
      (_) => emit(state.copyWith(
        status: SellerListingsStatus.failure,
        message: 'Could not load listings.',
      )),
      (listings) => emit(state.copyWith(
        status: SellerListingsStatus.success,
        listings: listings,
      )),
    );
  }

  Future<void> _onRefreshed(
      SellerListingsRefreshed event, Emitter<SellerListingsState> emit) async {
    final result = await getSellerListings(const NoParams());
    result.fold(
      (_) => emit(state.copyWith(message: 'Could not refresh listings.')),
      (listings) => emit(state.copyWith(
        status: SellerListingsStatus.success,
        listings: listings,
      )),
    );
  }

  void _onFilterChanged(
      SellerListingsStatusFilterChanged event, Emitter<SellerListingsState> emit) {
    emit(state.copyWith(
      selectedStatus: event.status,
      clearSelectedStatus: event.status == null,
    ));
  }

  Future<void> _onDetailRequested(
      SellerListingDetailRequested event, Emitter<SellerListingsState> emit) async {
    emit(state.copyWith(detailStatus: SellerListingDetailStatus.loading));
    final result = await getSellerListingDetail(event.listingId);
    result.fold(
      (_) => emit(state.copyWith(
        detailStatus: SellerListingDetailStatus.failure,
        message: 'Could not load listing details.',
      )),
      (detail) => emit(state.copyWith(
        detailStatus: SellerListingDetailStatus.success,
        selectedDetail: detail,
      )),
    );
  }

  Future<void> _onCreateRequested(
      SellerListingCreateRequested event, Emitter<SellerListingsState> emit) async {
    emit(state.copyWith(mutationStatus: SellerListingMutationStatus.saving));
    final result = await createSellerListing(event.params);
    result.fold(
      (_) => emit(state.copyWith(
        mutationStatus: SellerListingMutationStatus.failure,
        message: 'Failed to create listing.',
      )),
      (detail) async {
        final refreshResult = await getSellerListings(const NoParams());
        refreshResult.fold(
          (_) => emit(state.copyWith(
            mutationStatus: SellerListingMutationStatus.success,
            message: 'Listing created successfully',
          )),
          (listings) => emit(state.copyWith(
            mutationStatus: SellerListingMutationStatus.success,
            listings: listings,
            message: 'Listing created successfully',
          )),
        );
      },
    );
  }

  Future<void> _onUpdateRequested(
      SellerListingUpdateRequested event, Emitter<SellerListingsState> emit) async {
    emit(state.copyWith(mutationStatus: SellerListingMutationStatus.saving));
    final result = await updateSellerListing(event.params);
    result.fold(
      (_) => emit(state.copyWith(
        mutationStatus: SellerListingMutationStatus.failure,
        message: 'Failed to update listing.',
      )),
      (detail) async {
        final refreshResult = await getSellerListings(const NoParams());
        refreshResult.fold(
          (_) => emit(state.copyWith(
            mutationStatus: SellerListingMutationStatus.success,
            selectedDetail: detail,
            message: 'Listing updated successfully',
          )),
          (listings) => emit(state.copyWith(
            mutationStatus: SellerListingMutationStatus.success,
            listings: listings,
            selectedDetail: detail,
            message: 'Listing updated successfully',
          )),
        );
      },
    );
  }

  Future<void> _onDeleteRequested(
      SellerListingDeleteRequested event, Emitter<SellerListingsState> emit) async {
    emit(state.copyWith(
      deletingListingIds: {...state.deletingListingIds, event.listingId},
    ));
    final result = await deleteSellerListing(event.listingId);
    result.fold(
      (_) {
        final updated = {...state.deletingListingIds}..remove(event.listingId);
        emit(state.copyWith(
          deletingListingIds: updated,
          message: 'Failed to delete listing.',
        ));
      },
      (_) async {
        final updated = {...state.deletingListingIds}..remove(event.listingId);
        final refreshResult = await getSellerListings(const NoParams());
        refreshResult.fold(
          (__) => emit(state.copyWith(
            deletingListingIds: updated,
            message: 'Listing deleted',
          )),
          (listings) => emit(state.copyWith(
            deletingListingIds: updated,
            listings: listings,
            message: 'Listing deleted',
          )),
        );
      },
    );
  }

  Future<void> _onMediaUpload(
      SellerListingMediaUploadRequested event, Emitter<SellerListingsState> emit) async {
    final result = await uploadSellerListingMedia(event.params);
    result.fold(
      (_) => emit(state.copyWith(message: 'Failed to upload photo.')),
      (detail) => emit(state.copyWith(
        selectedDetail: detail,
        message: 'Photo uploaded',
      )),
    );
  }

  Future<void> _onMediaDelete(
      SellerListingMediaDeleteRequested event, Emitter<SellerListingsState> emit) async {
    final result = await deleteSellerListingMedia(event.params);
    result.fold(
      (_) => emit(state.copyWith(message: 'Failed to delete photo.')),
      (_) async {
        final refreshResult =
            await getSellerListingDetail(event.params.listingId);
        refreshResult.fold(
          (__) => emit(state.copyWith(message: 'Photo deleted')),
          (detail) => emit(state.copyWith(
            selectedDetail: detail,
            message: 'Photo deleted',
          )),
        );
      },
    );
  }

  void _onMessageCleared(
      SellerListingsMessageCleared event, Emitter<SellerListingsState> emit) {
    emit(state.copyWith(clearMessage: true));
  }
}
