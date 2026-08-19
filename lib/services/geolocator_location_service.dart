import 'dart:async';
import 'geolocator_provider.dart';
import 'location_service.dart';
import 'persistence_service.dart';
import '../domain/lat_lng.dart';
import '../domain/location_data.dart';

/// Production location service using geolocator via the [GeolocatorProvider] abstraction.
///
/// The geolocator package is fully isolated behind [GeolocatorProvider].
/// Production uses [RealGeolocatorProvider]; tests use [FakeGeolocatorProvider].
///
/// No other file in the application imports geolocator directly.
class GeolocatorLocationService implements LocationService {
  final GeolocatorProvider _provider;
  final PersistenceService? _persistence;

  StreamSubscription<LatLng>? _subscription;
  late final StreamController<LocationData> _controller;
  bool _streamActive = false;
  bool _hasCheckedAndListened = false;

  /// Creates a service using the real geolocator provider.
  GeolocatorLocationService({this._persistence})
    : _provider = RealGeolocatorProvider() {
    _controller = StreamController<LocationData>.broadcast(
      onListen: _onListenCallback,
      onCancel: _onCancelCallback,
    );
  }

  /// Creates a service with a custom provider (for testing).
  GeolocatorLocationService.withProvider(
    GeolocatorProvider provider, {
    this._persistence,
  }) : _provider = provider {
    _controller = StreamController<LocationData>.broadcast(
      onListen: _onListenCallback,
      onCancel: _onCancelCallback,
    );
  }

  // -----------------------------------------------------------------------
  // Permission
  // -----------------------------------------------------------------------

  @override
  Future<PermissionState> getPermissionState() async =>
      _provider.checkPermission();

  @override
  Future<PermissionState> requestPermission() async =>
      _provider.requestPermission();

  @override
  Future<bool> canRequestPermission() async {
    return (await getPermissionState()) != PermissionState.permanentlyDenied;
  }

  @override
  Future<bool> openAppSettings() async => _provider.openAppSettings();

  // -----------------------------------------------------------------------
  // Availability
  // -----------------------------------------------------------------------

  @override
  Future<bool> isLocationServiceEnabled() async =>
      _provider.isLocationServiceEnabled();

  @override
  Future<bool> isAvailable() async {
    if (!await _provider.isLocationServiceEnabled()) return false;
    return (await getPermissionState()) == PermissionState.granted;
  }

  // -----------------------------------------------------------------------
  // Position acquisition
  // -----------------------------------------------------------------------

  @override
  Future<LatLng> getCurrentLocation() async {
    if (!await _provider.isLocationServiceEnabled()) {
      throw LocationServiceException(
        'Location service is disabled.',
        type: LocationServiceErrorType.providerDisabled,
      );
    }

    final permState = await getPermissionState();
    if (permState == PermissionState.permanentlyDenied) {
      throw LocationServiceException(
        'Location permission permanently denied. Open system settings to enable.',
        type: LocationServiceErrorType.permissionPermanentlyDenied,
      );
    }
    if (permState != PermissionState.granted) {
      throw LocationServiceException(
        'Location permission not granted.',
        type: LocationServiceErrorType.permissionDenied,
      );
    }

    try {
      return await _provider.getCurrentPosition();
    } on TimeoutException {
      throw LocationServiceException(
        'Location acquisition timed out after 30 seconds.',
        type: LocationServiceErrorType.timeout,
      );
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('permission') || msg.contains('Permission')) {
        throw LocationServiceException(
          'Location permission error: $msg',
          type: LocationServiceErrorType.permissionDenied,
        );
      }
      throw LocationServiceException(
        'Failed to acquire location: $msg',
        type: LocationServiceErrorType.unavailable,
      );
    }
  }

  @override
  Future<LatLng?> getLastKnownLocation() async {
    try {
      final location = await _provider.getLastKnownPosition();
      if (location == null) {
        if (_persistence != null) {
          return await _persistence.getLastLocation();
        }
        return null;
      }
      return location;
    } catch (_) {
      if (_persistence != null) {
        return await _persistence.getLastLocation();
      }
      return null;
    }
  }

  // -----------------------------------------------------------------------
  // Position stream
  // -----------------------------------------------------------------------

  @override
  Stream<LocationData> getPositionStream() {
    return _controller.stream;
  }

  void _onListenCallback() {
    // New listener subscribed - ensure stream is started and emit initial state
    _ensureStreamStarted();
  }

  void _onCancelCallback() {
    // Last listener cancelled - could stop stream here if desired
    // For now, keep stream running in case more listeners subscribe
  }

  void _ensureStreamStarted() {
    if (_streamActive) {
      // Stream already started - emit current state to new listener
      // We emit updating to signal active stream
      _controller.add(LocationData.updating());
      return;
    }
    _streamActive = true;
    // Emit initial updating state for this listener
    _controller.add(LocationData.updating());

    if (!_hasCheckedAndListened) {
      _hasCheckedAndListened = true;
      _checkAndListen();
    }
  }

  Future<void> _checkAndListen() async {
    final enabled = await _provider.isLocationServiceEnabled();
    if (!enabled) {
      _controller.add(
        LocationData.failed(message: 'Location service is disabled.'),
      );
      return;
    }

    final permState = await getPermissionState();
    if (permState == PermissionState.granted) {
      _listen();
    } else {
      _controller.add(
        LocationData.failed(message: 'Location permission not granted.'),
      );
    }
  }

  void _listen() {
    try {
      _subscription = _provider.getPositionStream().listen(
        (latLng) {
          _controller.add(LocationData.available(latLng));

          if (_persistence != null) {
            _persistence.saveLastLocation(latLng);
            _persistence.saveLastUpdateTime(
              DateTime.now().millisecondsSinceEpoch,
            );
          }
        },
        onError: (error) {
          _controller.add(
            LocationData.failed(
              message: 'Location stream error: ${error.toString()}',
            ),
          );
        },
      );
    } catch (e) {
      _controller.add(
        LocationData.failed(message: 'Failed to start location stream: $e'),
      );
    }
  }

  /// Stops the position stream and releases resources.
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _streamActive = false;
    _hasCheckedAndListened = false;
    _controller.close();
  }
}
