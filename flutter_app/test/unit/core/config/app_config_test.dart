// Unit tests for core/config/app_config.dart
// AppConfig reads from --dart-define compile-time constants.
// In tests these resolve to their defaultValue since --dart-define is not set.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/config/app_config.dart';

void main() {
  group('AppConfig defaults (no --dart-define set)', () {
    test('apiBaseUrl falls back to https://api.redsand.in', () {
      expect(AppConfig.apiBaseUrl, 'https://api.redsand.in');
    });

    test('socketUrl falls back to https://api.redsand.in', () {
      expect(AppConfig.socketUrl, 'https://api.redsand.in');
    });

    test('googleMapsApiKey falls back to empty string', () {
      expect(AppConfig.googleMapsApiKey, '');
    });

    test('cloudflareTurnstileSiteKey falls back to test key', () {
      expect(AppConfig.cloudflareTurnstileSiteKey, '1x00000000000000000000AA');
    });
  });

  group('AppConfig values are non-null strings', () {
    test('apiBaseUrl is a String', () {
      expect(AppConfig.apiBaseUrl, isA<String>());
    });

    test('socketUrl is a String', () {
      expect(AppConfig.socketUrl, isA<String>());
    });

    test('googleMapsApiKey is a String', () {
      expect(AppConfig.googleMapsApiKey, isA<String>());
    });
  });
}
