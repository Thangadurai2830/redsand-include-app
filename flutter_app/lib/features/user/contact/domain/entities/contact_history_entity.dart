import 'package:equatable/equatable.dart';

class ContactHistoryEntity extends Equatable {
  final String id;
  final String type;
  final String revealedAt;
  final String listingId;
  final String listingAddress;
  final String listingCity;
  final String listingLocality;
  final String listingStatus;
  final String ownerName;

  const ContactHistoryEntity({
    required this.id,
    required this.type,
    required this.revealedAt,
    required this.listingId,
    required this.listingAddress,
    required this.listingCity,
    required this.listingLocality,
    required this.listingStatus,
    required this.ownerName,
  });

  @override
  List<Object?> get props => [id, type, revealedAt, listingId];
}
