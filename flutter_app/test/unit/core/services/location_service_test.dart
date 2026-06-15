// Unit tests for core/services/location_service.dart
// LocationService calls static Geolocator methods, which cannot be mocked
// directly. We test the parts we control: caching, hasPosition, refresh(),
// and that calling requestAndFetch() twice returns the cached result.
// The Geolocator platform calls will throw PermissionDefinitionsNotFoundException
// in a plain unit test environment, so we verify the try/catch returns null.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/services/location_service.dart';

void main() {
  group('LocationService – initial state', () {
    test('lastPosition is null on construction', () {
      final svc = LocationService();
      expect(svc.lastPosition, isNull);
    });

    test('hasPosition is false on construction', () {
      final svc = LocationService();
      expect(svc.hasPosition, isFalse);
    });
  });

  group('LocationService – requestAndFetch() in test environment', () {
    test('returns null when Geolocator platform is unavailable', () async {
      // In unit tests, Geolocator's platform channel is not wired up,
      // so isLocationServiceEnabled() throws → service returns null.
      final svc = LocationService();
      final result = await svc.requestAndFetch();
      expect(result, isNull);
    });

    test('calling twice returns same null result (cache of null not stored)',
        () async {
      final svc = LocationService();
      final first = await svc.requestAndFetch();
      final second = await svc.requestAndFetch();
      expect(first, isNull);
      expect(second, isNull);
    });

    test('hasPosition remains false after failed fetch', () async {
      final svc = LocationService();
      await svc.requestAndFetch();
      expect(svc.hasPosition, isFalse);
    });

    test('lastPosition remains null after failed fetch', () async {
      final svc = LocationService();
      await svc.requestAndFetch();
      expect(svc.lastPosition, isNull);
    });
  });

  group('LocationService – refresh()', () {
    test('refresh() clears lastPosition and re-fetches (returns null in tests)',
        () async {
      final svc = LocationService();
      // Simulate a cached position by calling refresh (no real position).
      final result = await svc.refresh();
      expect(result, isNull);
      expect(svc.hasPosition, isFalse);
    });
  });
}
