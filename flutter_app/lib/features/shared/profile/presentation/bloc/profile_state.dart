import 'package:equatable/equatable.dart';

import '../../domain/entities/site_visit_record.dart';
import '../../domain/entities/user_profile.dart';

enum ProfileStatus { initial, loading, loaded, failure }

class ProfileState extends Equatable {
  final ProfileStatus status;
  final UserProfile? profile;
  final List<SiteVisitRecord> visits;
  final bool isSavingProfile;
  final bool isLoadingVisits;
  final bool isDeletingAccount;
  final String? message;

  const ProfileState({
    required this.status,
    required this.profile,
    required this.visits,
    required this.isSavingProfile,
    required this.isLoadingVisits,
    required this.isDeletingAccount,
    required this.message,
  });

  const ProfileState.initial()
      : status = ProfileStatus.initial,
        profile = null,
        visits = const [],
        isSavingProfile = false,
        isLoadingVisits = false,
        isDeletingAccount = false,
        message = null;

  ProfileState copyWith({
    ProfileStatus? status,
    UserProfile? profile,
    List<SiteVisitRecord>? visits,
    bool? isSavingProfile,
    bool? isLoadingVisits,
    bool? isDeletingAccount,
    String? message,
    bool clearMessage = false,
  }) {
    return ProfileState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      visits: visits ?? this.visits,
      isSavingProfile: isSavingProfile ?? this.isSavingProfile,
      isLoadingVisits: isLoadingVisits ?? this.isLoadingVisits,
      isDeletingAccount: isDeletingAccount ?? this.isDeletingAccount,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [
        status,
        profile,
        visits,
        isSavingProfile,
        isLoadingVisits,
        isDeletingAccount,
        message,
      ];
}
