import 'package:equatable/equatable.dart';
import '../../../auth/domain/entities/user_role.dart';

abstract class RegisterEvent extends Equatable {
  const RegisterEvent();

  @override
  List<Object?> get props => [];
}

class RegisterSubmitted extends RegisterEvent {
  final String fullName;
  final String email;
  final String phone;
  final String password;
  final UserRole? role;

  const RegisterSubmitted({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
    this.role,
  });

  @override
  List<Object?> get props => [fullName, email, phone, password, role];
}
