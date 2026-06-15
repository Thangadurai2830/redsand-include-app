import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/usecases/get_contact_history.dart';
import '../../domain/usecases/reveal_contact.dart';
import '../../domain/usecases/send_enquiry.dart';
import 'contact_event.dart';
import 'contact_state.dart';

class ContactBloc extends Bloc<ContactEvent, ContactState> {
  final RevealContact revealContact;
  final SendEnquiry sendEnquiry;
  final GetContactHistory getContactHistory;

  ContactBloc({
    required this.revealContact,
    required this.sendEnquiry,
    required this.getContactHistory,
  }) : super(const ContactState.initial()) {
    on<ContactRevealRequested>(_onReveal);
    on<ContactEnquirySent>(_onEnquiry);
    on<ContactHistoryRequested>(_onHistory);
    on<ContactMessageCleared>(_onClear);
  }

  Future<void> _onReveal(
    ContactRevealRequested event,
    Emitter<ContactState> emit,
  ) async {
    emit(state.copyWith(status: ContactStatus.loading, clearMessage: true));
    final result = await revealContact(event.listingId);
    result.fold(
      (failure) => emit(state.copyWith(
        status: ContactStatus.failure,
        message: _msg(failure),
      )),
      (contact) => emit(state.copyWith(
        status: ContactStatus.loaded,
        revealedContact: contact,
        message: 'Owner contact revealed',
      )),
    );
  }

  Future<void> _onEnquiry(
    ContactEnquirySent event,
    Emitter<ContactState> emit,
  ) async {
    emit(state.copyWith(isSending: true, clearMessage: true));
    final result =
        await sendEnquiry(event.listingId, message: event.message);
    result.fold(
      (failure) => emit(state.copyWith(
        isSending: false,
        status: ContactStatus.failure,
        message: _msg(failure),
      )),
      (msg) => emit(state.copyWith(
        isSending: false,
        status: ContactStatus.loaded,
        message: msg,
      )),
    );
  }

  Future<void> _onHistory(
    ContactHistoryRequested event,
    Emitter<ContactState> emit,
  ) async {
    emit(state.copyWith(status: ContactStatus.loading, clearMessage: true));
    final result = await getContactHistory(page: event.page, type: event.type);
    result.fold(
      (failure) => emit(state.copyWith(
        status: ContactStatus.failure,
        message: _msg(failure),
      )),
      (history) => emit(state.copyWith(
        status: ContactStatus.loaded,
        history: history,
      )),
    );
  }

  void _onClear(ContactMessageCleared event, Emitter<ContactState> emit) {
    emit(state.copyWith(clearMessage: true));
  }

  String _msg(Failure failure) {
    if (failure is NetworkFailure) return 'Network error. Please try again.';
    return 'Something went wrong. Please try again.';
  }
}
