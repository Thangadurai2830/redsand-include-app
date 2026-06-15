import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/company/data/models/company_analytics_model.dart';

void main() {
  group('CompanyAnalyticsModel.fromJson', () {
    test('parses nested projects/agents/units structure', () {
      final json = {
        'projects': {'total': 10, 'upcoming': 3, 'ongoing': 5, 'completed': 2},
        'agents': {'total': 8, 'active': 6, 'inactive': 2},
        'units': {'total': 200, 'available': 80, 'sold': 120},
      };
      final model = CompanyAnalyticsModel.fromJson(json);
      expect(model.totalProjects, 10);
      expect(model.upcomingProjects, 3);
      expect(model.ongoingProjects, 5);
      expect(model.completedProjects, 2);
      expect(model.totalAgents, 8);
      expect(model.activeAgents, 6);
      expect(model.inactiveAgents, 2);
      expect(model.totalUnits, 200);
      expect(model.availableUnits, 80);
      expect(model.soldUnits, 120);
    });

    test('parses flat structure with prefixed keys', () {
      final json = {
        'totalProjects': 5,
        'upcomingProjects': 1,
        'ongoingProjects': 3,
        'completedProjects': 1,
        'totalAgents': 4,
        'activeAgents': 4,
        'inactiveAgents': 0,
        'totalUnits': 50,
        'availableUnits': 30,
        'soldUnits': 20,
      };
      final model = CompanyAnalyticsModel.fromJson(json);
      expect(model.totalProjects, 5);
      expect(model.soldUnits, 20);
    });

    test('parses top-level nested structure directly', () {
      final json = {
        'projects': {'total': 2, 'upcoming': 1, 'ongoing': 1, 'completed': 0},
        'agents': {'total': 1, 'active': 1, 'inactive': 0},
        'units': {'total': 10, 'available': 5, 'sold': 5},
      };
      final model = CompanyAnalyticsModel.fromJson(json);
      expect(model.totalProjects, 2);
      expect(model.totalAgents, 1);
      expect(model.totalUnits, 10);
    });

    test('defaults missing fields to 0', () {
      final model = CompanyAnalyticsModel.fromJson(const {});
      expect(model.totalProjects, 0);
      expect(model.soldUnits, 0);
    });
  });

  group('CompanyAnalyticsEntity.unitSoldRate', () {
    test('returns 0 when totalUnits is 0', () {
      const model = CompanyAnalyticsModel(
        totalProjects: 0,
        upcomingProjects: 0,
        ongoingProjects: 0,
        completedProjects: 0,
        totalAgents: 0,
        activeAgents: 0,
        inactiveAgents: 0,
        totalUnits: 0,
        availableUnits: 0,
        soldUnits: 0,
      );
      expect(model.unitSoldRate, 0.0);
    });

    test('calculates correct percentage', () {
      const model = CompanyAnalyticsModel(
        totalProjects: 1,
        upcomingProjects: 0,
        ongoingProjects: 1,
        completedProjects: 0,
        totalAgents: 2,
        activeAgents: 2,
        inactiveAgents: 0,
        totalUnits: 100,
        availableUnits: 25,
        soldUnits: 75,
      );
      expect(model.unitSoldRate, 75.0);
    });
  });
}
