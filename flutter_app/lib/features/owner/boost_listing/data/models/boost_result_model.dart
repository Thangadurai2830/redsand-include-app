import '../../domain/entities/boost_listing_entity.dart';

class BoostResultModel extends BoostResultEntity {
  const BoostResultModel({
    required super.listingId,
    required super.plan,
    required super.isBoosted,
    super.boostedUntil,
  });

  factory BoostResultModel.fromJson(Map<String, dynamic> json, BoostPlan plan) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    return BoostResultModel(
      listingId:
          data['listing_id']?.toString() ?? data['listingId']?.toString() ?? '',
      plan: plan,
      isBoosted:
          data['is_boosted'] as bool? ?? data['isBoosted'] as bool? ?? true,
      boostedUntil: data['boosted_until'] != null
          ? DateTime.tryParse(data['boosted_until'].toString())
          : data['boostedUntil'] != null
              ? DateTime.tryParse(data['boostedUntil'].toString())
              : null,
    );
  }
}
