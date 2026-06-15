import 'package:equatable/equatable.dart';

class LeadEntity extends Equatable {
  final String id;
  final String listingId;
  final String buyerId;
  final String status;
  final String score;
  final String? assignedTo;
  final String? assigneeName;
  final String createdAt;
  final String updatedAt;

  const LeadEntity({
    required this.id,
    required this.listingId,
    required this.buyerId,
    required this.status,
    required this.score,
    this.assignedTo,
    this.assigneeName,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props =>
      [id, listingId, buyerId, status, score, assignedTo];
}
