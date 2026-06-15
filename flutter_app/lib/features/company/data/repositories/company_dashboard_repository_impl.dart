import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/entities/company_agent_entity.dart';
import '../../domain/entities/company_analytics_entity.dart';
import '../../domain/entities/company_campaign_entity.dart';
import '../../domain/entities/company_lead_entity.dart';
import '../../domain/entities/company_profile_entity.dart';
import '../../domain/entities/company_project_entity.dart';
import '../../domain/entities/company_unit_entity.dart';
import '../../domain/repositories/company_dashboard_repository.dart';
import '../datasources/company_dashboard_remote_data_source.dart';

class CompanyDashboardRepositoryImpl implements CompanyDashboardRepository {
  final CompanyDashboardRemoteDataSource remoteDataSource;

  const CompanyDashboardRepositoryImpl({required this.remoteDataSource});

  // ── Profile ──────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, CompanyProfileEntity>> getProfile() =>
      _run(() => remoteDataSource.getProfile());

  @override
  Future<Either<Failure, CompanyProfileEntity>> createProfile({
    required String name,
    required String reraId,
    String? logo,
  }) =>
      _run(() => remoteDataSource.createProfile({
            'name': name,
            'reraId': reraId,
            if (logo != null && logo.isNotEmpty) 'logo': logo,
          }));

  @override
  Future<Either<Failure, CompanyProfileEntity>> updateProfile({
    String? name,
    String? reraId,
    String? logo,
  }) =>
      _run(() => remoteDataSource.updateProfile({
            if (name != null) 'name': name,
            if (reraId != null) 'reraId': reraId,
            if (logo != null) 'logo': logo,
          }));

  // ── Projects ─────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, List<CompanyProjectEntity>>> getProjects() =>
      _run(() => remoteDataSource.getProjects());

  @override
  Future<Either<Failure, CompanyProjectEntity>> getProject(String id) =>
      _run(() => remoteDataSource.getProject(id));

  @override
  Future<Either<Failure, CompanyProjectEntity>> createProject({
    required String name,
    String? description,
    String? phase,
    String? status,
    DateTime? launchDate,
  }) =>
      _run(() => remoteDataSource.createProject({
            'name': name,
            if (description != null && description.isNotEmpty)
              'description': description,
            if (phase != null && phase.isNotEmpty) 'phase': phase,
            if (status != null) 'status': status.toUpperCase(),
            if (launchDate != null) 'launchDate': launchDate.toIso8601String(),
          }));

  @override
  Future<Either<Failure, CompanyProjectEntity>> updateProject(
    String id, {
    String? name,
    String? description,
    String? phase,
    String? status,
    DateTime? launchDate,
  }) =>
      _run(() => remoteDataSource.updateProject(id, {
            if (name != null) 'name': name,
            if (description != null) 'description': description,
            if (phase != null) 'phase': phase,
            if (status != null) 'status': status.toUpperCase(),
            if (launchDate != null) 'launchDate': launchDate.toIso8601String(),
          }));

  // ── Units ─────────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, List<CompanyUnitEntity>>> getUnits(
          String projectId) =>
      _run(() => remoteDataSource.getUnits(projectId));

  @override
  Future<Either<Failure, CompanyUnitEntity>> addUnit(
    String projectId, {
    required String name,
    required double area,
    required double price,
    int? bhk,
    int? floor,
  }) =>
      _run(() => remoteDataSource.addUnit(projectId, {
            'name': name,
            'area': area,
            'price': price,
            if (bhk != null) 'bhk': bhk,
            if (floor != null) 'floor': floor,
          }));

  @override
  Future<Either<Failure, CompanyUnitEntity>> updateUnit(
    String projectId,
    String unitId, {
    String? name,
    double? area,
    double? price,
    int? bhk,
    int? floor,
    String? status,
  }) =>
      _run(() => remoteDataSource.updateUnit(projectId, unitId, {
            if (name != null) 'name': name,
            if (area != null) 'area': area,
            if (price != null) 'price': price,
            if (bhk != null) 'bhk': bhk,
            if (floor != null) 'floor': floor,
            if (status != null) 'status': status,
          }));

  // ── Agents ────────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, List<CompanyAgentEntity>>> getAgents() =>
      _run(() => remoteDataSource.getAgents());

  @override
  Future<Either<Failure, CompanyAgentEntity>> addAgent({
    required String name,
    required String email,
    required String phone,
  }) =>
      _run(() => remoteDataSource
          .addAgent({'name': name, 'email': email, 'phone': phone}));

  // ── Leads ─────────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, List<CompanyLeadEntity>>> getLeads() =>
      _run(() => remoteDataSource.getLeads());

  // ── Analytics ─────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, CompanyAnalyticsEntity>> getAnalytics() =>
      _run(() => remoteDataSource.getAnalytics());

  // ── Bulk Import ───────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, String>> bulkImport(
          List<Map<String, dynamic>> rows) =>
      _run(() => remoteDataSource.bulkImport(rows));

  // ── Agent update ──────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, CompanyAgentEntity>> updateAgent(
    String id, {
    String? name,
    String? email,
    String? phone,
    bool? isActive,
  }) =>
      _run(() => remoteDataSource.updateAgent(id, {
            if (name != null) 'name': name,
            if (email != null) 'email': email,
            if (phone != null) 'phone': phone,
            if (isActive != null) 'isActive': isActive,
          }));

  // ── Lead assign ───────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, CompanyLeadEntity>> assignLead(String leadId, String agentId) =>
      _run(() => remoteDataSource.assignLead(leadId, agentId));

  // ── Campaigns ─────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, List<CompanyCampaignEntity>>> getCampaigns() =>
      _run(() => remoteDataSource.getCampaigns());

  @override
  Future<Either<Failure, CompanyCampaignEntity>> getCampaign(String id) =>
      _run(() => remoteDataSource.getCampaign(id));

  @override
  Future<Either<Failure, CompanyCampaignEntity>> createCampaign({
    required String name,
    String? type,
    String? targetAudience,
    double? budget,
    DateTime? startDate,
    DateTime? endDate,
  }) =>
      _run(() => remoteDataSource.createCampaign({
            'name': name,
            if (type != null) 'type': type,
            if (targetAudience != null) 'targetAudience': targetAudience,
            if (budget != null) 'budget': budget,
            if (startDate != null) 'startDate': startDate.toIso8601String(),
            if (endDate != null) 'endDate': endDate.toIso8601String(),
          }));

  @override
  Future<Either<Failure, CompanyCampaignEntity>> updateCampaign(
    String id, {
    String? name,
    String? status,
    String? type,
    String? targetAudience,
    double? budget,
    DateTime? startDate,
    DateTime? endDate,
  }) =>
      _run(() => remoteDataSource.updateCampaign(id, {
            if (name != null) 'name': name,
            if (status != null) 'status': status,
            if (type != null) 'type': type,
            if (targetAudience != null) 'targetAudience': targetAudience,
            if (budget != null) 'budget': budget,
            if (startDate != null) 'startDate': startDate.toIso8601String(),
            if (endDate != null) 'endDate': endDate.toIso8601String(),
          }));

  // ── Utility ───────────────────────────────────────────────────────────────

  Future<Either<Failure, T>> _run<T>(Future<T> Function() call) async {
    try {
      return Right(await call());
    } on NetworkFailure catch (e) {
      return Left(e);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
