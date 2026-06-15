part of 'company_projects_bloc.dart';

abstract class CompanyProjectsEvent extends Equatable {
  const CompanyProjectsEvent();
  @override
  List<Object?> get props => [];
}

class CompanyProjectsLoadRequested extends CompanyProjectsEvent {
  const CompanyProjectsLoadRequested();
}

class CompanyProjectDetailRequested extends CompanyProjectsEvent {
  final String id;
  const CompanyProjectDetailRequested(this.id);
  @override
  List<Object?> get props => [id];
}

class CompanyProjectCreateRequested extends CompanyProjectsEvent {
  final String name;
  final String? description;
  final String? phase;
  final String? status;
  final DateTime? launchDate;

  const CompanyProjectCreateRequested({
    required this.name,
    this.description,
    this.phase,
    this.status,
    this.launchDate,
  });

  @override
  List<Object?> get props => [name, description, phase, status, launchDate];
}

class CompanyProjectUpdateRequested extends CompanyProjectsEvent {
  final String id;
  final String? name;
  final String? description;
  final String? phase;
  final String? status;
  final DateTime? launchDate;

  const CompanyProjectUpdateRequested({
    required this.id,
    this.name,
    this.description,
    this.phase,
    this.status,
    this.launchDate,
  });

  @override
  List<Object?> get props => [id, name, description, phase, status, launchDate];
}

class CompanyProjectsFilterChanged extends CompanyProjectsEvent {
  final ProjectStatus? status;
  const CompanyProjectsFilterChanged(this.status);
  @override
  List<Object?> get props => [status];
}
