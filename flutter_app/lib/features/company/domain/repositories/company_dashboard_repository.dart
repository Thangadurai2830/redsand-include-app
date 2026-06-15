import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/company_agent_entity.dart';
import '../entities/company_analytics_entity.dart';
import '../entities/company_campaign_entity.dart';
import '../entities/company_lead_entity.dart';
import '../entities/company_profile_entity.dart';
import '../entities/company_project_entity.dart';
import '../entities/company_unit_entity.dart';

abstract class CompanyDashboardRepository {
  // Profile
  Future<Either<Failure, CompanyProfileEntity>> getProfile();
  Future<Either<Failure, CompanyProfileEntity>> createProfile({
    required String name,
    required String reraId,
    String? logo,
  });
  Future<Either<Failure, CompanyProfileEntity>> updateProfile({
    String? name,
    String? reraId,
    String? logo,
  });

  // Projects
  Future<Either<Failure, List<CompanyProjectEntity>>> getProjects();
  Future<Either<Failure, CompanyProjectEntity>> getProject(String id);
  Future<Either<Failure, CompanyProjectEntity>> createProject({
    required String name,
    String? description,
    String? phase,
    String? status,
    DateTime? launchDate,
  });
  Future<Either<Failure, CompanyProjectEntity>> updateProject(
    String id, {
    String? name,
    String? description,
    String? phase,
    String? status,
    DateTime? launchDate,
  });

  // Units
  Future<Either<Failure, List<CompanyUnitEntity>>> getUnits(String projectId);
  Future<Either<Failure, CompanyUnitEntity>> addUnit(
    String projectId, {
    required String name,
    required double area,
    required double price,
    int? bhk,
    int? floor,
  });
  Future<Either<Failure, CompanyUnitEntity>> updateUnit(
    String projectId,
    String unitId, {
    String? name,
    double? area,
    double? price,
    int? bhk,
    int? floor,
    String? status,
  });

  // Agents
  Future<Either<Failure, List<CompanyAgentEntity>>> getAgents();
  Future<Either<Failure, CompanyAgentEntity>> addAgent({
    required String name,
    required String email,
    required String phone,
  });
  Future<Either<Failure, CompanyAgentEntity>> updateAgent(
    String id, {
    String? name,
    String? email,
    String? phone,
    bool? isActive,
  });

  // Leads
  Future<Either<Failure, List<CompanyLeadEntity>>> getLeads();
  Future<Either<Failure, CompanyLeadEntity>> assignLead(String leadId, String agentId);

  // Analytics
  Future<Either<Failure, CompanyAnalyticsEntity>> getAnalytics();

  // Bulk import
  Future<Either<Failure, String>> bulkImport(List<Map<String, dynamic>> rows);

  // Campaigns
  Future<Either<Failure, List<CompanyCampaignEntity>>> getCampaigns();
  Future<Either<Failure, CompanyCampaignEntity>> getCampaign(String id);
  Future<Either<Failure, CompanyCampaignEntity>> createCampaign({
    required String name,
    String? type,
    String? targetAudience,
    double? budget,
    DateTime? startDate,
    DateTime? endDate,
  });
  Future<Either<Failure, CompanyCampaignEntity>> updateCampaign(
    String id, {
    String? name,
    String? status,
    String? type,
    String? targetAudience,
    double? budget,
    DateTime? startDate,
    DateTime? endDate,
  });
}
