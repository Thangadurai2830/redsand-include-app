import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_profile_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class UpdateCompanyProfileParams extends Equatable {
  final String? name;
  final String? reraId;
  final String? logo;

  const UpdateCompanyProfileParams({this.name, this.reraId, this.logo});

  @override
  List<Object?> get props => [name, reraId, logo];
}

class UpdateCompanyProfile
    implements UseCase<CompanyProfileEntity, UpdateCompanyProfileParams> {
  final CompanyDashboardRepository repository;
  const UpdateCompanyProfile(this.repository);

  @override
  Future<Either<Failure, CompanyProfileEntity>> call(
          UpdateCompanyProfileParams params) =>
      repository.updateProfile(
          name: params.name, reraId: params.reraId, logo: params.logo);
}
