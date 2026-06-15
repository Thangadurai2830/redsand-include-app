import 'package:equatable/equatable.dart';

class CompanyAgentEntity extends Equatable {
  final String id;
  final String companyId;
  final String name;
  final String email;
  final String phone;
  final bool isActive;
  final DateTime? createdAt;

  const CompanyAgentEntity({
    required this.id,
    required this.companyId,
    required this.name,
    required this.email,
    required this.phone,
    required this.isActive,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, companyId, name, email, phone, isActive, createdAt];
}
