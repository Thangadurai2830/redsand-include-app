import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/entities/profile_update_request.dart';
import '../../domain/entities/site_visit_record.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_local_data_source.dart';
import '../datasources/profile_remote_data_source.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource remoteDataSource;
  final ProfileLocalDataSource localDataSource;

  ProfileRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, UserProfile>> getProfile() async {
    try {
      final profile = await remoteDataSource.fetchProfile();
      await localDataSource.saveProfile(profile);
      return Right(profile);
    } on NetworkFailure catch (_) {
      try {
        return Right(await localDataSource.fetchProfile());
      } catch (e) {
        return Left(ParseFailure(message: e.toString()));
      }
    } catch (_) {
      try {
        return Right(await localDataSource.fetchProfile());
      } catch (e) {
        return Left(ParseFailure(message: e.toString()));
      }
    }
  }

  @override
  Future<Either<Failure, UserProfile>> updateProfile(
      ProfileUpdateRequest request) async {
    try {
      return Right(await remoteDataSource.updateProfile(request));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<SiteVisitRecord>>> getSiteVisits() async {
    try {
      final visits = await remoteDataSource.fetchSiteVisits();
      await localDataSource.saveSiteVisits(visits);
      return Right(visits);
    } catch (_) {
      try {
        return Right(await localDataSource.fetchSiteVisits());
      } catch (e) {
        return Left(ParseFailure(message: e.toString()));
      }
    }
  }

  @override
  Future<Either<Failure, void>> cancelSiteVisit(String visitId) async {
    try {
      await remoteDataSource.cancelSiteVisit(visitId);
      return const Right(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, SiteVisitRecord>> updateSiteVisitStatus(
      String visitId, String status) async {
    try {
      final record =
          await remoteDataSource.updateSiteVisitStatus(visitId, status);
      return Right(record);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteAccount() async {
    try {
      await remoteDataSource.deleteAccount();
      return const Right(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
