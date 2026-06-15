import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/owner/data/models/owner_buyer_interest_model.dart';
import 'package:flutter_app/features/owner/seeker_interactions/data/datasources/seeker_interactions_remote_data_source.dart';
import 'package:flutter_app/features/owner/seeker_interactions/data/models/owner_site_visit_model.dart';
import 'package:flutter_app/features/owner/seeker_interactions/data/repositories/seeker_interactions_repository_impl.dart';
import 'package:flutter_app/features/owner/seeker_interactions/domain/entities/owner_site_visit_entity.dart';

// ─── Fake datasource ─────────────────────────────────────────────────────────

class _FakeDatasource implements SeekerInteractionsRemoteDataSource {
  List<OwnerBuyerInterestModel>? interestsResult;
  List<OwnerSiteVisitModel>? visitsResult;
  OwnerSiteVisitModel? respondResult;

  bool throwDio = false;
  bool throwGeneric = false;

  String? lastRespondVisitId;
  String? lastRespondStatus;

  

  @override
  Future<List<OwnerBuyerInterestModel>> getInterests() async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('oops');
    return interestsResult!;
  }

  @override
  Future<List<OwnerSiteVisitModel>> getSiteVisits() async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('oops');
    return visitsResult!;
  }

  @override
  Future<OwnerSiteVisitModel> respondToSiteVisit(
      String visitId, String response) async {
    lastRespondVisitId = visitId;
    lastRespondStatus = response;
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('oops');
    return respondResult!;
  }
}

// ─── Fixtures ────────────────────────────────────────────────────────────────

OwnerBuyerInterestModel _interest() => OwnerBuyerInterestModel.fromJson(const {
      'id': 'i1',
      'buyer': {'name': 'Bob', 'email': 'b@t.com', 'phone': '8888'},
      'listing': {'id': 'l1', 'title': 'Flat'},
    });

OwnerSiteVisitModel _visit({String status = 'pending'}) =>
    OwnerSiteVisitModel.fromJson({
      'id': 'v1',
      'seeker_name': 'Bob',
      'seeker_phone': '8888',
      'seeker_email': 'b@t.com',
      'listing_id': 'l1',
      'listing_title': 'Flat',
      'visit_time': '10:00 AM',
      'message': 'hello',
      'status': status,
    });

// ─── Tests ───────────────────────────────────────────────────────────────────

void main() {
  late _FakeDatasource ds;
  late SeekerInteractionsRepositoryImpl repo;

  setUp(() {
    ds = _FakeDatasource();
    repo = SeekerInteractionsRepositoryImpl(remoteDataSource: ds);
  });

  // ── getInterests ──────────────────────────────────────────────────────────

  group('getInterests', () {
    test('returns Right(list) on success', () async {
      ds.interestsResult = [_interest()];
      final result = await repo.getInterests();
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (list) => expect(list, hasLength(1)));
    });

    test('returns empty list when datasource returns empty', () async {
      ds.interestsResult = [];
      final result = await repo.getInterests();
      result.fold(
          (_) => fail('expected right'), (list) => expect(list, isEmpty));
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      ds.throwDio = true;
      final result = await repo.getInterests();
      expect(result, const Left(NetworkFailure()));
    });

    test('returns Left(NetworkFailure) on generic exception', () async {
      ds.throwGeneric = true;
      final result = await repo.getInterests();
      expect(result.isLeft(), isTrue);
    });
  });

  // ── getSiteVisits ─────────────────────────────────────────────────────────

  group('getSiteVisits', () {
    test('returns Right(list) on success', () async {
      ds.visitsResult = [_visit()];
      final result = await repo.getSiteVisits();
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (list) => expect(list, hasLength(1)));
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      ds.throwDio = true;
      final result = await repo.getSiteVisits();
      expect(result, const Left(NetworkFailure()));
    });

    test('returns Left(NetworkFailure) on generic exception', () async {
      ds.throwGeneric = true;
      final result = await repo.getSiteVisits();
      expect(result.isLeft(), isTrue);
    });
  });

  // ── respondToSiteVisit ────────────────────────────────────────────────────

  group('respondToSiteVisit', () {
    test('returns Right(visit) on success', () async {
      ds.respondResult = _visit(status: 'accepted');
      final result =
          await repo.respondToSiteVisit('v1', SiteVisitStatus.accepted);
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (v) => expect(v.status, SiteVisitStatus.accepted));
    });

    test('passes correct visitId and status to datasource', () async {
      ds.respondResult = _visit(status: 'declined');
      await repo.respondToSiteVisit('v1', SiteVisitStatus.declined);
      expect(ds.lastRespondVisitId, 'v1');
      expect(ds.lastRespondStatus, 'declined');
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      ds.throwDio = true;
      final result =
          await repo.respondToSiteVisit('v1', SiteVisitStatus.accepted);
      expect(result, const Left(NetworkFailure()));
    });

    test('returns Left(NetworkFailure) on generic exception', () async {
      ds.throwGeneric = true;
      final result =
          await repo.respondToSiteVisit('v1', SiteVisitStatus.accepted);
      expect(result.isLeft(), isTrue);
    });
  });
}
