import '../../domain/entities/company_analytics_entity.dart';
import 'company_dashboard_json.dart';

class CompanyAnalyticsModel extends CompanyAnalyticsEntity {
  const CompanyAnalyticsModel({
    required super.totalProjects,
    required super.upcomingProjects,
    required super.ongoingProjects,
    required super.completedProjects,
    required super.totalAgents,
    required super.activeAgents,
    required super.inactiveAgents,
    required super.totalUnits,
    required super.availableUnits,
    required super.soldUnits,
  });

  factory CompanyAnalyticsModel.fromJson(Map<String, dynamic> json) {
    final root = unwrapObject(json);

    final projects = normalizeMap(root['projects']);
    final agents = normalizeMap(root['agents']);
    final units = normalizeMap(root['units']);

    return CompanyAnalyticsModel(
      totalProjects: intValue(
          projects.isNotEmpty ? projects : root, const ['total', 'totalProjects']),
      upcomingProjects: intValue(
          projects.isNotEmpty ? projects : root, const ['upcoming', 'upcomingProjects']),
      ongoingProjects: intValue(
          projects.isNotEmpty ? projects : root, const ['ongoing', 'ongoingProjects']),
      completedProjects: intValue(
          projects.isNotEmpty ? projects : root, const ['completed', 'completedProjects']),
      totalAgents: intValue(
          agents.isNotEmpty ? agents : root, const ['total', 'totalAgents']),
      activeAgents: intValue(
          agents.isNotEmpty ? agents : root, const ['active', 'activeAgents']),
      inactiveAgents: intValue(
          agents.isNotEmpty ? agents : root, const ['inactive', 'inactiveAgents']),
      totalUnits: intValue(
          units.isNotEmpty ? units : root, const ['total', 'totalUnits']),
      availableUnits: intValue(
          units.isNotEmpty ? units : root, const ['available', 'availableUnits']),
      soldUnits: intValue(
          units.isNotEmpty ? units : root, const ['sold', 'soldUnits']),
    );
  }
}
