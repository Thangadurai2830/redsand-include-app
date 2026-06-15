import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/company/data/datasources/company_dashboard_remote_data_source.dart';
import 'package:flutter_app/features/company/data/models/company_agent_model.dart';
import 'package:flutter_app/features/company/data/models/company_analytics_model.dart';
import 'package:flutter_app/features/company/data/models/company_lead_model.dart';
import 'package:flutter_app/features/company/data/models/company_profile_model.dart';
import 'package:flutter_app/features/company/data/models/company_project_model.dart';
import 'package:flutter_app/features/company/data/models/company_unit_model.dart';
import 'package:flutter_app/features/company/data/repositories/company_dashboard_repository_impl.dart';
import 'package:flutter_app/features/company/domain/entities/lead_status.dart';
import 'package:flutter_app/features/company/domain/entities/project_status.dart';
import 'package:flutter_app/features/company/domain/entities/unit_status.dart';

class MockCompanyDashboardRemoteDataSource extends Mock
    implements CompanyDashboardRemoteDataSource {}

// ── shared fixtures ──────────────────────────────────────────────────────────

const _tProfile = CompanyProfileModel(
  id: 'p1',
  userId: 'u1',
  name: 'Acme',
  reraId: 'R1',
  logo: '',
  isVerified: false,
  createdAt: null,
);

const _tProject = CompanyProjectModel(
  id: 'proj1',
  companyId: 'c1',
  name: 'Project A',
  description: '',
  launchDate: null,
  phase: '',
  status: ProjectStatus.upcoming,
  units: [],
  createdAt: null,
);

const _tAgent = CompanyAgentModel(
  id: 'a1',
  companyId: 'c1',
  name: 'Agent One',
  email: 'agent@test.com',
  phone: '9999900000',
  isActive: true,
  createdAt: null,
);

const _tUnit = CompanyUnitModel(
  id: 'u1',
  projectId: 'proj1',
  name: '101',
  bhk: 2,
  area: 900.0,
  price: 4500000.0,
  floor: 1,
  status: UnitStatus.available,
  createdAt: null,
);

const _tLead = CompanyLeadModel(
  id: 'l1',
  listingId: 'lst1',
  listingAddress: '1 Main St',
  listingCity: 'Mumbai',
  buyerId: 'b1',
  buyerName: 'Buyer One',
  buyerEmail: 'buyer@test.com',
  buyerPhone: '8888800000',
  status: LeadStatus.newLead,
  score: LeadScore.cold,
  assignedTo: null,
  createdAt: null,
);

const _tAnalytics = CompanyAnalyticsModel(
  totalProjects: 5,
  upcomingProjects: 2,
  ongoingProjects: 2,
  completedProjects: 1,
  totalAgents: 3,
  activeAgents: 3,
  inactiveAgents: 0,
  totalUnits: 50,
  availableUnits: 20,
  soldUnits: 30,
);

