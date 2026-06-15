import 'package:equatable/equatable.dart';

abstract class ConversationsEvent extends Equatable {
  const ConversationsEvent();

  @override
  List<Object?> get props => [];
}

class ConversationsLoadRequested extends ConversationsEvent {
  const ConversationsLoadRequested();
}

class ConversationsRefreshRequested extends ConversationsEvent {
  const ConversationsRefreshRequested();
}

class ConversationsSocketMessageReceived extends ConversationsEvent {
  final Map<String, dynamic> data;

  const ConversationsSocketMessageReceived({required this.data});

  @override
  List<Object?> get props => [data];
}
