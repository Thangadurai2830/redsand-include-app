import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/shared/register/data/datasources/register_remote_data_source.dart';
import 'package:flutter_app/features/shared/register/data/models/register_request_model.dart';
import 'package:flutter_app/features/shared/register/domain/entities/register_user.dart';

class _FakeDio extends Fake implements Dio {
  final int statusCode;
  final dynamic data;
  final bool throwDio;

  _FakeDio({this.statusCode = 200, required this.data, this.throwDio = false});

  @override
  Future<Response<T>> post<T>(String path,
      {data,
      queryParameters,
      options,
      cancelToken,
      onSendProgress,
      onReceiveProgress}) async {
    if (throwDio) {
      throw DioException(
        requestOptions: RequestOptions(path: path),
        response: Response(
          requestOptions: RequestOptions(path: path),
          statusCode: statusCode,
          data: this.data,
        ),
        type: DioExceptionType.badResponse,
      );
    }
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: statusCode,
      data: this.data as T,
    );
  }
}

const _validUser = RegisterUser(
  fullName: 'Test User',
  email: 'test@example.com',
  phone: '+911234567890',
  password: 'password123',
);

RegisterRequestModel _requestModel() =>
    RegisterRequestModel.fromEntity(_validUser);

Map<String, dynamic> _successPayload() => {
      'accessToken': 'access-token',
      'refreshToken': 'refresh-token',
      'role': 'USER',
    };

void main() {
  group('RegisterRemoteDataSourceImpl.register', () {
    test('returns AuthTokenModel on 201', () async {
      final ds = RegisterRemoteDataSourceImpl(
        dio: _FakeDio(statusCode: 201, data: _successPayload()),
      );

      final token = await ds.register(_requestModel());

      expect(token.accessToken, 'access-token');
      expect(token.refreshToken, 'refresh-token');
    });

    test('returns AuthTokenModel on 200 as well', () async {
      final ds = RegisterRemoteDataSourceImpl(
        dio: _FakeDio(data: _successPayload()),
      );

      final token = await ds.register(_requestModel());

      expect(token.accessToken, 'access-token');
    });

    test('throws NetworkFailure with server error message on 409', () async {
      final ds = RegisterRemoteDataSourceImpl(
        dio: _FakeDio(
          statusCode: 409,
          data: {'error': 'email already in use'},
          throwDio: true,
        ),
      );

      expect(
        () => ds.register(_requestModel()),
        throwsA(isA<NetworkFailure>()
            .having((f) => f.message, 'message', 'email already in use')),
      );
    });

    test('throws NetworkFailure with fallback message when no error field',
        () async {
      final ds = RegisterRemoteDataSourceImpl(
        dio: _FakeDio(
            statusCode: 500, data: <String, dynamic>{}, throwDio: true),
      );

      expect(
        () => ds.register(_requestModel()),
        throwsA(isA<NetworkFailure>()
            .having((f) => f.message, 'message', 'Registration failed')),
      );
    });
  });
}
