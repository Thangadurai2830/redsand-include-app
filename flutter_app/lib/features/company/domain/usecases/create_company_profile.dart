import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_profile_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class CreateCompanyProfileParams extends Equatable {
  final String name;
  final String reraId;
  final String? logo;

  const CreateCompanyProfileParams({
    required this.name,
    required this.reraId,
    this.logo,
  });

  @override
  List<Object?> get props => [name, reraId, logo];
}

class CreateCompanyProfile
    implements UseCase<CompanyProfileEntity, CreateCompanyProfileParams> {
  final CompanyDashboardRepository repository;
  const CreateCompanyProfile(this.repository);

  @override
  Future<Either<Failure, CompanyProfileEntity>> call(
          CreateCompanyProfileParams params) =>
      repository.createProfile(
          name: params.name, reraId: params.reraId, logo: params.logo);
}
