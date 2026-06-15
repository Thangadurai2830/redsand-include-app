import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/error/failures.dart';
import '../../../home/domain/entities/listing_entity.dart';
import '../../domain/entities/property_details_entity.dart';
import '../../domain/entities/property_review_entity.dart';
import '../../domain/usecases/get_property_details.dart';
import '../../domain/usecases/reveal_contact.dart';
import '../../domain/usecases/save_listing.dart';
import 'property_details_event.dart';
import 'property_details_state.dart';

class PropertyDetailsBloc
    extends Bloc<PropertyDetailsEvent, PropertyDetailsState> {
  final GetPropertyDetails getPropertyDetails;
  final SaveListing saveListing;
  final RevealPropertyContact revealPropertyContact;

  PropertyDetailsBloc({
    required this.getPropertyDetails,
    required this.saveListing,
    required this.revealPropertyContact,
  }) : super(const PropertyDetailsState.initial()) {
    on<PropertyDetailsLoaded>(_onLoaded);
    on<PropertyDetailsSaveRequested>(_onSaveRequested);
    on<PropertyDetailsContactRevealRequested>(_onRevealRequested);
    on<PropertyDetailsViewCountSocket>(_onViewCountSocket);
    on<PropertyDetailsListingUpdatedSocket>(_onListingUpdatedSocket);
    on<PropertyDetailsReviewNewSocket>(_onReviewNewSocket);
  }

  Future<void> _onLoaded(
    PropertyDetailsLoaded event,
    Emitter<PropertyDetailsState> emit,
  ) async {
    emit(state.copyWith(status: PropertyDetailsStatus.loading, message: null));
    final result = await getPropertyDetails(GetPropertyDetailsParams(listing: event.listing));
    result.fold(
      (failure) => emit(state.copyWith(
        status: PropertyDetailsStatus.failure,
        message: _messageForFailure(failure),
      )),
      (details) => emit(state.copyWith(
        status: PropertyDetailsStatus.loaded,
        details: details,
        message: null,
      )),
    );
  }

  Future<void> _onSaveRequested(
    PropertyDetailsSaveRequested event,
    Emitter<PropertyDetailsState> emit,
  ) async {
    final details = state.details;
    if (details == null || state.isSaved) return;
    emit(state.copyWith(status: PropertyDetailsStatus.saving, message: null));
    final result = await saveListing(SaveListingParams(listingId: details.listing.id));
    result.fold(
      (failure) => emit(state.copyWith(
        status: PropertyDetailsStatus.loaded,
        message: _messageForFailure(failure),
      )),
      (_) => emit(state.copyWith(
        status: PropertyDetailsStatus.loaded,
        isSaved: true,
        message: 'Listing saved to your account',
      )),
    );
  }

  Future<void> _onRevealRequested(
    PropertyDetailsContactRevealRequested event,
    Emitter<PropertyDetailsState> emit,
  ) async {
    final details = state.details;
    if (details == null || state.contactUnlocked) return;
    emit(
        state.copyWith(status: PropertyDetailsStatus.revealing, message: null));
    final result = await revealPropertyContact(RevealPropertyContactParams(listingId: details.listing.id));
    result.fold(
      (failure) => emit(state.copyWith(
        status: PropertyDetailsStatus.loaded,
        message: _messageForFailure(failure),
      )),
      (_) => emit(state.copyWith(
        status: PropertyDetailsStatus.loaded,
        contactUnlocked: true,
        message: 'Contact details unlocked',
      )),
    );
  }

  String _messageForFailure(Failure failure) {
    if (failure is CacheFailure) return 'Unable to load saved property data';
    return 'Something went wrong. Please try again.';
  }

  // ── WebSocket handlers ──────────────────────────────────────────────────────

  void _onViewCountSocket(
    PropertyDetailsViewCountSocket event,
    Emitter<PropertyDetailsState> emit,
  ) {
    emit(state.copyWith(liveViewCount: event.viewCount));
  }

  void _onListingUpdatedSocket(
    PropertyDetailsListingUpdatedSocket event,
    Emitter<PropertyDetailsState> emit,
  ) {
    final details = state.details;
    if (details == null) return;

    final d = event.data;
    final old = details.listing;

    // Only patch if this event is for the currently open listing.
    if (d['id'] != null && d['id'] != old.id) return;

    final updatedListing = ListingEntity(
      id: old.id,
      title: d['title'] as String? ?? old.title,
      locality: d['locality'] as String? ?? old.locality,
      city: d['city'] as String? ?? old.city,
      price: (d['price'] as num?)?.toDouble() ?? old.price,
      type: d['type'] as String? ?? old.type,
      listingFor: d['listingFor'] as String? ?? old.listingFor,
      imageUrl: d['imageUrl'] as String? ?? old.imageUrl,
      isPremium: d['isPremium'] as bool? ?? old.isPremium,
      isBoosted: d['isBoosted'] as bool? ?? old.isBoosted,
      bedrooms: d['bedrooms'] as int? ?? old.bedrooms,
      areaSqft: (d['areaSqft'] as num?)?.toDouble() ?? old.areaSqft,
      latitude: (d['latitude'] as num?)?.toDouble() ?? old.latitude,
      longitude: (d['longitude'] as num?)?.toDouble() ?? old.longitude,
      amenities: (d['amenities'] as List?)?.cast<String>() ?? old.amenities,
    );

    final updatedDetails = PropertyDetailsEntity(
      listing: updatedListing,
      owner: details.owner,
      galleryImages: details.galleryImages,
      floorPlanSections: details.floorPlanSections,
      nearbyPlaces: details.nearbyPlaces,
      reviews: details.reviews,
      similarListings: details.similarListings,
      priceHistory: details.priceHistory,
    );

    emit(state.copyWith(
      status: PropertyDetailsStatus.loaded,
      details: updatedDetails,
    ));
  }

  void _onReviewNewSocket(
    PropertyDetailsReviewNewSocket event,
    Emitter<PropertyDetailsState> emit,
  ) {
    final details = state.details;
    if (details == null) return;

    final d = event.data;
    PropertyReviewEntity? review;
    try {
      review = PropertyReviewEntity(
        reviewerName: d['reviewerName'] as String? ?? 'Anonymous',
        rating: (d['rating'] as num?)?.toDouble() ?? 0.0,
        dateLabel: d['dateLabel'] as String? ?? 'Just now',
        comment: d['comment'] as String? ?? '',
      );
    } catch (_) {
      return;
    }

    // Prepend new review so it appears at top.
    final updatedDetails = PropertyDetailsEntity(
      listing: details.listing,
      owner: details.owner,
      galleryImages: details.galleryImages,
      floorPlanSections: details.floorPlanSections,
      nearbyPlaces: details.nearbyPlaces,
      reviews: [review, ...details.reviews],
      similarListings: details.similarListings,
      priceHistory: details.priceHistory,
    );

    emit(state.copyWith(
      status: PropertyDetailsStatus.loaded,
      details: updatedDetails,
    ));
  }
}
