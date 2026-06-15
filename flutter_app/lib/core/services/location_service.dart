import 'package:geolocator/geolocator.dart';

enum LocationStatus {
  granted,
  serviceDisabled,
  permissionDenied,
  permissionPermanentlyDenied,
  error,
}

class LocationResult {
  final LocationStatus status;
  final Position? position;

  const LocationResult({required this.status, this.position});

  bool get isGranted => status == LocationStatus.granted;
}

class LocationService {
  Position? _lastPosition;

  Position? get lastPosition => _lastPosition;

  bool get hasPosition => _lastPosition != null;

  /// Request permission and fetch the current position.
  /// Safe to call multiple times — returns cached result if already obtained.
  Future<LocationResult> requestAndFetch() async {
    if (_lastPosition != null) {
      return LocationResult(
        status: LocationStatus.granted,
        position: _lastPosition,
      );
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(status: LocationStatus.serviceDisabled);
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(
            status: LocationStatus.permissionPermanentlyDenied);
      }

      if (permission == LocationPermission.denied) {
        return const LocationResult(status: LocationStatus.permissionDenied);
      }

      _lastPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
      );
      return LocationResult(
        status: LocationStatus.granted,
        position: _lastPosition,
      );
    } catch (_) {
      return const LocationResult(status: LocationStatus.error);
    }
  }

  /// Force-refresh the cached position (e.g. user taps "use my location").
  Future<LocationResult> refresh() async {
    _lastPosition = null;
    return requestAndFetch();
  }
}
