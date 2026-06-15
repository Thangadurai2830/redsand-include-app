Map<String, dynamic> normalizeMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.map((k, v) => MapEntry(k.toString(), v));
  return <String, dynamic>{};
}

Map<String, dynamic> unwrapObject(Map<String, dynamic> json) {
  for (final key in const ['data', 'result']) {
    final wrapped = normalizeMap(json[key]);
    if (wrapped.isNotEmpty) return wrapped;
  }
  return json;
}

List<Map<String, dynamic>> unwrapList(Map<String, dynamic> json) {
  final sources = [json['data'], json['users'], json['items'], json['results']];
  for (final source in sources) {
    if (source is List) {
      return source.whereType<Map>().map(normalizeMap).toList(growable: false);
    }
  }
  return const [];
}

String strVal(Map<String, dynamic> json, List<String> keys, {String fallback = ''}) {
  for (final key in keys) {
    final v = json[key];
    if (v is String && v.trim().isNotEmpty) return v.trim();
    if (v != null && v.toString().trim().isNotEmpty) return v.toString().trim();
  }
  return fallback;
}

int intVal(Map<String, dynamic> json, List<String> keys, {int fallback = 0}) {
  for (final key in keys) {
    final v = json[key];
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) {
      final p = int.tryParse(v.trim());
      if (p != null) return p;
    }
  }
  return fallback;
}

bool boolVal(Map<String, dynamic> json, List<String> keys, {bool fallback = false}) {
  for (final key in keys) {
    final v = json[key];
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final n = v.trim().toLowerCase();
      if (n == 'true' || n == '1') return true;
      if (n == 'false' || n == '0') return false;
    }
  }
  return fallback;
}

double? doubleVal(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final v = json[key];
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim());
  }
  return null;
}

DateTime? dateVal(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final v = json[key];
    if (v is String && v.trim().isNotEmpty) return DateTime.tryParse(v.trim());
  }
  return null;
}
