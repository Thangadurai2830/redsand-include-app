part of 'company_projects_bloc.dart';

enum CompanyProjectsStatus { initial, loading, loaded, saving, failure }

const _prjUnset = Object();

class CompanyProjectsState extends Equatable {
  final CompanyProjectsStatus status;
  final List<CompanyProjectEntity> projects;
  final CompanyProjectEntity? selectedProject;
  final ProjectStatus? selectedStatus;
  final String? errorMessage;
  final String? successMessage;

  const CompanyProjectsState({
    required this.status,
    required this.projects,
    required this.selectedProject,
    required this.selectedStatus,
    required this.errorMessage,
    required this.successMessage,
  });

  const CompanyProjectsState.initial()
      : status = CompanyProjectsStatus.initial,
        projects = const [],
        selectedProject = null,
        selectedStatus = null,
        errorMessage = null,
        successMessage = null;

  bool get isLoading =>
      status == CompanyProjectsStatus.loading ||
      status == CompanyProjectsStatus.saving;

  List<CompanyProjectEntity> get filteredProjects {
    if (selectedStatus == null) return projects;
    return projects.where((p) => p.status == selectedStatus).toList();
  }

  CompanyProjectsState copyWith({
    CompanyProjectsStatus? status,
    List<CompanyProjectEntity>? projects,
    Object? selectedProject = _prjUnset,
    Object? selectedStatus = _prjUnset,
    bool clearStatus = false,
    Object? errorMessage = _prjUnset,
    Object? successMessage = _prjUnset,
  }) =>
      CompanyProjectsState(
        status: status ?? this.status,
        projects: projects ?? this.projects,
        selectedProject: selectedProject == _prjUnset
            ? this.selectedProject
            : selectedProject as CompanyProjectEntity?,
        selectedStatus: clearStatus
            ? null
            : (selectedStatus == _prjUnset
                ? this.selectedStatus
                : selectedStatus as ProjectStatus?),
        errorMessage: errorMessage == _prjUnset
            ? this.errorMessage
            : errorMessage as String?,
        successMessage: successMessage == _prjUnset
            ? this.successMessage
            : successMessage as String?,
      );

  @override
  List<Object?> get props => [
        status,
        projects,
        selectedProject,
        selectedStatus,
        errorMessage,
        successMessage,
      ];
}
