import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/saved_search_alert_model.dart';

abstract class SavedSearchesLocalDataSource {
  Future<List<SavedSearchAlertModel>> getSavedSearches();
  Future<SavedSearchAlertModel> saveSavedSearch(SavedSearchAlertModel search);
  Future<void> removeSavedSearch(String id);
}

const _savedSearchesKey = 'saved_search_alerts';

class SavedSearchesLocalDataSourceImpl implements SavedSearchesLocalDataSource {
  final SharedPreferences sharedPreferences;

  SavedSearchesLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<List<SavedSearchAlertModel>> getSavedSearches() async {
    final encoded = sharedPreferences.getString(_savedSearchesKey);
    if (encoded == null || encoded.trim().isEmpty) return [];

    final decoded = jsonDecode(encoded);
    if (decoded is! List) return [];

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(SavedSearchAlertModel.fromJson)
        .toList();
  }

  @override
  Future<SavedSearchAlertModel> saveSavedSearch(
      SavedSearchAlertModel search) async {
    final current = await getSavedSearches();
    final id = search.id.trim().isNotEmpty
        ? search.id
        : 'saved-search-${DateTime.now().microsecondsSinceEpoch}';
    final updated = SavedSearchAlertModel(
      id: id,
      query: search.query,
      filter: search.filter,
      notifyByPush: search.notifyByPush,
      notifyInApp: search.notifyInApp,
      priceDropAlert: search.priceDropAlert,
      savedAt: search.savedAt,
      newMatchCount: search.newMatchCount,
      lastMatchedAt: search.lastMatchedAt,
    );

    final filtered = current.where((entry) => entry.id != id).toList();
    filtered.insert(0, updated);
    await _persist(filtered);
    return updated;
  }

  @override
  Future<void> removeSavedSearch(String id) async {
    final current = await getSavedSearches();
    final filtered = current.where((entry) => entry.id != id).toList();
    await _persist(filtered);
  }

  Future<void> _persist(List<SavedSearchAlertModel> searches) async {
    final encoded =
        jsonEncode(searches.map((entry) => entry.toJson()).toList());
    await sharedPreferences.setString(_savedSearchesKey, encoded);
  }
}
