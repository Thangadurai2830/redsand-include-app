import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../../../core/usecases/usecase.dart';
import '../../../domain/entities/company_profile_entity.dart';
import '../../../domain/usecases/create_company_profile.dart';
import '../../../domain/usecases/get_company_profile.dart';
import '../../../domain/usecases/update_company_profile.dart';

part 'company_profile_event.dart';
part 'company_profile_state.dart';

class CompanyProfileBloc
    extends Bloc<CompanyProfileEvent, CompanyProfileState> {
  final GetCompanyProfile getCompanyProfile;
  final CreateCompanyProfile createCompanyProfile;
  final UpdateCompanyProfile updateCompanyProfile;

  CompanyProfileBloc({
    required this.getCompanyProfile,
    required this.createCompanyProfile,
    required this.updateCompanyProfile,
  }) : super(const CompanyProfileState.initial()) {
    on<CompanyProfileLoadRequested>(_onLoad);
    on<CompanyProfileCreateRequested>(_onCreate);
    on<CompanyProfileUpdateRequested>(_onUpdate);
  }

  Future<void> _onLoad(
    CompanyProfileLoadRequested event,
    Emitter<CompanyProfileState> emit,
  ) async {
    emit(state.copyWith(status: CompanyProfileStatus.loading));
    final result = await getCompanyProfile(const NoParams());
    result.fold(
      (_) => emit(state.copyWith(
          status: CompanyProfileStatus.failure,
          errorMessage: 'Failed to load profile')),
      (profile) => emit(state.copyWith(
          status: CompanyProfileStatus.loaded, profile: profile)),
    );
  }

  Future<void> _onCreate(
    CompanyProfileCreateRequested event,
    Emitter<CompanyProfileState> emit,
  ) async {
    emit(state.copyWith(status: CompanyProfileStatus.saving));
    final result = await createCompanyProfile(
      CreateCompanyProfileParams(
          name: event.name, reraId: event.reraId, logo: event.logo),
    );
    result.fold(
      (f) => emit(state.copyWith(
          status: CompanyProfileStatus.failure,
          errorMessage: 'Failed to create profile')),
      (profile) => emit(state.copyWith(
          status: CompanyProfileStatus.loaded,
          profile: profile,
          successMessage: 'Profile created')),
    );
  }

  Future<void> _onUpdate(
    CompanyProfileUpdateRequested event,
    Emitter<CompanyProfileState> emit,
  ) async {
    emit(state.copyWith(status: CompanyProfileStatus.saving));
    final result = await updateCompanyProfile(
      UpdateCompanyProfileParams(
          name: event.name, reraId: event.reraId, logo: event.logo),
    );
    result.fold(
      (f) => emit(state.copyWith(
          status: CompanyProfileStatus.failure,
          errorMessage: 'Failed to update profile')),
      (profile) => emit(state.copyWith(
          status: CompanyProfileStatus.loaded,
          profile: profile,
          successMessage: 'Profile updated')),
    );
  }
}
