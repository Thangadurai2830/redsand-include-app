import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/company/domain/entities/company_lead_entity.dart';
import 'package:flutter_app/features/company/domain/entities/lead_status.dart';
import 'package:flutter_app/features/company/domain/usecases/assign_company_lead.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_leads.dart';
import 'package:flutter_app/features/company/presentation/bloc/leads/company_leads_bloc.dart';

class MockGetCompanyLeads extends Mock implements GetCompanyLeads {}
class MockAssignCompanyLead extends Mock implements AssignCompanyLead {}

const _tLeadNew = CompanyLeadEntity(
  id: 'l1', listingId: 'lst1', listingAddress: '1 Main', listingCity: 'Mumbai',
  buyerId: 'b1', buyerName: 'Buyer A', buyerEmail: 'a@x.com',
  buyerPhone: '9000000001', status: LeadStatus.newLead, score: LeadScore.hot,
  assignedTo: null, createdAt: null,
);

const _tLeadContacted = CompanyLeadEntity(
  id: 'l2', listingId: 'lst2', listingAddress: '2 Park', listingCity: 'Pune',
  buyerId: 'b2', buyerName: 'Buyer B', buyerEmail: 'b@x.com',
  buyerPhone: '9000000002', status: LeadStatus.contacted, score: LeadScore.warm,
  assignedTo: null, createdAt: null,
);

const _failure = NetworkFailure(message: 'error');

void main() {
  late MockGetCompanyLeads mockGet;
  late MockAssignCompanyLead mockAssign;

  setUp(() {
    mockGet = MockGetCompanyLeads();
    mockAssign = MockAssignCompanyLead();
    registerFallbackValue(
      const AssignCompanyLeadParams(leadId: '', agentId: ''),
    );
  });

  CompanyLeadsBloc build() => CompanyLeadsBloc(
        getCompanyLeads: mockGet,
        assignCompanyLead: mockAssign,
      );

  // ── initial state ──────────────────────────────────────────────────────────

  test('initial state has correct values', () {
    final state = build().state;
    expect(state.status, CompanyLeadsStatus.initial);
    expect(state.leads, isEmpty);
    expect(state.selectedStatus, isNull);
    expect(state.isLoading, isFalse);
  });

  // ── CompanyLeadsLoadRequested ──────────────────────────────────────────────

  group('CompanyLeadsLoadRequested', () {
    blocTest<CompanyLeadsBloc, CompanyLeadsState>(
      'emits [loading, loaded] with leads on success',
      build: build,
      setUp: () => when(() => mockGet(const NoParams()))
          .thenAnswer((_) async => const Right([_tLeadNew, _tLeadContacted])),
      act: (b) => b.add(const CompanyLeadsLoadRequested()),
      expect: () => [
        isA<CompanyLeadsState>()
            .having((s) => s.status, 'status', CompanyLeadsStatus.loading),
        isA<CompanyLeadsState>()
            .having((s) => s.status, 'status', CompanyLeadsStatus.loaded)
            .having((s) => s.leads, 'leads', [_tLeadNew, _tLeadContacted]),
      ],
    );

    blocTest<CompanyLeadsBloc, CompanyLeadsState>(
      'emits [loading, failure] on error',
      build: build,
      setUp: () => when(() => mockGet(const NoParams()))
          .thenAnswer((_) async => const Left(_failure)),
      act: (b) => b.add(const CompanyLeadsLoadRequested()),
      expect: () => [
        isA<CompanyLeadsState>()
            .having((s) => s.status, 'status', CompanyLeadsStatus.loading),
        isA<CompanyLeadsState>()
            .having((s) => s.status, 'status', CompanyLeadsStatus.failure)
            .having(
                (s) => s.errorMessage, 'errorMessage', 'Failed to load leads'),
      ],
    );
  });

  // ── CompanyLeadsFilterChanged ──────────────────────────────────────────────

  group('CompanyLeadsFilterChanged', () {
    blocTest<CompanyLeadsBloc, CompanyLeadsState>(
      'sets selectedStatus',
      build: build,
      seed: () => const CompanyLeadsState(
        status: CompanyLeadsStatus.loaded,
        leads: [_tLeadNew, _tLeadContacted],
        selectedStatus: null,
        errorMessage: null,
        successMessage: null,
      ),
      act: (b) => b.add(const CompanyLeadsFilterChanged(LeadStatus.contacted)),
      expect: () => [
        isA<CompanyLeadsState>()
            .having((s) => s.selectedStatus, 'selectedStatus',
                LeadStatus.contacted),
      ],
    );

    blocTest<CompanyLeadsBloc, CompanyLeadsState>(
      'clears selectedStatus when null',
      build: build,
      seed: () => const CompanyLeadsState(
        status: CompanyLeadsStatus.loaded,
        leads: [_tLeadNew],
        selectedStatus: LeadStatus.newLead,
        errorMessage: null,
        successMessage: null,
      ),
      act: (b) => b.add(const CompanyLeadsFilterChanged(null)),
      expect: () => [
        isA<CompanyLeadsState>()
            .having((s) => s.selectedStatus, 'selectedStatus', isNull),
      ],
    );
  });

  // ── filteredLeads ──────────────────────────────────────────────────────────

  group('filteredLeads', () {
    test('returns all when selectedStatus is null', () {
      const state = CompanyLeadsState(
        status: CompanyLeadsStatus.loaded,
        leads: [_tLeadNew, _tLeadContacted],
        selectedStatus: null,
        errorMessage: null,
        successMessage: null,
      );
      expect(state.filteredLeads, [_tLeadNew, _tLeadContacted]);
    });

    test('filters by status', () {
      const state = CompanyLeadsState(
        status: CompanyLeadsStatus.loaded,
        leads: [_tLeadNew, _tLeadContacted],
        selectedStatus: LeadStatus.newLead,
        errorMessage: null,
        successMessage: null,
      );
      expect(state.filteredLeads, [_tLeadNew]);
    });

    test('returns empty when no leads match filter', () {
      const state = CompanyLeadsState(
        status: CompanyLeadsStatus.loaded,
        leads: [_tLeadNew],
        selectedStatus: LeadStatus.closed,
        errorMessage: null,
        successMessage: null,
      );
      expect(state.filteredLeads, isEmpty);
    });
  });
}
