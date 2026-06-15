import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../../../core/usecases/usecase.dart';
import '../../../domain/entities/company_campaign_entity.dart';
import '../../../domain/usecases/create_company_campaign.dart';
import '../../../domain/usecases/get_company_campaign.dart';
import '../../../domain/usecases/get_company_campaigns.dart';
import '../../../domain/usecases/update_company_campaign.dart';

part 'company_campaigns_event.dart';
part 'company_campaigns_state.dart';

class CompanyCampaignsBloc extends Bloc<CompanyCampaignsEvent, CompanyCampaignsState> {
  final GetCompanyCampaigns getCompanyCampaigns;
  final GetCompanyCampaign getCompanyCampaign;
  final CreateCompanyCampaign createCompanyCampaign;
  final UpdateCompanyCampaign updateCompanyCampaign;

  CompanyCampaignsBloc({
    required this.getCompanyCampaigns,
    required this.getCompanyCampaign,
    required this.createCompanyCampaign,
    required this.updateCompanyCampaign,
  }) : super(const CompanyCampaignsState.initial()) {
    on<CompanyCampaignsLoadRequested>(_onLoad);
    on<CompanyCampaignDetailRequested>(_onDetail);
    on<CompanyCampaignCreateRequested>(_onCreate);
    on<CompanyCampaignUpdateRequested>(_onUpdate);
  }

  Future<void> _onLoad(CompanyCampaignsLoadRequested event, Emitter<CompanyCampaignsState> emit) async {
    emit(state.copyWith(status: CompanyCampaignsStatus.loading));
    final result = await getCompanyCampaigns(const NoParams());
    result.fold(
      (_) => emit(state.copyWith(status: CompanyCampaignsStatus.failure, errorMessage: 'Failed to load campaigns')),
      (campaigns) => emit(state.copyWith(status: CompanyCampaignsStatus.loaded, campaigns: campaigns)),
    );
  }

  Future<void> _onDetail(CompanyCampaignDetailRequested event, Emitter<CompanyCampaignsState> emit) async {
    emit(state.copyWith(status: CompanyCampaignsStatus.loading));
    final result = await getCompanyCampaign(GetCompanyCampaignParams(event.id));
    result.fold(
      (_) => emit(state.copyWith(status: CompanyCampaignsStatus.failure, errorMessage: 'Failed to load campaign')),
      (campaign) => emit(state.copyWith(status: CompanyCampaignsStatus.loaded, selected: campaign)),
    );
  }

  Future<void> _onCreate(CompanyCampaignCreateRequested event, Emitter<CompanyCampaignsState> emit) async {
    emit(state.copyWith(status: CompanyCampaignsStatus.saving));
    final result = await createCompanyCampaign(CreateCompanyCampaignParams(
      name: event.name,
      type: event.type,
      targetAudience: event.targetAudience,
      budget: event.budget,
      startDate: event.startDate,
      endDate: event.endDate,
    ));
    result.fold(
      (_) => emit(state.copyWith(status: CompanyCampaignsStatus.failure, errorMessage: 'Failed to create campaign')),
      (campaign) => emit(state.copyWith(
        status: CompanyCampaignsStatus.loaded,
        campaigns: [...state.campaigns, campaign],
        successMessage: 'Campaign "${campaign.name}" created',
      )),
    );
  }

  Future<void> _onUpdate(CompanyCampaignUpdateRequested event, Emitter<CompanyCampaignsState> emit) async {
    emit(state.copyWith(status: CompanyCampaignsStatus.saving));
    final result = await updateCompanyCampaign(UpdateCompanyCampaignParams(
      id: event.id,
      name: event.name,
      status: event.status,
      type: event.type,
      targetAudience: event.targetAudience,
      budget: event.budget,
      startDate: event.startDate,
      endDate: event.endDate,
    ));
    result.fold(
      (_) => emit(state.copyWith(status: CompanyCampaignsStatus.failure, errorMessage: 'Failed to update campaign')),
      (updated) => emit(state.copyWith(
        status: CompanyCampaignsStatus.loaded,
        campaigns: state.campaigns.map((c) => c.id == updated.id ? updated : c).toList(),
        selected: updated,
        successMessage: 'Campaign updated',
      )),
    );
  }
}
