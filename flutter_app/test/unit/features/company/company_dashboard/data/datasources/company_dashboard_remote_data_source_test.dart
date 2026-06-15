import 'package:dio/dio.dart';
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
import 'package:flutter_app/features/company/domain/entities/lead_status.dart';
import 'package:flutter_app/features/company/domain/entities/project_status.dart';
import 'package:flutter_app/features/company/domain/entities/unit_status.dart';

class MockDio extends Mock implements Dio {}

// ── helpers ──────────────────────────────────────────────────────────────────

Response<dynamic> _ok(dynamic data) => Response(
      requestOptions: RequestOptions(path: ''),
      data: data,
      statusCode: 200,
    );

DioException _dioError([int code = 400, String? message]) => DioException(
      requestOptions: RequestOptions(path: ''),
      response: Response(
        requestOptions: RequestOptions(path: ''),
        data: message != null ? {'message': message} : null,
        statusCode: code,
      ),
    );

// ── fixtures ─────────────────────────────────────────────────────────────────

final _profileJson = {
  'id': 'p1',
  'userId': 'u1',
  'name': 'Acme',
  'reraId': 'R1',
  'logo': '',
  'isVerified': false,
  'plan': 'free',
};

final _projectJson = {
  'id': 'proj1',
  'companyId': 'c1',
  'name': 'Project A',
  'description': '',
  'phase': '',
  'status': 'upcoming',
  'units': <dynamic>[],
};

final _unitJson = {
  'id': 'u1',
  'projectId': 'proj1',
  'name': '101',
  'bhk': 2,
  'area': 900.0,
  'price': 4500000.0,
  'floor': 1,
  'status': 'available',
};

final _agentJson = {
  'id': 'a1',
  'companyId': 'c1',
  'name': 'Agent One',
  'email': 'agent@test.com',
  'phone': '9999900000',
  'isActive': true,
};

final _leadJson = {
  'id': 'l1',
  'status': 'new',
  'score': 'hot',
  'listing': {'id': 'lst1', 'address': '1 Main', 'city': 'Mumbai'},
  'buyer': {
    'id': 'b1',
    'name': 'Buyer',
    'email': 'b@x.com',
    'phone': '8888800000'
  },
};

final _analyticsJson = {
  'projects': {'total': 5, 'upcoming': 2, 'ongoing': 2, 'completed': 1},
  'agents': {'total': 3, 'active': 3, 'inactive': 0},
  'units': {'total': 100, 'available': 40, 'sold': 60},
};

