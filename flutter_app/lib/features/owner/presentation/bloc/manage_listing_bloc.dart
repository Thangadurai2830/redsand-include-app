import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entities/owner_listing_entity.dart';
import '../../domain/entities/owner_listing_status.dart';
import '../../domain/usecases/delete_owner_listing.dart';
import '../../domain/usecases/delete_owner_listing_media.dart';
import '../../domain/usecases/update_owner_listing.dart';
import '../../domain/usecases/update_owner_listing_status.dart';
import '../../domain/usecases/upload_owner_listing_media.dart';

part 'manage_listing_event.dart';
part 'manage_listing_state.dart';

class ManageListingBloc extends Bloc<ManageListingEvent, ManageListingState> {
  final UpdateOwnerListing updateOwnerListing;
  final UpdateOwnerListingStatus updateOwnerListingStatus;
  final DeleteOwnerListing deleteOwnerListing;
  final UploadOwnerListingMedia uploadOwnerListingMedia;
  final DeleteOwnerListingMedia deleteOwnerListingMedia;

  ManageListingBloc({
    required OwnerListingEntity listing,
    required this.updateOwnerListing,
    required this.updateOwnerListingStatus,
    required this.deleteOwnerListing,
    required this.uploadOwnerListingMedia,
    required this.deleteOwnerListingMedia,
  }) : super(ManageListingState.fromListing(listing)) {
    on<ManageListingFieldChanged>(_onFieldChanged);
    on<ManageListingSaved>(_onSaved);
    on<ManageListingStatusChanged>(_onStatusChanged);
    on<ManageListingDeleteRequested>(_onDeleteRequested);
    on<ManageListingMediaUploadRequested>(_onMediaUpload);
    on<ManageListingMediaDeleteRequested>(_onMediaDelete);
    on<ManageListingMessageCleared>(_onMessageCleared);
  }

  void _onFieldChanged(
    ManageListingFieldChanged event,
    Emitter<ManageListingState> emit,
  ) {
    emit(state.copyWith(
      title: event.title ?? state.title,
      locality: event.locality ?? state.locality,
      city: event.city ?? state.city,
      price: event.price ?? state.price,
      bedrooms: event.bedrooms ?? state.bedrooms,
      areaSqft: event.areaSqft ?? state.areaSqft,
      isDirty: true,
    ));
  }

  Future<void> _onSaved(
    ManageListingSaved event,
    Emitter<ManageListingState> emit,
  ) async {
    if (!state.isDirty) return;
    emit(state.copyWith(status: ManageListingStatus.saving, message: null));

    final result = await updateOwnerListing(UpdateOwnerListingParams(
      listingId: state.listingId,
      fields: {
        'title': state.title,
        'locality': state.locality,
        'city': state.city,
        'price': state.price,
        'bhk': state.bedrooms,
        'area': state.areaSqft,
      },
    ));

    result.fold(
      (_) => emit(state.copyWith(
        status: ManageListingStatus.failure,
        message: 'Failed to save changes. Please try again.',
      )),
      (updated) => emit(state.copyWith(
        status: ManageListingStatus.saved,
        listing: updated,
        isDirty: false,
        navigateBack: true,
        message: 'Listing updated successfully.',
      )),
    );
  }

  Future<void> _onStatusChanged(
    ManageListingStatusChanged event,
    Emitter<ManageListingState> emit,
  ) async {
    emit(state.copyWith(status: ManageListingStatus.saving, message: null));

    final result =
        await updateOwnerListingStatus(UpdateOwnerListingStatusParams(
      listingId: state.listingId,
      status: event.status,
    ));

    result.fold(
      (_) => emit(state.copyWith(
        status: ManageListingStatus.failure,
        message: 'Failed to update status.',
      )),
      (updated) => emit(state.copyWith(
        status: ManageListingStatus.saved,
        listing: updated,
        message: 'Status updated to ${event.status.label}.',
      )),
    );
  }

  Future<void> _onDeleteRequested(
    ManageListingDeleteRequested event,
    Emitter<ManageListingState> emit,
  ) async {
    emit(state.copyWith(status: ManageListingStatus.deleting, message: null));

    final result = await deleteOwnerListing(state.listingId);

    result.fold(
      (_) => emit(state.copyWith(
        status: ManageListingStatus.failure,
        message: 'Failed to delete listing. Please try again.',
      )),
      (_) => emit(state.copyWith(
        status: ManageListingStatus.deleted,
        message: 'Listing deleted successfully.',
      )),
    );
  }

  Future<void> _onMediaUpload(
    ManageListingMediaUploadRequested event,
    Emitter<ManageListingState> emit,
  ) async {
    emit(state.copyWith(status: ManageListingStatus.saving, message: null));
    final result = await uploadOwnerListingMedia(UploadOwnerListingMediaParams(
      listingId: state.listingId,
      filePath: event.filePath,
    ));
    result.fold(
      (_) => emit(state.copyWith(
        status: ManageListingStatus.failure,
        message: 'Failed to upload photo. Please try again.',
      )),
      (updated) => emit(state.copyWith(
        status: ManageListingStatus.saved,
        listing: updated,
        message: 'Photo updated successfully.',
      )),
    );
  }

  Future<void> _onMediaDelete(
    ManageListingMediaDeleteRequested event,
    Emitter<ManageListingState> emit,
  ) async {
    final result = await deleteOwnerListingMedia(DeleteOwnerListingMediaParams(
      listingId: state.listingId,
      mediaId: event.mediaId,
    ));
    result.fold(
      (_) => emit(state.copyWith(
        status: ManageListingStatus.failure,
        message: 'Failed to delete photo.',
      )),
      (_) {
        final newMedia =
            state.listing.media.where((m) => m.id != event.mediaId).toList();
        final newImageUrl =
            newMedia.isNotEmpty ? newMedia.first.url : state.listing.imageUrl;
        final updatedListing = OwnerListingEntity(
          id: state.listing.id,
          title: state.listing.title,
          locality: state.listing.locality,
          city: state.listing.city,
          price: state.listing.price,
          imageUrl: newImageUrl,
          bedrooms: state.listing.bedrooms,
          areaSqft: state.listing.areaSqft,
          interestedBuyersCount: state.listing.interestedBuyersCount,
          status: state.listing.status,
          media: newMedia,
          updatedAt: state.listing.updatedAt,
        );
        emit(state.copyWith(
          status: ManageListingStatus.idle,
          listing: updatedListing,
          message: 'Photo deleted.',
        ));
      },
    );
  }

  void _onMessageCleared(
    ManageListingMessageCleared event,
    Emitter<ManageListingState> emit,
  ) {
    emit(state.copyWith(message: null));
  }
}
