import 'package:equatable/equatable.dart';

class RevealedContactEntity extends Equatable {
  final String ownerId;
  final String ownerName;
  final String email;
  final String phone;

  const RevealedContactEntity({
    required this.ownerId,
    required this.ownerName,
    required this.email,
    required this.phone,
  });

  @override
  List<Object?> get props => [ownerId, ownerName, email, phone];
}