void main() {
  late MockCompanyDashboardRemoteDataSource mockDs;
  late CompanyDashboardRepositoryImpl repo;

  setUp(() {
    mockDs = MockCompanyDashboardRemoteDataSource();
    repo = CompanyDashboardRepositoryImpl(remoteDataSource: mockDs);
  });

  // ── Profile ────────────────────────────────────────────────────────────────

  group('getProfile', () {
    test('returns profile on success', () async {
      when(() => mockDs.getProfile()).thenAnswer((_) async => _tProfile);
      final result = await repo.getProfile();
      expect(result, const Right(_tProfile));
    });

    test('returns NetworkFailure with message on DioException', () async {
      when(() => mockDs.getProfile())
          .thenThrow(const NetworkFailure(message: 'Unauthorized'));
      final result = await repo.getProfile();
      expect(result.isLeft(), isTrue);
      result.fold(
        (f) => expect((f as NetworkFailure).message, 'Unauthorized'),
        (_) => fail('expected Left'),
      );
    });

    test('returns ParseFailure on unknown exception', () async {
      when(() => mockDs.getProfile()).thenThrow(Exception('oops'));
      final result = await repo.getProfile();
      expect(result.isLeft(), isTrue);
      result.fold(
        (f) => expect(f, isA<ParseFailure>()),
        (_) => fail('expected Left'),
      );
    });
  });

  group('createProfile', () {
    test('returns profile on success', () async {
      when(() => mockDs.createProfile(any())).thenAnswer((_) async => _tProfile);
      final result = await repo.createProfile(name: 'Acme', reraId: 'R1');
      expect(result, const Right(_tProfile));
      verify(() => mockDs.createProfile({'name': 'Acme', 'reraId': 'R1'}))
          .called(1);
    });

    test('includes logo when provided', () async {
      when(() => mockDs.createProfile(any())).thenAnswer((_) async => _tProfile);
      await repo.createProfile(
          name: 'Acme', reraId: 'R1', logo: 'https://x.com/logo.png');
      verify(() => mockDs.createProfile({
            'name': 'Acme',
            'reraId': 'R1',
            'logo': 'https://x.com/logo.png',
          })).called(1);
    });

    test('omits logo when empty string', () async {
      when(() => mockDs.createProfile(any())).thenAnswer((_) async => _tProfile);
      await repo.createProfile(name: 'Acme', reraId: 'R1', logo: '');
      verify(() => mockDs.createProfile({'name': 'Acme', 'reraId': 'R1'}))
          .called(1);
    });

    test('returns NetworkFailure on DioException', () async {
      when(() => mockDs.createProfile(any()))
          .thenThrow(const NetworkFailure(message: 'Bad Request'));
      final result = await repo.createProfile(name: 'X', reraId: 'R');
      result.fold(
        (f) => expect((f as NetworkFailure).message, 'Bad Request'),
        (_) => fail('expected Left'),
      );
    });
  });

  group('updateProfile', () {
    test('sends only provided fields', () async {
      when(() => mockDs.updateProfile(any())).thenAnswer((_) async => _tProfile);
      await repo.updateProfile(name: 'New Name');
      verify(() => mockDs.updateProfile({'name': 'New Name'})).called(1);
    });

    test('returns profile on success', () async {
      when(() => mockDs.updateProfile(any())).thenAnswer((_) async => _tProfile);
      final result = await repo.updateProfile(reraId: 'R2');
      expect(result, const Right(_tProfile));
    });
  });

  // ── Projects ───────────────────────────────────────────────────────────────

  group('getProjects', () {
    test('returns list on success', () async {
      when(() => mockDs.getProjects())
          .thenAnswer((_) async => [_tProject]);
      final result = await repo.getProjects();
      result.fold((_) => fail('expected Right'), (list) {
        expect(list, [_tProject]);
      });
    });

    test('returns NetworkFailure on error', () async {
      when(() => mockDs.getProjects()).thenThrow(const NetworkFailure());
      final result = await repo.getProjects();
      expect(result.isLeft(), isTrue);
    });
  });

  group('getProject', () {
    test('returns single project on success', () async {
      when(() => mockDs.getProject('proj1'))
          .thenAnswer((_) async => _tProject);
      final result = await repo.getProject('proj1');
      result.fold((_) => fail('expected Right'), (p) => expect(p, _tProject));
    });
  });

  group('createProject', () {
    test('sends required and optional fields', () async {
      final launchDate = DateTime(2025, 6, 1);
      when(() => mockDs.createProject(any()))
          .thenAnswer((_) async => _tProject);
      await repo.createProject(
        name: 'Project A',
        description: 'desc',
        phase: 'P1',
        status: 'ongoing',
        launchDate: launchDate,
      );
      verify(() => mockDs.createProject({
            'name': 'Project A',
            'description': 'desc',
            'phase': 'P1',
            'status': 'ONGOING',
            'launchDate': launchDate.toIso8601String(),
          })).called(1);
    });

    test('omits optional fields when null/empty', () async {
      when(() => mockDs.createProject(any()))
          .thenAnswer((_) async => _tProject);
      await repo.createProject(name: 'Minimal');
      verify(() => mockDs.createProject({'name': 'Minimal'})).called(1);
    });
  });

  group('updateProject', () {
    test('sends only provided fields', () async {
      when(() => mockDs.updateProject(any(), any()))
          .thenAnswer((_) async => _tProject);
      await repo.updateProject('proj1', name: 'Updated');
      verify(() => mockDs.updateProject('proj1', {'name': 'Updated'}))
          .called(1);
    });
  });

  // ── Units ──────────────────────────────────────────────────────────────────

  group('getUnits', () {
    test('returns unit list on success', () async {
      when(() => mockDs.getUnits('proj1')).thenAnswer((_) async => [_tUnit]);
      final result = await repo.getUnits('proj1');
      result.fold((_) => fail('expected Right'), (list) {
        expect(list, [_tUnit]);
      });
    });
  });

  group('addUnit', () {
    test('sends required and optional fields', () async {
      when(() => mockDs.addUnit(any(), any())).thenAnswer((_) async => _tUnit);
      await repo.addUnit('proj1',
          name: '101', area: 900.0, price: 4500000.0, bhk: 2, floor: 1);
      verify(() => mockDs.addUnit('proj1', {
            'name': '101',
            'area': 900.0,
            'price': 4500000.0,
            'bhk': 2,
            'floor': 1,
          })).called(1);
    });

    test('omits bhk and floor when null', () async {
      when(() => mockDs.addUnit(any(), any())).thenAnswer((_) async => _tUnit);
      await repo.addUnit('proj1', name: '102', area: 600.0, price: 3000000.0);
      verify(() => mockDs.addUnit('proj1', {
            'name': '102',
            'area': 600.0,
            'price': 3000000.0,
          })).called(1);
    });
  });

  group('updateUnit', () {
    test('sends only provided fields', () async {
      when(() => mockDs.updateUnit(any(), any(), any()))
          .thenAnswer((_) async => _tUnit);
      await repo.updateUnit('proj1', 'u1', status: 'sold');
      verify(() => mockDs.updateUnit('proj1', 'u1', {'status': 'sold'}))
          .called(1);
    });
  });

  // ── Agents ─────────────────────────────────────────────────────────────────

  group('getAgents', () {
    test('returns agent list on success', () async {
      when(() => mockDs.getAgents()).thenAnswer((_) async => [_tAgent]);
      final result = await repo.getAgents();
      result.fold((_) => fail('expected Right'), (list) {
        expect(list, [_tAgent]);
      });
    });
  });

  group('addAgent', () {
    test('sends name, email, phone', () async {
      when(() => mockDs.addAgent(any())).thenAnswer((_) async => _tAgent);
      await repo.addAgent(
          name: 'Agent One', email: 'agent@test.com', phone: '9999900000');
      verify(() => mockDs.addAgent({
            'name': 'Agent One',
            'email': 'agent@test.com',
            'phone': '9999900000',
          })).called(1);
    });

    test('returns agent on success', () async {
      when(() => mockDs.addAgent(any())).thenAnswer((_) async => _tAgent);
      final result = await repo.addAgent(
          name: 'Agent One', email: 'a@b.com', phone: '0000000000');
      expect(result, const Right(_tAgent));
    });
  });

  // ── Leads ──────────────────────────────────────────────────────────────────

  group('getLeads', () {
    test('returns lead list on success', () async {
      when(() => mockDs.getLeads()).thenAnswer((_) async => [_tLead]);
      final result = await repo.getLeads();
      result.fold((_) => fail('expected Right'), (list) {
        expect(list, [_tLead]);
      });
    });
  });

  // ── Analytics ──────────────────────────────────────────────────────────────

  group('getAnalytics', () {
    test('returns analytics on success', () async {
      when(() => mockDs.getAnalytics()).thenAnswer((_) async => _tAnalytics);
      final result = await repo.getAnalytics();
      expect(result, const Right(_tAnalytics));
    });

    test('returns NetworkFailure on error', () async {
      when(() => mockDs.getAnalytics()).thenThrow(const NetworkFailure(message: 'Forbidden'));
      final result = await repo.getAnalytics();
      result.fold(
        (f) => expect((f as NetworkFailure).message, 'Forbidden'),
        (_) => fail('expected Left'),
      );
    });
  });

  // ── Bulk Import ────────────────────────────────────────────────────────────

  group('bulkImport', () {
    test('returns message string on success', () async {
      when(() => mockDs.bulkImport(any()))
          .thenAnswer((_) async => '10 units imported');
      final result = await repo.bulkImport([
        {'name': '101', 'area': '900', 'price': '4500000'}
      ]);
      expect(result, const Right('10 units imported'));
    });

    test('returns NetworkFailure on DioException', () async {
      when(() => mockDs.bulkImport(any()))
          .thenThrow(const NetworkFailure(message: 'Invalid file'));
      final result = await repo.bulkImport([]);
      result.fold(
        (f) => expect((f as NetworkFailure).message, 'Invalid file'),
        (_) => fail('expected Left'),
      );
    });
  });
}
