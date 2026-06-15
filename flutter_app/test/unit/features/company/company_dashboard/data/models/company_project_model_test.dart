import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/company/data/models/company_project_model.dart';
import 'package:flutter_app/features/company/domain/entities/project_status.dart';

void main() {
  group('CompanyProjectModel.fromJson', () {
    test('parses flat JSON with no units', () {
      final json = {
        'id': 'proj1',
        'companyId': 'co1',
        'name': 'Skyline Residency',
        'description': 'A luxury project',
        'launchDate': '2025-06-01T00:00:00.000Z',
        'phase': 'Phase 1',
        'status': 'ongoing',
        'createdAt': '2024-01-01T00:00:00.000Z',
      };
      final model = CompanyProjectModel.fromJson(json);
      expect(model.id, 'proj1');
      expect(model.name, 'Skyline Residency');
      expect(model.status, ProjectStatus.ongoing);
      expect(model.units, isEmpty);
      expect(model.unitCount, 0);
    });

    test('parses nested units list', () {
      final json = {
        'id': 'proj2',
        'companyId': 'co1',
        'name': 'Green Valley',
        'description': '',
        'phase': '',
        'status': 'upcoming',
        'units': [
          {
            'id': 'u1',
            'name': '101',
            'area': 850.0,
            'price': 5000000.0,
            'status': 'available',
          }
        ],
      };
      final model = CompanyProjectModel.fromJson(json);
      expect(model.units, hasLength(1));
      expect(model.units.first.id, 'u1');
      expect(model.unitCount, 1);
    });

    test('defaults status to upcoming for unknown value', () {
      final json = {
        'id': 'p',
        'companyId': 'c',
        'name': 'X',
        'description': '',
        'phase': '',
        'status': 'unknown_value',
      };
      final model = CompanyProjectModel.fromJson(json);
      expect(model.status, ProjectStatus.upcoming);
    });

    test('parses top-level fields directly', () {
      final json = {
        'id': 'proj3',
        'companyId': 'co2',
        'name': 'Wrapped Project',
        'description': '',
        'phase': '',
        'status': 'completed',
      };
      final model = CompanyProjectModel.fromJson(json);
      expect(model.id, 'proj3');
      expect(model.status, ProjectStatus.completed);
    });

    test('toJson includes non-empty fields', () {
      final model = CompanyProjectModel(
        id: '1',
        companyId: 'c1',
        name: 'Test',
        description: 'desc',
        launchDate: DateTime(2025),
        phase: 'P1',
        status: ProjectStatus.ongoing,
        units: const [],
        createdAt: null,
      );
      final json = model.toJson();
      expect(json['name'], 'Test');
      expect(json['status'], 'ONGOING');
      expect(json['description'], 'desc');
      expect(json['phase'], 'P1');
      expect(json.containsKey('launchDate'), isTrue);
    });

    test('toJson omits empty description and phase', () {
      const model = CompanyProjectModel(
        id: '1',
        companyId: 'c1',
        name: 'Test',
        description: '',
        launchDate: null,
        phase: '',
        status: ProjectStatus.upcoming,
        units: [],
        createdAt: null,
      );
      final json = model.toJson();
      expect(json.containsKey('description'), isFalse);
      expect(json.containsKey('phase'), isFalse);
      expect(json.containsKey('launchDate'), isFalse);
    });
  });

  group('ProjectStatus.fromString', () {
    test('parses all known values case-insensitively', () {
      expect(ProjectStatus.fromString('upcoming'), ProjectStatus.upcoming);
      expect(ProjectStatus.fromString('ONGOING'), ProjectStatus.ongoing);
      expect(ProjectStatus.fromString('Completed'), ProjectStatus.completed);
    });

    test('falls back to upcoming for unknown', () {
      expect(ProjectStatus.fromString('unknown'), ProjectStatus.upcoming);
    });

    test('label returns human-readable string', () {
      expect(ProjectStatus.upcoming.label, 'Upcoming');
      expect(ProjectStatus.ongoing.label, 'Ongoing');
      expect(ProjectStatus.completed.label, 'Completed');
    });
  });
}
