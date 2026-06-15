part of 'company_campaigns_bloc.dart';

enum CompanyCampaignsStatus { initial, loading, loaded, saving, failure }

const _campUnset = Object();

class CompanyCampaignsState extends Equatable {
  final CompanyCampaignsStatus status;
  final List<CompanyCampaignEntity> campaigns;
  final CompanyCampaignEntity? selected;
  final String? errorMessage;
  final String? successMessage;

  const CompanyCampaignsState({
    required this.status,
    required this.campaigns,
    this.selected,
    this.errorMessage,
    this.successMessage,
  });

  const CompanyCampaignsState.initial()
      : status = CompanyCampaignsStatus.initial,
        campaigns = const [],
        selected = null,
        errorMessage = null,
        successMessage = null;

  bool get isLoading =>
      status == CompanyCampaignsStatus.loading || status == CompanyCampaignsStatus.saving;

  CompanyCampaignsState copyWith({
    CompanyCampaignsStatus? status,
    List<CompanyCampaignEntity>? campaigns,
    Object? selected = _campUnset,
    Object? errorMessage = _campUnset,
    Object? successMessage = _campUnset,
  }) =>
      CompanyCampaignsState(
        status: status ?? this.status,
        campaigns: campaigns ?? this.campaigns,
        selected: selected == _campUnset ? this.selected : selected as CompanyCampaignEntity?,
        errorMessage: errorMessage == _campUnset ? this.errorMessage : errorMessage as String?,
        successMessage: successMessage == _campUnset ? this.successMessage : successMessage as String?,
      );

  @override
  List<Object?> get props => [status, campaigns, selected, errorMessage, successMessage];
}
