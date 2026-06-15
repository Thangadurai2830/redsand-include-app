part of 'company_profile_bloc.dart';

enum CompanyProfileStatus { initial, loading, loaded, saving, failure }

const _pUnset = Object();

class CompanyProfileState extends Equatable {
  final CompanyProfileStatus status;
  final CompanyProfileEntity? profile;
  final String? errorMessage;
  final String? successMessage;

  const CompanyProfileState({
    required this.status,
    required this.profile,
    required this.errorMessage,
    required this.successMessage,
  });

  const CompanyProfileState.initial()
      : status = CompanyProfileStatus.initial,
        profile = null,
        errorMessage = null,
        successMessage = null;

  bool get isLoading =>
      status == CompanyProfileStatus.loading ||
      status == CompanyProfileStatus.saving;

  bool get hasProfile => profile != null;

  CompanyProfileState copyWith({
    CompanyProfileStatus? status,
    Object? profile = _pUnset,
    Object? errorMessage = _pUnset,
    Object? successMessage = _pUnset,
  }) =>
      CompanyProfileState(
        status: status ?? this.status,
        profile: profile == _pUnset ? this.profile : profile as CompanyProfileEntity?,
        errorMessage: errorMessage == _pUnset ? this.errorMessage : errorMessage as String?,
        successMessage: successMessage == _pUnset ? this.successMessage : successMessage as String?,
      );

  @override
  List<Object?> get props => [status, profile, errorMessage, successMessage];
}
