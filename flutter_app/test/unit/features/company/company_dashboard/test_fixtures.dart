import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/company/data/models/company_agent_model.dart';
import 'package:flutter_app/features/company/data/models/company_analytics_model.dart';
import 'package:flutter_app/features/company/data/models/company_lead_model.dart';
import 'package:flutter_app/features/company/data/models/company_profile_model.dart';
import 'package:flutter_app/features/company/data/models/company_project_model.dart';
import 'package:flutter_app/features/company/data/models/company_unit_model.dart';
import 'package:flutter_app/features/company/domain/entities/company_agent_entity.dart';
import 'package:flutter_app/features/company/domain/entities/company_analytics_entity.dart';
import 'package:flutter_app/features/company/domain/entities/company_campaign_entity.dart';
import 'package:flutter_app/features/company/domain/entities/company_lead_entity.dart';
import 'package:flutter_app/features/company/domain/entities/company_profile_entity.dart';
import 'package:flutter_app/features/company/domain/entities/company_project_entity.dart';
import 'package:flutter_app/features/company/domain/entities/company_unit_entity.dart';
import 'package:flutter_app/features/company/domain/entities/lead_status.dart';
import 'package:flutter_app/features/company/domain/entities/project_status.dart';
import 'package:flutter_app/features/company/domain/entities/unit_status.dart';
import 'package:flutter_app/features/company/domain/repositories/company_dashboard_repository.dart';
import 'package:flutter_app/features/company/domain/usecases/add_company_agent.dart';
import 'package:flutter_app/features/company/domain/usecases/add_company_unit.dart';
import 'package:flutter_app/features/company/domain/usecases/bulk_import_company_units.dart';
import 'package:flutter_app/features/company/domain/usecases/create_company_profile.dart';
import 'package:flutter_app/features/company/domain/usecases/create_company_project.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_agents.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_analytics.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_leads.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_profile.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_project.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_projects.dart';
import 'package:flutter_app/features/company/domain/usecases/get_company_units.dart';
import 'package:flutter_app/features/company/domain/usecases/assign_company_lead.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_agent.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_profile.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_project.dart';
import 'package:flutter_app/features/company/domain/usecases/update_company_unit.dart';

// ─── Entity fixtures ──────────────────────────────────────────────────────────

CompanyProfileEntity sampleProfile() => CompanyProfileEntity(
      id: 'co-1',
      userId: 'usr-1',
      name: 'Redsand Builders',
      reraId: 'RERA-HYD-001',
      logo: 'https://cdn.example.com/logo.png',
      isVerified: true,
      createdAt: DateTime(2024, 1, 1),
    );

CompanyUnitEntity sampleUnit({String id = 'unit-1', String projectId = 'proj-1'}) =>
    CompanyUnitEntity(
      id: id,
      projectId: projectId,
      name: 'Unit A-101',
      bhk: 3,
      area: 1450.0,
      price: 7500000.0,
      floor: 1,
      status: UnitStatus.available,
      createdAt: DateTime(2024, 2, 1),
    );

CompanyProjectEntity sampleProject({bool withUnits = false}) => CompanyProjectEntity(
      id: 'proj-1',
      companyId: 'co-1',
      name: 'Skyline Residency',
      description: 'Premium apartments in Gachibowli.',
      launchDate: DateTime(2025, 6, 1),
      phase: 'Phase 1',
      status: ProjectStatus.ongoing,
      units: withUnits ? [sampleUnit()] : const [],
      createdAt: DateTime(2024, 1, 15),
    );

CompanyAgentEntity sampleAgent() => CompanyAgentEntity(
      id: 'agent-1',
      companyId: 'co-1',
      name: 'Kavya Reddy',
      email: 'kavya@redsand.in',
      phone: '9876543210',
      isActive: true,
      createdAt: DateTime(2024, 3, 1),
    );

CompanyLeadEntity sampleLead() => CompanyLeadEntity(
      id: 'lead-1',
      listingId: 'list-1',
      listingAddress: '12 Jubilee Hills',
      listingCity: 'Hyderabad',
      buyerId: 'buyer-1',
      buyerName: 'Ravi Kumar',
      buyerEmail: 'ravi@buyer.com',
      buyerPhone: '9988776655',
      status: LeadStatus.newLead,
      score: LeadScore.hot,
      assignedTo: null,
      createdAt: DateTime(2024, 5, 1),
    );

CompanyAnalyticsEntity sampleAnalytics() => const CompanyAnalyticsEntity(
      totalProjects: 3,
      upcomingProjects: 1,
      ongoingProjects: 1,
      completedProjects: 1,
      totalAgents: 5,
      activeAgents: 4,
      inactiveAgents: 1,
      totalUnits: 40,
      availableUnits: 25,
      soldUnits: 15,
    );

