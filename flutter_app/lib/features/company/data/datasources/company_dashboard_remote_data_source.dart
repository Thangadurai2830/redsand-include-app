import 'package:dio/dio.dart';

import '../models/company_agent_model.dart';
import '../models/company_analytics_model.dart';
import '../models/company_campaign_model.dart';
import '../models/company_dashboard_json.dart';
import '../models/company_lead_model.dart';
import '../models/company_profile_model.dart';
import '../models/company_project_model.dart';
import '../models/company_unit_model.dart';
import '../../../../../core/error/error_handler.dart';

abstract class CompanyDashboardRemoteDataSource {
  Future<CompanyProfileModel> getProfile();
  Future<CompanyProfileModel> createProfile(Map<String, dynamic> body);
  Future<CompanyProfileModel> updateProfile(Map<String, dynamic> body);

  Future<List<CompanyProjectModel>> getProjects();
  Future<CompanyProjectModel> getProject(String id);
  Future<CompanyProjectModel> createProject(Map<String, dynamic> body);
  Future<CompanyProjectModel> updateProject(String id, Map<String, dynamic> body);

  Future<List<CompanyUnitModel>> getUnits(String projectId);
  Future<CompanyUnitModel> addUnit(String projectId, Map<String, dynamic> body);
  Future<CompanyUnitModel> updateUnit(
      String projectId, String unitId, Map<String, dynamic> body);

  Future<List<CompanyAgentModel>> getAgents();
  Future<CompanyAgentModel> addAgent(Map<String, dynamic> body);

  Future<List<CompanyLeadModel>> getLeads();

  Future<CompanyAnalyticsModel> getAnalytics();

  Future<String> bulkImport(List<Map<String, dynamic>> rows);

  // Agents
  Future<CompanyAgentModel> updateAgent(String id, Map<String, dynamic> body);

  // Leads
  Future<CompanyLeadModel> assignLead(String leadId, String agentId);

  // Campaigns
  Future<List<CompanyCampaignModel>> getCampaigns();
  Future<CompanyCampaignModel> getCampaign(String id);
  Future<CompanyCampaignModel> createCampaign(Map<String, dynamic> body);
  Future<CompanyCampaignModel> updateCampaign(String id, Map<String, dynamic> body);
}

