import 'package:equatable/equatable.dart';

import 'seller_listing_status.dart';

class SellerListingMediaEntity extends Equatable {
  final String id;
  final String url;
  final String type;

  const SellerListingMediaEntity({
    required this.id,
    required this.url,
    required this.type,
  });

  @override
  List<Object?> get props => [id, url, type];
}

class SellerListingDetailEntity extends Equatable {
  final String id;
  final String title;
  final String description;
  final String locality;
  final String city;
  final String state;
  final double price;
  final int bedrooms;
  final int bathrooms;
  final double areaSqFt;
  final String propertyType;
  final SellerListingStatus status;
  final bool isFeatured;
  final List<SellerListingMediaEntity> media;
  final int interestedBuyersCount;
  final DateTime? listedAt;
  final DateTime? updatedAt;

  const SellerListingDetailEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.locality,
    required this.city,
    required this.state,
    required this.price,
    required this.bedrooms,
    required this.bathrooms,
    required this.areaSqFt,
    required this.propertyType,
    required this.status,
    required this.isFeatured,
    required this.media,
    required this.interestedBuyersCount,
    required this.listedAt,
    required this.updatedAt,
  });

  String get coverImageUrl => media.isNotEmpty ? media.first.url : '';

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        locality,
        city,
        state,
        price,
        bedrooms,
        bathrooms,
        areaSqFt,
        propertyType,
        status,
        isFeatured,
        media,
        interestedBuyersCount,
        listedAt,
        updatedAt,
      ];
}
