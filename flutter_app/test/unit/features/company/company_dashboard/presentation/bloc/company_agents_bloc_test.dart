import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/company/domain/entities/company_agent_entity.dart';
import 'package:flutter_app/features/company/domain/usecases/add_company_agent.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_agents.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_agent.dart';
import 'package:flutter_app/features/company/presentation/bloc/agents/company_agents_bloc.dart';

class MockGetCompanyAgents extends Mock implements GetCompanyAgents {}
class MockAddCompanyAgent extends Mock implements AddCompanyAgent {}
class MockUpdateCompanyAgent extends Mock implements UpdateCompanyAgent {}

const _tAgent1 = CompanyAgentEntity(
  id: 'a1', companyId: 'c1', name: 'Agent One',
  email: 'one@test.com', phone: '9000000001',
  isActive: true, createdAt: null,
);

const _tAgent2 = CompanyAgentEntity(
  id: 'a2', companyId: 'c1', name: 'Agent Two',
  email: 'two@test.com', phone: '9000000002',
  isActive: false, createdAt: null,
);

const _failure = NetworkFailure(message: 'error');

void main() {
  late MockGetCompanyAgents mockGet;
  late MockAddCompanyAgent mockAdd;
  late MockUpdateCompanyAgent mockUpdate;

  setUp(() {
    mockGet = MockGetCompanyAgents();
    mockAdd = MockAddCompanyAgent();
    mockUpdate = MockUpdateCompanyAgent();
    registerFallbackValue(
      const AddCompanyAgentParams(name: '', email: '', phone: ''),
    );
    registerFallbackValue(
      const UpdateCompanyAgentParams(id: ''),
    );
  });

  CompanyAgentsBloc build() => CompanyAgentsBloc(
        getCompanyAgents: mockGet,
        addCompanyAgent: mockAdd,
        updateCompanyAgent: mockUpdate,
      );

  // ── initial state ──────────────────────────────────────────────────────────

  test('initial state is CompanyAgentsState.initial', () {
    final state = build().state;
    expect(state.status, CompanyAgentsStatus.initial);
    expect(state.agents, isEmpty);
    expect(state.isLoading, isFalse);
    expect(state.activeCount, 0);
  });

  // ── CompanyAgentsLoadRequested ─────────────────────────────────────────────

  group('CompanyAgentsLoadRequested', () {
    blocTest<CompanyAgentsBloc, CompanyAgentsState>(
      'emits [loading, loaded] with agents on success',
      build: build,
      setUp: () => when(() => mockGet(const NoParams()))
          .thenAnswer((_) async => const Right([_tAgent1, _tAgent2])),
      act: (b) => b.add(const CompanyAgentsLoadRequested()),
      expect: () => [
        isA<CompanyAgentsState>()
            .having((s) => s.status, 'status', CompanyAgentsStatus.loading),
        isA<CompanyAgentsState>()
            .having((s) => s.status, 'status', CompanyAgentsStatus.loaded)
            .having((s) => s.agents, 'agents', [_tAgent1, _tAgent2]),
      ],
    );

    blocTest<CompanyAgentsBloc, CompanyAgentsState>(
      'emits [loading, failure] on error',
      build: build,
      setUp: () => when(() => mockGet(const NoParams()))
          .thenAnswer((_) async => const Left(_failure)),
      act: (b) => b.add(const CompanyAgentsLoadRequested()),
      expect: () => [
        isA<CompanyAgentsState>()
            .having((s) => s.status, 'status', CompanyAgentsStatus.loading),
        isA<CompanyAgentsState>()
            .having((s) => s.status, 'status', CompanyAgentsStatus.failure)
            .having((s) => s.errorMessage, 'errorMessage', 'Failed to load agents'),
      ],
    );
  });

  // ── CompanyAgentAddRequested ───────────────────────────────────────────────

  group('CompanyAgentAddRequested', () {
    blocTest<CompanyAgentsBloc, CompanyAgentsState>(
      'emits [saving, loaded] appending agent on success',
      build: build,
      seed: () => const CompanyAgentsState(
        status: CompanyAgentsStatus.loaded,
        agents: [_tAgent1],
        errorMessage: null,
        successMessage: null,
      ),
      setUp: () => when(() => mockAdd(any()))
          .thenAnswer((_) async => const Right(_tAgent2)),
      act: (b) => b.add(const CompanyAgentAddRequested(
          name: 'Agent Two', email: 'two@test.com', phone: '9000000002')),
      expect: () => [
        isA<CompanyAgentsState>()
            .having((s) => s.status, 'status', CompanyAgentsStatus.saving),
        isA<CompanyAgentsState>()
            .having((s) => s.status, 'status', CompanyAgentsStatus.loaded)
            .having((s) => s.agents, 'agents', [_tAgent1, _tAgent2])
            .having(
                (s) => s.successMessage, 'successMessage', 'Agent "Agent Two" added'),
      ],
    );

    blocTest<CompanyAgentsBloc, CompanyAgentsState>(
      'emits [saving, failure] on error',
      build: build,
      setUp: () => when(() => mockAdd(any()))
          .thenAnswer((_) async => const Left(_failure)),
      act: (b) => b.add(const CompanyAgentAddRequested(
          name: 'X', email: 'x@x.com', phone: '0')),
      expect: () => [
        isA<CompanyAgentsState>()
            .having((s) => s.status, 'status', CompanyAgentsStatus.saving),
        isA<CompanyAgentsState>()
            .having((s) => s.status, 'status', CompanyAgentsStatus.failure)
            .having((s) => s.errorMessage, 'errorMessage', 'Failed to add agent'),
      ],
    );
  });

  // ── state helpers ──────────────────────────────────────────────────────────

  group('activeCount', () {
    test('counts only active agents', () {
      const state = CompanyAgentsState(
        status: CompanyAgentsStatus.loaded,
        agents: [_tAgent1, _tAgent2],
        errorMessage: null,
        successMessage: null,
      );
      expect(state.activeCount, 1);
    });
  });

  group('isLoading', () {
    test('true when saving', () {
      expect(
        const CompanyAgentsState(
          status: CompanyAgentsStatus.saving,
          agents: [],
          errorMessage: null,
          successMessage: null,
        ).isLoading,
        isTrue,
      );
    });

    test('false when loaded', () {
      expect(
        const CompanyAgentsState(
          status: CompanyAgentsStatus.loaded,
          agents: [],
          errorMessage: null,
          successMessage: null,
        ).isLoading,
        isFalse,
      );
    });
  });
}
