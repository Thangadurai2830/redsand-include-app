import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/company/domain/entities/company_agent_entity.dart';
import 'package:flutter_app/features/company/domain/entities/company_analytics_entity.dart';
import 'package:flutter_app/features/company/domain/entities/company_lead_entity.dart';
import 'package:flutter_app/features/company/domain/entities/company_profile_entity.dart';
import 'package:flutter_app/features/company/domain/entities/company_project_entity.dart';
import 'package:flutter_app/features/company/domain/entities/company_unit_entity.dart';
import 'package:flutter_app/features/company/domain/entities/lead_status.dart';
import 'package:flutter_app/features/company/domain/entities/project_status.dart';
import 'package:flutter_app/features/company/domain/entities/unit_status.dart';
import 'package:flutter_app/features/company/domain/repositories/company_dashboard_repository.dart';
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
import 'package:flutter_app/features/company/domain/usecases/update_company_profile.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_project.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_unit.dart';

class MockCompanyDashboardRepository extends Mock
    implements CompanyDashboardRepository {}

// ── fixtures ─────────────────────────────────────────────────────────────────

const _tProfile = CompanyProfileEntity(
  id: 'p1', userId: 'u1', name: 'Acme', reraId: 'R1',
  logo: '', isVerified: false, createdAt: null,
);

const _tProject = CompanyProjectEntity(
  id: 'proj1', companyId: 'c1', name: 'Project A', description: '',
  launchDate: null, phase: '', status: ProjectStatus.upcoming,
  units: [], createdAt: null,
);

const _tAgent = CompanyAgentEntity(
  id: 'a1', companyId: 'c1', name: 'Agent One',
  email: 'agent@test.com', phone: '9999900000',
  isActive: true, createdAt: null,
);

const _tUnit = CompanyUnitEntity(
  id: 'u1', projectId: 'proj1', name: '101',
  bhk: 2, area: 900.0, price: 4500000.0, floor: 1,
  status: UnitStatus.available, createdAt: null,
);

const _tLead = CompanyLeadEntity(
  id: 'l1', listingId: 'lst1', listingAddress: '1 Main St',
  listingCity: 'Mumbai', buyerId: 'b1', buyerName: 'Buyer',
  buyerEmail: 'b@x.com', buyerPhone: '8888800000',
  status: LeadStatus.newLead, score: LeadScore.cold,
  assignedTo: null, createdAt: null,
);

const _tAnalytics = CompanyAnalyticsEntity(
  totalProjects: 3, upcomingProjects: 1, ongoingProjects: 1,
  completedProjects: 1, totalAgents: 2, activeAgents: 2,
  inactiveAgents: 0, totalUnits: 30, availableUnits: 15, soldUnits: 15,
);

const _failure = NetworkFailure(message: 'error');

