import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_unit_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class UpdateCompanyUnitParams extends Equatable {
  final String projectId;
  final String unitId;
  final String? name;
  final double? area;
  final double? price;
  final int? bhk;
  final int? floor;
  final String? status;

  const UpdateCompanyUnitParams({
    required this.projectId,
    required this.unitId,
    this.name,
    this.area,
    this.price,
    this.bhk,
    this.floor,
    this.status,
  });

  @override
  List<Object?> get props =>
      [projectId, unitId, name, area, price, bhk, floor, status];
}

class UpdateCompanyUnit
    implements UseCase<CompanyUnitEntity, UpdateCompanyUnitParams> {
  final CompanyDashboardRepository repository;
  const UpdateCompanyUnit(this.repository);

  @override
  Future<Either<Failure, CompanyUnitEntity>> call(
          UpdateCompanyUnitParams params) =>
      repository.updateUnit(
        params.projectId,
        params.unitId,
        name: params.name,
        area: params.area,
        price: params.price,
        bhk: params.bhk,
        floor: params.floor,
        status: params.status,
      );
}
