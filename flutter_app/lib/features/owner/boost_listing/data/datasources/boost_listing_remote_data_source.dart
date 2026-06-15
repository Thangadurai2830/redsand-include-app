import 'package:dio/dio.dart';

import '../../domain/entities/boost_history_entity.dart';
import '../../domain/entities/boost_listing_entity.dart';
import '../models/boost_history_model.dart';
import '../models/boost_result_model.dart';
import '../../../../../core/error/error_handler.dart';

abstract class BoostListingRemoteDataSource {
  Future<BoostResultModel> boostListing(String listingId, BoostPlan plan, int duration);
  Future<List<BoostHistoryEntity>> getBoostHistory({int page, int limit});
}

class BoostListingRemoteDataSourceImpl implements BoostListingRemoteDataSource {
  final Dio dio;

  BoostListingRemoteDataSourceImpl({required this.dio});

  @override
  Future<BoostResultModel> boostListing(
      String listingId, BoostPlan plan, int duration) async {
    try {
      final response = await dio.post(
        '/api/owner/listings/$listingId/boost',
        data: {'boostType': plan.boostType, 'duration': duration},
      );
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      return BoostResultModel.fromJson(payload, plan);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<List<BoostHistoryEntity>> getBoostHistory(
      {int page = 1, int limit = 20}) async {
    final response = await dio.get('/api/boosts/history',
        queryParameters: {'page': page, 'limit': limit});
    final list = _unwrapList(response.data);
    return list.map(BoostHistoryModel.fromJson).toList(growable: false);
  }

  List<Map<String, dynamic>> _unwrapList(dynamic data) {
    if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList(growable: false);
    }
    if (data is Map<String, dynamic>) {
      for (final key in const ['data', 'items', 'results', 'boosts']) {
        final v = data[key];
        if (v is List) {
          return v.whereType<Map<String, dynamic>>().toList(growable: false);
        }
      }
    }
    return const [];
  }
}
