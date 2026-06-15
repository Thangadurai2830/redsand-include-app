import '../../domain/entities/blog_article_entity.dart';
import '../../domain/entities/investment_opportunity_entity.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/entities/search_suggestion_entity.dart';
import '../../domain/entities/seller_entity.dart';

class ListingModel extends ListingEntity {
  const ListingModel({
    required super.id,
    required super.title,
    required super.locality,
    required super.city,
    required super.price,
    required super.type,
    required super.listingFor,
    required super.imageUrl,
    required super.isPremium,
    required super.isBoosted,
    required super.bedrooms,
    required super.areaSqft,
    super.latitude,
    super.longitude,
    super.amenities,
  });

  factory ListingModel.fromJson(Map<String, dynamic> json) {
    return ListingModel(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      locality: json['locality'] as String? ?? '',
      city: json['city'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      type: json['type'] as String? ?? '',
      listingFor: json['listing_for'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      isPremium: json['is_premium'] as bool? ?? false,
      isBoosted: json['is_boosted'] as bool? ?? false,
      bedrooms: json['bedrooms'] as int? ?? 0,
      areaSqft: (json['area_sqft'] as num?)?.toDouble() ?? 0,
      latitude: _doubleValue(json, const ['latitude', 'lat']),
      longitude: _doubleValue(json, const ['longitude', 'lng', 'lon']),
      amenities: _parseAmenities(json['amenities']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'locality': locality,
      'city': city,
      'price': price,
      'type': type,
      'listing_for': listingFor,
      'image_url': imageUrl,
      'is_premium': isPremium,
      'is_boosted': isBoosted,
      'bedrooms': bedrooms,
      'area_sqft': areaSqft,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'amenities': amenities,
    };
  }

  static List<String> _parseAmenities(Object? value) {
    if (value is List) {
      return value.whereType<String>().toList(growable: false);
    }
    if (value is String && value.isNotEmpty) {
      return value
          .split(',')
          .map((amenity) => amenity.trim())
          .where((amenity) => amenity.isNotEmpty)
          .toList(growable: false);
    }
    return const [];
  }

  static double? _doubleValue(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) {
        return value.toDouble();
      }
      if (value is String) {
        final parsed = double.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }
}

class SearchSuggestionModel extends SearchSuggestionEntity {
  const SearchSuggestionModel({
    required super.id,
    required super.text,
    required super.type,
  });

  factory SearchSuggestionModel.fromJson(Map<String, dynamic> json) {
    return SearchSuggestionModel(
      id: json['id'] as String,
      text: json['text'] as String,
      type: json['type'] as String,
    );
  }
}

class SellerModel extends SellerEntity {
  const SellerModel({
    required super.id,
    required super.name,
    required super.role,
    required super.initials,
    required super.propertyCount,
  });

  factory SellerModel.fromJson(Map<String, dynamic> json) {
    return SellerModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      role: json['role'] as String? ?? '',
      initials: json['initials'] as String? ??
          _initials(json['name'] as String? ?? ''),
      propertyCount: json['property_count'] as int? ?? 0,
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts[0].isNotEmpty) {
      return parts[0].substring(0, parts[0].length.clamp(0, 2)).toUpperCase();
    }
    return '';
  }
}

class BlogArticleModel extends BlogArticleEntity {
  const BlogArticleModel({
    required super.id,
    required super.title,
    required super.category,
    required super.dateLabel,
    super.url,
  });

  factory BlogArticleModel.fromJson(Map<String, dynamic> json) {
    return BlogArticleModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      category: json['category'] as String? ?? '',
      dateLabel: json['date_label'] as String? ?? json['date'] as String? ?? '',
      url: json['url'] as String?,
    );
  }
}

class InvestmentOpportunityModel extends InvestmentOpportunityEntity {
  const InvestmentOpportunityModel({
    required super.id,
    required super.name,
    required super.location,
    required super.growthLabel,
    required super.tag,
  });

  factory InvestmentOpportunityModel.fromJson(Map<String, dynamic> json) {
    return InvestmentOpportunityModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      location: json['location'] as String? ?? '',
      growthLabel: json['growth_label'] as String? ?? '',
      tag: json['tag'] as String? ?? '',
    );
  }
}
