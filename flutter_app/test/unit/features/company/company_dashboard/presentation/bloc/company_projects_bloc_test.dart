import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/company/domain/entities/company_project_entity.dart';
import 'package:flutter_app/features/company/domain/entities/project_status.dart';
import 'package:flutter_app/features/company/domain/usecases/create_company_project.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_project.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_projects.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_project.dart';
import 'package:flutter_app/features/company/presentation/bloc/projects/company_projects_bloc.dart';

class MockGetCompanyProjects extends Mock implements GetCompanyProjects {}
class MockGetCompanyProject extends Mock implements GetCompanyProject {}
class MockCreateCompanyProject extends Mock implements CreateCompanyProject {}
class MockUpdateCompanyProject extends Mock implements UpdateCompanyProject {}

const _tProjectA = CompanyProjectEntity(
  id: 'proj1', companyId: 'c1', name: 'Project A', description: '',
  launchDate: null, phase: '', status: ProjectStatus.upcoming,
  units: [], createdAt: null,
);

const _tProjectB = CompanyProjectEntity(
  id: 'proj2', companyId: 'c1', name: 'Project B', description: '',
  launchDate: null, phase: '', status: ProjectStatus.ongoing,
  units: [], createdAt: null,
);

const _tProjectUpdated = CompanyProjectEntity(
  id: 'proj1', companyId: 'c1', name: 'Project A Updated', description: '',
  launchDate: null, phase: '', status: ProjectStatus.completed,
  units: [], createdAt: null,
);

const _failure = NetworkFailure(message: 'error');

