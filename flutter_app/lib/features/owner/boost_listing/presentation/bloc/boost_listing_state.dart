part of 'boost_listing_bloc.dart';

enum BoostListingStatus { initial, loading, success, failure }

const _unset = Object();

class BoostListingState extends Equatable {
  final BoostListingStatus status;
  final String listingId;
  final BoostPlan? selectedPlan;
  final BoostResultEntity? result;
  final String? message;

  const BoostListingState({
    required this.status,
    required this.listingId,
    this.selectedPlan,
    this.result,
    this.message,
  });

  const BoostListingState.initial()
      : status = BoostListingStatus.initial,
        listingId = '',
        selectedPlan = null,
        result = null,
        message = null;

  bool get isLoading => status == BoostListingStatus.loading;
  bool get isSuccess => status == BoostListingStatus.success;

  BoostListingState copyWith({
    BoostListingStatus? status,
    String? listingId,
    Object? selectedPlan = _unset,
    Object? result = _unset,
    Object? message = _unset,
  }) {
    return BoostListingState(
      status: status ?? this.status,
      listingId: listingId ?? this.listingId,
      selectedPlan: selectedPlan == _unset
          ? this.selectedPlan
          : selectedPlan as BoostPlan?,
      result: result == _unset ? this.result : result as BoostResultEntity?,
      message: message == _unset ? this.message : message as String?,
    );
  }

  @override
  List<Object?> get props => [status, listingId, selectedPlan, result, message];
}
