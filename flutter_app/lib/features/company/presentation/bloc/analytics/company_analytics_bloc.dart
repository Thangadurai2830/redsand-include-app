import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../../../core/usecases/usecase.dart';
import '../../../domain/entities/company_analytics_entity.dart';
import '../../../domain/usecases/get_company_analytics.dart';

part 'company_analytics_event.dart';
part 'company_analytics_state.dart';

class CompanyAnalyticsBloc
    extends Bloc<CompanyAnalyticsEvent, CompanyAnalyticsState> {
  final GetCompanyAnalytics getCompanyAnalytics;

  CompanyAnalyticsBloc({required this.getCompanyAnalytics})
      : super(const CompanyAnalyticsState.initial()) {
    on<CompanyAnalyticsLoadRequested>(_onLoad);
  }

  Future<void> _onLoad(
    CompanyAnalyticsLoadRequested event,
    Emitter<CompanyAnalyticsState> emit,
  ) async {
    emit(state.copyWith(status: CompanyAnalyticsStatus.loading));
    final result = await getCompanyAnalytics(const NoParams());
    result.fold(
      (_) => emit(state.copyWith(
          status: CompanyAnalyticsStatus.failure,
          errorMessage: 'Failed to load analytics')),
      (analytics) => emit(state.copyWith(
          status: CompanyAnalyticsStatus.loaded, analytics: analytics)),
    );
  }
}
