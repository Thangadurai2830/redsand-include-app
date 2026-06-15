import 'dart:io';

import 'package:dio/dio.dart';

import '../../../../core/error/error_handler.dart';
import '../../../owner/add_listing/data/datasources/add_listing_remote_data_source.dart';
import '../../../owner/add_listing/data/models/created_listing_model.dart';
import '../../../owner/add_listing/domain/entities/add_listing_draft_entity.dart';

class SellerAddListingDataSource implements AddListingRemoteDataSource {
  final Dio dio;

  SellerAddListingDataSource({required this.dio});

  @override
  Future<CreatedListingModel> createListing(AddListingDraftEntity draft) async {
    try {
      final body = _draftToJson(draft);
      final response = await dio.post('/api/seller/listings', data: body);
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return CreatedListingModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<List<String>> uploadMedia({
    required String listingId,
    required List<String> filePaths,
    required bool isVideo,
  }) async {
    final results = <String>[];
    for (final path in filePaths) {
      final file = File(path);
      final fileName = file.path.split('/').last;
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(path, filename: fileName),
        'type': isVideo ? 'VIDEO' : 'IMAGE',
      });
      final response = await dio.post(
        '/api/seller/listings/$listingId/media',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      final data = payload['data'];
      if (data is Map<String, dynamic>) {
        final filePath = data['filePath'] as String?;
        if (filePath != null) results.add(filePath);
      }
    }
    return results;
  }

  @override
  Future<void> deleteMedia({
    required String listingId,
    required String mediaId,
  }) async {
    try {
      await dio.delete('/api/seller/listings/$listingId/media/$mediaId');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<Map<String, dynamic>> generateAiContent(
      AddListingDraftEntity draft) async {
    final body = {
      'property_type': draft.propertyType?.name,
      'bhk': draft.bhk?.name,
      'furnishing_status': draft.furnishingStatus?.name,
      'floor': draft.floor,
      'total_floors': draft.totalFloors,
      'locality': draft.locality,
      'city': draft.city,
      'amenities': draft.allAmenities,
      'listing_for': draft.listingFor.name,
    };
    final response = await dio.post('/api/ai/listing-description', data: body);
    if (response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    return <String, dynamic>{};
  }

  Map<String, dynamic> _draftToJson(AddListingDraftEntity draft) {
    final purposeMap = {
      ListingFor.rent: 'RENT',
      ListingFor.sale: 'SALE',
      ListingFor.pgHostel: 'RENT',
    };
    final typeMap = {
      PropertyType.apartment: 'APARTMENT',
      PropertyType.villa: 'VILLA',
      PropertyType.house: 'APARTMENT',
      PropertyType.plot: 'PLOT',
      PropertyType.commercial: 'COMMERCIAL',
      PropertyType.pg: 'PG',
    };
    final furnishingMap = {
      FurnishingStatus.unfurnished: 'UNFURNISHED',
      FurnishingStatus.semifurnished: 'SEMI_FURNISHED',
      FurnishingStatus.fullyfurnished: 'FULLY_FURNISHED',
    };
    final bhkMap = {
      BhkType.studio: 0,
      BhkType.one: 1,
      BhkType.two: 2,
      BhkType.three: 3,
      BhkType.four: 4,
      BhkType.fivePlus: 5,
    };

    final purpose = draft.listingFor;
    final body = <String, dynamic>{
      'purpose': purposeMap[purpose] ?? 'RENT',
      'type': typeMap[draft.propertyType] ?? 'APARTMENT',
      'description': draft.aiDescription.isNotEmpty
          ? draft.aiDescription
          : 'No description provided.',
      'amenities': draft.allAmenities,
      'address': draft.address ?? '',
      'city': draft.city ?? '',
      'locality': draft.locality ?? '',
      'lat': draft.latitude ?? 0.0,
      'lng': draft.longitude ?? 0.0,
    };

    if (draft.bhk != null) body['bhk'] = bhkMap[draft.bhk];
    if (draft.furnishingStatus != null) {
      body['furnishing'] = furnishingMap[draft.furnishingStatus];
    }
    // For SALE, send price; for RENT/PG, send rent
    if (purpose == ListingFor.sale) {
      if (draft.rent != null) body['price'] = draft.rent;
    } else {
      if (draft.rent != null) body['rent'] = draft.rent;
    }

    return body;
  }
}
