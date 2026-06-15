part of 'company_analytics_bloc.dart';

enum CompanyAnalyticsStatus { initial, loading, loaded, failure }

const _anUnset = Object();

class CompanyAnalyticsState extends Equatable {
  final CompanyAnalyticsStatus status;
  final CompanyAnalyticsEntity? analytics;
  final String? errorMessage;

  const CompanyAnalyticsState({
    required this.status,
    required this.analytics,
    required this.errorMessage,
  });

  const CompanyAnalyticsState.initial()
      : status = CompanyAnalyticsStatus.initial,
        analytics = null,
        errorMessage = null;

  bool get isLoading => status == CompanyAnalyticsStatus.loading;
  bool get hasData => analytics != null;

  CompanyAnalyticsState copyWith({
    CompanyAnalyticsStatus? status,
    Object? analytics = _anUnset,
    Object? errorMessage = _anUnset,
  }) =>
      CompanyAnalyticsState(
        status: status ?? this.status,
        analytics: analytics == _anUnset
            ? this.analytics
            : analytics as CompanyAnalyticsEntity?,
        errorMessage: errorMessage == _anUnset
            ? this.errorMessage
            : errorMessage as String?,
      );

  @override
  List<Object?> get props => [status, analytics, errorMessage];
}
