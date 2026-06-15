import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entities/add_listing_draft_entity.dart';
import '../../domain/entities/created_listing_entity.dart';
import '../../domain/usecases/create_listing.dart';
import '../../domain/usecases/generate_ai_content.dart';
import '../../domain/usecases/upload_listing_media.dart';

part 'add_listing_event.dart';
part 'add_listing_state.dart';

enum AddListingStatus {
  idle,
  loading,
  uploadingMedia,
  generatingAi,
  success,
  failure
}

class AddListingBloc extends Bloc<AddListingEvent, AddListingState> {
  final CreateListing createListing;
  final UploadListingMedia uploadListingMedia;
  final GenerateAiContent generateAiContent;

  AddListingBloc({
    required this.createListing,
    required this.uploadListingMedia,
    required this.generateAiContent,
  }) : super(const AddListingState.initial()) {
    on<AddListingStepAdvanced>(_onStepAdvanced);
    on<AddListingStepBacked>(_onStepBacked);
    on<AddListingStepJumped>(_onStepJumped);
    on<AddListingBasicUpdated>(_onBasicUpdated);
    on<AddListingPriceUpdated>(_onPriceUpdated);
    on<AddListingAmenityToggled>(_onAmenityToggled);
    on<AddListingCustomAmenityAdded>(_onCustomAmenityAdded);
    on<AddListingCustomAmenityRemoved>(_onCustomAmenityRemoved);
    on<AddListingAiAmenitiesRequested>(_onAiAmenitiesRequested);
    on<AddListingPhotosAdded>(_onPhotosAdded);
    on<AddListingPhotoRemoved>(_onPhotoRemoved);
    on<AddListingVideoAdded>(_onVideoAdded);
    on<AddListingVideoRemoved>(_onVideoRemoved);
    on<AddListingMediaUploadRequested>(_onMediaUploadRequested);
    on<AddListingLocationUpdated>(_onLocationUpdated);
    on<AddListingAiDescriptionRequested>(_onAiDescriptionRequested);
    on<AddListingDescriptionEdited>(_onDescriptionEdited);
    on<AddListingSubmitted>(_onSubmitted);
    on<AddListingReset>(_onReset);
    on<AddListingMessageCleared>(_onMessageCleared);
  }

  void _onStepAdvanced(
      AddListingStepAdvanced event, Emitter<AddListingState> emit) {
    if (state.currentStep < 5) {
      emit(state.copyWith(currentStep: state.currentStep + 1, message: null));
    }
  }

  void _onStepBacked(
      AddListingStepBacked event, Emitter<AddListingState> emit) {
    if (state.currentStep > 0) {
      emit(state.copyWith(currentStep: state.currentStep - 1, message: null));
    }
  }

  void _onStepJumped(
      AddListingStepJumped event, Emitter<AddListingState> emit) {
    if (event.step >= 0 && event.step <= 5) {
      emit(state.copyWith(currentStep: event.step, message: null));
    }
  }

  void _onBasicUpdated(
      AddListingBasicUpdated event, Emitter<AddListingState> emit) {
    final draft = state.draft.copyWith(
      listingFor: event.listingFor,
      propertyType: event.propertyType,
      bhk: event.bhk,
      floor: event.floor,
      totalFloors: event.totalFloors,
      furnishingStatus: event.furnishingStatus,
      tenantPreference: event.tenantPreference,
      title: event.title,
    );
    emit(state.copyWith(draft: draft));
  }

  void _onPriceUpdated(
      AddListingPriceUpdated event, Emitter<AddListingState> emit) {
    final draft = state.draft.copyWith(
      rent: event.rent,
      deposit: event.deposit,
      maintenanceCharges: event.maintenanceCharges,
      availableFrom: event.availableFrom,
    );
    emit(state.copyWith(draft: draft));
  }

  void _onAmenityToggled(
      AddListingAmenityToggled event, Emitter<AddListingState> emit) {
    AddListingDraftEntity draft;
    switch (event.amenityKey) {
      case 'parking':
        draft = state.draft.copyWith(hasParking: event.value);
        break;
      case 'lift':
        draft = state.draft.copyWith(hasLift: event.value);
        break;
      case 'gym':
        draft = state.draft.copyWith(hasGym: event.value);
        break;
      case 'pool':
        draft = state.draft.copyWith(hasPool: event.value);
        break;
      case 'security':
        draft = state.draft.copyWith(hasSecurity: event.value);
        break;
      case 'wifi':
        draft = state.draft.copyWith(hasWifi: event.value);
        break;
      case 'power_backup':
        draft = state.draft.copyWith(hasPowerBackup: event.value);
        break;
      case 'ac':
        draft = state.draft.copyWith(hasAc: event.value);
        break;
      default:
        return;
    }
    emit(state.copyWith(draft: draft));
  }

  void _onCustomAmenityAdded(
      AddListingCustomAmenityAdded event, Emitter<AddListingState> emit) {
    if (event.amenity.trim().isEmpty) return;
    final updated = [...state.draft.customAmenities, event.amenity.trim()];
    emit(state.copyWith(draft: state.draft.copyWith(customAmenities: updated)));
  }

  void _onCustomAmenityRemoved(
      AddListingCustomAmenityRemoved event, Emitter<AddListingState> emit) {
    final updated =
        state.draft.customAmenities.where((a) => a != event.amenity).toList();
    emit(state.copyWith(draft: state.draft.copyWith(customAmenities: updated)));
  }

