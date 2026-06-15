import 'package:equatable/equatable.dart';
import '../../../../shared/filter/domain/entities/filter_entity.dart';

class SearchQuery extends Equatable {
  final String query;
  final FilterEntity filter;
  final int page;
  final int pageSize;

  const SearchQuery({
    required this.query,
    this.filter = const FilterEntity(),
    this.page = 1,
    this.pageSize = 20,
  });

  SearchQuery copyWith({
    String? query,
    FilterEntity? filter,
    int? page,
    int? pageSize,
  }) {
    return SearchQuery(
      query: query ?? this.query,
      filter: filter ?? this.filter,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
    );
  }

  @override
  List<Object?> get props => [query, filter, page, pageSize];
}
