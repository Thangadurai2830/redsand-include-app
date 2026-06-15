import 'package:dio/dio.dart';
import '../../../../../core/error/failures.dart';
import '../../../auth/data/models/auth_token_model.dart';
import '../models/register_request_model.dart';

abstract class RegisterRemoteDataSource {
  Future<AuthTokenModel> register(RegisterRequestModel request);
}

class RegisterRemoteDataSourceImpl implements RegisterRemoteDataSource {
  final Dio dio;

  RegisterRemoteDataSourceImpl({required this.dio});

  @override
  Future<AuthTokenModel> register(RegisterRequestModel request) async {
    try {
      final response = await dio.post(
        '/api/auth/register',
        data: request.toJson(),
      );
      return AuthTokenModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final msg =
          (e.response?.data as Map<String, dynamic>?)?['error'] as String?;
      throw NetworkFailure(message: msg ?? 'Registration failed');
    }
  }
}
