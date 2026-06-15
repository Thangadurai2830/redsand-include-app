import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  final String fullName;
  final String email;
  final String phone;
  final String address;
  final String avatarUrl;

  const UserProfile({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.address,
    required this.avatarUrl,
  });

  @override
  List<Object?> get props => [fullName, email, phone, address, avatarUrl];
}
