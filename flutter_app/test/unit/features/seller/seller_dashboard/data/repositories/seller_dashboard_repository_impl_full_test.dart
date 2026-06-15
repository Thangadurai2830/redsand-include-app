import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/seller/data/datasources/seller_dashboard_remote_data_source.dart';
import 'package:flutter_app/features/seller/data/repositories/seller_dashboard_repository_impl.dart';
import 'package:flutter_app/features/seller/domain/entities/create_listing_params.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../test_fixtures.dart';

class MockSellerDashboardRemoteDataSource extends Mock
    implements SellerDashboardRemoteDataSource {}

void main() {
  late MockSellerDashboardRemoteDataSource mock;
  late SellerDashboardRepositoryImpl repo;

  setUp(() {
    mock = MockSellerDashboardRemoteDataSource();
    repo = SellerDashboardRepositoryImpl(remoteDataSource: mock);
  });

  // ── helper ────────────────────────────────────────────────────────────────
  

  // ── getSellerProfile ──────────────────────────────────────────────────────
  group('getSellerProfile', () {
    test('returns Right(profile) on success', () async {
      when(() => mock.getSellerProfile())
          .thenAnswer((_) async => getSampleSellerProfileModel());
      final result = await repo.getSellerProfile();
      expect(result.isRight(), isTrue);
      result.fold(
          (_) => fail('expected right'), (p) => expect(p.id, 'seller-1'));
      verify(() => mock.getSellerProfile()).called(1);
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      when(() => mock.getSellerProfile()).thenThrow(const NetworkFailure());
      final result = await repo.getSellerProfile();
      expect(result, const Left(NetworkFailure()));
    });

    test('returns Left(ParseFailure) on generic exception', () async {
      when(() => mock.getSellerProfile()).thenThrow(Exception('boom'));
      final result = await repo.getSellerProfile();
      expect(result.isLeft(), isTrue);
      result.fold((f) => expect(f, isA<ParseFailure>()), (_) => fail('expected Left'));
    });
  });

  // ── getListings ───────────────────────────────────────────────────────────
  group('getListings', () {
    test('returns Right with listings on success', () async {
      when(() => mock.getListings())
          .thenAnswer((_) async => [getSampleSellerListingModel()]);
      final result = await repo.getListings();
      expect(result.isRight(), isTrue);
      result.fold(
          (_) => fail('expected right'), (l) => expect(l.first.id, '1'));
    });

    test('returns Left on DioException', () async {
      when(() => mock.getListings())
          .thenThrow(const NetworkFailure());
      expect((await repo.getListings()).isLeft(), isTrue);
    });
  });

  // ── createListing ─────────────────────────────────────────────────────────
  group('createListing', () {
    const params = CreateListingParams(
      title: 'New',
      description: '',
      locality: 'L',
      city: 'C',
      state: 'S',
      price: 100,
      bedrooms: 2,
      bathrooms: 1,
      areaSqFt: 800,
      propertyType: 'Apartment',
    );

    test('returns Right(detail) on success', () async {
      when(() => mock.createListing(params))
          .thenAnswer((_) async => getSampleSellerListingDetailModel());
      final result = await repo.createListing(params);
      expect(result.isRight(), isTrue);
    });

    test('returns Left on DioException', () async {
      when(() => mock.createListing(params))
          .thenThrow(const NetworkFailure());
      expect((await repo.createListing(params)).isLeft(), isTrue);
    });
  });

  // ── getListingDetail ──────────────────────────────────────────────────────
  group('getListingDetail', () {
    test('returns Right(detail) on success', () async {
      when(() => mock.getListingDetail('1'))
          .thenAnswer((_) async => getSampleSellerListingDetailModel());
      final result = await repo.getListingDetail('1');
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected right'), (d) => expect(d.id, '1'));
      verify(() => mock.getListingDetail('1')).called(1);
    });

    test('returns Left on DioException', () async {
      when(() => mock.getListingDetail('1'))
          .thenThrow(const NetworkFailure());
      expect((await repo.getListingDetail('1')).isLeft(), isTrue);
    });
  });

  // ── updateListing ─────────────────────────────────────────────────────────
  group('updateListing', () {
    const params = UpdateListingParams(listingId: '1', title: 'Updated');

    test('returns Right(detail) on success', () async {
      when(() => mock.updateListing(params))
          .thenAnswer((_) async => getSampleSellerListingDetailModel());
      final result = await repo.updateListing(params);
      expect(result.isRight(), isTrue);
    });

    test('returns Left on DioException', () async {
      when(() => mock.updateListing(params))
          .thenThrow(const NetworkFailure());
      expect((await repo.updateListing(params)).isLeft(), isTrue);
    });
  });

  // ── deleteListing ─────────────────────────────────────────────────────────
  group('deleteListing', () {
    test('returns Right(null) on success', () async {
      when(() => mock.deleteListing('1')).thenAnswer((_) async {});
      final result = await repo.deleteListing('1');
      expect(result, const Right<Failure, void>(null));
      verify(() => mock.deleteListing('1')).called(1);
    });

    test('returns Left on DioException', () async {
      when(() => mock.deleteListing('1'))
          .thenThrow(const NetworkFailure());
      expect((await repo.deleteListing('1')).isLeft(), isTrue);
    });

    test('returns Left on generic exception', () async {
      when(() => mock.deleteListing('1')).thenThrow(Exception('err'));
      expect((await repo.deleteListing('1')).isLeft(), isTrue);
    });
  });

  // ── uploadListingMedia ────────────────────────────────────────────────────
  group('uploadListingMedia', () {
    const params =
        UploadListingMediaParams(listingId: '1', filePath: '/tmp/photo.jpg');

    test('returns Right(detail) on success', () async {
      when(() => mock.uploadListingMedia(params))
          .thenAnswer((_) async => getSampleSellerListingDetailModel());
      final result = await repo.uploadListingMedia(params);
      expect(result.isRight(), isTrue);
    });

    test('returns Left on DioException', () async {
      when(() => mock.uploadListingMedia(params))
          .thenThrow(const NetworkFailure());
      expect((await repo.uploadListingMedia(params)).isLeft(), isTrue);
    });
  });

  // ── deleteListingMedia ────────────────────────────────────────────────────
  group('deleteListingMedia', () {
    const params = DeleteListingMediaParams(listingId: '1', mediaId: 'm-1');

    test('returns Right(null) on success', () async {
      when(() => mock.deleteListingMedia(params)).thenAnswer((_) async {});
      final result = await repo.deleteListingMedia(params);
      expect(result, const Right<Failure, void>(null));
    });

    test('returns Left on DioException', () async {
      when(() => mock.deleteListingMedia(params))
          .thenThrow(const NetworkFailure());
      expect((await repo.deleteListingMedia(params)).isLeft(), isTrue);
    });
  });

  // ── getLeads ──────────────────────────────────────────────────────────────
  group('getLeads', () {
    test('returns Right(leads) on success', () async {
      when(() => mock.getLeads())
          .thenAnswer((_) async => [getSampleSellerLeadModel()]);
      final result = await repo.getLeads();
      expect(result.isRight(), isTrue);
      result.fold(
          (_) => fail('expected right'), (l) => expect(l.first.id, 'lead-1'));
      verify(() => mock.getLeads()).called(1);
    });

    test('returns Right with empty list', () async {
      when(() => mock.getLeads()).thenAnswer((_) async => []);
      final result = await repo.getLeads();
      result.fold((_) => fail('expected right'), (l) => expect(l, isEmpty));
    });

    test('returns Left on DioException', () async {
      when(() => mock.getLeads()).thenThrow(const NetworkFailure());
      expect((await repo.getLeads()).isLeft(), isTrue);
    });
  });

  // ── sendCounterOffer ──────────────────────────────────────────────────────
  group('sendCounterOffer', () {
    const params =
        CounterOfferParams(leadId: 'lead-1', amount: 4900000, message: 'OK');

    test('returns Right(lead) on success', () async {
      when(() => mock.sendCounterOffer(params))
          .thenAnswer((_) async => getSampleSellerLeadModel());
      final result = await repo.sendCounterOffer(params);
      expect(result.isRight(), isTrue);
      verify(() => mock.sendCounterOffer(params)).called(1);
    });

    test('returns Left on DioException', () async {
      when(() => mock.sendCounterOffer(params))
          .thenThrow(const NetworkFailure());
      expect((await repo.sendCounterOffer(params)).isLeft(), isTrue);
    });

    test('returns Left on generic exception', () async {
      when(() => mock.sendCounterOffer(params)).thenThrow(Exception('err'));
      expect((await repo.sendCounterOffer(params)).isLeft(), isTrue);
    });
  });

  // ── getAnalytics ──────────────────────────────────────────────────────────
  group('getAnalytics', () {
    test('returns Right(analytics) on success', () async {
      when(() => mock.getAnalytics())
          .thenAnswer((_) async => getSampleSellerAnalyticsModel());
      final result = await repo.getAnalytics();
      expect(result.isRight(), isTrue);
      result.fold(
          (_) => fail('expected right'), (a) => expect(a.totalListings, 10));
    });

    test('returns Left on DioException', () async {
      when(() => mock.getAnalytics())
          .thenThrow(const NetworkFailure());
      expect((await repo.getAnalytics()).isLeft(), isTrue);
    });
  });

  // ── getInquiries (legacy) ─────────────────────────────────────────────────
  group('getInquiries', () {
    test('returns Right(inquiries) on success', () async {
      when(() => mock.getInquiries())
          .thenAnswer((_) async => [getSampleSellerInquiryModel()]);
      final result = await repo.getInquiries();
      expect(result.isRight(), isTrue);
      result.fold(
          (_) => fail('expected right'), (i) => expect(i.first.id, 'inq-1'));
    });

    test('returns Left on DioException', () async {
      when(() => mock.getInquiries())
          .thenThrow(const NetworkFailure());
      expect((await repo.getInquiries()).isLeft(), isTrue);
    });
  });

  // ── featureListing (legacy) ───────────────────────────────────────────────
  group('featureListing', () {
    test('returns Right(null) on success', () async {
      when(() => mock.featureListing('1')).thenAnswer((_) async {});
      final result = await repo.featureListing('1');
      expect(result, const Right<Failure, void>(null));
    });

    test('returns Left on DioException', () async {
      when(() => mock.featureListing('1'))
          .thenThrow(const NetworkFailure());
      expect((await repo.featureListing('1')).isLeft(), isTrue);
    });
  });
}
