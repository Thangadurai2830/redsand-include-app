import 'package:equatable/equatable.dart';

import 'seller_listing_status.dart';

class SellerListingEntity extends Equatable {
  final String id;
  final String title;
  final String locality;
  final String city;
  final String imageUrl;
  final double price;
  final int bedrooms;
  final int interestedBuyersCount;
  final SellerListingStatus status;
  final bool isFeatured;

  const SellerListingEntity({
    required this.id,
    required this.title,
    required this.locality,
    required this.city,
    required this.imageUrl,
    required this.price,
    required this.bedrooms,
    required this.interestedBuyersCount,
    required this.status,
    required this.isFeatured,
  });

  @override
  List<Object?> get props => [
        id,
        title,
        locality,
        city,
        imageUrl,
        price,
        bedrooms,
        interestedBuyersCount,
        status,
        isFeatured,
      ];
}
