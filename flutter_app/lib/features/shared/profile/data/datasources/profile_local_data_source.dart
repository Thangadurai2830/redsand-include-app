import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/site_visit_record_model.dart';
import '../models/user_profile_model.dart';

abstract class ProfileLocalDataSource {
  Future<UserProfileModel> fetchProfile();
  Future<void> saveProfile(UserProfileModel profile);
  Future<List<SiteVisitRecordModel>> fetchSiteVisits();
  Future<void> saveSiteVisits(List<SiteVisitRecordModel> visits);
}

class ProfileLocalDataSourceImpl implements ProfileLocalDataSource {
  static const _profileKey = 'cached_user_profile';
  static const _visitsKey = 'cached_site_visits';

  final SharedPreferences sharedPreferences;

  ProfileLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<UserProfileModel> fetchProfile() async {
    final raw = sharedPreferences.getString(_profileKey);
    if (raw == null) throw Exception('No cached profile');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return UserProfileModel.fromJson(json);
  }

  @override
  Future<void> saveProfile(UserProfileModel profile) async {
    await sharedPreferences.setString(
        _profileKey, jsonEncode(profile.toJson()));
  }

  @override
  Future<List<SiteVisitRecordModel>> fetchSiteVisits() async {
    final raw = sharedPreferences.getString(_visitsKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(SiteVisitRecordModel.fromJson)
        .toList();
  }

  @override
  Future<void> saveSiteVisits(List<SiteVisitRecordModel> visits) async {
    final list = visits.map((v) => v.toJson()).toList();
    await sharedPreferences.setString(_visitsKey, jsonEncode(list));
  }
}
