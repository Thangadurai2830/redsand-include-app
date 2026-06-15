part of 'add_listing_bloc.dart';

class AddListingState extends Equatable {
  final int currentStep;
  final AddListingDraftEntity draft;
  final AddListingStatus status;
  final CreatedListingEntity? createdListing;
  final String? message;

  const AddListingState({
    required this.currentStep,
    required this.draft,
    required this.status,
    this.createdListing,
    this.message,
  });

  const AddListingState.initial()
      : currentStep = 0,
        draft = const AddListingDraftEntity(),
        status = AddListingStatus.idle,
        createdListing = null,
        message = null;

  bool get isLoading =>
      status == AddListingStatus.loading ||
      status == AddListingStatus.uploadingMedia ||
      status == AddListingStatus.generatingAi;

  bool get isSuccess => status == AddListingStatus.success;

  AddListingState copyWith({
    int? currentStep,
    AddListingDraftEntity? draft,
    AddListingStatus? status,
    CreatedListingEntity? createdListing,
    String? message,
  }) {
    return AddListingState(
      currentStep: currentStep ?? this.currentStep,
      draft: draft ?? this.draft,
      status: status ?? this.status,
      createdListing: createdListing ?? this.createdListing,
      message: message,
    );
  }

  @override
  List<Object?> get props =>
      [currentStep, draft, status, createdListing, message];
}
