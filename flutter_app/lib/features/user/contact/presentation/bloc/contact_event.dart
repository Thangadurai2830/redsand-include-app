import 'package:equatable/equatable.dart';

sealed class ContactEvent extends Equatable {
  const ContactEvent();

  @override
  List<Object?> get props => [];
}

class ContactRevealRequested extends ContactEvent {
  final String listingId;

  const ContactRevealRequested(this.listingId);

  @override
  List<Object?> get props => [listingId];
}

class ContactEnquirySent extends ContactEvent {
  final String listingId;
  final String? message;

  const ContactEnquirySent(this.listingId, {this.message});

  @override
  List<Object?> get props => [listingId, message];
}

class ContactHistoryRequested extends ContactEvent {
  final int page;
  final String? type;

  const ContactHistoryRequested({this.page = 1, this.type});

  @override
  List<Object?> get props => [page, type];
}

class ContactMessageCleared extends ContactEvent {
  const ContactMessageCleared();
}
