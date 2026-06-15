import 'package:equatable/equatable.dart';

class AdminListingOwner extends Equatable {
  final String id;
  final String name;
  final String email;

  const AdminListingOwner({required this.id, required this.name, required this.email});

  @override
  List<Object?> get props => [id, name, email];
}

class AdminListingEntity extends Equatable {
  final String id;
  final String title;
  final String status;
  final String? purpose;
  final String? city;
  final double? price;
  final AdminListingOwner? owner;
  final int mediaCount;
  final int siteVisitCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AdminListingEntity({
    required this.id,
    required this.title,
    required this.status,
    this.purpose,
    this.city,
    this.price,
    this.owner,
    required this.mediaCount,
    required this.siteVisitCount,
    this.createdAt,
    this.updatedAt,
  });

  @override
  List<Object?> get props => [id, title, status, purpose, city, price, owner, mediaCount, siteVisitCount, createdAt, updatedAt];
}