void main() {
  late MockGetCompanyProjects mockGetAll;
  late MockGetCompanyProject mockGetOne;
  late MockCreateCompanyProject mockCreate;
  late MockUpdateCompanyProject mockUpdate;

  setUp(() {
    mockGetAll = MockGetCompanyProjects();
    mockGetOne = MockGetCompanyProject();
    mockCreate = MockCreateCompanyProject();
    mockUpdate = MockUpdateCompanyProject();
    registerFallbackValue(
      const CreateCompanyProjectParams(name: ''),
    );
    registerFallbackValue(
      const UpdateCompanyProjectParams(id: ''),
    );
  });

  CompanyProjectsBloc build() => CompanyProjectsBloc(
        getCompanyProjects: mockGetAll,
        getCompanyProject: mockGetOne,
        createCompanyProject: mockCreate,
        updateCompanyProject: mockUpdate,
      );

  // ── initial state ──────────────────────────────────────────────────────────

  test('initial state is CompanyProjectsState.initial', () {
    final state = build().state;
    expect(state.status, CompanyProjectsStatus.initial);
    expect(state.projects, isEmpty);
    expect(state.selectedProject, isNull);
    expect(state.selectedStatus, isNull);
    expect(state.isLoading, isFalse);
  });

  // ── CompanyProjectsLoadRequested ───────────────────────────────────────────

  group('CompanyProjectsLoadRequested', () {
    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'emits [loading, loaded] with projects on success',
      build: build,
      setUp: () => when(() => mockGetAll(const NoParams()))
          .thenAnswer((_) async => const Right([_tProjectA, _tProjectB])),
      act: (b) => b.add(const CompanyProjectsLoadRequested()),
      expect: () => [
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.loading),
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.loaded)
            .having((s) => s.projects, 'projects', [_tProjectA, _tProjectB]),
      ],
    );

    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'emits [loading, failure] on error',
      build: build,
      setUp: () => when(() => mockGetAll(const NoParams()))
          .thenAnswer((_) async => const Left(_failure)),
      act: (b) => b.add(const CompanyProjectsLoadRequested()),
      expect: () => [
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.loading),
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.failure)
            .having(
                (s) => s.errorMessage, 'errorMessage', 'Failed to load projects'),
      ],
    );
  });

  // ── CompanyProjectDetailRequested ──────────────────────────────────────────

  group('CompanyProjectDetailRequested', () {
    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'emits [loading, loaded] with updated project in list',
      build: build,
      seed: () => const CompanyProjectsState(
        status: CompanyProjectsStatus.loaded,
        projects: [_tProjectA, _tProjectB],
        selectedProject: null,
        selectedStatus: null,
        errorMessage: null,
        successMessage: null,
      ),
      setUp: () => when(() => mockGetOne('proj1'))
          .thenAnswer((_) async => const Right(_tProjectUpdated)),
      act: (b) => b.add(const CompanyProjectDetailRequested('proj1')),
      expect: () => [
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.loading),
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.loaded)
            .having((s) => s.selectedProject, 'selectedProject', _tProjectUpdated)
            .having(
                (s) => s.projects.first.name,
                'updated project name',
                'Project A Updated'),
      ],
    );

    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'emits [loading, failure] on error',
      build: build,
      setUp: () => when(() => mockGetOne(any()))
          .thenAnswer((_) async => const Left(_failure)),
      act: (b) => b.add(const CompanyProjectDetailRequested('proj1')),
      expect: () => [
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.loading),
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.failure),
      ],
    );
  });

  // ── CompanyProjectCreateRequested ──────────────────────────────────────────

  group('CompanyProjectCreateRequested', () {
    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'emits [saving, loaded] appending new project on success',
      build: build,
      seed: () => const CompanyProjectsState(
        status: CompanyProjectsStatus.loaded,
        projects: [_tProjectA],
        selectedProject: null,
        selectedStatus: null,
        errorMessage: null,
        successMessage: null,
      ),
      setUp: () => when(() => mockCreate(any()))
          .thenAnswer((_) async => const Right(_tProjectB)),
      act: (b) => b.add(const CompanyProjectCreateRequested(name: 'Project B')),
      expect: () => [
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.saving),
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.loaded)
            .having((s) => s.projects, 'projects', [_tProjectA, _tProjectB])
            .having((s) => s.successMessage, 'successMessage',
                'Project "Project B" created'),
      ],
    );

    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'emits [saving, failure] on error',
      build: build,
      setUp: () => when(() => mockCreate(any()))
          .thenAnswer((_) async => const Left(_failure)),
      act: (b) => b.add(const CompanyProjectCreateRequested(name: 'X')),
      expect: () => [
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.saving),
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.failure),
      ],
    );
  });

  // ── CompanyProjectUpdateRequested ──────────────────────────────────────────

  group('CompanyProjectUpdateRequested', () {
    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'emits [saving, loaded] replacing updated project in list',
      build: build,
      seed: () => const CompanyProjectsState(
        status: CompanyProjectsStatus.loaded,
        projects: [_tProjectA, _tProjectB],
        selectedProject: null,
        selectedStatus: null,
        errorMessage: null,
        successMessage: null,
      ),
      setUp: () => when(() => mockUpdate(any()))
          .thenAnswer((_) async => const Right(_tProjectUpdated)),
      act: (b) => b.add(const CompanyProjectUpdateRequested(
          id: 'proj1', name: 'Project A Updated')),
      expect: () => [
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.saving),
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.loaded)
            .having((s) => s.projects.first.name, 'updated name',
                'Project A Updated')
            .having(
                (s) => s.successMessage, 'successMessage', 'Project updated'),
      ],
    );

    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'emits [saving, failure] on error',
      build: build,
      setUp: () => when(() => mockUpdate(any()))
          .thenAnswer((_) async => const Left(_failure)),
      act: (b) =>
          b.add(const CompanyProjectUpdateRequested(id: 'proj1')),
      expect: () => [
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.saving),
        isA<CompanyProjectsState>()
            .having((s) => s.status, 'status', CompanyProjectsStatus.failure),
      ],
    );
  });

  // ── CompanyProjectsFilterChanged ───────────────────────────────────────────

  group('CompanyProjectsFilterChanged', () {
    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'sets selectedStatus to filter value',
      build: build,
      seed: () => const CompanyProjectsState(
        status: CompanyProjectsStatus.loaded,
        projects: [_tProjectA, _tProjectB],
        selectedProject: null,
        selectedStatus: null,
        errorMessage: null,
        successMessage: null,
      ),
      act: (b) =>
          b.add(const CompanyProjectsFilterChanged(ProjectStatus.ongoing)),
      expect: () => [
        isA<CompanyProjectsState>()
            .having((s) => s.selectedStatus, 'selectedStatus',
                ProjectStatus.ongoing),
      ],
    );

    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'clears selectedStatus when null passed',
      build: build,
      seed: () => const CompanyProjectsState(
        status: CompanyProjectsStatus.loaded,
        projects: [_tProjectA],
        selectedProject: null,
        selectedStatus: ProjectStatus.ongoing,
        errorMessage: null,
        successMessage: null,
      ),
      act: (b) => b.add(const CompanyProjectsFilterChanged(null)),
      expect: () => [
        isA<CompanyProjectsState>()
            .having((s) => s.selectedStatus, 'selectedStatus', isNull),
      ],
    );
  });

  // ── filteredProjects ───────────────────────────────────────────────────────

  group('filteredProjects', () {
    test('returns all projects when selectedStatus is null', () {
      const state = CompanyProjectsState(
        status: CompanyProjectsStatus.loaded,
        projects: [_tProjectA, _tProjectB],
        selectedProject: null,
        selectedStatus: null,
        errorMessage: null,
        successMessage: null,
      );
      expect(state.filteredProjects, [_tProjectA, _tProjectB]);
    });

    test('filters by selectedStatus', () {
      const state = CompanyProjectsState(
        status: CompanyProjectsStatus.loaded,
        projects: [_tProjectA, _tProjectB],
        selectedProject: null,
        selectedStatus: ProjectStatus.ongoing,
        errorMessage: null,
        successMessage: null,
      );
      expect(state.filteredProjects, [_tProjectB]);
    });
  });
}