// ─── Model fixtures ───────────────────────────────────────────────────────────

CompanyProfileModel sampleProfileModel() => CompanyProfileModel(
      id: 'co-1',
      userId: 'usr-1',
      name: 'Redsand Builders',
      reraId: 'RERA-HYD-001',
      logo: 'https://cdn.example.com/logo.png',
      isVerified: true,
      createdAt: DateTime(2024, 1, 1),
    );

CompanyUnitModel sampleUnitModel({String projectId = 'proj-1'}) => CompanyUnitModel(
      id: 'unit-1',
      projectId: projectId,
      name: 'Unit A-101',
      bhk: 3,
      area: 1450.0,
      price: 7500000.0,
      floor: 1,
      status: UnitStatus.available,
      createdAt: DateTime(2024, 2, 1),
    );

CompanyProjectModel sampleProjectModel() => CompanyProjectModel(
      id: 'proj-1',
      companyId: 'co-1',
      name: 'Skyline Residency',
      description: 'Premium apartments in Gachibowli.',
      launchDate: DateTime(2025, 6, 1),
      phase: 'Phase 1',
      status: ProjectStatus.ongoing,
      units: const [],
      createdAt: DateTime(2024, 1, 15),
    );

CompanyAgentModel sampleAgentModel() => CompanyAgentModel(
      id: 'agent-1',
      companyId: 'co-1',
      name: 'Kavya Reddy',
      email: 'kavya@redsand.in',
      phone: '9876543210',
      isActive: true,
      createdAt: DateTime(2024, 3, 1),
    );

CompanyLeadModel sampleLeadModel() => CompanyLeadModel(
      id: 'lead-1',
      listingId: 'list-1',
      listingAddress: '12 Jubilee Hills',
      listingCity: 'Hyderabad',
      buyerId: 'buyer-1',
      buyerName: 'Ravi Kumar',
      buyerEmail: 'ravi@buyer.com',
      buyerPhone: '9988776655',
      status: LeadStatus.newLead,
      score: LeadScore.hot,
      assignedTo: null,
      createdAt: DateTime(2024, 5, 1),
    );

CompanyAnalyticsModel sampleAnalyticsModel() => const CompanyAnalyticsModel(
      totalProjects: 3,
      upcomingProjects: 1,
      ongoingProjects: 1,
      completedProjects: 1,
      totalAgents: 5,
      activeAgents: 4,
      inactiveAgents: 1,
      totalUnits: 40,
      availableUnits: 25,
      soldUnits: 15,
    );

// ─── JSON fixtures ────────────────────────────────────────────────────────────

// These fixtures are flat (no 'data' wrapper) because models call fromJson
// directly on the already-unwrapped object — the datasource handles HTTP
// envelope extraction before handing maps to models.

Map<String, dynamic> profileJson() => {
      'id': 'co-1',
      'userId': 'usr-1',
      'name': 'Redsand Builders',
      'reraId': 'RERA-HYD-001',
      'logo': 'https://cdn.example.com/logo.png',
      'isVerified': true,
      'createdAt': '2024-01-01T00:00:00.000Z',
    };

Map<String, dynamic> projectJson() => {
      'id': 'proj-1',
      'companyId': 'co-1',
      'name': 'Skyline Residency',
      'description': 'Premium apartments in Gachibowli.',
      'launchDate': '2025-06-01T00:00:00.000Z',
      'phase': 'Phase 1',
      'status': 'ONGOING',
      'units': [],
      'createdAt': '2024-01-15T00:00:00.000Z',
    };

Map<String, dynamic> unitJson({String projectId = 'proj-1'}) => {
      'id': 'unit-1',
      'projectId': projectId,
      'name': 'Unit A-101',
      'bhk': 3,
      'area': 1450.0,
      'price': 7500000.0,
      'floor': 1,
      'status': 'available',
      'createdAt': '2024-02-01T00:00:00.000Z',
    };

Map<String, dynamic> agentJson() => {
      'id': 'agent-1',
      'companyId': 'co-1',
      'name': 'Kavya Reddy',
      'email': 'kavya@redsand.in',
      'phone': '9876543210',
      'isActive': true,
      'createdAt': '2024-03-01T00:00:00.000Z',
    };

Map<String, dynamic> leadJson() => {
      'id': 'lead-1',
      'status': 'NEW',
      'score': 'hot',
      'listing': {
        'id': 'list-1',
        'address': '12 Jubilee Hills',
        'city': 'Hyderabad',
      },
      'buyer': {
        'id': 'buyer-1',
        'name': 'Ravi Kumar',
        'email': 'ravi@buyer.com',
        'phone': '9988776655',
      },
      'createdAt': '2024-05-01T00:00:00.000Z',
    };

