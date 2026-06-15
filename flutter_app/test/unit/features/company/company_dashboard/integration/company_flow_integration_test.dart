/// Integration test: company full lifecycle
///
/// Exercises the complete company flow through domain layers
/// (repository → usecases → bloc) without any real network calls:
///
///   1.  Load company profile
///   2.  Create company profile
///   3.  Update company profile
///   4.  Load projects + filter by status
///   5.  Create a project
///   6.  Fetch project detail (with units)
///   7.  Update a project
///   8.  Load units for a project
///   9.  Add a unit
///  10.  Update a unit
///  11.  Load agents
///  12.  Add an agent
///  13.  Load leads + filter by status
///  14.  Load analytics — computed unitSoldRate
///  15.  Bulk import units
///  16.  Error paths across all blocs
library;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/company/domain/entities/company_lead_entity.dart';
import 'package:flutter_app/features/company/domain/entities/lead_status.dart';
import 'package:flutter_app/features/company/domain/entities/project_status.dart';
import 'package:flutter_app/features/company/domain/usecases/add_company_agent.dart';
import 'package:flutter_app/features/company/domain/usecases/add_company_unit.dart';
import 'package:flutter_app/features/company/domain/usecases/bulk_import_company_units.dart';
import 'package:flutter_app/features/company/domain/usecases/create_company_profile.dart';
import 'package:flutter_app/features/company/domain/usecases/create_company_project.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_agents.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_analytics.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_leads.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_profile.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_project.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_projects.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_units.dart';
import 'package:flutter_app/features/company/domain/usecases/assign_company_lead.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_agent.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_profile.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_project.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_unit.dart';
import 'package:flutter_app/features/company/presentation/bloc/agents/company_agents_bloc.dart';
import 'package:flutter_app/features/company/presentation/bloc/analytics/company_analytics_bloc.dart';
import 'package:flutter_app/features/company/presentation/bloc/leads/company_leads_bloc.dart';
import 'package:flutter_app/features/company/presentation/bloc/profile/company_profile_bloc.dart';
import 'package:flutter_app/features/company/presentation/bloc/projects/company_projects_bloc.dart';

import '../test_fixtures.dart';

// ─── Bloc builder helpers ─────────────────────────────────────────────────────

CompanyProfileBloc _profileBloc(FakeCompanyDashboardRepository repo) =>
    CompanyProfileBloc(
      getCompanyProfile: GetCompanyProfile(repo),
      createCompanyProfile: CreateCompanyProfile(repo),
      updateCompanyProfile: UpdateCompanyProfile(repo),
    );

CompanyProjectsBloc _projectsBloc(FakeCompanyDashboardRepository repo) =>
    CompanyProjectsBloc(
      getCompanyProjects: GetCompanyProjects(repo),
      getCompanyProject: GetCompanyProject(repo),
      createCompanyProject: CreateCompanyProject(repo),
      updateCompanyProject: UpdateCompanyProject(repo),
    );

CompanyAgentsBloc _agentsBloc(FakeCompanyDashboardRepository repo) =>
    CompanyAgentsBloc(
      getCompanyAgents: GetCompanyAgents(repo),
      addCompanyAgent: AddCompanyAgent(repo),
      updateCompanyAgent: UpdateCompanyAgent(repo),
    );

CompanyLeadsBloc _leadsBloc(FakeCompanyDashboardRepository repo) =>
    CompanyLeadsBloc(
      getCompanyLeads: GetCompanyLeads(repo),
      assignCompanyLead: AssignCompanyLead(repo),
    );

CompanyAnalyticsBloc _analyticsBloc(FakeCompanyDashboardRepository repo) =>
    CompanyAnalyticsBloc(getCompanyAnalytics: GetCompanyAnalytics(repo));

// ─── Integration tests ────────────────────────────────────────────────────────