void main() {
  late MockDio mockDio;
  late CompanyDashboardRemoteDataSourceImpl ds;

  setUp(() {
    mockDio = MockDio();
    ds = CompanyDashboardRemoteDataSourceImpl(dio: mockDio);
    registerFallbackValue(RequestOptions(path: ''));
  });

  // ── getProfile ─────────────────────────────────────────────────────────────

  group('getProfile', () {
    test('returns CompanyProfileModel on success', () async {
      when(() => mockDio.get('/api/company'))
          .thenAnswer((_) async => _ok(_profileJson));

      final result = await ds.getProfile();
      expect(result, isA<CompanyProfileModel>());
      expect(result.id, 'p1');
      expect(result.name, 'Acme');
    });

    test('throws NetworkFailure on failure', () async {
      when(() => mockDio.get('/api/company'))
          .thenThrow(_dioError(401, 'Unauthorized'));
      await expectLater(ds.getProfile(), throwsA(isA<NetworkFailure>()));
    });
  });

  // ── createProfile ──────────────────────────────────────────────────────────

  group('createProfile', () {
    test('POST to /api/company and returns model', () async {
      when(() => mockDio.post('/api/company', data: any(named: 'data')))
          .thenAnswer((_) async => _ok(_profileJson));

      final result = await ds.createProfile({'name': 'Acme', 'reraId': 'R1'});
      expect(result.name, 'Acme');
      verify(() => mockDio.post('/api/company',
          data: {'name': 'Acme', 'reraId': 'R1'})).called(1);
    });
  });

  // ── updateProfile ──────────────────────────────────────────────────────────

  group('updateProfile', () {
    test('PUT to /api/company and returns model', () async {
      when(() => mockDio.put('/api/company', data: any(named: 'data')))
          .thenAnswer((_) async => _ok(_profileJson));

      final result = await ds.updateProfile({'name': 'New Name'});
      expect(result.name, 'Acme');
      verify(() =>
              mockDio.put('/api/company', data: {'name': 'New Name'}))
          .called(1);
    });
  });

  // ── getProjects ────────────────────────────────────────────────────────────

  group('getProjects', () {
    test('returns list of CompanyProjectModel from data key', () async {
      when(() => mockDio.get('/api/company/projects'))
          .thenAnswer((_) async => _ok({'data': [_projectJson]}));

      final result = await ds.getProjects();
      expect(result, hasLength(1));
      expect(result.first, isA<CompanyProjectModel>());
      expect(result.first.id, 'proj1');
      expect(result.first.status, ProjectStatus.upcoming);
    });

    test('returns empty list when data is empty', () async {
      when(() => mockDio.get('/api/company/projects'))
          .thenAnswer((_) async => _ok({'data': <dynamic>[]}));
      final result = await ds.getProjects();
      expect(result, isEmpty);
    });

    test('throws DioException on failure', () async {
      when(() => mockDio.get('/api/company/projects'))
          .thenThrow(_dioError(500));
      await expectLater(ds.getProjects(), throwsA(isA<DioException>()));
    });
  });

  // ── getProject ─────────────────────────────────────────────────────────────

  group('getProject', () {
    test('GET /api/company/projects/:id returns single model', () async {
      when(() => mockDio.get('/api/company/projects/proj1'))
          .thenAnswer((_) async => _ok(_projectJson));

      final result = await ds.getProject('proj1');
      expect(result.id, 'proj1');
      expect(result.name, 'Project A');
    });
  });

  // ── createProject ──────────────────────────────────────────────────────────

  group('createProject', () {
    test('POST to /api/company/projects and returns model', () async {
      when(() =>
              mockDio.post('/api/company/projects', data: any(named: 'data')))
          .thenAnswer((_) async => _ok(_projectJson));

      final result = await ds
          .createProject({'name': 'Project A', 'status': 'UPCOMING'});
      expect(result.id, 'proj1');
      verify(() => mockDio.post('/api/company/projects',
          data: {'name': 'Project A', 'status': 'UPCOMING'})).called(1);
    });
  });

  // ── updateProject ──────────────────────────────────────────────────────────

  group('updateProject', () {
    test('PUT /api/company/projects/:id and returns model', () async {
      when(() => mockDio.put('/api/company/projects/proj1',
              data: any(named: 'data')))
          .thenAnswer((_) async => _ok(_projectJson));

      final result =
          await ds.updateProject('proj1', {'name': 'Updated Name'});
      expect(result.id, 'proj1');
      verify(() => mockDio.put('/api/company/projects/proj1',
          data: {'name': 'Updated Name'})).called(1);
    });
  });

  // ── getUnits ───────────────────────────────────────────────────────────────

  group('getUnits', () {
    test('returns list from units key', () async {
      when(() => mockDio.get('/api/company/projects/proj1/units'))
          .thenAnswer((_) async => _ok({'units': [_unitJson]}));

      final result = await ds.getUnits('proj1');
      expect(result, hasLength(1));
      expect(result.first, isA<CompanyUnitModel>());
      expect(result.first.projectId, 'proj1');
      expect(result.first.status, UnitStatus.available);
    });

    test('returns list from data key', () async {
      when(() => mockDio.get('/api/company/projects/proj1/units'))
          .thenAnswer((_) async => _ok({'data': [_unitJson]}));

      final result = await ds.getUnits('proj1');
      expect(result, hasLength(1));
    });
  });

  // ── addUnit ────────────────────────────────────────────────────────────────

  group('addUnit', () {
    test('POST to /api/company/projects/:id/units and returns model', () async {
      when(() => mockDio.post('/api/company/projects/proj1/units',
              data: any(named: 'data')))
          .thenAnswer((_) async => _ok(_unitJson));

      final body = {'name': '101', 'area': 900.0, 'price': 4500000.0};
      final result = await ds.addUnit('proj1', body);
      expect(result.name, '101');
      expect(result.projectId, 'proj1');
    });
  });

  // ── updateUnit ─────────────────────────────────────────────────────────────

  group('updateUnit', () {
    test('PUT /api/company/projects/:pid/units/:uid and returns model', () async {
      when(() => mockDio.put('/api/company/projects/proj1/units/u1',
              data: any(named: 'data')))
          .thenAnswer((_) async => _ok(_unitJson));

      final result =
          await ds.updateUnit('proj1', 'u1', {'status': 'sold'});
      expect(result.id, 'u1');
      verify(() => mockDio.put('/api/company/projects/proj1/units/u1',
          data: {'status': 'sold'})).called(1);
    });
  });

  // ── getAgents ──────────────────────────────────────────────────────────────

  group('getAgents', () {
    test('returns list from agents key', () async {
      when(() => mockDio.get('/api/company/agents'))
          .thenAnswer((_) async => _ok({'agents': [_agentJson]}));

      final result = await ds.getAgents();
      expect(result, hasLength(1));
      expect(result.first, isA<CompanyAgentModel>());
      expect(result.first.isActive, isTrue);
    });

    test('returns list from data key', () async {
      when(() => mockDio.get('/api/company/agents'))
          .thenAnswer((_) async => _ok({'data': [_agentJson]}));

      final result = await ds.getAgents();
      expect(result, hasLength(1));
    });

    test('returns empty list when no key matches', () async {
      when(() => mockDio.get('/api/company/agents'))
          .thenAnswer((_) async => _ok({'other': []}));
      final result = await ds.getAgents();
      expect(result, isEmpty);
    });
  });

  // ── addAgent ───────────────────────────────────────────────────────────────

  group('addAgent', () {
    test('POST to /api/company/agents and returns model', () async {
      when(() =>
              mockDio.post('/api/company/agents', data: any(named: 'data')))
          .thenAnswer((_) async => _ok(_agentJson));

      final body = {
        'name': 'Agent One',
        'email': 'agent@test.com',
        'phone': '9999900000',
      };
      final result = await ds.addAgent(body);
      expect(result.name, 'Agent One');
      verify(() => mockDio.post('/api/company/agents', data: body)).called(1);
    });
  });

  // ── getLeads ───────────────────────────────────────────────────────────────

  group('getLeads', () {
    test('returns list from leads key', () async {
      when(() => mockDio.get('/api/company/leads'))
          .thenAnswer((_) async => _ok({'leads': [_leadJson]}));

      final result = await ds.getLeads();
      expect(result, hasLength(1));
      expect(result.first, isA<CompanyLeadModel>());
      expect(result.first.status, LeadStatus.newLead);
      expect(result.first.listingCity, 'Mumbai');
    });

    test('returns list from data key', () async {
      when(() => mockDio.get('/api/company/leads'))
          .thenAnswer((_) async => _ok({'data': [_leadJson]}));
      final result = await ds.getLeads();
      expect(result, hasLength(1));
    });

    test('throws DioException on error', () async {
      when(() => mockDio.get('/api/company/leads')).thenThrow(_dioError(403));
      await expectLater(ds.getLeads(), throwsA(isA<DioException>()));
    });
  });

  // ── getAnalytics ───────────────────────────────────────────────────────────

  group('getAnalytics', () {
    test('returns CompanyAnalyticsModel on success', () async {
      when(() => mockDio.get('/api/company/analytics'))
          .thenAnswer((_) async => _ok(_analyticsJson));

      final result = await ds.getAnalytics();
      expect(result, isA<CompanyAnalyticsModel>());
      expect(result.totalProjects, 5);
      expect(result.soldUnits, 60);
      expect(result.unitSoldRate, 60.0);
    });

    test('throws NetworkFailure on error', () async {
      when(() => mockDio.get('/api/company/analytics'))
          .thenThrow(_dioError(500));
      await expectLater(ds.getAnalytics(), throwsA(isA<NetworkFailure>()));
    });
  });

  // ── bulkImport ─────────────────────────────────────────────────────────────

  group('bulkImport', () {
    test('POST multipart to /api/company/bulk-import, returns message', () async {
      when(() => mockDio.post('/api/company/bulk-import',
              data: any(named: 'data')))
          .thenAnswer((_) async => _ok({'message': '5 units imported'}));

      final rows = [
        {'name': '101', 'area': '900', 'price': '4500000'}
      ];
      final result = await ds.bulkImport(rows);
      expect(result, '5 units imported');
    });

    test('returns "Import complete" when message key is absent', () async {
      when(() => mockDio.post('/api/company/bulk-import',
              data: any(named: 'data')))
          .thenAnswer((_) async => _ok({'status': 'ok'}));

      final result = await ds.bulkImport([]);
      expect(result, 'Import complete');
    });

    test('throws NetworkFailure on error', () async {
      when(() => mockDio.post('/api/company/bulk-import',
              data: any(named: 'data')))
          .thenThrow(_dioError(400, 'Invalid file'));
      await expectLater(
          ds.bulkImport([]), throwsA(isA<NetworkFailure>()));
    });
  });
}
