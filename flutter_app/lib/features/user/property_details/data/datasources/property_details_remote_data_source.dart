import 'package:dio/dio.dart';

import '../../../home/data/models/home_model.dart';
import '../../../home/domain/entities/listing_entity.dart';
import '../../domain/entities/nearby_place_entity.dart';
import '../../domain/entities/price_history_point_entity.dart';
import '../../domain/entities/property_details_entity.dart';
import '../../domain/entities/property_owner_entity.dart';
import '../../domain/entities/property_review_entity.dart';
import '../../../../../core/error/error_handler.dart';

abstract class PropertyDetailsRemoteDataSource {
  Future<PropertyDetailsEntity> getPropertyDetails(ListingEntity listing);
  Future<void> saveListing(String listingId);
  Future<void> revealContact(String listingId);
}

class PropertyDetailsRemoteDataSourceImpl
    implements PropertyDetailsRemoteDataSource {
  final Dio dio;

  PropertyDetailsRemoteDataSourceImpl({required this.dio});

  @override
  Future<PropertyDetailsEntity> getPropertyDetails(
      ListingEntity listing) async {
    try {
      final response = await dio.get('/api/listings/${listing.id}');
      final data = _unwrap(response.data);
      return _parseDetails(listing, data);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> saveListing(String listingId) async {
    try {
      await dio.post('/api/user/saved-listings', data: {'listingId': listingId});
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> revealContact(String listingId) async {
    try {
      await dio.post('/api/contact/reveal/$listingId');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  Map<String, dynamic> _unwrap(Object? payload) {
    if (payload is Map<String, dynamic>) {
      final nested = payload['data'];
      if (nested is Map<String, dynamic>) return nested;
      return payload;
    }
    return const {};
  }

  PropertyDetailsEntity _parseDetails(
      ListingEntity listing, Map<String, dynamic> data) {
    final ownerMap = data['owner'] as Map<String, dynamic>? ?? {};
    final owner = PropertyOwnerEntity(
      id: ownerMap['id'] as String?,
      name: ownerMap['name'] as String? ?? '',
      company: ownerMap['company'] as String? ?? '',
      phoneNumber: ownerMap['phone_number'] as String? ?? '',
      whatsappNumber: ownerMap['whatsapp_number'] as String? ??
          ownerMap['phone_number'] as String? ??
          '',
      isVerified: ownerMap['is_verified'] as bool? ?? false,
      rating: (ownerMap['rating'] as num?)?.toDouble() ?? 0.0,
      responseTime: ownerMap['response_time'] as String? ?? '',
    );

    final gallery =
        (data['gallery_images'] as List?)?.whereType<String>().toList() ??
            const [];
    final floorPlan =
        (data['floor_plan_sections'] as List?)?.whereType<String>().toList() ??
            const [];

    final nearby = (data['nearby_places'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map((m) => NearbyPlaceEntity(
                  name: m['name'] as String? ?? '',
                  category: m['category'] as String? ?? '',
                  distanceKm: (m['distance_km'] as num?)?.toDouble() ?? 0.0,
                  travelTimeMins: m['travel_time_mins'] as int? ?? 0,
                ))
            .toList() ??
        const [];

    final reviews = (data['reviews'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map((m) => PropertyReviewEntity(
                  reviewerName: m['reviewer_name'] as String? ?? '',
                  rating: (m['rating'] as num?)?.toDouble() ?? 0.0,
                  dateLabel: m['date_label'] as String? ?? '',
                  comment: m['comment'] as String? ?? '',
                ))
            .toList() ??
        const [];

    final similar = (data['similar_listings'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(ListingModel.fromJson)
            .toList() ??
        const [];

    final priceHistory = (data['price_history'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map((m) => PriceHistoryPointEntity(
                  label: m['label'] as String? ?? '',
                  price: (m['price'] as num?)?.toDouble() ?? 0.0,
                ))
            .toList() ??
        const [];

    return PropertyDetailsEntity(
      listing: listing,
      owner: owner,
      galleryImages: gallery,
      floorPlanSections: floorPlan,
      nearbyPlaces: nearby,
      reviews: reviews,
      similarListings: similar,
      priceHistory: priceHistory,
    );
  }
}
