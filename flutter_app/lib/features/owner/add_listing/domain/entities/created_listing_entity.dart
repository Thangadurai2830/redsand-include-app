import 'package:equatable/equatable.dart';

enum ModerationStatus { approved, pending, flagged }

class CreatedListingEntity extends Equatable {
  final String id;
  final String title;
  final ModerationStatus moderationStatus;
  final String? moderationNote;

  const CreatedListingEntity({
    required this.id,
    required this.title,
    required this.moderationStatus,
    this.moderationNote,
  });

  @override
  List<Object?> get props => [id, title, moderationStatus, moderationNote];
}
