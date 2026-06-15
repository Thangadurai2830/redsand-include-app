import 'package:dio/dio.dart';

import '../../../../owner/data/models/owner_buyer_interest_model.dart';
import '../../../../owner/data/models/owner_dashboard_json.dart';
import '../models/owner_site_visit_model.dart';
import '../../../../../core/error/error_handler.dart';

abstract class SeekerInteractionsRemoteDataSource {
  Future<List<OwnerBuyerInterestModel>> getInterests();
  Future<List<OwnerSiteVisitModel>> getSiteVisits();
  Future<OwnerSiteVisitModel> respondToSiteVisit(String visitId, String status);
}

class SeekerInteractionsRemoteDataSourceImpl
    implements SeekerInteractionsRemoteDataSource {
  final Dio dio;

  SeekerInteractionsRemoteDataSourceImpl({required this.dio});

  @override
  Future<List<OwnerBuyerInterestModel>> getInterests() async {
    final response = await dio.get('/api/owner/interests');
    final payload = response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : <String, dynamic>{'data': response.data};
    return unwrapList(payload)
        .map(OwnerBuyerInterestModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<List<OwnerSiteVisitModel>> getSiteVisits() async {
    final response = await dio.get('/api/owner/site-visits');
    final payload = response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : <String, dynamic>{'data': response.data};
    // handle 'site_visits' or 'visits' key in addition to defaults
    final raw = _extractList(payload);
    return raw.map(OwnerSiteVisitModel.fromJson).toList(growable: false);
  }

  @override
  Future<OwnerSiteVisitModel> respondToSiteVisit(
      String visitId, String status) async {
    try {
      final response = await dio.patch(
        '/api/owner/site-visits/$visitId',
        data: {'status': status},
      );
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return OwnerSiteVisitModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  List<Map<String, dynamic>> _extractList(Map<String, dynamic> json) {
    final sources = [
      json['data'],
      json['site_visits'],
      json['visits'],
      json['items'],
      json['results'],
    ];
    for (final source in sources) {
      if (source is List) {
        return source
            .whereType<Map>()
            .map(normalizeMap)
            .toList(growable: false);
      }
    }
    return const [];
  }
}
