import 'package:equatable/equatable.dart';

import 'company_listing_status.dart';

class CompanyListingEntity extends Equatable {
  final String id;
  final String title;
  final String locality;
  final String city;
  final String imageUrl;
  final double price;
  final int bedrooms;
  final int interestedClientsCount;
  final CompanyListingStatus status;
  final bool isSponsored;

  const CompanyListingEntity({
    required this.id,
    required this.title,
    required this.locality,
    required this.city,
    required this.imageUrl,
    required this.price,
    required this.bedrooms,
    required this.interestedClientsCount,
    required this.status,
    required this.isSponsored,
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
        interestedClientsCount,
        status,
        isSponsored,
      ];
}
