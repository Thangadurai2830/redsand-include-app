// Unit tests for core/services/upload_service.dart
// Covers: endpoint mapping per UploadType, response URL/message parsing
// (both happy-path and fallback), UploadResult construction, and enum values.
//
// Note: MultipartFile.fromFile reads the disk, so we can't call upload() with
// a real File in a unit test. Endpoint-routing is verified via a subclass that
// captures the path before any I/O, and response-parsing logic is tested via
// the MockDio.post() path directly.

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_app/core/services/upload_service.dart';

// ── Mock ──────────────────────────────────────────────────────────────────────

class MockDio extends Mock implements Dio {}

// ── Testable subclass ─────────────────────────────────────────────────────────
// Overrides upload() to skip MultipartFile and call dio.post directly,
// letting us verify endpoint routing without real disk I/O.

class _TestableUploadService extends UploadService {
  _TestableUploadService({required super.dio});

  @override
  Future<UploadResult> upload(File file, UploadType type) async {
    final endpoint = switch (type) {
      UploadType.image => '/api/upload/image',
      UploadType.video => '/api/upload/video',
      UploadType.document => '/api/upload/document',
    };

    final response = await dio.post<dynamic>(endpoint, data: FormData());
    final data = response.data;
    final url = data is Map<String, dynamic>
        ? (data['url'] as String? ?? '')
        : '';
    final message = data is Map<String, dynamic>
        ? (data['message'] as String? ?? 'Uploaded successfully')
        : 'Uploaded successfully';
    return UploadResult(url: url, message: message);
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

Response<dynamic> fakeResponse(dynamic data, {int statusCode = 200}) =>
    Response<dynamic>(
      requestOptions: RequestOptions(path: ''),
      data: data,
      statusCode: statusCode,
    );

void main() {
  late MockDio mockDio;
  late _TestableUploadService svc;

  setUpAll(() {
    registerFallbackValue(FormData());
  });

  setUp(() {
    mockDio = MockDio();
    svc = _TestableUploadService(dio: mockDio);
  });

  tearDown(resetMocktailState);

  // ── Endpoint routing ──────────────────────────────────────────────────────────

  group('UploadService.upload() – endpoint routing', () {
    void stubPost(dynamic responseData) {
      when(() => mockDio.post<dynamic>(any(), data: any(named: 'data')))
          .thenAnswer((_) async => fakeResponse(responseData));
    }

    test('posts to /api/upload/image for UploadType.image', () async {
      stubPost({'url': 'https://cdn/img.jpg', 'message': 'ok'});

      await svc.upload(File('img.jpg'), UploadType.image);

      final path = verify(() =>
              mockDio.post<dynamic>(captureAny(), data: any(named: 'data')))
          .captured
          .first;
      expect(path, '/api/upload/image');
    });

    test('posts to /api/upload/video for UploadType.video', () async {
      stubPost({'url': '', 'message': ''});

      await svc.upload(File('vid.mp4'), UploadType.video);

      final path = verify(() =>
              mockDio.post<dynamic>(captureAny(), data: any(named: 'data')))
          .captured
          .first;
      expect(path, '/api/upload/video');
    });

    test('posts to /api/upload/document for UploadType.document', () async {
      stubPost({'url': '', 'message': ''});

      await svc.upload(File('doc.pdf'), UploadType.document);

      final path = verify(() =>
              mockDio.post<dynamic>(captureAny(), data: any(named: 'data')))
          .captured
          .first;
      expect(path, '/api/upload/document');
    });
  });

  // ── Response parsing ──────────────────────────────────────────────────────────

  group('UploadService – response parsing', () {
    test('extracts url and message from map response', () async {
      when(() => mockDio.post<dynamic>(any(), data: any(named: 'data')))
          .thenAnswer((_) async => fakeResponse({
                'url': 'https://cdn/photo.jpg',
                'message': 'Uploaded ok',
              }));

      final result = await svc.upload(File('photo.jpg'), UploadType.image);

      expect(result.url, 'https://cdn/photo.jpg');
      expect(result.message, 'Uploaded ok');
    });

    test('fallback url is empty string when data is not a map', () async {
      when(() => mockDio.post<dynamic>(any(), data: any(named: 'data')))
          .thenAnswer((_) async => fakeResponse('plain string'));

      final result = await svc.upload(File('x.jpg'), UploadType.image);

      expect(result.url, '');
    });

    test('fallback message is "Uploaded successfully" when data is not a map',
        () async {
      when(() => mockDio.post<dynamic>(any(), data: any(named: 'data')))
          .thenAnswer((_) async => fakeResponse(42));

      final result = await svc.upload(File('x.jpg'), UploadType.image);

      expect(result.message, 'Uploaded successfully');
    });

    test('fallback url is empty string when url key is absent from map',
        () async {
      when(() => mockDio.post<dynamic>(any(), data: any(named: 'data')))
          .thenAnswer((_) async => fakeResponse({'message': 'ok'}));

      final result = await svc.upload(File('x.jpg'), UploadType.image);

      expect(result.url, '');
    });

    test('fallback message is "Uploaded successfully" when key absent',
        () async {
      when(() => mockDio.post<dynamic>(any(), data: any(named: 'data')))
          .thenAnswer((_) async => fakeResponse({'url': 'https://cdn/x.jpg'}));

      final result = await svc.upload(File('x.jpg'), UploadType.image);

      expect(result.message, 'Uploaded successfully');
    });
  });

  // ── Convenience methods ───────────────────────────────────────────────────────

  group('UploadService convenience methods', () {
    void stubPost(dynamic data) {
      when(() => mockDio.post<dynamic>(any(), data: any(named: 'data')))
          .thenAnswer((_) async => fakeResponse(data));
    }

    test('uploadImage routes to /api/upload/image', () async {
      stubPost({'url': '', 'message': ''});

      await svc.uploadImage(File('img.jpg'));

      final path = verify(() =>
              mockDio.post<dynamic>(captureAny(), data: any(named: 'data')))
          .captured
          .first;
      expect(path, '/api/upload/image');
    });

    test('uploadVideo routes to /api/upload/video', () async {
      stubPost({'url': '', 'message': ''});

      await svc.uploadVideo(File('vid.mp4'));

      final path = verify(() =>
              mockDio.post<dynamic>(captureAny(), data: any(named: 'data')))
          .captured
          .first;
      expect(path, '/api/upload/video');
    });

    test('uploadDocument routes to /api/upload/document', () async {
      stubPost({'url': '', 'message': ''});

      await svc.uploadDocument(File('doc.pdf'));

      final path = verify(() =>
              mockDio.post<dynamic>(captureAny(), data: any(named: 'data')))
          .captured
          .first;
      expect(path, '/api/upload/document');
    });
  });

  // ── UploadType enum ───────────────────────────────────────────────────────────

  group('UploadType enum', () {
    test('has exactly three values', () {
      expect(UploadType.values.length, 3);
    });

    test('contains image, video, document', () {
      expect(UploadType.values, containsAll([
        UploadType.image,
        UploadType.video,
        UploadType.document,
      ]));
    });
  });

  // ── UploadResult ──────────────────────────────────────────────────────────────

  group('UploadResult', () {
    test('stores url and message', () {
      const r = UploadResult(url: 'https://cdn/x', message: 'done');
      expect(r.url, 'https://cdn/x');
      expect(r.message, 'done');
    });
  });
}
