import 'package:equatable/equatable.dart';

class MapListing extends Equatable {
  final String id;
  final String title;
  final double price;
  final String listingFor;
  final double latitude;
  final double longitude;
  final String city;
  final String locality;
  final String imageUrl;

  const MapListing({
    required this.id,
    required this.title,
    required this.price,
    required this.listingFor,
    required this.latitude,
    required this.longitude,
    required this.city,
    required this.locality,
    this.imageUrl = '',
  });

  @override
  List<Object?> get props =>
      [id, title, price, listingFor, latitude, longitude, city, locality];
}
