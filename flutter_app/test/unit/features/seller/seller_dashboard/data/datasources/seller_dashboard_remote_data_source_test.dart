import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dio/dio.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/seller/data/datasources/seller_dashboard_remote_data_source.dart';

import '../../test_fixtures.dart';

class MockDio extends Mock implements Dio {}

void main() {
  late MockDio mockDio;
  late SellerDashboardRemoteDataSourceImpl dataSource;

  setUp(() {
    mockDio = MockDio();
    dataSource = SellerDashboardRemoteDataSourceImpl(dio: mockDio);
  });

  group('SellerDashboardRemoteDataSourceImpl', () {
    group('getListings', () {
      test('returns list of SellerListingModel when API call succeeds',
          () async {
        // Arrange
        when(() => mockDio.get('/api/seller/listings')).thenAnswer(
          (_) async => Response(
            data: getSampleSellerListingJson(),
            statusCode: 200,
            requestOptions: RequestOptions(path: '/api/seller/listings'),
          ),
        );

        // Act
        final result = await dataSource.getListings();

        // Assert
        expect(result, isNotEmpty);
        expect(result.first.id, '1');
        expect(result.first.title, 'Modern 3BHK Apartment');
        verify(() => mockDio.get('/api/seller/listings')).called(1);
      });

      test('handles plain list response', () async {
        // Arrange
        when(() => mockDio.get('/api/seller/listings')).thenAnswer(
          (_) async => Response(
            data: [
              {
                '_id': '1',
                'title': 'Apartment',
                'locality': 'Area',
                'city': 'City',
                'image_url': 'url',
                'price': 100000.0,
                'bedrooms': 2,
                'interestedBuyersCount': 0,
                'status': 'approved',
                'isFeatured': false,
              }
            ],
            statusCode: 200,
            requestOptions: RequestOptions(path: '/api/seller/listings'),
          ),
        );

        // Act
        final result = await dataSource.getListings();

        // Assert
        expect(result, isNotEmpty);
        expect(result.first.id, '1');
      });

      test('throws exception on network error', () async {
        // Arrange
        when(() => mockDio.get('/api/seller/listings')).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/api/seller/listings'),
            error: 'Network error',
          ),
        );

        // Act & Assert
        expect(
          () => dataSource.getListings(),
          throwsA(isA<DioException>()),
        );
      });
    });

    group('getInquiries', () {
      test('returns list of SellerBuyerInquiryModel when API call succeeds',
          () async {
        // Arrange
        when(() => mockDio.get('/api/seller/inquiries')).thenAnswer(
          (_) async => Response(
            data: getSampleSellerInquiryJson(),
            statusCode: 200,
            requestOptions: RequestOptions(path: '/api/seller/inquiries'),
          ),
        );

        // Act
        final result = await dataSource.getInquiries();

        // Assert
        expect(result, isNotEmpty);
        expect(result.first.id, 'inq-1');
        expect(result.first.buyerName, 'John Doe');
        verify(() => mockDio.get('/api/seller/inquiries')).called(1);
      });

      test('returns empty list when no inquiries', () async {
        // Arrange
        when(() => mockDio.get('/api/seller/inquiries')).thenAnswer(
          (_) async => Response(
            data: {'data': []},
            statusCode: 200,
            requestOptions: RequestOptions(path: '/api/seller/inquiries'),
          ),
        );

        // Act
        final result = await dataSource.getInquiries();

        // Assert
        expect(result, isEmpty);
      });

      test('throws exception on network error', () async {
        // Arrange
        when(() => mockDio.get('/api/seller/inquiries')).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/api/seller/inquiries'),
            error: 'Network error',
          ),
        );

        // Act & Assert
        expect(
          () => dataSource.getInquiries(),
          throwsA(isA<DioException>()),
        );
      });
    });

    group('getAnalytics', () {
      test('returns SellerAnalyticsModel when API call succeeds', () async {
        // Arrange
        when(() => mockDio.get('/api/seller/analytics')).thenAnswer(
          (_) async => Response(
            data: getSampleSellerAnalyticsJson(),
            statusCode: 200,
            requestOptions: RequestOptions(path: '/api/seller/analytics'),
          ),
        );

        // Act
        final result = await dataSource.getAnalytics();

        // Assert
        expect(result.totalListings, 10);
        expect(result.totalInquiries, 25);
        expect(result.totalViews, 150);
        verify(() => mockDio.get('/api/seller/analytics')).called(1);
      });

      test('throws exception on network error', () async {
        // Arrange
        when(() => mockDio.get('/api/seller/analytics')).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/api/seller/analytics'),
            error: 'Network error',
          ),
        );

        // Act & Assert
        await expectLater(
          dataSource.getAnalytics(),
          throwsA(isA<NetworkFailure>()),
        );
      });
    });

    group('featureListing', () {
      test('makes POST request to feature a listing', () async {
        // Arrange
        const listingId = 'listing-1';
        when(() => mockDio.post('/api/seller/listings/$listingId/feature'))
            .thenAnswer((_) async => Response(
                  data: {'success': true},
                  statusCode: 200,
                  requestOptions: RequestOptions(
                    path: '/api/seller/listings/$listingId/feature',
                  ),
                ));

        // Act
        await dataSource.featureListing(listingId);

        // Assert
        verify(() => mockDio.post('/api/seller/listings/$listingId/feature'))
            .called(1);
      });

      test('throws exception on network error', () async {
        // Arrange
        when(() => mockDio.post('/api/seller/listings/1/feature')).thenThrow(
          DioException(
            requestOptions:
                RequestOptions(path: '/api/seller/listings/1/feature'),
            error: 'Network error',
          ),
        );

        // Act & Assert
        await expectLater(
          dataSource.featureListing('1'),
          throwsA(isA<NetworkFailure>()),
        );
      });
    });
  });
}
