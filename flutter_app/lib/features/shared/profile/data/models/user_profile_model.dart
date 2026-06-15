import '../../domain/entities/user_profile.dart';

class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required super.fullName,
    required super.email,
    required super.phone,
    required super.address,
    required super.avatarUrl,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final profile = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    return UserProfileModel(
      fullName: _stringValue(
          profile, const ['full_name', 'name', 'fullName'], 'Guest User'),
      email: _stringValue(profile, const ['email'], ''),
      phone:
          _stringValue(profile, const ['phone', 'mobile', 'phone_number'], ''),
      address: _stringValue(
          profile, const ['address', 'location', 'address_line'], ''),
      avatarUrl: _stringValue(
          profile, const ['avatar_url', 'avatar', 'photo_url'], ''),
    );
  }

  Map<String, dynamic> toJson() => {
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'address': address,
      };

  static String _stringValue(
    Map<String, dynamic> json,
    List<String> keys,
    String fallback,
  ) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return fallback;
  }
}
