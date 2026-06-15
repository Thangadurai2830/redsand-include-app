class OwnerProfile {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final bool isVerified;
  final bool isActive;
  final String avatar;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int listingCount;

  const OwnerProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.isVerified,
    required this.isActive,
    required this.avatar,
    required this.createdAt,
    required this.updatedAt,
    required this.listingCount,
  });

  OwnerProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? role,
    bool? isVerified,
    bool? isActive,
    String? avatar,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? listingCount,
  }) {
    return OwnerProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      isVerified: isVerified ?? this.isVerified,
      isActive: isActive ?? this.isActive,
      avatar: avatar ?? this.avatar,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      listingCount: listingCount ?? this.listingCount,
    );
  }
}