Map<String, dynamic> analyticsJson() => {
      'projects': {
        'total': 3,
        'upcoming': 1,
        'ongoing': 1,
        'completed': 1,
      },
      'agents': {
        'total': 5,
        'active': 4,
        'inactive': 1,
      },
      'units': {
        'total': 40,
        'available': 25,
        'sold': 15,
      },
    };

// ─── Fake repository ──────────────────────────────────────────────────────────

class FakeCompanyDashboardRepository implements CompanyDashboardRepository {
  Failure? failureToThrow;
  CompanyProfileEntity? profileOverride;
  List<CompanyProjectEntity>? projectsOverride;
  CompanyProjectEntity? projectOverride;
  List<CompanyUnitEntity>? unitsOverride;
  List<CompanyAgentEntity>? agentsOverride;
  CompanyAgentEntity? agentOverride;
  List<CompanyLeadEntity>? leadsOverride;
  CompanyAnalyticsEntity? analyticsOverride;

  Either<Failure, T> _result<T>(T value) =>
      failureToThrow != null ? Left(failureToThrow!) : Right(value);

  @override
  Future<Either<Failure, CompanyProfileEntity>> getProfile() async =>
      _result(profileOverride ?? sampleProfile());

  @override
  Future<Either<Failure, CompanyProfileEntity>> createProfile({
    required String name,
    required String reraId,
    String? logo,
  }) async =>
      _result(profileOverride ?? sampleProfile());

  @override
  Future<Either<Failure, CompanyProfileEntity>> updateProfile({
    String? name,
    String? reraId,
    String? logo,
  }) async =>
      _result(profileOverride ?? sampleProfile());

  @override
  Future<Either<Failure, List<CompanyProjectEntity>>> getProjects() async =>
      _result(projectsOverride ?? [sampleProject()]);

  @override
  Future<Either<Failure, CompanyProjectEntity>> getProject(String id) async =>
      _result(projectOverride ?? sampleProject(withUnits: true));

  @override
  Future<Either<Failure, CompanyProjectEntity>> createProject({
    required String name,
    String? description,
    String? phase,
    String? status,
    DateTime? launchDate,
  }) async =>
      _result(projectOverride ?? sampleProject());

  @override
  Future<Either<Failure, CompanyProjectEntity>> updateProject(
    String id, {
    String? name,
    String? description,
    String? phase,
    String? status,
    DateTime? launchDate,
  }) async =>
      _result(projectOverride ?? sampleProject());

  @override
  Future<Either<Failure, List<CompanyUnitEntity>>> getUnits(
          String projectId) async =>
      _result(unitsOverride ?? [sampleUnit(projectId: projectId)]);

  @override
  Future<Either<Failure, CompanyUnitEntity>> addUnit(
    String projectId, {
    required String name,
    required double area,
    required double price,
    int? bhk,
    int? floor,
  }) async =>
      _result(sampleUnit(projectId: projectId));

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
  }) async =>
      _result(sampleUnit(projectId: projectId));

  @override
  Future<Either<Failure, List<CompanyAgentEntity>>> getAgents() async =>
      _result(agentsOverride ?? [sampleAgent()]);

  @override
  Future<Either<Failure, CompanyAgentEntity>> addAgent({
    required String name,
    required String email,
    required String phone,
  }) async =>
      _result(agentOverride ?? sampleAgent());

  @override
  Future<Either<Failure, CompanyAgentEntity>> updateAgent(
    String id, {
    String? name,
    String? email,
    String? phone,
    bool? isActive,
  }) async =>
      _result(agentOverride ?? sampleAgent());

  @override
  Future<Either<Failure, List<CompanyLeadEntity>>> getLeads() async =>
      _result(leadsOverride ?? [sampleLead()]);

  @override
  Future<Either<Failure, CompanyLeadEntity>> assignLead(
          String leadId, String agentId) async =>
      _result(leadsOverride?.first ?? sampleLead());

  @override
  Future<Either<Failure, CompanyAnalyticsEntity>> getAnalytics() async =>
      _result(analyticsOverride ?? sampleAnalytics());

  @override
  Future<Either<Failure, String>> bulkImport(
          List<Map<String, dynamic>> rows) async =>
      _result('Bulk import complete: ${rows.length} unit(s) imported');

  @override
  Future<Either<Failure, List<CompanyCampaignEntity>>> getCampaigns() async =>
      _result([]);

  @override
  Future<Either<Failure, CompanyCampaignEntity>> getCampaign(String id) async =>
      Left(failureToThrow ?? const NetworkFailure());

  @override
  Future<Either<Failure, CompanyCampaignEntity>> createCampaign({
    required String name,
    String? type,
    String? targetAudience,
    double? budget,
    DateTime? startDate,
    DateTime? endDate,
  }) async =>
      Left(failureToThrow ?? const NetworkFailure());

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
  }) async =>
      Left(failureToThrow ?? const NetworkFailure());
}

