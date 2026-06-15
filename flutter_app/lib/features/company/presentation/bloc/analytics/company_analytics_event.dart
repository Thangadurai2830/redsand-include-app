part of 'company_analytics_bloc.dart';

abstract class CompanyAnalyticsEvent extends Equatable {
  const CompanyAnalyticsEvent();
  @override
  List<Object?> get props => [];
}

class CompanyAnalyticsLoadRequested extends CompanyAnalyticsEvent {
  const CompanyAnalyticsLoadRequested();
}
