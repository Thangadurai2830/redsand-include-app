import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_project_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class CreateCompanyProjectParams extends Equatable {
  final String name;
  final String? description;
  final String? phase;
  final String? status;
  final DateTime? launchDate;

  const CreateCompanyProjectParams({
    required this.name,
    this.description,
    this.phase,
    this.status,
    this.launchDate,
  });

  @override
  List<Object?> get props => [name, description, phase, status, launchDate];
}

class CreateCompanyProject
    implements UseCase<CompanyProjectEntity, CreateCompanyProjectParams> {
  final CompanyDashboardRepository repository;
  const CreateCompanyProject(this.repository);

  @override
  Future<Either<Failure, CompanyProjectEntity>> call(
          CreateCompanyProjectParams params) =>
      repository.createProject(
        name: params.name,
        description: params.description,
        phase: params.phase,
        status: params.status,
        launchDate: params.launchDate,
      );
}
