import 'package:equatable/equatable.dart';
import '../../../home/domain/entities/listing_entity.dart';

class SearchResultPage extends Equatable {
  final List<ListingEntity> listings;
  final int total;
  final int page;
  final int pageSize;

  const SearchResultPage({
    required this.listings,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  bool get hasMore => page * pageSize < total;

  @override
  List<Object?> get props => [listings, total, page, pageSize];
}
