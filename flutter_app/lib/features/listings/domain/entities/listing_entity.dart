import 'package:equatable/equatable.dart';
import 'listing_status.dart';

class ListingEntity extends Equatable {
  final String id;
  final String title;
  final String locality;
  final String city;
  final String? state;
  final String? pincode;
  final double price;
  final String type;
  final String listingFor;
  final String imageUrl;
  final List<String> mediaUrls;
  final bool isPremium;
  final bool isBoosted;
  final int bedrooms;
  final double areaSqft;
  final double? latitude;
  final double? longitude;
  final List<String> amenities;
  final ListingStatus status;
  final String? description;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ListingEntity({
    required this.id,
    required this.title,
    required this.locality,
    required this.city,
    this.state,
    this.pincode,
    required this.price,
    required this.type,
    required this.listingFor,
    required this.imageUrl,
    this.mediaUrls = const [],
    required this.isPremium,
    required this.isBoosted,
    required this.bedrooms,
    required this.areaSqft,
    this.latitude,
    this.longitude,
    this.amenities = const [],
    this.status = ListingStatus.active,
    this.description,
    this.createdAt,
    this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        title,
        locality,
        city,
        state,
        pincode,
        price,
        type,
        listingFor,
        imageUrl,
        mediaUrls,
        isPremium,
        isBoosted,
        bedrooms,
        areaSqft,
        latitude,
        longitude,
        amenities,
        status,
        description,
        createdAt,
        updatedAt,
      ];
}
