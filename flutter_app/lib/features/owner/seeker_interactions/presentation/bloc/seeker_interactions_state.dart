part of 'seeker_interactions_bloc.dart';

enum SeekerInteractionsStatus { initial, loading, loaded, failure }

enum SeekerInteractionsTab { interests, siteVisits }

const _unset = Object();

class SeekerInteractionsState extends Equatable {
  final SeekerInteractionsStatus status;
  final List<OwnerBuyerInterestEntity> interests;
  final List<OwnerSiteVisitEntity> siteVisits;
  final SeekerInteractionsTab activeTab;
  final Set<String> respondingVisitIds;
  final String? message;

  const SeekerInteractionsState({
    required this.status,
    required this.interests,
    required this.siteVisits,
    required this.activeTab,
    required this.respondingVisitIds,
    this.message,
  });

  const SeekerInteractionsState.initial()
      : status = SeekerInteractionsStatus.initial,
        interests = const [],
        siteVisits = const [],
        activeTab = SeekerInteractionsTab.interests,
        respondingVisitIds = const {},
        message = null;

  bool get isLoading => status == SeekerInteractionsStatus.loading;
  bool get hasData => interests.isNotEmpty || siteVisits.isNotEmpty;

  List<OwnerSiteVisitEntity> get pendingVisits =>
      siteVisits.where((v) => v.status == SiteVisitStatus.pending).toList();

  SeekerInteractionsState copyWith({
    SeekerInteractionsStatus? status,
    List<OwnerBuyerInterestEntity>? interests,
    List<OwnerSiteVisitEntity>? siteVisits,
    SeekerInteractionsTab? activeTab,
    Set<String>? respondingVisitIds,
    Object? message = _unset,
  }) {
    return SeekerInteractionsState(
      status: status ?? this.status,
      interests: interests ?? this.interests,
      siteVisits: siteVisits ?? this.siteVisits,
      activeTab: activeTab ?? this.activeTab,
      respondingVisitIds: respondingVisitIds ?? this.respondingVisitIds,
      message: message == _unset ? this.message : message as String?,
    );
  }

  @override
  List<Object?> get props => [
        status,
        interests,
        siteVisits,
        activeTab,
        respondingVisitIds,
        message,
      ];
}
