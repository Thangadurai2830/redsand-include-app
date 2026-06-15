import 'package:equatable/equatable.dart';

class AdminFeatureFlagEntity extends Equatable {
  final String id;
  final String key;
  final dynamic value;
  final bool enabled;
  final String? updatedBy;
  final DateTime? updatedAt;

  const AdminFeatureFlagEntity({
    required this.id,
    required this.key,
    required this.value,
    required this.enabled,
    this.updatedBy,
    this.updatedAt,
  });

  @override
  List<Object?> get props => [id, key, value, enabled, updatedBy, updatedAt];
}
