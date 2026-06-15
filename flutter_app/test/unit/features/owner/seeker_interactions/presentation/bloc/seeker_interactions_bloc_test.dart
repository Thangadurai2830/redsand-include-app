import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/owner/domain/entities/owner_buyer_interest_entity.dart';
import 'package:flutter_app/features/owner/seeker_interactions/domain/entities/owner_site_visit_entity.dart';
import 'package:flutter_app/features/owner/seeker_interactions/domain/repositories/seeker_interactions_repository.dart';
import 'package:flutter_app/features/owner/seeker_interactions/domain/usecases/get_owner_seeker_interests.dart';
import 'package:flutter_app/features/owner/seeker_interactions/domain/usecases/get_owner_site_visits.dart';
import 'package:flutter_app/features/owner/seeker_interactions/domain/usecases/respond_to_site_visit.dart';
import 'package:flutter_app/features/owner/seeker_interactions/presentation/bloc/seeker_interactions_bloc.dart';

// ─── Fakes ──────────────────────────────────────────────────────────────────

class _FakeGetInterests implements GetOwnerSeekerInterests {
  final Either<Failure, List<OwnerBuyerInterestEntity>> result;
  _FakeGetInterests(this.result);

  @override
  Future<Either<Failure, List<OwnerBuyerInterestEntity>>> call(
          NoParams params) async =>
      result;

  @override
  SeekerInteractionsRepository get repository => throw UnimplementedError();
}

class _FakeGetVisits implements GetOwnerSiteVisits {
  final Either<Failure, List<OwnerSiteVisitEntity>> result;
  _FakeGetVisits(this.result);

  @override
  Future<Either<Failure, List<OwnerSiteVisitEntity>>> call(
          NoParams params) async =>
      result;

  @override
  SeekerInteractionsRepository get repository => throw UnimplementedError();
}

class _FakeRespond implements RespondToSiteVisit {
  final Either<Failure, OwnerSiteVisitEntity> result;
  _FakeRespond(this.result);

  @override
  Future<Either<Failure, OwnerSiteVisitEntity>> call(
          RespondToSiteVisitParams params) async =>
      result;

  @override
  SeekerInteractionsRepository get repository => throw UnimplementedError();
}

// ─── Fixtures ────────────────────────────────────────────────────────────────

OwnerBuyerInterestEntity _interest() => const OwnerBuyerInterestEntity(
      id: 'i1',
      buyerName: 'Alice',
      listingId: 'l1',
      listingTitle: 'Apartment',
      phone: '9999',
      email: 'a@test.com',
      budget: '20k',
      note: '',
    );

OwnerSiteVisitEntity _visit(
        {SiteVisitStatus status = SiteVisitStatus.pending}) =>
    OwnerSiteVisitEntity(
      id: 'v1',
      seekerName: 'Bob',
      seekerPhone: '8888',
      seekerEmail: 'b@test.com',
      listingId: 'l1',
      listingTitle: 'Apartment',
      visitTime: '10:00 AM',
      message: 'Please confirm',
      status: status,
    );

SeekerInteractionsBloc _buildBloc({
  Either<Failure, List<OwnerBuyerInterestEntity>>? interests,
  Either<Failure, List<OwnerSiteVisitEntity>>? visits,
  Either<Failure, OwnerSiteVisitEntity>? respond,
}) {
  return SeekerInteractionsBloc(
    getOwnerSeekerInterests:
        _FakeGetInterests(interests ?? Right([_interest()])),
    getOwnerSiteVisits: _FakeGetVisits(visits ?? Right([_visit()])),
    respondToSiteVisit: _FakeRespond(
        respond ?? Right(_visit(status: SiteVisitStatus.accepted))),
  );
}