  Future<void> _onAiAmenitiesRequested(
    AddListingAiAmenitiesRequested event,
    Emitter<AddListingState> emit,
  ) async {
    emit(state.copyWith(status: AddListingStatus.generatingAi));
    final result = await generateAiContent(state.draft);
    result.fold(
      (_) => emit(state.copyWith(
        status: AddListingStatus.idle,
        message: 'Could not generate AI suggestions.',
      )),
      (data) {
        final suggestions = (data['amenities'] as List?)?.cast<String>() ?? [];
        emit(state.copyWith(
          status: AddListingStatus.idle,
          draft: state.draft.copyWith(aiSuggestedAmenities: suggestions),
        ));
      },
    );
  }

  void _onPhotosAdded(
      AddListingPhotosAdded event, Emitter<AddListingState> emit) {
    final updated = [...state.draft.photoPaths, ...event.paths];
    emit(state.copyWith(draft: state.draft.copyWith(photoPaths: updated)));
  }

  void _onPhotoRemoved(
      AddListingPhotoRemoved event, Emitter<AddListingState> emit) {
    final updated =
        state.draft.photoPaths.where((p) => p != event.path).toList();
    emit(state.copyWith(draft: state.draft.copyWith(photoPaths: updated)));
  }

  void _onVideoAdded(
      AddListingVideoAdded event, Emitter<AddListingState> emit) {
    final updated = [...state.draft.videoPaths, event.path];
    emit(state.copyWith(draft: state.draft.copyWith(videoPaths: updated)));
  }

  void _onVideoRemoved(
      AddListingVideoRemoved event, Emitter<AddListingState> emit) {
    final updated =
        state.draft.videoPaths.where((p) => p != event.path).toList();
    emit(state.copyWith(draft: state.draft.copyWith(videoPaths: updated)));
  }

  Future<void> _onMediaUploadRequested(
    AddListingMediaUploadRequested event,
    Emitter<AddListingState> emit,
  ) async {
    if (state.draft.photoPaths.isEmpty && state.draft.videoPaths.isEmpty) {
      return;
    }
    emit(state.copyWith(status: AddListingStatus.uploadingMedia));

    List<String> uploadedPhotos = [...state.draft.uploadedPhotoUrls];
    List<String> uploadedVideos = [...state.draft.uploadedVideoUrls];

    if (state.draft.photoPaths.isNotEmpty) {
      final result = await uploadListingMedia(UploadListingMediaParams(
        listingId: event.listingId,
        filePaths: state.draft.photoPaths,
        isVideo: false,
      ));
      result.fold(
        (_) {},
        (urls) => uploadedPhotos = [...uploadedPhotos, ...urls],
      );
    }

    if (state.draft.videoPaths.isNotEmpty) {
      final result = await uploadListingMedia(UploadListingMediaParams(
        listingId: event.listingId,
        filePaths: state.draft.videoPaths,
        isVideo: true,
      ));
      result.fold(
        (_) {},
        (urls) => uploadedVideos = [...uploadedVideos, ...urls],
      );
    }

    emit(state.copyWith(
      status: AddListingStatus.idle,
      draft: state.draft.copyWith(
        uploadedPhotoUrls: uploadedPhotos,
        uploadedVideoUrls: uploadedVideos,
      ),
    ));
  }

  void _onLocationUpdated(
      AddListingLocationUpdated event, Emitter<AddListingState> emit) {
    final draft = state.draft.copyWith(
      latitude: event.latitude,
      longitude: event.longitude,
      address: event.address,
      locality: event.locality,
      city: event.city,
      state: event.state,
      pincode: event.pincode,
    );
    emit(state.copyWith(draft: draft));
  }

  Future<void> _onAiDescriptionRequested(
    AddListingAiDescriptionRequested event,
    Emitter<AddListingState> emit,
  ) async {
    emit(state.copyWith(status: AddListingStatus.generatingAi));
    final result = await generateAiContent(state.draft);
    result.fold(
      (_) => emit(state.copyWith(
        status: AddListingStatus.idle,
        message: 'Could not generate AI description.',
      )),
      (data) {
        final description = data['description'] as String? ?? '';
        final amenities = (data['amenities'] as List?)?.cast<String>() ??
            state.draft.aiSuggestedAmenities;
        emit(state.copyWith(
          status: AddListingStatus.idle,
          draft: state.draft.copyWith(
            aiDescription: description,
            aiSuggestedAmenities: amenities,
          ),
        ));
      },
    );
  }

  void _onDescriptionEdited(
      AddListingDescriptionEdited event, Emitter<AddListingState> emit) {
    emit(state.copyWith(
        draft: state.draft.copyWith(aiDescription: event.description)));
  }

  Future<void> _onSubmitted(
      AddListingSubmitted event, Emitter<AddListingState> emit) async {
    emit(state.copyWith(status: AddListingStatus.loading, message: null));
    final result = await createListing(state.draft);
    result.fold(
      (failure) => emit(state.copyWith(
        status: AddListingStatus.failure,
        message: 'Submission failed. Please try again.',
      )),
      (listing) => emit(state.copyWith(
        status: AddListingStatus.success,
        createdListing: listing,
        message: _successMessage(listing.moderationStatus),
      )),
    );
  }

  void _onReset(AddListingReset event, Emitter<AddListingState> emit) {
    emit(const AddListingState.initial());
  }

  void _onMessageCleared(
      AddListingMessageCleared event, Emitter<AddListingState> emit) {
    emit(state.copyWith(message: null));
  }

  String _successMessage(ModerationStatus status) {
    switch (status) {
      case ModerationStatus.approved:
        return 'Your listing is live!';
      case ModerationStatus.flagged:
        return 'Your listing has been sent for admin review.';
      case ModerationStatus.pending:
        return 'Your listing is under review.';
    }
  }
}