class CompanyDashboardRemoteDataSourceImpl
    implements CompanyDashboardRemoteDataSource {
  final Dio dio;

  const CompanyDashboardRemoteDataSourceImpl({required this.dio});

  // ── Profile ──────────────────────────────────────────────────────────────

  @override
  Future<CompanyProfileModel> getProfile() async {
    try {
      final res = await dio.get('/api/company');
      return CompanyProfileModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<CompanyProfileModel> createProfile(Map<String, dynamic> body) async {
    try {
      final res = await dio.post('/api/company', data: body);
      return CompanyProfileModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<CompanyProfileModel> updateProfile(Map<String, dynamic> body) async {
    try {
      final res = await dio.put('/api/company', data: body);
      return CompanyProfileModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Projects ─────────────────────────────────────────────────────────────

  @override
  Future<List<CompanyProjectModel>> getProjects() async {
    final res = await dio.get('/api/company/projects');
    return _unwrapList(_asMap(res.data))
        .map(CompanyProjectModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<CompanyProjectModel> getProject(String id) async {
    try {
      final res = await dio.get('/api/company/projects/$id');
      return CompanyProjectModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<CompanyProjectModel> createProject(Map<String, dynamic> body) async {
    try {
      final res = await dio.post('/api/company/projects', data: body);
      return CompanyProjectModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<CompanyProjectModel> updateProject(
      String id, Map<String, dynamic> body) async {
    try {
      final res = await dio.put('/api/company/projects/$id', data: body);
      return CompanyProjectModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Units ─────────────────────────────────────────────────────────────────

  @override
  Future<List<CompanyUnitModel>> getUnits(String projectId) async {
    final res = await dio.get('/api/company/projects/$projectId/units');
    return _unwrapList(_asMap(res.data), extra: const ['units'])
        .map((u) => CompanyUnitModel.fromJson(u, projectId: projectId))
        .toList(growable: false);
  }

  @override
  Future<CompanyUnitModel> addUnit(
      String projectId, Map<String, dynamic> body) async {
    try {
      final res =
          await dio.post('/api/company/projects/$projectId/units', data: body);
      return CompanyUnitModel.fromJson(_asMap(res.data), projectId: projectId);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<CompanyUnitModel> updateUnit(
      String projectId, String unitId, Map<String, dynamic> body) async {
    try {
      final res = await dio.put(
          '/api/company/projects/$projectId/units/$unitId',
          data: body);
      return CompanyUnitModel.fromJson(_asMap(res.data), projectId: projectId);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Agents ────────────────────────────────────────────────────────────────

  @override
  Future<List<CompanyAgentModel>> getAgents() async {
    final res = await dio.get('/api/company/agents');
    return _unwrapList(_asMap(res.data), extra: const ['agents'])
        .map(CompanyAgentModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<CompanyAgentModel> addAgent(Map<String, dynamic> body) async {
    try {
      final res = await dio.post('/api/company/agents', data: body);
      return CompanyAgentModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Leads ─────────────────────────────────────────────────────────────────

  @override
  Future<List<CompanyLeadModel>> getLeads() async {
    final res = await dio.get('/api/company/leads');
    return _unwrapList(_asMap(res.data), extra: const ['leads'])
        .map(CompanyLeadModel.fromJson)
        .toList(growable: false);
  }

  // ── Analytics ─────────────────────────────────────────────────────────────

  @override
  Future<CompanyAnalyticsModel> getAnalytics() async {
    try {
      final res = await dio.get('/api/company/analytics');
      return CompanyAnalyticsModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Agent update ─────────────────────────────────────────────────────────

  @override
  Future<CompanyAgentModel> updateAgent(String id, Map<String, dynamic> body) async {
    try {
      final res = await dio.patch('/api/company/agents/$id', data: body);
      return CompanyAgentModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Lead assign ───────────────────────────────────────────────────────────

  @override
  Future<CompanyLeadModel> assignLead(String leadId, String agentId) async {
    try {
      final res = await dio.post('/api/company/leads/$leadId/assign', data: {'agentId': agentId});
      return CompanyLeadModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Campaigns ─────────────────────────────────────────────────────────────

  @override
  Future<List<CompanyCampaignModel>> getCampaigns() async {
    final res = await dio.get('/api/company/campaigns');
    return _unwrapList(_asMap(res.data), extra: const ['campaigns'])
        .map(CompanyCampaignModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<CompanyCampaignModel> getCampaign(String id) async {
    try {
      final res = await dio.get('/api/company/campaigns/$id');
      return CompanyCampaignModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<CompanyCampaignModel> createCampaign(Map<String, dynamic> body) async {
    try {
      final res = await dio.post('/api/company/campaigns', data: body);
      return CompanyCampaignModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<CompanyCampaignModel> updateCampaign(String id, Map<String, dynamic> body) async {
    try {
      final res = await dio.patch('/api/company/campaigns/$id', data: body);
      return CompanyCampaignModel.fromJson(_asMap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Bulk Import ───────────────────────────────────────────────────────────

  @override
  Future<String> bulkImport(List<Map<String, dynamic>> rows) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromString(
          _rowsToJsonString(rows),
          filename: 'import.json',
          contentType: DioMediaType('application', 'json'),
        ),
      });
      final res = await dio.post('/api/company/bulk-import', data: formData);
      final payload = _asMap(res.data);
      return payload['message']?.toString() ?? 'Import complete';
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return data.map((k, v) => MapEntry(k.toString(), v));
    return <String, dynamic>{};
  }

  List<Map<String, dynamic>> _unwrapList(Map<String, dynamic> json,
      {List<String> extra = const []}) {
    final sources = [...extra, 'data', 'items', 'results'];
    for (final key in sources) {
      final v = json[key];
      if (v is List) {
        return v.whereType<Map>().map(normalizeMap).toList(growable: false);
      }
    }
    return const [];
  }

  String _rowsToJsonString(List<Map<String, dynamic>> rows) {
    final buffer = StringBuffer('[');
    for (var i = 0; i < rows.length; i++) {
      buffer.write(_mapToJson(rows[i]));
      if (i < rows.length - 1) buffer.write(',');
    }
    buffer.write(']');
    return buffer.toString();
  }

  String _mapToJson(Map<String, dynamic> m) {
    final pairs = m.entries.map((e) {
      final v = e.value;
      final encoded =
          v is String ? '"${v.replaceAll('"', '\\"')}"' : v.toString();
      return '"${e.key}":$encoded';
    });
    return '{${pairs.join(',')}}';
  }
}
