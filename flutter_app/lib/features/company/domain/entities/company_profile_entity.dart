import 'package:equatable/equatable.dart';

class CompanyProfileEntity extends Equatable {
  final String id;
  final String userId;
  final String name;
  final String reraId;
  final String logo;
  final bool isVerified;
  final DateTime? createdAt;

  const CompanyProfileEntity({
    required this.id,
    required this.userId,
    required this.name,
    required this.reraId,
    required this.logo,
    required this.isVerified,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, userId, name, reraId, logo, isVerified, createdAt];
}
