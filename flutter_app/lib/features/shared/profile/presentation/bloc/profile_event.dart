import 'package:equatable/equatable.dart';

import '../../domain/entities/profile_update_request.dart';

sealed class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

class ProfileLoadRequested extends ProfileEvent {
  const ProfileLoadRequested();
}

class ProfileRefreshRequested extends ProfileEvent {
  const ProfileRefreshRequested();
}

class ProfileUpdateRequested extends ProfileEvent {
  final ProfileUpdateRequest request;

  const ProfileUpdateRequested(this.request);

  @override
  List<Object?> get props => [request];
}

class VisitHistoryRefreshRequested extends ProfileEvent {
  const VisitHistoryRefreshRequested();
}

class ProfileMessageCleared extends ProfileEvent {
  const ProfileMessageCleared();
}

class CancelSiteVisitRequested extends ProfileEvent {
  final String visitId;

  const CancelSiteVisitRequested(this.visitId);

  @override
  List<Object?> get props => [visitId];
}

class UpdateSiteVisitStatusRequested extends ProfileEvent {
  final String visitId;
  final String status;

  const UpdateSiteVisitStatusRequested({
    required this.visitId,
    required this.status,
  });

  @override
  List<Object?> get props => [visitId, status];
}

class DeleteAccountRequested extends ProfileEvent {
  const DeleteAccountRequested();
}

// ── WebSocket events ──────────────────────────────────────────────────────────

/// Profile was updated remotely (another device / admin action).
class ProfileUpdatedSocket extends ProfileEvent {
  final Map<String, dynamic> data;
  const ProfileUpdatedSocket(this.data);

  @override
  List<Object?> get props => [data];
}

/// A site visit was created, updated, or cancelled remotely.
class ProfileSiteVisitUpdatedSocket extends ProfileEvent {
  final Map<String, dynamic> data;
  const ProfileSiteVisitUpdatedSocket(this.data);

  @override
  List<Object?> get props => [data];
}