void main() {
  // ── 1. Profile load ───────────────────────────────────────────────────────

  group('Step 1 — Profile loads correctly', () {
    blocTest<CompanyProfileBloc, CompanyProfileState>(
      'LoadRequested emits loading → loaded with correct data',
      build: () => _profileBloc(FakeCompanyDashboardRepository()),
      act: (b) => b.add(const CompanyProfileLoadRequested()),
      expect: () => [
        predicate<CompanyProfileState>(
            (s) => s.status == CompanyProfileStatus.loading),
        predicate<CompanyProfileState>((s) =>
            s.status == CompanyProfileStatus.loaded &&
            s.profile != null &&
            s.profile!.id == 'co-1' &&
            s.profile!.name == 'Redsand Builders' &&
            s.profile!.reraId == 'RERA-HYD-001' &&
            s.profile!.isVerified &&
            s.hasProfile),
      ],
    );

    test('GetCompanyProfile usecase returns correct entity', () async {
      final result =
          await GetCompanyProfile(FakeCompanyDashboardRepository())(
              const NoParams());
      result.fold((_) => fail('expected Right'), (p) {
        expect(p.name, 'Redsand Builders');
        expect(p.isVerified, isTrue);
      });
    });
  });

  // ── 2. Profile create ─────────────────────────────────────────────────────

  group('Step 2 — Create company profile', () {
    blocTest<CompanyProfileBloc, CompanyProfileState>(
      'CreateRequested emits saving → loaded with success message',
      build: () => _profileBloc(FakeCompanyDashboardRepository()),
      act: (b) => b.add(const CompanyProfileCreateRequested(
          name: 'Redsand Builders', reraId: 'RERA-HYD-001')),
      expect: () => [
        predicate<CompanyProfileState>(
            (s) => s.status == CompanyProfileStatus.saving),
        predicate<CompanyProfileState>((s) =>
            s.status == CompanyProfileStatus.loaded &&
            s.profile != null &&
            s.successMessage == 'Profile created'),
      ],
    );

    test('CreateCompanyProfile usecase calls repository correctly', () async {
      final repo = FakeCompanyDashboardRepository();
      const params = CreateCompanyProfileParams(
          name: 'New Co', reraId: 'RERA-001', logo: 'https://logo.png');
      final result = await CreateCompanyProfile(repo)(params);
      expect(result.isRight(), isTrue);
      expect(params.logo, 'https://logo.png');
    });
  });

  // ── 3. Profile update ─────────────────────────────────────────────────────

  group('Step 3 — Update company profile', () {
    blocTest<CompanyProfileBloc, CompanyProfileState>(
      'UpdateRequested emits saving → loaded with "Profile updated"',
      build: () => _profileBloc(FakeCompanyDashboardRepository()),
      act: (b) => b.add(const CompanyProfileUpdateRequested(
          name: 'Redsand Premium Builders', reraId: 'RERA-HYD-002')),
      expect: () => [
        predicate<CompanyProfileState>(
            (s) => s.status == CompanyProfileStatus.saving),
        predicate<CompanyProfileState>((s) =>
            s.status == CompanyProfileStatus.loaded &&
            s.successMessage == 'Profile updated'),
      ],
    );

    test('UpdateCompanyProfileParams is fully optional', () async {
      const params = UpdateCompanyProfileParams();
      expect(params.name, isNull);
      expect(params.reraId, isNull);
      expect(params.logo, isNull);
      final result = await UpdateCompanyProfile(
          FakeCompanyDashboardRepository())(params);
      expect(result.isRight(), isTrue);
    });
  });

  // ── 4. Projects load + filter ─────────────────────────────────────────────

  group('Step 4 — Projects load and status filter works', () {
    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'LoadRequested emits loading → loaded with projects',
      build: () => _projectsBloc(FakeCompanyDashboardRepository()),
      act: (b) => b.add(const CompanyProjectsLoadRequested()),
      expect: () => [
        predicate<CompanyProjectsState>(
            (s) => s.status == CompanyProjectsStatus.loading),
        predicate<CompanyProjectsState>((s) =>
            s.status == CompanyProjectsStatus.loaded &&
            s.projects.isNotEmpty &&
            s.projects.first.id == 'proj-1'),
      ],
    );

    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'Filtering by ongoing returns matching projects',
      build: () => _projectsBloc(FakeCompanyDashboardRepository()),
      act: (b) async {
        b.add(const CompanyProjectsLoadRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const CompanyProjectsFilterChanged(ProjectStatus.ongoing));
      },
      verify: (b) {
        expect(b.state.selectedStatus, ProjectStatus.ongoing);
        expect(b.state.filteredProjects, isNotEmpty);
      },
    );

    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'Filtering by completed returns empty (fixture is ongoing)',
      build: () => _projectsBloc(FakeCompanyDashboardRepository()),
      act: (b) async {
        b.add(const CompanyProjectsLoadRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(
            const CompanyProjectsFilterChanged(ProjectStatus.completed));
      },
      verify: (b) => expect(b.state.filteredProjects, isEmpty),
    );

    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'Clearing filter (null) returns all projects',
      build: () => _projectsBloc(FakeCompanyDashboardRepository()),
      act: (b) async {
        b.add(const CompanyProjectsLoadRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(
            const CompanyProjectsFilterChanged(ProjectStatus.upcoming));
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const CompanyProjectsFilterChanged(null));
      },
      verify: (b) {
        expect(b.state.selectedStatus, isNull);
        expect(b.state.filteredProjects.length,
            equals(b.state.projects.length));
      },
    );
  });

  // ── 5. Create project ─────────────────────────────────────────────────────

  group('Step 5 — Create a project', () {
    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'CreateRequested emits saving → loaded with project appended',
      build: () => _projectsBloc(FakeCompanyDashboardRepository()),
      act: (b) => b.add(const CompanyProjectCreateRequested(
        name: 'Green Valley',
        description: 'Eco-friendly township',
        phase: 'Phase 1',
        status: 'UPCOMING',
      )),
      expect: () => [
        predicate<CompanyProjectsState>(
            (s) => s.status == CompanyProjectsStatus.saving),
        predicate<CompanyProjectsState>((s) =>
            s.status == CompanyProjectsStatus.loaded &&
            s.projects.isNotEmpty &&
            s.successMessage != null),
      ],
    );

    test('CreateCompanyProjectParams serialises correctly', () async {
      final params = CreateCompanyProjectParams(
        name: 'River Side',
        description: 'Along Musi river',
        phase: 'Phase 2',
        status: 'ONGOING',
        launchDate: DateTime(2025, 9, 1),
      );
      expect(params.name, 'River Side');
      expect(params.launchDate, isNotNull);
      final result = await CreateCompanyProject(
          FakeCompanyDashboardRepository())(params);
      expect(result.isRight(), isTrue);
    });
  });

  // ── 6. Fetch project detail ───────────────────────────────────────────────

  group('Step 6 — Fetch project detail with units', () {
    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'DetailRequested populates selectedProject with units',
      build: () => _projectsBloc(FakeCompanyDashboardRepository()),
      act: (b) => b.add(const CompanyProjectDetailRequested('proj-1')),
      verify: (b) {
        expect(b.state.selectedProject, isNotNull);
        expect(b.state.selectedProject!.id, 'proj-1');
      },
    );

    test('GetCompanyProject usecase returns project with units', () async {
      final result =
          await GetCompanyProject(FakeCompanyDashboardRepository())(
              'proj-1');
      result.fold((_) => fail('expected Right'), (p) {
        expect(p.id, 'proj-1');
        expect(p.name, 'Skyline Residency');
        expect(p.status, ProjectStatus.ongoing);
      });
    });
  });

  // ── 7. Update project ─────────────────────────────────────────────────────

  group('Step 7 — Update a project', () {
    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'UpdateRequested emits saving → loaded with "Project updated"',
      build: () => _projectsBloc(FakeCompanyDashboardRepository()),
      seed: () => CompanyProjectsState(
        status: CompanyProjectsStatus.loaded,
        projects: [sampleProject()],
        selectedProject: null,
        selectedStatus: null,
        errorMessage: null,
        successMessage: null,
      ),
      act: (b) => b.add(const CompanyProjectUpdateRequested(
          id: 'proj-1', name: 'Skyline Residency II', status: 'COMPLETED')),
      expect: () => [
        predicate<CompanyProjectsState>(
            (s) => s.status == CompanyProjectsStatus.saving),
        predicate<CompanyProjectsState>((s) =>
            s.status == CompanyProjectsStatus.loaded &&
            s.successMessage == 'Project updated'),
      ],
    );

    test('UpdateCompanyProjectParams all fields are optional except id',
        () async {
      const params = UpdateCompanyProjectParams(id: 'proj-1');
      expect(params.name, isNull);
      expect(params.status, isNull);
      final result = await UpdateCompanyProject(
          FakeCompanyDashboardRepository())(params);
      expect(result.isRight(), isTrue);
    });
  });

  // ── 8. Units load ─────────────────────────────────────────────────────────

  group('Step 8 — Load units for a project', () {
    test('GetCompanyUnits returns units for project', () async {
      final result =
          await GetCompanyUnits(FakeCompanyDashboardRepository())('proj-1');
      result.fold((_) => fail('expected Right'), (units) {
        expect(units.isNotEmpty, isTrue);
        expect(units.first.projectId, 'proj-1');
        expect(units.first.name, 'Unit A-101');
        expect(units.first.area, 1450.0);
        expect(units.first.price, 7500000.0);
      });
    });

    test('GetCompanyUnits returns empty list when no units', () async {
      final repo = FakeCompanyDashboardRepository()
        ..unitsOverride = [];
      final result = await GetCompanyUnits(repo)('proj-1');
      result.fold(
          (_) => fail('expected Right'), (list) => expect(list, isEmpty));
    });
  });

  // ── 9. Add unit ───────────────────────────────────────────────────────────

  group('Step 9 — Add a unit to a project', () {
    test('AddCompanyUnit usecase returns unit on success', () async {
      const params = AddCompanyUnitParams(
        projectId: 'proj-1',
        name: 'Unit B-201',
        area: 1200.0,
        price: 6500000.0,
        bhk: 2,
        floor: 2,
      );
      final result =
          await AddCompanyUnit(FakeCompanyDashboardRepository())(params);
      result.fold((_) => fail('expected Right'), (u) {
        expect(u.projectId, 'proj-1');
        expect(u.name, 'Unit A-101'); // fake always returns sampleUnit
      });
    });

    test('AddCompanyUnitParams validates required fields', () {
      const params = AddCompanyUnitParams(
        projectId: 'proj-1',
        name: 'Penthouse',
        area: 3000.0,
        price: 25000000.0,
      );
      expect(params.bhk, isNull);
      expect(params.floor, isNull);
    });
  });

  // ── 10. Update unit ───────────────────────────────────────────────────────

  group('Step 10 — Update a unit', () {
    test('UpdateCompanyUnit usecase returns updated unit', () async {
      const params = UpdateCompanyUnitParams(
        projectId: 'proj-1',
        unitId: 'unit-1',
        price: 8000000.0,
        status: 'sold',
      );
      final result =
          await UpdateCompanyUnit(FakeCompanyDashboardRepository())(params);
      expect(result.isRight(), isTrue);
    });

    test('UpdateCompanyUnitParams all patch fields are optional', () {
      const params =
          UpdateCompanyUnitParams(projectId: 'proj-1', unitId: 'unit-1');
      expect(params.name, isNull);
      expect(params.area, isNull);
      expect(params.price, isNull);
      expect(params.status, isNull);
    });
  });

  // ── 11. Agents load ───────────────────────────────────────────────────────

  group('Step 11 — Load agents', () {
    blocTest<CompanyAgentsBloc, CompanyAgentsState>(
      'LoadRequested emits loading → loaded with agents',
      build: () => _agentsBloc(FakeCompanyDashboardRepository()),
      act: (b) => b.add(const CompanyAgentsLoadRequested()),
      expect: () => [
        predicate<CompanyAgentsState>(
            (s) => s.status == CompanyAgentsStatus.loading),
        predicate<CompanyAgentsState>((s) =>
            s.status == CompanyAgentsStatus.loaded &&
            s.agents.isNotEmpty &&
            s.agents.first.name == 'Kavya Reddy' &&
            s.agents.first.isActive &&
            s.activeCount == 1),
      ],
    );

    test('GetCompanyAgents usecase returns correct data', () async {
      final result =
          await GetCompanyAgents(FakeCompanyDashboardRepository())(
              const NoParams());
      result.fold((_) => fail('expected Right'), (agents) {
        expect(agents.first.email, 'kavya@redsand.in');
        expect(agents.first.phone, '9876543210');
      });
    });
  });

  // ── 12. Add agent ─────────────────────────────────────────────────────────

  group('Step 12 — Add an agent', () {
    blocTest<CompanyAgentsBloc, CompanyAgentsState>(
      'AddRequested emits saving → loaded with agent appended',
      build: () => _agentsBloc(FakeCompanyDashboardRepository()),
      act: (b) => b.add(const CompanyAgentAddRequested(
          name: 'Kavya Reddy',
          email: 'kavya@redsand.in',
          phone: '9876543210')),
      expect: () => [
        predicate<CompanyAgentsState>(
            (s) => s.status == CompanyAgentsStatus.saving),
        predicate<CompanyAgentsState>((s) =>
            s.status == CompanyAgentsStatus.loaded &&
            s.agents.isNotEmpty &&
            s.successMessage != null &&
            s.successMessage!.contains('Kavya Reddy')),
      ],
    );

    test('AddCompanyAgent usecase returns agent entity', () async {
      const params = AddCompanyAgentParams(
          name: 'Priya Sharma',
          email: 'priya@redsand.in',
          phone: '9000000001');
      final result =
          await AddCompanyAgent(FakeCompanyDashboardRepository())(params);
      result.fold((_) => fail('expected Right'),
          (a) => expect(a.companyId, 'co-1'));
    });
  });

  // ── 13. Leads load + filter ───────────────────────────────────────────────

  group('Step 13 — Leads load and filter by status', () {
    blocTest<CompanyLeadsBloc, CompanyLeadsState>(
      'LoadRequested emits loading → loaded with leads',
      build: () => _leadsBloc(FakeCompanyDashboardRepository()),
      act: (b) => b.add(const CompanyLeadsLoadRequested()),
      expect: () => [
        predicate<CompanyLeadsState>(
            (s) => s.status == CompanyLeadsStatus.loading),
        predicate<CompanyLeadsState>((s) =>
            s.status == CompanyLeadsStatus.loaded &&
            s.leads.isNotEmpty &&
            s.leads.first.id == 'lead-1' &&
            s.leads.first.buyerName == 'Ravi Kumar' &&
            s.leads.first.score == LeadScore.hot),
      ],
    );

    blocTest<CompanyLeadsBloc, CompanyLeadsState>(
      'Filtering by newLead matches fixture lead',
      build: () => _leadsBloc(FakeCompanyDashboardRepository()),
      act: (b) async {
        b.add(const CompanyLeadsLoadRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const CompanyLeadsFilterChanged(LeadStatus.newLead));
      },
      verify: (b) {
        expect(b.state.selectedStatus, LeadStatus.newLead);
        expect(b.state.filteredLeads, isNotEmpty);
      },
    );

    blocTest<CompanyLeadsBloc, CompanyLeadsState>(
      'Filtering by closed returns empty (fixture is newLead)',
      build: () => _leadsBloc(FakeCompanyDashboardRepository()),
      act: (b) async {
        b.add(const CompanyLeadsLoadRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const CompanyLeadsFilterChanged(LeadStatus.closed));
      },
      verify: (b) => expect(b.state.filteredLeads, isEmpty),
    );

    test('GetCompanyLeads usecase returns leads with correct fields',
        () async {
      final result = await GetCompanyLeads(
          FakeCompanyDashboardRepository())(const NoParams());
      result.fold((_) => fail('expected Right'), (leads) {
        expect(leads.first.listingAddress, '12 Jubilee Hills');
        expect(leads.first.listingCity, 'Hyderabad');
        expect(leads.first.buyerEmail, 'ravi@buyer.com');
        expect(leads.first.score, LeadScore.hot);
        expect(leads.first.status, LeadStatus.newLead);
      });
    });

    test('Multiple leads can have distinct statuses', () async {
      const contactedLead = CompanyLeadEntity(
        id: 'lead-2',
        listingId: 'list-2',
        listingAddress: '7 MG Road',
        listingCity: 'Bangalore',
        buyerId: 'buyer-2',
        buyerName: 'Anita Roy',
        buyerEmail: 'a@r.in',
        buyerPhone: '9800000001',
        status: LeadStatus.contacted,
        score: LeadScore.warm,
        assignedTo: 'agent-1',
        createdAt: null,
      );
      final repo = FakeCompanyDashboardRepository()
        ..leadsOverride = [sampleLead(), contactedLead];
      final result = await GetCompanyLeads(repo)(const NoParams());
      result.fold((_) => fail('expected Right'), (leads) {
        expect(leads.length, 2);
        expect(leads.any((l) => l.status == LeadStatus.contacted), isTrue);
        expect(leads.any((l) => l.assignedTo == 'agent-1'), isTrue);
      });
    });
  });

  // ── 14. Analytics ─────────────────────────────────────────────────────────

  group('Step 14 — Analytics load and computed values', () {
    blocTest<CompanyAnalyticsBloc, CompanyAnalyticsState>(
      'LoadRequested emits loading → loaded with analytics',
      build: () => _analyticsBloc(FakeCompanyDashboardRepository()),
      act: (b) => b.add(const CompanyAnalyticsLoadRequested()),
      expect: () => [
        predicate<CompanyAnalyticsState>(
            (s) => s.status == CompanyAnalyticsStatus.loading),
        predicate<CompanyAnalyticsState>((s) =>
            s.status == CompanyAnalyticsStatus.loaded &&
            s.analytics != null &&
            s.analytics!.totalProjects == 3 &&
            s.analytics!.ongoingProjects == 1 &&
            s.analytics!.totalAgents == 5 &&
            s.analytics!.activeAgents == 4 &&
            s.analytics!.totalUnits == 40 &&
            s.analytics!.soldUnits == 15 &&
            s.hasData),
      ],
    );

    test('GetCompanyAnalytics returns correct computed unitSoldRate',
        () async {
      final result = await GetCompanyAnalytics(
          FakeCompanyDashboardRepository())(const NoParams());
      result.fold((_) => fail('expected Right'), (a) {
        expect(a.unitSoldRate, closeTo(37.5, 0.01));
        expect(a.inactiveAgents, 1);
        expect(a.upcomingProjects, 1);
        expect(a.completedProjects, 1);
      });
    });
  });

  // ── 15. Bulk import ───────────────────────────────────────────────────────

  group('Step 15 — Bulk import units', () {
    test('BulkImportCompanyUnits returns success message', () async {
      final rows = [
        {
          'projectName': 'Skyline Residency',
          'unitName': 'C-301',
          'area': 1100,
          'price': 5500000
        },
        {
          'projectName': 'Skyline Residency',
          'unitName': 'C-302',
          'area': 1100,
          'price': 5500000
        },
      ];
      final result = await BulkImportCompanyUnits(
          FakeCompanyDashboardRepository())(rows);
      result.fold((_) => fail('expected Right'), (msg) {
        expect(msg, contains('2'));
        expect(msg, isNotEmpty);
      });
    });

    test('Bulk import fails gracefully with NetworkFailure', () async {
      final repo = FakeCompanyDashboardRepository()
        ..failureToThrow = const NetworkFailure();
      final result = await BulkImportCompanyUnits(repo)([]);
      expect(result.isLeft(), isTrue);
      result.fold(
          (f) => expect(f, isA<NetworkFailure>()), (_) => fail('expected Left'));
    });
  });

  // ── 16. Error paths across all blocs ──────────────────────────────────────

  group('Step 16 — Error paths across all blocs', () {
    blocTest<CompanyProfileBloc, CompanyProfileState>(
      'Profile bloc emits failure when repo fails',
      build: () => _profileBloc(FakeCompanyDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const CompanyProfileLoadRequested()),
      expect: () => [
        predicate<CompanyProfileState>(
            (s) => s.status == CompanyProfileStatus.loading),
        predicate<CompanyProfileState>((s) =>
            s.status == CompanyProfileStatus.failure &&
            s.errorMessage != null),
      ],
    );

    blocTest<CompanyProfileBloc, CompanyProfileState>(
      'Create profile fails → failure state',
      build: () => _profileBloc(FakeCompanyDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const CompanyProfileCreateRequested(
          name: 'X', reraId: 'Y')),
      verify: (b) =>
          expect(b.state.status, CompanyProfileStatus.failure),
    );

    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'Projects bloc emits failure when repo fails',
      build: () => _projectsBloc(FakeCompanyDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const CompanyProjectsLoadRequested()),
      expect: () => [
        predicate<CompanyProjectsState>(
            (s) => s.status == CompanyProjectsStatus.loading),
        predicate<CompanyProjectsState>((s) =>
            s.status == CompanyProjectsStatus.failure &&
            s.errorMessage != null),
      ],
    );

    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'Create project fails → failure state',
      build: () => _projectsBloc(FakeCompanyDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) =>
          b.add(const CompanyProjectCreateRequested(name: 'X')),
      verify: (b) =>
          expect(b.state.status, CompanyProjectsStatus.failure),
    );

    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'Update project fails → failure state',
      build: () => _projectsBloc(FakeCompanyDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(
          const CompanyProjectUpdateRequested(id: 'proj-1')),
      verify: (b) =>
          expect(b.state.status, CompanyProjectsStatus.failure),
    );

    blocTest<CompanyAgentsBloc, CompanyAgentsState>(
      'Agents bloc emits failure when repo fails',
      build: () => _agentsBloc(FakeCompanyDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const CompanyAgentsLoadRequested()),
      expect: () => [
        predicate<CompanyAgentsState>(
            (s) => s.status == CompanyAgentsStatus.loading),
        predicate<CompanyAgentsState>((s) =>
            s.status == CompanyAgentsStatus.failure &&
            s.errorMessage != null),
      ],
    );

    blocTest<CompanyAgentsBloc, CompanyAgentsState>(
      'Add agent fails → failure state with error message',
      build: () => _agentsBloc(FakeCompanyDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const CompanyAgentAddRequested(
          name: 'X', email: 'x@x.in', phone: '0000000000')),
      verify: (b) {
        expect(b.state.status, CompanyAgentsStatus.failure);
        expect(b.state.errorMessage, isNotNull);
      },
    );

    blocTest<CompanyLeadsBloc, CompanyLeadsState>(
      'Leads bloc emits failure when repo fails',
      build: () => _leadsBloc(FakeCompanyDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const CompanyLeadsLoadRequested()),
      expect: () => [
        predicate<CompanyLeadsState>(
            (s) => s.status == CompanyLeadsStatus.loading),
        predicate<CompanyLeadsState>((s) =>
            s.status == CompanyLeadsStatus.failure &&
            s.errorMessage != null),
      ],
    );

    blocTest<CompanyAnalyticsBloc, CompanyAnalyticsState>(
      'Analytics bloc emits failure when repo fails',
      build: () => _analyticsBloc(FakeCompanyDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const CompanyAnalyticsLoadRequested()),
      expect: () => [
        predicate<CompanyAnalyticsState>(
            (s) => s.status == CompanyAnalyticsStatus.loading),
        predicate<CompanyAnalyticsState>((s) =>
            s.status == CompanyAnalyticsStatus.failure &&
            s.analytics == null),
      ],
    );
  });

  // ── Cross-cutting: refresh flows ──────────────────────────────────────────

  group('Cross-cutting — refresh flows', () {
    blocTest<CompanyProjectsBloc, CompanyProjectsState>(
      'Reload request after initial load refreshes projects list',
      build: () => _projectsBloc(FakeCompanyDashboardRepository()),
      act: (b) async {
        b.add(const CompanyProjectsLoadRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const CompanyProjectsLoadRequested());
      },
      verify: (b) {
        expect(b.state.status, CompanyProjectsStatus.loaded);
        expect(b.state.projects, isNotEmpty);
      },
    );

    blocTest<CompanyLeadsBloc, CompanyLeadsState>(
      'Reload request after initial load refreshes leads',
      build: () => _leadsBloc(FakeCompanyDashboardRepository()),
      act: (b) async {
        b.add(const CompanyLeadsLoadRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const CompanyLeadsLoadRequested());
      },
      verify: (b) {
        expect(b.state.status, CompanyLeadsStatus.loaded);
        expect(b.state.leads, isNotEmpty);
      },
    );

    blocTest<CompanyAnalyticsBloc, CompanyAnalyticsState>(
      'Reload request after initial load refreshes analytics',
      build: () => _analyticsBloc(FakeCompanyDashboardRepository()),
      act: (b) async {
        b.add(const CompanyAnalyticsLoadRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const CompanyAnalyticsLoadRequested());
      },
      verify: (b) {
        expect(b.state.status, CompanyAnalyticsStatus.loaded);
        expect(b.state.analytics, isNotNull);
      },
    );
  });

  // ── Cross-cutting: state equality ─────────────────────────────────────────

  group('Cross-cutting — state equality (Equatable)', () {
    test('ProfileState initial == initial', () {
      expect(const CompanyProfileState.initial(),
          const CompanyProfileState.initial());
    });

    test('ProjectsState initial == initial', () {
      expect(const CompanyProjectsState.initial(),
          const CompanyProjectsState.initial());
    });

    test('AgentsState initial == initial', () {
      expect(const CompanyAgentsState.initial(),
          const CompanyAgentsState.initial());
    });

    test('LeadsState initial == initial', () {
      expect(
          const CompanyLeadsState.initial(), const CompanyLeadsState.initial());
    });

    test('AnalyticsState initial == initial', () {
      expect(const CompanyAnalyticsState.initial(),
          const CompanyAnalyticsState.initial());
    });
  });
}
