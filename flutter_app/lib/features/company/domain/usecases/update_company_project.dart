import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_project_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class UpdateCompanyProjectParams extends Equatable {
  final String id;
  final String? name;
  final String? description;
  final String? phase;
  final String? status;
  final DateTime? launchDate;

  const UpdateCompanyProjectParams({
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

class UpdateCompanyProject
    implements UseCase<CompanyProjectEntity, UpdateCompanyProjectParams> {
  final CompanyDashboardRepository repository;
  const UpdateCompanyProject(this.repository);

  @override
  Future<Either<Failure, CompanyProjectEntity>> call(
          UpdateCompanyProjectParams params) =>
      repository.updateProject(
        params.id,
        name: params.name,
        description: params.description,
        phase: params.phase,
        status: params.status,
        launchDate: params.launchDate,
      );
}
