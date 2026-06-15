import '../../../home/data/models/home_model.dart';
import '../../domain/entities/search_result_page.dart';

class SearchResultPageModel extends SearchResultPage {
  const SearchResultPageModel({
    required super.listings,
    required super.total,
    required super.page,
    required super.pageSize,
  });

  factory SearchResultPageModel.fromJson(
      Map<String, dynamic> json, int page, int pageSize) {
    final rawItems = json['data'] ?? json['items'] ?? json['results'] ?? json;
    final items = rawItems is List ? rawItems : <dynamic>[];
    final listings = items
        .whereType<Map<String, dynamic>>()
        .map(ListingModel.fromJson)
        .toList(growable: false);
    final total = (json['total'] as num?)?.toInt() ??
        (json['count'] as num?)?.toInt() ??
        listings.length;
    return SearchResultPageModel(
      listings: listings,
      total: total,
      page: page,
      pageSize: pageSize,
    );
  }

  factory SearchResultPageModel.fromList(List<dynamic> items, int page,
      int pageSize) {
    final listings = items
        .whereType<Map<String, dynamic>>()
        .map(ListingModel.fromJson)
        .toList(growable: false);
    return SearchResultPageModel(
      listings: listings,
      total: listings.length,
      page: page,
      pageSize: pageSize,
    );
  }
}