void main() {
  group('SeekerInteractionsBloc', () {
    test('initial state is SeekerInteractionsState.initial', () {
      final bloc = _buildBloc();
      expect(bloc.state.status, SeekerInteractionsStatus.initial);
      expect(bloc.state.interests, isEmpty);
      expect(bloc.state.siteVisits, isEmpty);
      expect(bloc.state.activeTab, SeekerInteractionsTab.interests);
      bloc.close();
    });

    group('SeekerInteractionsStarted', () {
      blocTest<SeekerInteractionsBloc, SeekerInteractionsState>(
        'emits [loading, loaded] on success',
        build: _buildBloc,
        act: (b) => b.add(const SeekerInteractionsStarted()),
        expect: () => [
          predicate<SeekerInteractionsState>(
              (s) => s.status == SeekerInteractionsStatus.loading),
          predicate<SeekerInteractionsState>((s) =>
              s.status == SeekerInteractionsStatus.loaded &&
              s.interests.isNotEmpty &&
              s.siteVisits.isNotEmpty),
        ],
      );

      blocTest<SeekerInteractionsBloc, SeekerInteractionsState>(
        'emits failure when interests fail',
        build: () => _buildBloc(interests: const Left(NetworkFailure())),
        act: (b) => b.add(const SeekerInteractionsStarted()),
        expect: () => [
          predicate<SeekerInteractionsState>(
              (s) => s.status == SeekerInteractionsStatus.loading),
          predicate<SeekerInteractionsState>(
              (s) => s.status == SeekerInteractionsStatus.failure),
        ],
      );
    });

    group('SeekerInteractionsRefreshed', () {
      blocTest<SeekerInteractionsBloc, SeekerInteractionsState>(
        'loads data without loading state',
        build: _buildBloc,
        act: (b) => b.add(const SeekerInteractionsRefreshed()),
        expect: () => [
          predicate<SeekerInteractionsState>(
              (s) => s.status == SeekerInteractionsStatus.loaded),
        ],
      );
    });

    group('SeekerInteractionsTabChanged', () {
      blocTest<SeekerInteractionsBloc, SeekerInteractionsState>(
        'switches to siteVisits tab',
        build: _buildBloc,
        act: (b) => b.add(const SeekerInteractionsTabChanged(
            SeekerInteractionsTab.siteVisits)),
        expect: () => [
          predicate<SeekerInteractionsState>(
              (s) => s.activeTab == SeekerInteractionsTab.siteVisits),
        ],
      );
    });

    group('SeekerInteractionsVisitResponded', () {
      blocTest<SeekerInteractionsBloc, SeekerInteractionsState>(
        'updates visit status and emits success message on accept',
        build: _buildBloc,
        act: (b) async {
          b.add(const SeekerInteractionsStarted());
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(const SeekerInteractionsVisitResponded(
            visitId: 'v1',
            response: SiteVisitStatus.accepted,
          ));
        },
        expect: () => [
          predicate<SeekerInteractionsState>(
              (s) => s.status == SeekerInteractionsStatus.loading),
          predicate<SeekerInteractionsState>(
              (s) => s.status == SeekerInteractionsStatus.loaded),
          predicate<SeekerInteractionsState>(
              (s) => s.respondingVisitIds.contains('v1')),
          predicate<SeekerInteractionsState>((s) =>
              s.status == SeekerInteractionsStatus.loaded &&
              !s.respondingVisitIds.contains('v1') &&
              s.message != null &&
              s.message!.contains('accepted')),
        ],
      );

      blocTest<SeekerInteractionsBloc, SeekerInteractionsState>(
        'emits failure message on respond error',
        build: () => _buildBloc(respond: const Left(NetworkFailure())),
        act: (b) async {
          b.add(const SeekerInteractionsStarted());
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(const SeekerInteractionsVisitResponded(
            visitId: 'v1',
            response: SiteVisitStatus.declined,
          ));
        },
        expect: () => [
          predicate<SeekerInteractionsState>(
              (s) => s.status == SeekerInteractionsStatus.loading),
          predicate<SeekerInteractionsState>(
              (s) => s.status == SeekerInteractionsStatus.loaded),
          predicate<SeekerInteractionsState>(
              (s) => s.respondingVisitIds.contains('v1')),
          predicate<SeekerInteractionsState>((s) =>
              s.status == SeekerInteractionsStatus.failure &&
              !s.respondingVisitIds.contains('v1') &&
              s.message != null),
        ],
      );
    });

    group('pendingVisits getter', () {
      test('returns only pending visits', () async {
        final bloc = _buildBloc(
          visits: Right([
            _visit(status: SiteVisitStatus.pending),
            _visit(status: SiteVisitStatus.accepted),
          ]),
        );
        bloc.add(const SeekerInteractionsStarted());
        await Future.delayed(const Duration(milliseconds: 50));
        expect(bloc.state.pendingVisits.length, 1);
        expect(bloc.state.pendingVisits.first.status, SiteVisitStatus.pending);
        await bloc.close();
      });
    });

    group('SeekerInteractionsMessageCleared', () {
      blocTest<SeekerInteractionsBloc, SeekerInteractionsState>(
        'clears message',
        build: _buildBloc,
        seed: () =>
            const SeekerInteractionsState.initial().copyWith(message: 'test'),
        act: (b) => b.add(const SeekerInteractionsMessageCleared()),
        expect: () => [
          predicate<SeekerInteractionsState>((s) => s.message == null),
        ],
      );
    });
  });

  group('SiteVisitStatus extensions', () {
    test('canRespond is only true for pending', () {
      expect(SiteVisitStatus.pending.canRespond, isTrue);
      expect(SiteVisitStatus.accepted.canRespond, isFalse);
      expect(SiteVisitStatus.declined.canRespond, isFalse);
    });

    test('siteVisitStatusFromApi parses correctly', () {
      expect(siteVisitStatusFromApi('accepted'), SiteVisitStatus.accepted);
      expect(siteVisitStatusFromApi('approved'), SiteVisitStatus.accepted);
      expect(siteVisitStatusFromApi('declined'), SiteVisitStatus.declined);
      expect(siteVisitStatusFromApi('rejected'), SiteVisitStatus.declined);
      expect(siteVisitStatusFromApi('completed'), SiteVisitStatus.completed);
      expect(siteVisitStatusFromApi(null), SiteVisitStatus.pending);
    });
  });
}
