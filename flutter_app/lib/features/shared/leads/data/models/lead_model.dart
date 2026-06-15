import '../../domain/entities/lead_entity.dart';

class LeadModel extends LeadEntity {
  const LeadModel({
    required super.id,
    required super.listingId,
    required super.buyerId,
    required super.status,
    required super.score,
    super.assignedTo,
    super.assigneeName,
    required super.createdAt,
    required super.updatedAt,
  });

  factory LeadModel.fromJson(Map<String, dynamic> json) {
    final assignee = json['assignee'] is Map<String, dynamic>
        ? json['assignee'] as Map<String, dynamic>
        : null;
    return LeadModel(
      id: (json['id'] as String?) ?? '',
      listingId: (json['listingId'] as String?) ?? '',
      buyerId: (json['buyerId'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'NEW',
      score: (json['score'] as String?) ?? 'COLD',
      assignedTo: json['assignedTo'] as String?,
      assigneeName: assignee?['name'] as String?,
      createdAt: (json['createdAt'] as String?) ?? '',
      updatedAt: (json['updatedAt'] as String?) ?? '',
    );
  }
}
