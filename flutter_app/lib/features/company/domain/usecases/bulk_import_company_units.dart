import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../repositories/company_dashboard_repository.dart';

class BulkImportCompanyUnits
    implements UseCase<String, List<Map<String, dynamic>>> {
  final CompanyDashboardRepository repository;
  const BulkImportCompanyUnits(this.repository);

  @override
  Future<Either<Failure, String>> call(List<Map<String, dynamic>> rows) =>
      repository.bulkImport(rows);
}
