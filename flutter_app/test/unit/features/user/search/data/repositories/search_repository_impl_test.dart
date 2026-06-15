import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/user/search/data/datasources/search_remote_data_source.dart';
import 'package:flutter_app/features/user/search/data/repositories/search_repository_impl.dart';
import 'package:flutter_app/features/user/search/domain/entities/search_query.dart';
import 'package:flutter_app/features/user/search/data/models/search_result_page_model.dart';
import 'package:flutter_app/features/shared/filter/domain/entities/filter_entity.dart';

class MockSearchRemoteDataSource extends Mock implements SearchRemoteDataSource {}

void main() {
  late SearchRepositoryImpl repository;
  late MockSearchRemoteDataSource mockDataSource;

  setUp(() {
    mockDataSource = MockSearchRemoteDataSource();
    repository = SearchRepositoryImpl(remoteDataSource: mockDataSource);
    registerFallbackValue(
      const SearchQuery(query: '', filter: FilterEntity(), page: 1, pageSize: 20),
    );
  });

  group('SearchRepositoryImpl', () {
    const tPage = SearchResultPageModel(listings: [], total: 0, page: 1, pageSize: 20);
    const tQuery = SearchQuery(
      query: 'flat', filter: FilterEntity(), page: 1, pageSize: 20,
    );

    test('search returns page on success', () async {
      when(() => mockDataSource.search(any())).thenAnswer((_) async => tPage);
      final result = await repository.search(tQuery);
      expect(result, const Right(tPage));
    });

    test('search returns NetworkFailure on error', () async {
      when(() => mockDataSource.search(any())).thenThrow(const NetworkFailure());
      final result = await repository.search(tQuery);
      expect(result.isLeft(), true);
    });
  });
}
