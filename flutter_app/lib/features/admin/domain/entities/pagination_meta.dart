import 'package:equatable/equatable.dart';

class PaginationMeta extends Equatable {
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  const PaginationMeta({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  @override
  List<Object?> get props => [page, limit, total, totalPages];
}

class PaginatedResult<T> extends Equatable {
  final List<T> items;
  final PaginationMeta meta;

  const PaginatedResult({required this.items, required this.meta});

  @override
  List<Object?> get props => [items, meta];
}
