import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/listings/data/datasources/listings_remote_data_source.dart';
import 'package:flutter_app/features/listings/data/models/listing_model.dart';
import 'package:flutter_app/features/listings/data/repositories/listings_repository_impl.dart';
import 'package:flutter_app/features/listings/domain/entities/listing_status.dart';

class MockListingsRemoteDataSource extends Mock implements ListingsRemoteDataSource {}

void main() {
  late ListingsRepositoryImpl repository;
  late MockListingsRemoteDataSource mockDataSource;

  setUp(() {
    mockDataSource = MockListingsRemoteDataSource();
    repository = ListingsRepositoryImpl(remoteDataSource: mockDataSource);
  });

  final tListing = ListingModel(
    id: '1', title: 'Test', city: 'Chennai', locality: 'Adyar',
    price: 5000000, type: 'apartment', listingFor: 'sale',
    imageUrl: '', isPremium: false, isBoosted: false,
    bedrooms: 2, areaSqft: 1000,
    status: ListingStatus.active, createdAt: DateTime(2024),
  );

  group('ListingsRepositoryImpl', () {
    test('getListings returns list on success', () async {
      when(() => mockDataSource.getListings()).thenAnswer((_) async => [tListing]);
      final result = await repository.getListings();
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'), (list) => expect(list, [tListing]));
    });

    test('getListings returns NetworkFailure on error', () async {
      when(() => mockDataSource.getListings()).thenThrow(const NetworkFailure());
      final result = await repository.getListings();
      expect(result.isLeft(), true);
    });
  });
}
