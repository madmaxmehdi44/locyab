import 'dart:async';
import 'package:geolocator/geolocator.dart' as geo;
import 'location_service.dart';
import '../domain/lat_lng.dart';

/// Platform location provider — isolates geolocator from the rest of the app.
///
/// The [GeolocatorLocationService] depends only on this interface.
/// Production uses [RealGeolocatorProvider]; tests use [FakeGeolocatorProvider].
///
/// All types returned by this interface are application-level types
/// ([LatLng], [PermissionState]) — geolocator types never leak into the
/// service or domain layers.
abstract class GeolocatorProvider {
  Future<PermissionState> checkPermission();
  Future<PermissionState> requestPermission();
  Future<bool> isLocationServiceEnabled();
  Future<LatLng> getCurrentPosition();
  Future<LatLng?> getLastKnownPosition();
  Stream<LatLng> getPositionStream();
  Future<bool> openAppSettings();
}

/// Real provider — delegates to the geolocator package.
///
/// The ONLY class in the application that imports geolocator directly.
/// All other code uses only [GeolocatorProvider].
class RealGeolocatorProvider implements GeolocatorProvider {
  @override
  Future<PermissionState> checkPermission() async {
    final status = await geo.Geolocator.checkPermission();
    return _mapPermission(status);
  }

  @override
  Future<PermissionState> requestPermission() async {
    final status = await geo.Geolocator.requestPermission();
    return _mapPermission(status);
  }

  @override
  Future<bool> isLocationServiceEnabled() async =>
      geo.Geolocator.isLocationServiceEnabled();

  @override
  Future<LatLng> getCurrentPosition() async {
    final position = await geo.Geolocator.getCurrentPosition(
      locationSettings: geo.LocationSettings(
        accuracy: geo.LocationAccuracy.high,
        timeLimit: const Duration(seconds: 30),
      ),
    );
    return LatLng(latitude: position.latitude, longitude: position.longitude);
  }

  @override
  Future<LatLng?> getLastKnownPosition() async {
    final position = await geo.Geolocator.getLastKnownPosition();
    if (position == null) return null;
    return LatLng(latitude: position.latitude, longitude: position.longitude);
  }

  @override
  Stream<LatLng> getPositionStream() {
    return geo.Geolocator.getPositionStream(
      locationSettings: geo.LocationSettings(
        accuracy: geo.LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).map(
      (position) =>
          LatLng(latitude: position.latitude, longitude: position.longitude),
    );
  }

  @override
  Future<bool> openAppSettings() async => geo.Geolocator.openAppSettings();

  PermissionState _mapPermission(geo.LocationPermission p) {
    switch (p) {
      case geo.LocationPermission.denied:
        return PermissionState.denied;
      case geo.LocationPermission.deniedForever:
        return PermissionState.permanentlyDenied;
      case geo.LocationPermission.whileInUse:
      case geo.LocationPermission.always:
        return PermissionState.granted;
      case geo.LocationPermission.unableToDetermine:
        return PermissionState.unknown;
    }
  }
}

/// Fake provider for testing — controls all location responses.
///
/// Does NOT import geolocator. Returns application-level types directly.
class FakeGeolocatorProvider implements GeolocatorProvider {
  PermissionState permissionState = PermissionState.denied;
  bool gpsEnabled = true;
  LatLng currentPosition = const LatLng(
    latitude: 35.721903,
    longitude: 51.334812,
  );
  LatLng? lastKnownPosition;
  bool throwTimeout = false;
  bool throwException = false;
  String exceptionMessage = 'Simulated location failure';
  bool openSettingsReturns = true;

  // Events added before any listener registers on getPositionStream.
  // These are buffered and replayed to each new listener.
  final _preListenEvents = <LatLng>[];
  final _preListenErrors = <Object>[];

  // Live events broadcast to all active listeners.
  final _liveEventController = StreamController<LatLng>.broadcast();
  bool _liveActive = false;

  @override
  Stream<LatLng> getPositionStream() {
    // Use a broadcast controller so multiple listeners can subscribe.
    // We'll replay pre-listen events into each listener's subscription.
    late final StreamController<LatLng> controller;
    controller = StreamController<LatLng>.broadcast(
      onListen: () {
        _liveActive = true;
        // Replay pre-listen events to this new listener.
        for (final event in _preListenEvents) {
          controller.add(event);
        }
        for (final error in _preListenErrors) {
          controller.addError(error);
        }
      },
    );

    // Forward live events from the shared controller to each listener's controller.
    final liveSubscription = _liveEventController.stream.listen(
      controller.add,
      onError: controller.addError,
      onDone: controller.close,
    );

    // When this listener cancels, stop forwarding to this controller.
    controller.onCancel = () {
      liveSubscription.cancel();
      controller.close();
    };

    return controller.stream;
  }

  void addStreamPosition(LatLng position) {
    if (_liveActive) {
      _liveEventController.add(position);
    } else {
      _preListenEvents.add(position);
    }
  }

  void addStreamError(Object error) {
    if (_liveActive) {
      _liveEventController.addError(error);
    } else {
      _preListenErrors.add(error);
    }
  }

  @override
  Future<PermissionState> checkPermission() async => permissionState;

  @override
  Future<PermissionState> requestPermission() async => permissionState;

  @override
  Future<bool> isLocationServiceEnabled() async => gpsEnabled;

  @override
  Future<LatLng> getCurrentPosition() async {
    if (throwTimeout) throw TimeoutException('Simulated timeout');
    if (throwException) throw Exception(exceptionMessage);
    return currentPosition;
  }

  @override
  Future<LatLng?> getLastKnownPosition() async => lastKnownPosition;

  @override
  Future<bool> openAppSettings() async => openSettingsReturns;
}
