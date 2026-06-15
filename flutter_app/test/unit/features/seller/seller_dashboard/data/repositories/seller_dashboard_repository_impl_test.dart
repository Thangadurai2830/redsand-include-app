import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/seller/data/datasources/seller_dashboard_remote_data_source.dart';
import 'package:flutter_app/features/seller/data/repositories/seller_dashboard_repository_impl.dart';

import '../../test_fixtures.dart';

class MockSellerDashboardRemoteDataSource extends Mock
    implements SellerDashboardRemoteDataSource {}

void main() {
  late MockSellerDashboardRemoteDataSource mockRemoteDataSource;
  late SellerDashboardRepositoryImpl repository;

  setUp(() {
    mockRemoteDataSource = MockSellerDashboardRemoteDataSource();
    repository = SellerDashboardRepositoryImpl(
      remoteDataSource: mockRemoteDataSource,
    );
  });

  group('SellerDashboardRepositoryImpl', () {
    group('getListings', () {
      test('returns Right with listings when data source succeeds', () async {
        // Arrange
        when(() => mockRemoteDataSource.getListings()).thenAnswer(
          (_) async => [getSampleSellerListingModel()],
        );

        // Act
        final result = await repository.getListings();

        // Assert
        expect(result, isA<Right>());
        result.fold(
          (failure) => fail('Should return Right'),
          (listings) {
            expect(listings, isNotEmpty);
            expect(listings.first.id, '1');
          },
        );
        verify(() => mockRemoteDataSource.getListings()).called(1);
      });

      test('returns Left with NetworkFailure on DioException', () async {
        // Arrange
        when(() => mockRemoteDataSource.getListings()).thenThrow(const NetworkFailure());

        // Act
        final result = await repository.getListings();

        // Assert
        expect(result, isA<Left>());
        result.fold(
          (failure) => expect(failure, isA<NetworkFailure>()),
          (listings) => fail('Should return Left'),
        );
      });

      test('returns Left with ParseFailure on generic exception', () async {
        // Arrange
        when(() => mockRemoteDataSource.getListings()).thenThrow(
          Exception('Unknown error'));

        // Act
        final result = await repository.getListings();

        // Assert
        expect(result, isA<Left>());
        result.fold(
          (failure) => expect(failure, isA<ParseFailure>()),
          (listings) => fail('Should return Left'),
        );
      });
    });

    group('getInquiries', () {
      test('returns Right with inquiries when data source succeeds', () async {
        // Arrange
        when(() => mockRemoteDataSource.getInquiries()).thenAnswer(
          (_) async => [getSampleSellerInquiryModel()],
        );

        // Act
        final result = await repository.getInquiries();

        // Assert
        expect(result, isA<Right>());
        result.fold(
          (failure) => fail('Should return Right'),
          (inquiries) {
            expect(inquiries, isNotEmpty);
            expect(inquiries.first.id, 'inq-1');
          },
        );
        verify(() => mockRemoteDataSource.getInquiries()).called(1);
      });

      test('returns Right with empty list when no inquiries', () async {
        // Arrange
        when(() => mockRemoteDataSource.getInquiries()).thenAnswer(
          (_) async => [],
        );

        // Act
        final result = await repository.getInquiries();

        // Assert
        expect(result, isA<Right>());
        result.fold(
          (failure) => fail('Should return Right'),
          (inquiries) => expect(inquiries, isEmpty),
        );
      });

      test('returns Left with NetworkFailure on DioException', () async {
        // Arrange
        when(() => mockRemoteDataSource.getInquiries()).thenThrow(const NetworkFailure());

        // Act
        final result = await repository.getInquiries();

        // Assert
        expect(result, isA<Left>());
        result.fold(
          (failure) => expect(failure, isA<NetworkFailure>()),
          (inquiries) => fail('Should return Left'),
        );
      });
    });

    group('getAnalytics', () {
      test('returns Right with analytics when data source succeeds', () async {
        // Arrange
        when(() => mockRemoteDataSource.getAnalytics()).thenAnswer(
          (_) async => getSampleSellerAnalyticsModel(),
        );

        // Act
        final result = await repository.getAnalytics();

        // Assert
        expect(result, isA<Right>());
        result.fold(
          (failure) => fail('Should return Right'),
          (analytics) {
            expect(analytics.totalListings, 10);
            expect(analytics.totalInquiries, 25);
          },
        );
        verify(() => mockRemoteDataSource.getAnalytics()).called(1);
      });

      test('returns Left with NetworkFailure on DioException', () async {
        // Arrange
        when(() => mockRemoteDataSource.getAnalytics()).thenThrow(const NetworkFailure());

        // Act
        final result = await repository.getAnalytics();

        // Assert
        expect(result, isA<Left>());
        result.fold(
          (failure) => expect(failure, isA<NetworkFailure>()),
          (analytics) => fail('Should return Left'),
        );
      });
    });

    group('featureListing', () {
      test('returns Right when data source succeeds', () async {
        // Arrange
        const listingId = 'listing-1';
        when(() => mockRemoteDataSource.featureListing(listingId)).thenAnswer(
          (_) async => Future.value(),
        );

        // Act
        final result = await repository.featureListing(listingId);

        // Assert
        expect(result, isA<Right>());
        expect(result, const Right<Failure, void>(null));
        verify(() => mockRemoteDataSource.featureListing(listingId)).called(1);
      });

      test('returns Left with NetworkFailure on DioException', () async {
        // Arrange
        when(() => mockRemoteDataSource.featureListing('listing-1')).thenThrow(const NetworkFailure());

        // Act
        final result = await repository.featureListing('listing-1');

        // Assert
        expect(result, isA<Left>());
        result.fold(
          (failure) => expect(failure, isA<NetworkFailure>()),
          (_) => fail('Should return Left'),
        );
      });

      test('returns Left with ParseFailure on generic exception', () async {
        // Arrange
        when(() => mockRemoteDataSource.featureListing('listing-1')).thenThrow(
          Exception('Unknown error'));

        // Act
        final result = await repository.featureListing('listing-1');

        // Assert
        expect(result, isA<Left>());
        result.fold(
          (failure) => expect(failure, isA<ParseFailure>()),
          (_) => fail('Should return Left'),
        );
      });
    });
  });
}
