part of 'seller_leads_bloc.dart';

enum SellerLeadsStatus { initial, loading, loaded, failure }

const _leadsUnset = Object();

class SellerLeadsState extends Equatable {
  final SellerLeadsStatus status;
  final List<SellerLeadEntity> leads;
  final Set<String> submittingLeadIds;
  final String? message;

  const SellerLeadsState({
    required this.status,
    required this.leads,
    required this.submittingLeadIds,
    required this.message,
  });

  const SellerLeadsState.initial()
      : status = SellerLeadsStatus.initial,
        leads = const [],
        submittingLeadIds = const {},
        message = null;

  bool get isLoading => status == SellerLeadsStatus.loading;

  SellerLeadsState copyWith({
    SellerLeadsStatus? status,
    List<SellerLeadEntity>? leads,
    Set<String>? submittingLeadIds,
    Object? message = _leadsUnset,
  }) {
    return SellerLeadsState(
      status: status ?? this.status,
      leads: leads ?? this.leads,
      submittingLeadIds: submittingLeadIds ?? this.submittingLeadIds,
      message: message == _leadsUnset ? this.message : message as String?,
    );
  }

  @override
  List<Object?> get props => [status, leads, submittingLeadIds, message];
}
