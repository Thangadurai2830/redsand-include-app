import 'package:equatable/equatable.dart';
import '../../../auth/domain/entities/user_role.dart';

abstract class RegisterState extends Equatable {
  const RegisterState();

  @override
  List<Object?> get props => [];
}

class RegisterInitial extends RegisterState {}

class RegisterLoading extends RegisterState {}

class RegisterSuccess extends RegisterState {
  final UserRole role;

  const RegisterSuccess({required this.role});

  @override
  List<Object?> get props => [role];
}

class RegisterFailure extends RegisterState {
  final String message;

  const RegisterFailure(this.message);

  @override
  List<Object?> get props => [message];
}
