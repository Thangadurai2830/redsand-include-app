import 'dart:io';

import 'package:dio/dio.dart';

enum UploadType { image, video }

class UploadResult {
  final String url;
  final String message;

  const UploadResult({required this.url, required this.message});
}

class UploadService {
  final Dio dio;

  UploadService({required this.dio});

  Future<UploadResult> upload(File file, UploadType type) async {
    final endpoint = switch (type) {
      UploadType.image => '/api/upload/image',
      UploadType.video => '/api/upload/video',
    };

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split('/').last,
      ),
    });

    final response = await dio.post(endpoint, data: formData);

    final data = response.data;
    final url = data is Map<String, dynamic>
        ? (data['url'] as String? ?? '')
        : '';
    final message = data is Map<String, dynamic>
        ? (data['message'] as String? ?? 'Uploaded successfully')
        : 'Uploaded successfully';

    return UploadResult(url: url, message: message);
  }

  Future<UploadResult> uploadImage(File file) => upload(file, UploadType.image);
  Future<UploadResult> uploadVideo(File file) => upload(file, UploadType.video);
}
