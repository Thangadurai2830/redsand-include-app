import 'package:equatable/equatable.dart';

class CompanyAnalyticsEntity extends Equatable {
  final int totalProjects;
  final int upcomingProjects;
  final int ongoingProjects;
  final int completedProjects;
  final int totalAgents;
  final int activeAgents;
  final int inactiveAgents;
  final int totalUnits;
  final int availableUnits;
  final int soldUnits;

  const CompanyAnalyticsEntity({
    required this.totalProjects,
    required this.upcomingProjects,
    required this.ongoingProjects,
    required this.completedProjects,
    required this.totalAgents,
    required this.activeAgents,
    required this.inactiveAgents,
    required this.totalUnits,
    required this.availableUnits,
    required this.soldUnits,
  });

  double get unitSoldRate =>
      totalUnits == 0 ? 0.0 : (soldUnits / totalUnits) * 100;

  @override
  List<Object?> get props => [
        totalProjects, upcomingProjects, ongoingProjects, completedProjects,
        totalAgents, activeAgents, inactiveAgents,
        totalUnits, availableUnits, soldUnits,
      ];
}
