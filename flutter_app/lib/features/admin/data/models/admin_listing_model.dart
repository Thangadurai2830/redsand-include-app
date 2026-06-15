import '../../domain/entities/admin_listing_entity.dart';
import 'admin_json_helpers.dart';

class AdminListingOwnerModel extends AdminListingOwner {
  const AdminListingOwnerModel({required super.id, required super.name, required super.email});

  factory AdminListingOwnerModel.fromJson(Map<String, dynamic> json) {
    return AdminListingOwnerModel(
      id: strVal(json, const ['id', '_id']),
      name: strVal(json, const ['name']),
      email: strVal(json, const ['email']),
    );
  }
}

class AdminListingModel extends AdminListingEntity {
  const AdminListingModel({
    required super.id,
    required super.title,
    required super.status,
    super.purpose,
    super.city,
    super.price,
    super.owner,
    required super.mediaCount,
    required super.siteVisitCount,
    super.createdAt,
    super.updatedAt,
  });

  factory AdminListingModel.fromJson(Map<String, dynamic> json) {
    final m = unwrapObject(json);
    final ownerJson = m['owner'];
    AdminListingOwner? owner;
    if (ownerJson is Map<String, dynamic>) {
      owner = AdminListingOwnerModel.fromJson(ownerJson);
    }

    final countJson = m['_count'];
    int mediaCount = 0;
    int siteVisitCount = 0;
    if (countJson is Map<String, dynamic>) {
      mediaCount = intVal(countJson, const ['media']);
      siteVisitCount = intVal(countJson, const ['siteVisits', 'site_visits']);
    }

    return AdminListingModel(
      id: strVal(m, const ['id', '_id']),
      title: strVal(m, const ['title', 'name']),
      status: strVal(m, const ['status'], fallback: 'PENDING'),
      purpose: m['purpose'] as String?,
      city: m['city'] as String?,
      price: doubleVal(m, const ['price', 'askingPrice', 'asking_price']),
      owner: owner,
      mediaCount: mediaCount,
      siteVisitCount: siteVisitCount,
      createdAt: dateVal(m, const ['createdAt', 'created_at']),
      updatedAt: dateVal(m, const ['updatedAt', 'updated_at']),
    );
  }
}
