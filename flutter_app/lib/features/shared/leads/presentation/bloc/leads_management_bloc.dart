import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/usecases/assign_lead.dart';
import '../../domain/usecases/create_lead.dart';
import '../../domain/usecases/update_lead_status.dart';
import 'leads_management_event.dart';
import 'leads_management_state.dart';

class LeadsManagementBloc
    extends Bloc<LeadsManagementEvent, LeadsManagementState> {
  final CreateLead createLead;
  final AssignLead assignLead;
  final UpdateLeadStatus updateLeadStatus;

  LeadsManagementBloc({
    required this.createLead,
    required this.assignLead,
    required this.updateLeadStatus,
  }) : super(const LeadsManagementState.initial()) {
    on<LeadCreateRequested>(_onCreate);
    on<LeadAssignRequested>(_onAssign);
    on<LeadStatusUpdateRequested>(_onStatusUpdate);
    on<LeadsManagementMessageCleared>(_onClear);
  }

  Future<void> _onCreate(
    LeadCreateRequested event,
    Emitter<LeadsManagementState> emit,
  ) async {
    emit(state.copyWith(
        status: LeadsManagementStatus.loading, clearMessage: true));
    final result = await createLead(event.listingId, message: event.message);
    result.fold(
      (failure) => emit(state.copyWith(
        status: LeadsManagementStatus.failure,
        message: _msg(failure),
      )),
      (lead) => emit(state.copyWith(
        status: LeadsManagementStatus.success,
        updatedLead: lead,
        message: 'Interest expressed! Owner will be notified.',
      )),
    );
  }

  Future<void> _onAssign(
    LeadAssignRequested event,
    Emitter<LeadsManagementState> emit,
  ) async {
    emit(state.copyWith(
        status: LeadsManagementStatus.loading, clearMessage: true));
    final result = await assignLead(event.leadId, event.agentId);
    result.fold(
      (failure) => emit(state.copyWith(
        status: LeadsManagementStatus.failure,
        message: _msg(failure),
      )),
      (lead) => emit(state.copyWith(
        status: LeadsManagementStatus.success,
        updatedLead: lead,
        message: 'Lead assigned to ${lead.assigneeName ?? 'agent'} successfully',
      )),
    );
  }

  Future<void> _onStatusUpdate(
    LeadStatusUpdateRequested event,
    Emitter<LeadsManagementState> emit,
  ) async {
    emit(state.copyWith(
        status: LeadsManagementStatus.loading, clearMessage: true));
    final result =
        await updateLeadStatus(event.leadId, event.status, score: event.score);
    result.fold(
      (failure) => emit(state.copyWith(
        status: LeadsManagementStatus.failure,
        message: _msg(failure),
      )),
      (lead) => emit(state.copyWith(
        status: LeadsManagementStatus.success,
        updatedLead: lead,
        message: 'Lead status updated to ${lead.status}',
      )),
    );
  }

  void _onClear(
      LeadsManagementMessageCleared event, Emitter<LeadsManagementState> emit) {
    emit(state.copyWith(clearMessage: true));
  }

  String _msg(Failure failure) {
    if (failure is NetworkFailure) return 'Network error. Please try again.';
    return 'Something went wrong. Please try again.';
  }
}
