import 'package:equatable/equatable.dart';

class SellerEntity extends Equatable {
  final String id;
  final String name;
  final String role;
  final String initials;
  final int propertyCount;

  const SellerEntity({
    required this.id,
    required this.name,
    required this.role,
    required this.initials,
    required this.propertyCount,
  });

  @override
  List<Object?> get props => [id, name, role, initials, propertyCount];
}