void main() {
  late MockCompanyDashboardRepository mockRepo;

  setUp(() => mockRepo = MockCompanyDashboardRepository());

  // ── GetCompanyProfile ──────────────────────────────────────────────────────

  group('GetCompanyProfile', () {
    test('calls repository.getProfile and returns result', () async {
      when(() => mockRepo.getProfile())
          .thenAnswer((_) async => const Right(_tProfile));
      final result = await GetCompanyProfile(mockRepo)(const NoParams());
      expect(result, const Right(_tProfile));
      verify(() => mockRepo.getProfile()).called(1);
    });

    test('propagates failure', () async {
      when(() => mockRepo.getProfile())
          .thenAnswer((_) async => const Left(_failure));
      final result = await GetCompanyProfile(mockRepo)(const NoParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── CreateCompanyProfile ───────────────────────────────────────────────────

  group('CreateCompanyProfile', () {
    test('passes params to repository.createProfile', () async {
      when(() => mockRepo.createProfile(
            name: any(named: 'name'),
            reraId: any(named: 'reraId'),
            logo: any(named: 'logo'),
          )).thenAnswer((_) async => const Right(_tProfile));

      final result = await CreateCompanyProfile(mockRepo)(
        const CreateCompanyProfileParams(name: 'Acme', reraId: 'R1'),
      );
      expect(result, const Right(_tProfile));
      verify(() => mockRepo.createProfile(name: 'Acme', reraId: 'R1', logo: null))
          .called(1);
    });
  });

  // ── UpdateCompanyProfile ───────────────────────────────────────────────────

  group('UpdateCompanyProfile', () {
    test('passes optional params to repository.updateProfile', () async {
      when(() => mockRepo.updateProfile(
            name: any(named: 'name'),
            reraId: any(named: 'reraId'),
            logo: any(named: 'logo'),
          )).thenAnswer((_) async => const Right(_tProfile));

      await UpdateCompanyProfile(mockRepo)(
        const UpdateCompanyProfileParams(name: 'New Name'),
      );
      verify(() => mockRepo.updateProfile(
            name: 'New Name', reraId: null, logo: null,
          )).called(1);
    });
  });

  // ── GetCompanyProjects ─────────────────────────────────────────────────────

  group('GetCompanyProjects', () {
    test('returns project list', () async {
      when(() => mockRepo.getProjects())
          .thenAnswer((_) async => const Right([_tProject]));
      final result = await GetCompanyProjects(mockRepo)(const NoParams());
      expect(result, const Right([_tProject]));
    });
  });

  // ── GetCompanyProject ──────────────────────────────────────────────────────

  group('GetCompanyProject', () {
    test('calls getProject with id', () async {
      when(() => mockRepo.getProject('proj1'))
          .thenAnswer((_) async => const Right(_tProject));
      final result = await GetCompanyProject(mockRepo)('proj1');
      expect(result, const Right(_tProject));
      verify(() => mockRepo.getProject('proj1')).called(1);
    });
  });

  // ── CreateCompanyProject ───────────────────────────────────────────────────

  group('CreateCompanyProject', () {
    test('passes all params to repository', () async {
      when(() => mockRepo.createProject(
            name: any(named: 'name'),
            description: any(named: 'description'),
            phase: any(named: 'phase'),
            status: any(named: 'status'),
            launchDate: any(named: 'launchDate'),
          )).thenAnswer((_) async => const Right(_tProject));

      await CreateCompanyProject(mockRepo)(
        const CreateCompanyProjectParams(
          name: 'Project A',
          description: 'desc',
          phase: 'P1',
          status: 'ongoing',
        ),
      );
      verify(() => mockRepo.createProject(
            name: 'Project A',
            description: 'desc',
            phase: 'P1',
            status: 'ongoing',
            launchDate: null,
          )).called(1);
    });
  });

  // ── UpdateCompanyProject ───────────────────────────────────────────────────

  group('UpdateCompanyProject', () {
    test('passes id and optional fields to repository', () async {
      when(() => mockRepo.updateProject(
            any(),
            name: any(named: 'name'),
            description: any(named: 'description'),
            phase: any(named: 'phase'),
            status: any(named: 'status'),
            launchDate: any(named: 'launchDate'),
          )).thenAnswer((_) async => const Right(_tProject));

      await UpdateCompanyProject(mockRepo)(
        const UpdateCompanyProjectParams(id: 'proj1', name: 'Updated'),
      );
      verify(() => mockRepo.updateProject(
            'proj1',
            name: 'Updated',
            description: null,
            phase: null,
            status: null,
            launchDate: null,
          )).called(1);
    });
  });

  // ── GetCompanyUnits ────────────────────────────────────────────────────────

  group('GetCompanyUnits', () {
    test('calls getUnits with projectId', () async {
      when(() => mockRepo.getUnits('proj1'))
          .thenAnswer((_) async => const Right([_tUnit]));
      final result = await GetCompanyUnits(mockRepo)('proj1');
      expect(result, const Right([_tUnit]));
    });
  });

  // ── AddCompanyUnit ─────────────────────────────────────────────────────────

  group('AddCompanyUnit', () {
    test('passes params to repository.addUnit', () async {
      when(() => mockRepo.addUnit(
            any(),
            name: any(named: 'name'),
            area: any(named: 'area'),
            price: any(named: 'price'),
            bhk: any(named: 'bhk'),
            floor: any(named: 'floor'),
          )).thenAnswer((_) async => const Right(_tUnit));

      await AddCompanyUnit(mockRepo)(
        const AddCompanyUnitParams(
          projectId: 'proj1',
          name: '101',
          area: 900.0,
          price: 4500000.0,
          bhk: 2,
          floor: 1,
        ),
      );
      verify(() => mockRepo.addUnit(
            'proj1',
            name: '101',
            area: 900.0,
            price: 4500000.0,
            bhk: 2,
            floor: 1,
          )).called(1);
    });
  });

  // ── UpdateCompanyUnit ──────────────────────────────────────────────────────

  group('UpdateCompanyUnit', () {
    test('passes params to repository.updateUnit', () async {
      when(() => mockRepo.updateUnit(
            any(),
            any(),
            name: any(named: 'name'),
            area: any(named: 'area'),
            price: any(named: 'price'),
            bhk: any(named: 'bhk'),
            floor: any(named: 'floor'),
            status: any(named: 'status'),
          )).thenAnswer((_) async => const Right(_tUnit));

      await UpdateCompanyUnit(mockRepo)(
        const UpdateCompanyUnitParams(
          projectId: 'proj1',
          unitId: 'u1',
          status: 'sold',
        ),
      );
      verify(() => mockRepo.updateUnit(
            'proj1', 'u1',
            name: null, area: null, price: null,
            bhk: null, floor: null, status: 'sold',
          )).called(1);
    });
  });

  // ── GetCompanyAgents ───────────────────────────────────────────────────────

  group('GetCompanyAgents', () {
    test('returns agent list', () async {
      when(() => mockRepo.getAgents())
          .thenAnswer((_) async => const Right([_tAgent]));
      final result = await GetCompanyAgents(mockRepo)(const NoParams());
      expect(result, const Right([_tAgent]));
    });

    test('propagates failure', () async {
      when(() => mockRepo.getAgents())
          .thenAnswer((_) async => const Left(_failure));
      final result = await GetCompanyAgents(mockRepo)(const NoParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── AddCompanyAgent ────────────────────────────────────────────────────────

  group('AddCompanyAgent', () {
    test('calls repository.addAgent with correct params', () async {
      when(() => mockRepo.addAgent(
            name: any(named: 'name'),
            email: any(named: 'email'),
            phone: any(named: 'phone'),
          )).thenAnswer((_) async => const Right(_tAgent));

      final result = await AddCompanyAgent(mockRepo)(
        const AddCompanyAgentParams(
          name: 'Agent One',
          email: 'agent@test.com',
          phone: '9999900000',
        ),
      );
      expect(result, const Right(_tAgent));
      verify(() => mockRepo.addAgent(
            name: 'Agent One',
            email: 'agent@test.com',
            phone: '9999900000',
          )).called(1);
    });
  });

  // ── GetCompanyLeads ────────────────────────────────────────────────────────

  group('GetCompanyLeads', () {
    test('returns lead list', () async {
      when(() => mockRepo.getLeads())
          .thenAnswer((_) async => const Right([_tLead]));
      final result = await GetCompanyLeads(mockRepo)(const NoParams());
      expect(result, const Right([_tLead]));
    });
  });

  // ── GetCompanyAnalytics ────────────────────────────────────────────────────

  group('GetCompanyAnalytics', () {
    test('returns analytics entity', () async {
      when(() => mockRepo.getAnalytics())
          .thenAnswer((_) async => const Right(_tAnalytics));
      final result = await GetCompanyAnalytics(mockRepo)(const NoParams());
      expect(result, const Right(_tAnalytics));
    });
  });

  // ── BulkImportCompanyUnits ─────────────────────────────────────────────────

  group('BulkImportCompanyUnits', () {
    test('calls repository.bulkImport and returns message', () async {
      final rows = [
        {'name': '101', 'area': '900', 'price': '4500000'}
      ];
      when(() => mockRepo.bulkImport(rows))
          .thenAnswer((_) async => const Right('5 imported'));

      final result = await BulkImportCompanyUnits(mockRepo)(rows);
      expect(result, const Right('5 imported'));
      verify(() => mockRepo.bulkImport(rows)).called(1);
    });

    test('propagates failure', () async {
      when(() => mockRepo.bulkImport(any()))
          .thenAnswer((_) async => const Left(_failure));
      final result = await BulkImportCompanyUnits(mockRepo)([]);
      expect(result.isLeft(), isTrue);
    });
  });

  // ── AddCompanyAgentParams equality ────────────────────────────────────────

  group('AddCompanyAgentParams', () {
    test('equal when all fields match', () {
      const a = AddCompanyAgentParams(
          name: 'A', email: 'a@b.com', phone: '123');
      const b = AddCompanyAgentParams(
          name: 'A', email: 'a@b.com', phone: '123');
      expect(a, b);
    });

    test('not equal when fields differ', () {
      const a = AddCompanyAgentParams(
          name: 'A', email: 'a@b.com', phone: '123');
      const b = AddCompanyAgentParams(
          name: 'B', email: 'a@b.com', phone: '123');
      expect(a, isNot(b));
    });
  });

  // ── CreateCompanyProfileParams equality ───────────────────────────────────

  group('CreateCompanyProfileParams', () {
    test('equal when all fields match', () {
      const a = CreateCompanyProfileParams(name: 'Acme', reraId: 'R1');
      const b = CreateCompanyProfileParams(name: 'Acme', reraId: 'R1');
      expect(a, b);
    });

    test('equal with matching optional logo', () {
      const a = CreateCompanyProfileParams(
          name: 'Acme', reraId: 'R1', logo: 'url');
      const b = CreateCompanyProfileParams(
          name: 'Acme', reraId: 'R1', logo: 'url');
      expect(a, b);
    });

    test('not equal when name differs', () {
      const a = CreateCompanyProfileParams(name: 'A', reraId: 'R1');
      const b = CreateCompanyProfileParams(name: 'B', reraId: 'R1');
      expect(a, isNot(b));
    });

    test('not equal when logo differs', () {
      const a = CreateCompanyProfileParams(
          name: 'A', reraId: 'R1', logo: null);
      const b = CreateCompanyProfileParams(
          name: 'A', reraId: 'R1', logo: 'url');
      expect(a, isNot(b));
    });
  });

  // ── UpdateCompanyProfileParams equality ───────────────────────────────────

  group('UpdateCompanyProfileParams', () {
    test('equal when all null', () {
      const a = UpdateCompanyProfileParams();
      const b = UpdateCompanyProfileParams();
      expect(a, b);
    });

    test('equal when same optional values', () {
      const a = UpdateCompanyProfileParams(name: 'X', reraId: 'R2');
      const b = UpdateCompanyProfileParams(name: 'X', reraId: 'R2');
      expect(a, b);
    });

    test('not equal when name differs', () {
      const a = UpdateCompanyProfileParams(name: 'X');
      const b = UpdateCompanyProfileParams(name: 'Y');
      expect(a, isNot(b));
    });
  });

  // ── CreateCompanyProjectParams equality ───────────────────────────────────

  group('CreateCompanyProjectParams', () {
    test('equal when same name', () {
      const a = CreateCompanyProjectParams(name: 'Project A');
      const b = CreateCompanyProjectParams(name: 'Project A');
      expect(a, b);
    });

    test('equal with all optional fields', () {
      const a = CreateCompanyProjectParams(
          name: 'P', description: 'D', phase: 'P1', status: 'ongoing');
      const b = CreateCompanyProjectParams(
          name: 'P', description: 'D', phase: 'P1', status: 'ongoing');
      expect(a, b);
    });

    test('not equal when name differs', () {
      const a = CreateCompanyProjectParams(name: 'A');
      const b = CreateCompanyProjectParams(name: 'B');
      expect(a, isNot(b));
    });

    test('not equal when description differs', () {
      const a = CreateCompanyProjectParams(name: 'P', description: 'D1');
      const b = CreateCompanyProjectParams(name: 'P', description: 'D2');
      expect(a, isNot(b));
    });
  });

  // ── UpdateCompanyProjectParams equality ───────────────────────────────────

  group('UpdateCompanyProjectParams', () {
    test('equal when id and optionals match', () {
      const a = UpdateCompanyProjectParams(id: 'p1', name: 'X');
      const b = UpdateCompanyProjectParams(id: 'p1', name: 'X');
      expect(a, b);
    });

    test('not equal when id differs', () {
      const a = UpdateCompanyProjectParams(id: 'p1');
      const b = UpdateCompanyProjectParams(id: 'p2');
      expect(a, isNot(b));
    });

    test('not equal when status differs', () {
      const a = UpdateCompanyProjectParams(id: 'p1', status: 'ongoing');
      const b = UpdateCompanyProjectParams(id: 'p1', status: 'completed');
      expect(a, isNot(b));
    });
  });

  // ── AddCompanyUnitParams equality ─────────────────────────────────────────

  group('AddCompanyUnitParams', () {
    test('equal when all fields match', () {
      const a = AddCompanyUnitParams(
          projectId: 'p1', name: '101', area: 900.0, price: 4500000.0);
      const b = AddCompanyUnitParams(
          projectId: 'p1', name: '101', area: 900.0, price: 4500000.0);
      expect(a, b);
    });

    test('equal with optional bhk and floor', () {
      const a = AddCompanyUnitParams(
          projectId: 'p1', name: '101', area: 900.0, price: 4500000.0,
          bhk: 2, floor: 3);
      const b = AddCompanyUnitParams(
          projectId: 'p1', name: '101', area: 900.0, price: 4500000.0,
          bhk: 2, floor: 3);
      expect(a, b);
    });

    test('not equal when projectId differs', () {
      const a = AddCompanyUnitParams(
          projectId: 'p1', name: '101', area: 900.0, price: 4500000.0);
      const b = AddCompanyUnitParams(
          projectId: 'p2', name: '101', area: 900.0, price: 4500000.0);
      expect(a, isNot(b));
    });

    test('not equal when bhk differs', () {
      const a = AddCompanyUnitParams(
          projectId: 'p1', name: '101', area: 900.0, price: 4500000.0,
          bhk: 2);
      const b = AddCompanyUnitParams(
          projectId: 'p1', name: '101', area: 900.0, price: 4500000.0,
          bhk: 3);
      expect(a, isNot(b));
    });
  });

  // ── UpdateCompanyUnitParams equality ──────────────────────────────────────

  group('UpdateCompanyUnitParams', () {
    test('equal when ids match and optionals are null', () {
      const a = UpdateCompanyUnitParams(projectId: 'p1', unitId: 'u1');
      const b = UpdateCompanyUnitParams(projectId: 'p1', unitId: 'u1');
      expect(a, b);
    });

    test('equal with matching optional fields', () {
      const a = UpdateCompanyUnitParams(
          projectId: 'p1', unitId: 'u1', status: 'sold', bhk: 2);
      const b = UpdateCompanyUnitParams(
          projectId: 'p1', unitId: 'u1', status: 'sold', bhk: 2);
      expect(a, b);
    });

    test('not equal when unitId differs', () {
      const a = UpdateCompanyUnitParams(projectId: 'p1', unitId: 'u1');
      const b = UpdateCompanyUnitParams(projectId: 'p1', unitId: 'u2');
      expect(a, isNot(b));
    });

    test('not equal when status differs', () {
      const a = UpdateCompanyUnitParams(
          projectId: 'p1', unitId: 'u1', status: 'sold');
      const b = UpdateCompanyUnitParams(
          projectId: 'p1', unitId: 'u1', status: 'available');
      expect(a, isNot(b));
    });
  });

  // ── CompanyProjectEntity.unitCount ────────────────────────────────────────

  group('CompanyProjectEntity.unitCount', () {
    test('returns 0 for empty units list', () {
      expect(_tProject.unitCount, 0);
    });

    test('returns correct count when units are present', () {
      const project = CompanyProjectEntity(
        id: 'p',
        companyId: 'c',
        name: 'P',
        description: '',
        launchDate: null,
        phase: '',
        status: ProjectStatus.upcoming,
        units: [_tUnit, _tUnit],
        createdAt: null,
      );
      expect(project.unitCount, 2);
    });
  });
}
