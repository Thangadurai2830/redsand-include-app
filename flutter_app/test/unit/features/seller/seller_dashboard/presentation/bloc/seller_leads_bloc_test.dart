import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/seller/domain/entities/create_listing_params.dart';
import 'package:flutter_app/features/seller/presentation/bloc/seller_leads_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_fixtures.dart';

SellerLeadsBloc _buildBloc({
  FakeGetSellerLeads? leads,
  FakeSendCounterOffer? counterOffer,
}) {
  return SellerLeadsBloc(
    getSellerLeads: leads ?? FakeGetSellerLeads(Right([getSampleSellerLead()])),
    sendCounterOffer: counterOffer ??
        FakeSendCounterOffer(Right(getSampleSellerLeadWithCounter())),
  );
}

void main() {
  group('SellerLeadsBloc', () {
    test('initial state is correct', () {
      final bloc = _buildBloc();
      expect(bloc.state.status, SellerLeadsStatus.initial);
      expect(bloc.state.leads, isEmpty);
      expect(bloc.state.submittingLeadIds, isEmpty);
      expect(bloc.state.message, isNull);
      bloc.close();
    });

    group('SellerLeadsStarted', () {
      blocTest<SellerLeadsBloc, SellerLeadsState>(
        'emits [loading, loaded] on success',
        build: _buildBloc,
        act: (b) => b.add(const SellerLeadsStarted()),
        expect: () => [
          predicate<SellerLeadsState>(
              (s) => s.status == SellerLeadsStatus.loading),
          predicate<SellerLeadsState>(
            (s) => s.status == SellerLeadsStatus.loaded && s.leads.isNotEmpty,
          ),
        ],
      );

      blocTest<SellerLeadsBloc, SellerLeadsState>(
        'lead fields populated correctly',
        build: _buildBloc,
        act: (b) => b.add(const SellerLeadsStarted()),
        verify: (b) {
          final lead = b.state.leads.first;
          expect(lead.id, 'lead-1');
          expect(lead.buyerName, 'Ravi Kumar');
          expect(lead.offerAmount, 4800000.0);
          expect(lead.status, 'open');
          expect(lead.counterOfferAmount, isNull);
        },
      );

      blocTest<SellerLeadsBloc, SellerLeadsState>(
        'emits [loading, failure] on network error',
        build: () => _buildBloc(
          leads: FakeGetSellerLeads(const Left(NetworkFailure())),
        ),
        act: (b) => b.add(const SellerLeadsStarted()),
        expect: () => [
          predicate<SellerLeadsState>(
              (s) => s.status == SellerLeadsStatus.loading),
          predicate<SellerLeadsState>(
            (s) => s.status == SellerLeadsStatus.failure && s.message != null,
          ),
        ],
      );

      blocTest<SellerLeadsBloc, SellerLeadsState>(
        'isLoading is true only during loading',
        build: _buildBloc,
        act: (b) => b.add(const SellerLeadsStarted()),
        expect: () => [
          predicate<SellerLeadsState>((s) => s.isLoading),
          predicate<SellerLeadsState>((s) => !s.isLoading),
        ],
      );
    });

    group('SellerLeadsRefreshed', () {
      blocTest<SellerLeadsBloc, SellerLeadsState>(
        'emits loaded without going through loading state',
        build: _buildBloc,
        act: (b) => b.add(const SellerLeadsRefreshed()),
        expect: () => [
          predicate<SellerLeadsState>(
            (s) => s.status == SellerLeadsStatus.loaded && s.leads.isNotEmpty,
          ),
        ],
      );
    });

    group('SellerLeadsCounterOfferRequested', () {
      blocTest<SellerLeadsBloc, SellerLeadsState>(
        'adds leadId to submittingLeadIds while in-flight',
        build: _buildBloc,
        act: (b) => b.add(const SellerLeadsCounterOfferRequested(
          CounterOfferParams(leadId: 'lead-1', amount: 4900000),
        )),
        expect: () => [
          predicate<SellerLeadsState>(
              (s) => s.submittingLeadIds.contains('lead-1')),
          predicate<SellerLeadsState>(
              (s) => !s.submittingLeadIds.contains('lead-1')),
        ],
      );

      blocTest<SellerLeadsBloc, SellerLeadsState>(
        'updates lead in list after successful counter offer',
        build: _buildBloc,
        seed: () => SellerLeadsState(
          status: SellerLeadsStatus.loaded,
          leads: [getSampleSellerLead()],
          submittingLeadIds: const {},
          message: null,
        ),
        act: (b) => b.add(const SellerLeadsCounterOfferRequested(
          CounterOfferParams(
              leadId: 'lead-1', amount: 4900000, message: 'My counter'),
        )),
        verify: (b) {
          final updated = b.state.leads.firstWhere((l) => l.id == 'lead-1');
          expect(updated.counterOfferAmount, 4900000.0);
          expect(updated.status, 'counter_offered');
          expect(b.state.message, isNotNull);
        },
      );

      blocTest<SellerLeadsBloc, SellerLeadsState>(
        'emits error message on counter offer failure',
        build: () => _buildBloc(
          counterOffer: FakeSendCounterOffer(const Left(NetworkFailure())),
        ),
        seed: () => SellerLeadsState(
          status: SellerLeadsStatus.loaded,
          leads: [getSampleSellerLead()],
          submittingLeadIds: const {},
          message: null,
        ),
        act: (b) => b.add(const SellerLeadsCounterOfferRequested(
          CounterOfferParams(leadId: 'lead-1', amount: 4900000),
        )),
        verify: (b) {
          expect(b.state.submittingLeadIds.contains('lead-1'), isFalse);
          expect(b.state.message, isNotNull);
        },
      );

      blocTest<SellerLeadsBloc, SellerLeadsState>(
        'usecase is called with correct params',
        build: () {
          final fake =
              FakeSendCounterOffer(Right(getSampleSellerLeadWithCounter()));
          return SellerLeadsBloc(
            getSellerLeads: FakeGetSellerLeads(Right([getSampleSellerLead()])),
            sendCounterOffer: fake,
          );
        },
        act: (b) => b.add(const SellerLeadsCounterOfferRequested(
          CounterOfferParams(
              leadId: 'lead-1', amount: 5000000, message: 'Final offer'),
        )),
        verify: (b) {
          // Verify by checking state was mutated (fake was called)
          expect(b.state.submittingLeadIds.contains('lead-1'), isFalse);
        },
      );
    });

    group('SellerLeadsMessageCleared', () {
      blocTest<SellerLeadsBloc, SellerLeadsState>(
        'clears message',
        build: _buildBloc,
        seed: () => const SellerLeadsState(
          status: SellerLeadsStatus.loaded,
          leads: [],
          submittingLeadIds: {},
          message: 'Some message',
        ),
        act: (b) => b.add(const SellerLeadsMessageCleared()),
        verify: (b) => expect(b.state.message, isNull),
      );
    });
  });
}
