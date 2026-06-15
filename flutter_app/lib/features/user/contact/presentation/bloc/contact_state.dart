import 'package:equatable/equatable.dart';

import '../../domain/entities/contact_history_entity.dart';
import '../../domain/entities/revealed_contact_entity.dart';

enum ContactStatus { initial, loading, loaded, failure }

class ContactState extends Equatable {
  final ContactStatus status;
  final RevealedContactEntity? revealedContact;
  final List<ContactHistoryEntity> history;
  final bool isSending;
  final String? message;

  const ContactState({
    required this.status,
    this.revealedContact,
    this.history = const [],
    this.isSending = false,
    this.message,
  });

  const ContactState.initial()
      : status = ContactStatus.initial,
        revealedContact = null,
        history = const [],
        isSending = false,
        message = null;

  ContactState copyWith({
    ContactStatus? status,
    RevealedContactEntity? revealedContact,
    List<ContactHistoryEntity>? history,
    bool? isSending,
    String? message,
    bool clearMessage = false,
  }) {
    return ContactState(
      status: status ?? this.status,
      revealedContact: revealedContact ?? this.revealedContact,
      history: history ?? this.history,
      isSending: isSending ?? this.isSending,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props =>
      [status, revealedContact, history, isSending, message];
}
