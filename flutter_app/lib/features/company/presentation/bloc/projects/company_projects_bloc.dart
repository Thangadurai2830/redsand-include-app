import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../../../core/usecases/usecase.dart';
import '../../../domain/entities/company_project_entity.dart';
import '../../../domain/entities/project_status.dart';
import '../../../domain/usecases/create_company_project.dart';
import '../../../domain/usecases/get_company_project.dart';
import '../../../domain/usecases/get_company_projects.dart';
import '../../../domain/usecases/update_company_project.dart';

part 'company_projects_event.dart';
part 'company_projects_state.dart';

class CompanyProjectsBloc
    extends Bloc<CompanyProjectsEvent, CompanyProjectsState> {
  final GetCompanyProjects getCompanyProjects;
  final GetCompanyProject getCompanyProject;
  final CreateCompanyProject createCompanyProject;
  final UpdateCompanyProject updateCompanyProject;

  CompanyProjectsBloc({
    required this.getCompanyProjects,
    required this.getCompanyProject,
    required this.createCompanyProject,
    required this.updateCompanyProject,
  }) : super(const CompanyProjectsState.initial()) {
    on<CompanyProjectsLoadRequested>(_onLoad);
    on<CompanyProjectDetailRequested>(_onDetail);
    on<CompanyProjectCreateRequested>(_onCreate);
    on<CompanyProjectUpdateRequested>(_onUpdate);
    on<CompanyProjectsFilterChanged>(_onFilter);
  }

  Future<void> _onLoad(
    CompanyProjectsLoadRequested event,
    Emitter<CompanyProjectsState> emit,
  ) async {
    emit(state.copyWith(status: CompanyProjectsStatus.loading));
    final result = await getCompanyProjects(const NoParams());
    result.fold(
      (_) => emit(state.copyWith(
          status: CompanyProjectsStatus.failure,
          errorMessage: 'Failed to load projects')),
      (projects) => emit(state.copyWith(
          status: CompanyProjectsStatus.loaded, projects: projects)),
    );
  }

  Future<void> _onDetail(
    CompanyProjectDetailRequested event,
    Emitter<CompanyProjectsState> emit,
  ) async {
    emit(state.copyWith(status: CompanyProjectsStatus.loading));
    final result = await getCompanyProject(event.id);
    result.fold(
      (_) => emit(state.copyWith(
          status: CompanyProjectsStatus.failure,
          errorMessage: 'Failed to load project')),
      (project) {
        final updated = [
          for (final p in state.projects)
            if (p.id == project.id) project else p,
        ];
        emit(state.copyWith(
          status: CompanyProjectsStatus.loaded,
          projects: updated,
          selectedProject: project,
        ));
      },
    );
  }

  Future<void> _onCreate(
    CompanyProjectCreateRequested event,
    Emitter<CompanyProjectsState> emit,
  ) async {
    emit(state.copyWith(status: CompanyProjectsStatus.saving));
    final result = await createCompanyProject(CreateCompanyProjectParams(
      name: event.name,
      description: event.description,
      phase: event.phase,
      status: event.status,
      launchDate: event.launchDate,
    ));
    result.fold(
      (_) => emit(state.copyWith(
          status: CompanyProjectsStatus.failure,
          errorMessage: 'Failed to create project')),
      (project) => emit(state.copyWith(
          status: CompanyProjectsStatus.loaded,
          projects: [...state.projects, project],
          successMessage: 'Project "${project.name}" created')),
    );
  }

  Future<void> _onUpdate(
    CompanyProjectUpdateRequested event,
    Emitter<CompanyProjectsState> emit,
  ) async {
    emit(state.copyWith(status: CompanyProjectsStatus.saving));
    final result = await updateCompanyProject(UpdateCompanyProjectParams(
      id: event.id,
      name: event.name,
      description: event.description,
      phase: event.phase,
      status: event.status,
      launchDate: event.launchDate,
    ));
    result.fold(
      (_) => emit(state.copyWith(
          status: CompanyProjectsStatus.failure,
          errorMessage: 'Failed to update project')),
      (project) {
        final updated = [
          for (final p in state.projects)
            if (p.id == project.id) project else p,
        ];
        emit(state.copyWith(
          status: CompanyProjectsStatus.loaded,
          projects: updated,
          successMessage: 'Project updated',
        ));
      },
    );
  }

  void _onFilter(
    CompanyProjectsFilterChanged event,
    Emitter<CompanyProjectsState> emit,
  ) {
    emit(state.copyWith(selectedStatus: event.status, clearStatus: event.status == null));
  }
}
