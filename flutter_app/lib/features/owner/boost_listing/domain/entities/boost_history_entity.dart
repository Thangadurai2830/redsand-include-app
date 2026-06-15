import 'package:equatable/equatable.dart';

class BoostHistoryEntity extends Equatable {
  final String id;
  final String boostType;
  final int duration;
  final String startedAt;
  final String expiresAt;
  final bool isActive;
  final String listingId;
  final String listingAddress;
  final String listingCity;
  final String listingLocality;
  final String listingStatus;

  const BoostHistoryEntity({
    required this.id,
    required this.boostType,
    required this.duration,
    required this.startedAt,
    required this.expiresAt,
    required this.isActive,
    required this.listingId,
    required this.listingAddress,
    required this.listingCity,
    required this.listingLocality,
    required this.listingStatus,
  });

  @override
  List<Object?> get props =>
      [id, boostType, duration, startedAt, expiresAt, isActive, listingId];
}
