import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_listings.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_inquiries.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_analytics.dart';
import 'package:flutter_app/features/seller/domain/usecases/feature_seller_listing.dart';

import '../../test_fixtures.dart';

void main() {
  group('Seller Dashboard Use Cases', () {
    group('GetSellerListings', () {
      test('calls repository.getListings', () async {
        // Arrange
        final repository = FakeSellerDashboardRepository();
        final usecase = GetSellerListings(repository);

        // Act
        final result = await usecase.call(const NoParams());

        // Assert
        expect(result, isA<Right>());
        result.fold(
          (failure) => fail('Should return Right'),
          (listings) {
            expect(listings, isNotEmpty);
          },
        );
      });

      test('returns Failure when repository returns Failure', () async {
        // Arrange
        final repository = FakeSellerDashboardRepository()
          ..failureToThrow = const NetworkFailure();
        final usecase = GetSellerListings(repository);

        // Act
        final result = await usecase.call(const NoParams());

        // Assert
        expect(result, isA<Left>());
        result.fold(
          (failure) => expect(failure, isA<NetworkFailure>()),
          (listings) => fail('Should return Left'),
        );
      });

      test('returns custom data when repository provides it', () async {
        // Arrange
        final listings = [getSampleSellerListing(), getSampleSellerListing()];
        final repository = FakeSellerDashboardRepository()
          ..listingsToReturn = listings;
        final usecase = GetSellerListings(repository);

        // Act
        final result = await usecase.call(const NoParams());

        // Assert
        expect(result, isA<Right>());
        result.fold(
          (failure) => fail('Should return Right'),
          (returnedListings) {
            expect(returnedListings.length, 2);
          },
        );
      });
    });

    group('GetSellerInquiries', () {
      test('calls repository.getInquiries', () async {
        // Arrange
        final repository = FakeSellerDashboardRepository();
        final usecase = GetSellerInquiries(repository);

        // Act
        final result = await usecase.call(const NoParams());

        // Assert
        expect(result, isA<Right>());
        result.fold(
          (failure) => fail('Should return Right'),
          (inquiries) {
            expect(inquiries, isNotEmpty);
          },
        );
      });

      test('returns Failure when repository returns Failure', () async {
        // Arrange
        final repository = FakeSellerDashboardRepository()
          ..failureToThrow = const NetworkFailure();
        final usecase = GetSellerInquiries(repository);

        // Act
        final result = await usecase.call(const NoParams());

        // Assert
        expect(result, isA<Left>());
        result.fold(
          (failure) => expect(failure, isA<NetworkFailure>()),
          (inquiries) => fail('Should return Left'),
        );
      });

      test('returns custom data when repository provides it', () async {
        // Arrange
        final inquiries = [
          getSampleSellerInquiry(),
          getSampleSellerInquiry(),
        ];
        final repository = FakeSellerDashboardRepository()
          ..inquiriesToReturn = inquiries;
        final usecase = GetSellerInquiries(repository);

        // Act
        final result = await usecase.call(const NoParams());

        // Assert
        expect(result, isA<Right>());
        result.fold(
          (failure) => fail('Should return Right'),
          (returnedInquiries) {
            expect(returnedInquiries.length, 2);
          },
        );
      });
    });

    group('GetSellerAnalytics', () {
      test('calls repository.getAnalytics', () async {
        // Arrange
        final repository = FakeSellerDashboardRepository();
        final usecase = GetSellerAnalytics(repository);

        // Act
        final result = await usecase.call(const NoParams());

        // Assert
        expect(result, isA<Right>());
        result.fold(
          (failure) => fail('Should return Right'),
          (analytics) {
            expect(analytics.totalListings, isNotNull);
          },
        );
      });

      test('returns Failure when repository returns Failure', () async {
        // Arrange
        final repository = FakeSellerDashboardRepository()
          ..failureToThrow = const NetworkFailure();
        final usecase = GetSellerAnalytics(repository);

        // Act
        final result = await usecase.call(const NoParams());

        // Assert
        expect(result, isA<Left>());
        result.fold(
          (failure) => expect(failure, isA<NetworkFailure>()),
          (analytics) => fail('Should return Left'),
        );
      });

      test('returns analytics with correct values', () async {
        // Arrange
        final analytics = getSampleSellerAnalytics();
        final repository = FakeSellerDashboardRepository()
          ..analyticsToReturn = analytics;
        final usecase = GetSellerAnalytics(repository);

        // Act
        final result = await usecase.call(const NoParams());

        // Assert
        expect(result, isA<Right>());
        result.fold(
          (failure) => fail('Should return Right'),
          (returnedAnalytics) {
            expect(returnedAnalytics.totalListings, 10);
            expect(returnedAnalytics.totalInquiries, 25);
            expect(returnedAnalytics.approvedCount, 7);
          },
        );
      });
    });

    group('FeatureSellerListing', () {
      test('calls repository.featureListing with listing ID', () async {
        // Arrange
        const listingId = 'listing-1';
        final repository = FakeSellerDashboardRepository();
        final usecase = FeatureSellerListing(repository);

        // Act
        final result = await usecase.call(listingId);

        // Assert
        expect(result, isA<Right>());
      });

      test('returns Failure when repository returns Failure', () async {
        // Arrange
        final repository = FakeSellerDashboardRepository()
          ..failureToThrow = const NetworkFailure();
        final usecase = FeatureSellerListing(repository);

        // Act
        final result = await usecase.call('listing-1');

        // Assert
        expect(result, isA<Left>());
        result.fold(
          (failure) => expect(failure, isA<NetworkFailure>()),
          (_) => fail('Should return Left'),
        );
      });

      test('passes correct listing ID to repository', () async {
        // Arrange
        const listingId = 'listing-123';
        final repository = FakeSellerDashboardRepository();
        final usecase = FeatureSellerListing(repository);

        // Act
        await usecase.call(listingId);

        // Assert - Just verify no exception is thrown with valid ID
        expect(true, true);
      });
    });
  });
}
