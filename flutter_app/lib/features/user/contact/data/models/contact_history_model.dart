import '../../domain/entities/contact_history_entity.dart';

class ContactHistoryModel extends ContactHistoryEntity {
  const ContactHistoryModel({
    required super.id,
    required super.type,
    required super.revealedAt,
    required super.listingId,
    required super.listingAddress,
    required super.listingCity,
    required super.listingLocality,
    required super.listingStatus,
    required super.ownerName,
  });

  factory ContactHistoryModel.fromJson(Map<String, dynamic> json) {
    final listing = json['listing'] is Map<String, dynamic>
        ? json['listing'] as Map<String, dynamic>
        : <String, dynamic>{};
    final owner = listing['owner'] is Map<String, dynamic>
        ? listing['owner'] as Map<String, dynamic>
        : <String, dynamic>{};

    return ContactHistoryModel(
      id: (json['id'] as String?) ?? '',
      type: (json['type'] as String?) ?? '',
      revealedAt: (json['revealedAt'] as String?) ?? '',
      listingId: (listing['id'] as String?) ?? '',
      listingAddress: (listing['address'] as String?) ?? '',
      listingCity: (listing['city'] as String?) ?? '',
      listingLocality: (listing['locality'] as String?) ?? '',
      listingStatus: (listing['status'] as String?) ?? '',
      ownerName: (owner['name'] as String?) ?? '',
    );
  }
}
