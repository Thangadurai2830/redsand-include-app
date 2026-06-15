import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_unit_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class AddCompanyUnitParams extends Equatable {
  final String projectId;
  final String name;
  final double area;
  final double price;
  final int? bhk;
  final int? floor;

  const AddCompanyUnitParams({
    required this.projectId,
    required this.name,
    required this.area,
    required this.price,
    this.bhk,
    this.floor,
  });

  @override
  List<Object?> get props => [projectId, name, area, price, bhk, floor];
}

class AddCompanyUnit implements UseCase<CompanyUnitEntity, AddCompanyUnitParams> {
  final CompanyDashboardRepository repository;
  const AddCompanyUnit(this.repository);

  @override
  Future<Either<Failure, CompanyUnitEntity>> call(AddCompanyUnitParams params) =>
      repository.addUnit(
        params.projectId,
        name: params.name,
        area: params.area,
        price: params.price,
        bhk: params.bhk,
        floor: params.floor,
      );
}
