import 'package:equatable/equatable.dart';
import '../../../auth/domain/entities/user_role.dart';

class RegisterUser extends Equatable {
  final String fullName;
  final String email;
  final String phone;
  final String password;
  final UserRole? role;

  const RegisterUser({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
    this.role,
  });

  @override
  List<Object?> get props => [fullName, email, phone, password, role];
}
