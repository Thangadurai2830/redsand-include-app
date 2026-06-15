import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/usecases/usecase.dart';
import '../../domain/entities/create_listing_params.dart';
import '../../domain/entities/seller_lead_entity.dart';
import '../../domain/usecases/get_seller_leads.dart';
import '../../domain/usecases/send_counter_offer.dart';

part 'seller_leads_event.dart';
part 'seller_leads_state.dart';

class SellerLeadsBloc extends Bloc<SellerLeadsEvent, SellerLeadsState> {
  final GetSellerLeads getSellerLeads;
  final SendCounterOffer sendCounterOffer;

  SellerLeadsBloc({
    required this.getSellerLeads,
    required this.sendCounterOffer,
  }) : super(const SellerLeadsState.initial()) {
    on<SellerLeadsStarted>(_onStarted);
    on<SellerLeadsRefreshed>(_onRefreshed);
    on<SellerLeadsCounterOfferRequested>(_onCounterOffer);
    on<SellerLeadsMessageCleared>(_onMessageCleared);
  }

  Future<void> _onStarted(
    SellerLeadsStarted event,
    Emitter<SellerLeadsState> emit,
  ) async {
    emit(state.copyWith(status: SellerLeadsStatus.loading, message: null));
    await _loadLeads(emit);
  }

  Future<void> _onRefreshed(
    SellerLeadsRefreshed event,
    Emitter<SellerLeadsState> emit,
  ) async {
    await _loadLeads(emit);
  }

  Future<void> _onCounterOffer(
    SellerLeadsCounterOfferRequested event,
    Emitter<SellerLeadsState> emit,
  ) async {
    emit(state.copyWith(
      submittingLeadIds: {...state.submittingLeadIds, event.params.leadId},
      message: null,
    ));

    final result = await sendCounterOffer(event.params);
    result.fold(
      (_) => emit(state.copyWith(
        submittingLeadIds: {...state.submittingLeadIds}
          ..remove(event.params.leadId),
        message: 'Failed to send counter offer.',
      )),
      (updatedLead) {
        final updated = state.leads
            .map((l) => l.id == updatedLead.id ? updatedLead : l)
            .toList(growable: false);
        emit(state.copyWith(
          submittingLeadIds: {...state.submittingLeadIds}
            ..remove(event.params.leadId),
          leads: updated,
          message: 'Counter offer sent successfully.',
        ));
      },
    );
  }

  void _onMessageCleared(
    SellerLeadsMessageCleared event,
    Emitter<SellerLeadsState> emit,
  ) {
    emit(state.copyWith(message: null));
  }

  Future<void> _loadLeads(Emitter<SellerLeadsState> emit) async {
    final result = await getSellerLeads(const NoParams());
    result.fold(
      (_) => emit(state.copyWith(
        status: SellerLeadsStatus.failure,
        message: 'Could not load leads.',
      )),
      (leads) => emit(state.copyWith(
        status: SellerLeadsStatus.loaded,
        leads: leads,
      )),
    );
  }
}