// ─── Fake use cases ───────────────────────────────────────────────────────────

class FakeGetProfile implements GetCompanyProfile {
  final Either<Failure, CompanyProfileEntity> result;
  bool called = false;
  FakeGetProfile(this.result);
  @override
  Future<Either<Failure, CompanyProfileEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeCreateProfile implements CreateCompanyProfile {
  final Either<Failure, CompanyProfileEntity> result;
  bool called = false;
  FakeCreateProfile(this.result);
  @override
  Future<Either<Failure, CompanyProfileEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeUpdateProfile implements UpdateCompanyProfile {
  final Either<Failure, CompanyProfileEntity> result;
  bool called = false;
  FakeUpdateProfile(this.result);
  @override
  Future<Either<Failure, CompanyProfileEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeGetProjects implements GetCompanyProjects {
  final Either<Failure, List<CompanyProjectEntity>> result;
  bool called = false;
  FakeGetProjects(this.result);
  @override
  Future<Either<Failure, List<CompanyProjectEntity>>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeGetProject implements GetCompanyProject {
  final Either<Failure, CompanyProjectEntity> result;
  String? lastId;
  FakeGetProject(this.result);
  @override
  Future<Either<Failure, CompanyProjectEntity>> call(String id) async {
    lastId = id;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeCreateProject implements CreateCompanyProject {
  final Either<Failure, CompanyProjectEntity> result;
  bool called = false;
  FakeCreateProject(this.result);
  @override
  Future<Either<Failure, CompanyProjectEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeUpdateProject implements UpdateCompanyProject {
  final Either<Failure, CompanyProjectEntity> result;
  bool called = false;
  FakeUpdateProject(this.result);
  @override
  Future<Either<Failure, CompanyProjectEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeGetAgents implements GetCompanyAgents {
  final Either<Failure, List<CompanyAgentEntity>> result;
  bool called = false;
  FakeGetAgents(this.result);
  @override
  Future<Either<Failure, List<CompanyAgentEntity>>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeAddAgent implements AddCompanyAgent {
  final Either<Failure, CompanyAgentEntity> result;
  bool called = false;
  FakeAddAgent(this.result);
  @override
  Future<Either<Failure, CompanyAgentEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeGetLeads implements GetCompanyLeads {
  final Either<Failure, List<CompanyLeadEntity>> result;
  bool called = false;
  FakeGetLeads(this.result);
  @override
  Future<Either<Failure, List<CompanyLeadEntity>>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeGetAnalytics implements GetCompanyAnalytics {
  final Either<Failure, CompanyAnalyticsEntity> result;
  bool called = false;
  FakeGetAnalytics(this.result);
  @override
  Future<Either<Failure, CompanyAnalyticsEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeGetUnits implements GetCompanyUnits {
  final Either<Failure, List<CompanyUnitEntity>> result;
  String? lastProjectId;
  FakeGetUnits(this.result);
  @override
  Future<Either<Failure, List<CompanyUnitEntity>>> call(String projectId) async {
    lastProjectId = projectId;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeAddUnit implements AddCompanyUnit {
  final Either<Failure, CompanyUnitEntity> result;
  bool called = false;
  FakeAddUnit(this.result);
  @override
  Future<Either<Failure, CompanyUnitEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeUpdateUnit implements UpdateCompanyUnit {
  final Either<Failure, CompanyUnitEntity> result;
  bool called = false;
  FakeUpdateUnit(this.result);
  @override
  Future<Either<Failure, CompanyUnitEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeBulkImport implements BulkImportCompanyUnits {
  final Either<Failure, String> result;
  bool called = false;
  FakeBulkImport(this.result);
  @override
  Future<Either<Failure, String>> call(List<Map<String, dynamic>> rows) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeUpdateAgent implements UpdateCompanyAgent {
  final Either<Failure, CompanyAgentEntity> result;
  bool called = false;
  FakeUpdateAgent(this.result);
  @override
  Future<Either<Failure, CompanyAgentEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}

class FakeAssignLead implements AssignCompanyLead {
  final Either<Failure, CompanyLeadEntity> result;
  bool called = false;
  FakeAssignLead(this.result);
  @override
  Future<Either<Failure, CompanyLeadEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  CompanyDashboardRepository get repository => throw UnimplementedError();
}
