import 'package:equatable/equatable.dart';

import 'lead_status.dart';

class CompanyLeadEntity extends Equatable {
  final String id;
  final String listingId;
  final String listingAddress;
  final String listingCity;
  final String buyerId;
  final String buyerName;
  final String buyerEmail;
  final String buyerPhone;
  final LeadStatus status;
  final LeadScore score;
  final String? assignedTo;
  final DateTime? createdAt;

  const CompanyLeadEntity({
    required this.id,
    required this.listingId,
    required this.listingAddress,
    required this.listingCity,
    required this.buyerId,
    required this.buyerName,
    required this.buyerEmail,
    required this.buyerPhone,
    required this.status,
    required this.score,
    required this.assignedTo,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id, listingId, listingAddress, listingCity,
        buyerId, buyerName, buyerEmail, buyerPhone,
        status, score, assignedTo, createdAt,
      ];
}
