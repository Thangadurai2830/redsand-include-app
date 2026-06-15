import '../../domain/entities/revealed_contact_entity.dart';

class RevealedContactModel extends RevealedContactEntity {
  const RevealedContactModel({
    required super.ownerId,
    required super.ownerName,
    required super.email,
    required super.phone,
  });

  factory RevealedContactModel.fromJson(Map<String, dynamic> json) {
    final owner = json['owner'] is Map<String, dynamic>
        ? json['owner'] as Map<String, dynamic>
        : json;
    return RevealedContactModel(
      ownerId: (owner['id'] as String?) ?? '',
      ownerName: (owner['name'] as String?) ?? '',
      email: (owner['email'] as String?) ?? '',
      phone: (owner['phone'] as String?) ?? '',
    );
  }
}
