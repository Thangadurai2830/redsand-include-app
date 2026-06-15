import 'package:equatable/equatable.dart';

class SellerProfileEntity extends Equatable {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String avatarUrl;
  final String bio;
  final String city;
  final int totalListings;
  final int totalSold;
  final double rating;
  final bool isVerified;
  final DateTime? memberSince;

  const SellerProfileEntity({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.avatarUrl,
    required this.bio,
    required this.city,
    required this.totalListings,
    required this.totalSold,
    required this.rating,
    required this.isVerified,
    required this.memberSince,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        email,
        phone,
        avatarUrl,
        bio,
        city,
        totalListings,
        totalSold,
        rating,
        isVerified,
        memberSince,
      ];
}
