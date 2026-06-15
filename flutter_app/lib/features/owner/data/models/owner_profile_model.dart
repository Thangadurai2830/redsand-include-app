import '../../domain/entities/owner_profile.dart';

class OwnerProfileModel extends OwnerProfile {
  const OwnerProfileModel({
    required super.id,
    required super.name,
    required super.email,
    required super.phone,
    required super.role,
    required super.isVerified,
    required super.isActive,
    required super.avatar,
    required super.createdAt,
    required super.updatedAt,
    required super.listingCount,
  });

  factory OwnerProfileModel.fromJson(Map<String, dynamic> json) {
    final profile = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    return OwnerProfileModel(
      id: _stringValue(profile, const ['id']),
      name: _stringValue(profile, const ['name']),
      email: _stringValue(profile, const ['email']),
      phone: _stringValue(profile, const ['phone']),
      role: _stringValue(profile, const ['role']),
      isVerified: _boolValue(profile, const ['isVerified']),
      isActive: _boolValue(profile, const ['isActive']),
      avatar: _stringValue(profile, const ['avatar']),
      createdAt:
          DateTime.tryParse(_stringValue(profile, const ['createdAt'])) ??
              DateTime.now(),
      updatedAt:
          DateTime.tryParse(_stringValue(profile, const ['updatedAt'])) ??
              DateTime.now(),
      listingCount: _intValue(profile, const ['_count', 'listings'], 0),
    );
  }

  static String _stringValue(Map<String, dynamic> json, List<String> keys,
      [String defaultValue = '']) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.isNotEmpty) return value;
      if (value != null) return value.toString();
    }
    return defaultValue;
  }

  static bool _boolValue(Map<String, dynamic> json, List<String> keys,
      [bool defaultValue = false]) {
    for (final key in keys) {
      final value = json[key];
      if (value is bool) return value;
      if (value is String) return value.toLowerCase() == 'true';
      if (value is int) return value == 1;
    }
    return defaultValue;
  }

  static int _intValue(Map<String, dynamic> json, List<String> keys,
      [int defaultValue = 0]) {
    for (final key in keys) {
      final value = json[key];
      if (value is int) return value;
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) return parsed;
      }
      if (value is double) return value.toInt();
    }
    return defaultValue;
  }
}
