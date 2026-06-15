import '../../domain/entities/boost_history_entity.dart';

class BoostHistoryModel extends BoostHistoryEntity {
  const BoostHistoryModel({
    required super.id,
    required super.boostType,
    required super.duration,
    required super.startedAt,
    required super.expiresAt,
    required super.isActive,
    required super.listingId,
    required super.listingAddress,
    required super.listingCity,
    required super.listingLocality,
    required super.listingStatus,
  });

  factory BoostHistoryModel.fromJson(Map<String, dynamic> json) {
    final listing = json['listing'] is Map<String, dynamic>
        ? json['listing'] as Map<String, dynamic>
        : <String, dynamic>{};
    return BoostHistoryModel(
      id: (json['id'] as String?) ?? '',
      boostType: (json['boostType'] as String?) ?? '',
      duration: (json['duration'] as int?) ?? 0,
      startedAt: (json['startedAt'] as String?) ?? '',
      expiresAt: (json['expiresAt'] as String?) ?? '',
      isActive: (json['isActive'] as bool?) ?? false,
      listingId: (listing['id'] as String?) ?? '',
      listingAddress: (listing['address'] as String?) ?? '',
      listingCity: (listing['city'] as String?) ?? '',
      listingLocality: (listing['locality'] as String?) ?? '',
      listingStatus: (listing['status'] as String?) ?? '',
    );
  }
}
