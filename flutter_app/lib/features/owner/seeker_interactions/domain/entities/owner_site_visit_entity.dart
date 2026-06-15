import 'package:equatable/equatable.dart';

enum SiteVisitStatus { pending, accepted, declined, completed, cancelled }

extension SiteVisitStatusX on SiteVisitStatus {
  String get label {
    switch (this) {
      case SiteVisitStatus.pending:
        return 'Pending';
      case SiteVisitStatus.accepted:
        return 'Accepted';
      case SiteVisitStatus.declined:
        return 'Declined';
      case SiteVisitStatus.completed:
        return 'Completed';
      case SiteVisitStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get apiValue => name;

  bool get canRespond => this == SiteVisitStatus.pending;
}

SiteVisitStatus siteVisitStatusFromApi(String? value) {
  switch (value?.trim().toLowerCase()) {
    case 'accepted':
    case 'approved':
      return SiteVisitStatus.accepted;
    case 'declined':
    case 'rejected':
      return SiteVisitStatus.declined;
    case 'completed':
      return SiteVisitStatus.completed;
    case 'cancelled':
    case 'canceled':
      return SiteVisitStatus.cancelled;
    default:
      return SiteVisitStatus.pending;
  }
}

class OwnerSiteVisitEntity extends Equatable {
  final String id;
  final String seekerName;
  final String seekerPhone;
  final String seekerEmail;
  final String listingId;
  final String listingTitle;
  final DateTime? visitDate;
  final String visitTime;
  final String message;
  final SiteVisitStatus status;
  final DateTime? requestedAt;

  const OwnerSiteVisitEntity({
    required this.id,
    required this.seekerName,
    required this.seekerPhone,
    required this.seekerEmail,
    required this.listingId,
    required this.listingTitle,
    this.visitDate,
    required this.visitTime,
    required this.message,
    required this.status,
    this.requestedAt,
  });

  @override
  List<Object?> get props => [
        id,
        seekerName,
        seekerPhone,
        seekerEmail,
        listingId,
        listingTitle,
        visitDate,
        visitTime,
        message,
        status,
        requestedAt,
      ];
}
