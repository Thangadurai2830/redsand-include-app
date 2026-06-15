part of 'seeker_interactions_bloc.dart';

abstract class SeekerInteractionsEvent extends Equatable {
  const SeekerInteractionsEvent();

  @override
  List<Object?> get props => [];
}

class SeekerInteractionsStarted extends SeekerInteractionsEvent {
  const SeekerInteractionsStarted();
}

class SeekerInteractionsRefreshed extends SeekerInteractionsEvent {
  const SeekerInteractionsRefreshed();
}

class SeekerInteractionsTabChanged extends SeekerInteractionsEvent {
  final SeekerInteractionsTab tab;

  const SeekerInteractionsTabChanged(this.tab);

  @override
  List<Object?> get props => [tab];
}

class SeekerInteractionsVisitResponded extends SeekerInteractionsEvent {
  final String visitId;
  final SiteVisitStatus response;

  const SeekerInteractionsVisitResponded({
    required this.visitId,
    required this.response,
  });

  @override
  List<Object?> get props => [visitId, response];
}

class SeekerInteractionsMessageCleared extends SeekerInteractionsEvent {
  const SeekerInteractionsMessageCleared();
}
