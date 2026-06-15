import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/seller_profile_entity.dart';
import '../repositories/seller_dashboard_repository.dart';

class GetSellerProfile implements UseCase<SellerProfileEntity, NoParams> {
  final SellerDashboardRepository repository;

  GetSellerProfile(this.repository);

  @override
  Future<Either<Failure, SellerProfileEntity>> call(NoParams params) {
    return repository.getSellerProfile();
  }
}
