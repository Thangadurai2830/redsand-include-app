import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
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

import '../../test_fixtures.dart';

// Helper: wraps FakeCompanyDashboardRepository with optional failure
FakeCompanyDashboardRepository _repo({Failure? fail}) =>
    FakeCompanyDashboardRepository()..failureToThrow = fail;

void main() {
  // ─── GetCompanyProfile ────────────────────────────────────────────────────

  group('GetCompanyProfile', () {
    test('returns profile on success', () async {
      final result = await GetCompanyProfile(_repo())(const NoParams());
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'),
          (p) => expect(p.name, 'Redsand Builders'));
    });

    test('returns NetworkFailure on repo failure', () async {
      final result =
          await GetCompanyProfile(_repo(fail: const NetworkFailure()))(
              const NoParams());
      expect(result.isLeft(), isTrue);
      result.fold((f) => expect(f, isA<NetworkFailure>()),
          (_) => fail('expected Left'));
    });
  });

  // ─── CreateCompanyProfile ─────────────────────────────────────────────────

  group('CreateCompanyProfile', () {
    test('returns profile on success', () async {
      final result = await CreateCompanyProfile(_repo())(
          const CreateCompanyProfileParams(
              name: 'New Co', reraId: 'RERA-001'));
      expect(result.isRight(), isTrue);
    });

    test('passes logo when provided', () async {
      const params = CreateCompanyProfileParams(
          name: 'X', reraId: 'R', logo: 'https://logo.png');
      expect(params.logo, 'https://logo.png');
      final result = await CreateCompanyProfile(_repo())(params);
      expect(result.isRight(), isTrue);
    });

    test('returns failure on repo failure', () async {
      final result = await CreateCompanyProfile(
              _repo(fail: const NetworkFailure()))(
          const CreateCompanyProfileParams(name: 'X', reraId: 'Y'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── UpdateCompanyProfile ─────────────────────────────────────────────────

  group('UpdateCompanyProfile', () {
    test('returns updated profile on success', () async {
      final result = await UpdateCompanyProfile(_repo())(
          const UpdateCompanyProfileParams(name: 'Renamed Co'));
      expect(result.isRight(), isTrue);
    });

    test('all params are optional — null params still returns Right', () async {
      final result = await UpdateCompanyProfile(_repo())(
          const UpdateCompanyProfileParams());
      expect(result.isRight(), isTrue);
    });

    test('returns failure on repo failure', () async {
      final result = await UpdateCompanyProfile(
              _repo(fail: const NetworkFailure()))(
          const UpdateCompanyProfileParams(name: 'X'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── GetCompanyProjects ───────────────────────────────────────────────────

  group('GetCompanyProjects', () {
    test('returns list on success', () async {
      final result =
          await GetCompanyProjects(_repo())(const NoParams());
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'),
          (list) => expect(list, isNotEmpty));
    });

    test('returns empty list when repo returns empty', () async {
      final repo = _repo()..projectsOverride = [];
      final result = await GetCompanyProjects(repo)(const NoParams());
      result.fold((_) => fail('expected Right'),
          (list) => expect(list, isEmpty));
    });

    test('returns failure on repo failure', () async {
      final result = await GetCompanyProjects(
              _repo(fail: const NetworkFailure()))(const NoParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── GetCompanyProject ────────────────────────────────────────────────────

  group('GetCompanyProject', () {
    test('returns project by id', () async {
      final result = await GetCompanyProject(_repo())('proj-1');
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'),
          (p) => expect(p.id, 'proj-1'));
    });

    test('returns failure when repo fails', () async {
      final result = await GetCompanyProject(
              _repo(fail: const NetworkFailure()))('proj-1');
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── CreateCompanyProject ─────────────────────────────────────────────────

  group('CreateCompanyProject', () {
    test('returns project on success', () async {
      final result = await CreateCompanyProject(_repo())(
          const CreateCompanyProjectParams(name: 'River Side'));
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'),
          (p) => expect(p.name, 'Skyline Residency'));
    });

    test('accepts all optional fields', () async {
      final params = CreateCompanyProjectParams(
        name: 'Park View',
        description: 'Greenery',
        phase: 'Phase 2',
        status: 'UPCOMING',
        launchDate: DateTime(2026, 1, 1),
      );
      expect(params.description, 'Greenery');
      final result = await CreateCompanyProject(_repo())(params);
      expect(result.isRight(), isTrue);
    });

    test('returns failure on repo failure', () async {
      final result = await CreateCompanyProject(
              _repo(fail: const NetworkFailure()))(
          const CreateCompanyProjectParams(name: 'X'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── UpdateCompanyProject ─────────────────────────────────────────────────

  group('UpdateCompanyProject', () {
    test('returns updated project on success', () async {
      final result = await UpdateCompanyProject(_repo())(
          const UpdateCompanyProjectParams(id: 'proj-1', name: 'Renamed'));
      expect(result.isRight(), isTrue);
    });

    test('returns failure on repo failure', () async {
      final result = await UpdateCompanyProject(
              _repo(fail: const NetworkFailure()))(
          const UpdateCompanyProjectParams(id: 'proj-1'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── GetCompanyUnits ──────────────────────────────────────────────────────

  group('GetCompanyUnits', () {
    test('returns units for project', () async {
      final result = await GetCompanyUnits(_repo())('proj-1');
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'),
          (list) => expect(list.first.projectId, 'proj-1'));
    });

    test('returns failure on repo failure', () async {
      final result = await GetCompanyUnits(
              _repo(fail: const NetworkFailure()))('proj-1');
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── AddCompanyUnit ───────────────────────────────────────────────────────

  group('AddCompanyUnit', () {
    test('returns unit on success', () async {
      final result = await AddCompanyUnit(_repo())(
          const AddCompanyUnitParams(
              projectId: 'proj-1', name: 'B-201', area: 1200, price: 6000000));
      expect(result.isRight(), isTrue);
    });

    test('accepts optional bhk and floor', () async {
      const params = AddCompanyUnitParams(
          projectId: 'proj-1',
          name: 'B-202',
          area: 900,
          price: 4500000,
          bhk: 2,
          floor: 3);
      expect(params.bhk, 2);
      expect(params.floor, 3);
      expect((await AddCompanyUnit(_repo())(params)).isRight(), isTrue);
    });

    test('returns failure on repo failure', () async {
      final result = await AddCompanyUnit(
              _repo(fail: const NetworkFailure()))(
          const AddCompanyUnitParams(
              projectId: 'proj-1', name: 'X', area: 100, price: 100));
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── UpdateCompanyUnit ────────────────────────────────────────────────────

  group('UpdateCompanyUnit', () {
    test('returns unit on success', () async {
      final result = await UpdateCompanyUnit(_repo())(
          const UpdateCompanyUnitParams(
              projectId: 'proj-1', unitId: 'unit-1', price: 8000000));
      expect(result.isRight(), isTrue);
    });

    test('all fields are optional', () async {
      const params =
          UpdateCompanyUnitParams(projectId: 'proj-1', unitId: 'unit-1');
      expect(params.name, isNull);
      expect(params.area, isNull);
      final result = await UpdateCompanyUnit(_repo())(params);
      expect(result.isRight(), isTrue);
    });

    test('returns failure on repo failure', () async {
      final result = await UpdateCompanyUnit(
              _repo(fail: const NetworkFailure()))(
          const UpdateCompanyUnitParams(projectId: 'p1', unitId: 'u1'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── GetCompanyAgents ─────────────────────────────────────────────────────

  group('GetCompanyAgents', () {
    test('returns agent list on success', () async {
      final result =
          await GetCompanyAgents(_repo())(const NoParams());
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'),
          (list) => expect(list.first.email, 'kavya@redsand.in'));
    });

    test('returns failure on repo failure', () async {
      final result = await GetCompanyAgents(
              _repo(fail: const NetworkFailure()))(const NoParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── AddCompanyAgent ──────────────────────────────────────────────────────

  group('AddCompanyAgent', () {
    test('returns agent on success', () async {
      final result = await AddCompanyAgent(_repo())(
          const AddCompanyAgentParams(
              name: 'Priya', email: 'p@r.in', phone: '9000000000'));
      expect(result.isRight(), isTrue);
    });

    test('returns failure on repo failure', () async {
      final result = await AddCompanyAgent(
              _repo(fail: const NetworkFailure()))(
          const AddCompanyAgentParams(
              name: 'X', email: 'x@x.in', phone: '1234567890'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── GetCompanyLeads ──────────────────────────────────────────────────────

  group('GetCompanyLeads', () {
    test('returns leads on success', () async {
      final result =
          await GetCompanyLeads(_repo())(const NoParams());
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'),
          (list) => expect(list.first.id, 'lead-1'));
    });

    test('returns failure on repo failure', () async {
      final result = await GetCompanyLeads(
              _repo(fail: const NetworkFailure()))(const NoParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── GetCompanyAnalytics ──────────────────────────────────────────────────

  group('GetCompanyAnalytics', () {
    test('returns analytics on success', () async {
      final result =
          await GetCompanyAnalytics(_repo())(const NoParams());
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'), (a) {
        expect(a.totalProjects, 3);
        expect(a.soldUnits, 15);
        expect(a.unitSoldRate, closeTo(37.5, 0.01));
      });
    });

    test('returns failure on repo failure', () async {
      final result = await GetCompanyAnalytics(
              _repo(fail: const NetworkFailure()))(const NoParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ─── BulkImportCompanyUnits ───────────────────────────────────────────────

  group('BulkImportCompanyUnits', () {
    test('returns success message', () async {
      final rows = [
        {'projectName': 'P1', 'unitName': 'U1', 'area': 900, 'price': 5000000},
        {'projectName': 'P1', 'unitName': 'U2', 'area': 800, 'price': 4500000},
      ];
      final result = await BulkImportCompanyUnits(_repo())(rows);
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'),
          (msg) => expect(msg, isNotEmpty));
    });

    test('returns failure on repo failure', () async {
      final result = await BulkImportCompanyUnits(
              _repo(fail: const NetworkFailure()))([]);
      expect(result.isLeft(), isTrue);
    });
  });
}
