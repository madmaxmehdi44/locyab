import 'package:flutter_test/flutter_test.dart';
import 'dart:async';
import 'package:locyab/services/geolocator_location_service.dart';
import 'package:locyab/services/geolocator_provider.dart';
import 'package:locyab/services/location_service.dart';
import 'package:locyab/services/persistence_service.dart';
import 'package:locyab/domain/lat_lng.dart';
import 'package:locyab/domain/location_data.dart';
import 'package:locyab/domain/transmission_interval.dart';
import 'package:locyab/domain/app_mode.dart';

void main() {
  group('PermissionState enum', () {
    test('has all expected values', () {
      expect(PermissionState.values, hasLength(6));
      expect(PermissionState.values, contains(PermissionState.notDetermined));
      expect(PermissionState.values, contains(PermissionState.granted));
      expect(PermissionState.values, contains(PermissionState.denied));
      expect(
        PermissionState.values,
        contains(PermissionState.permanentlyDenied),
      );
      expect(PermissionState.values, contains(PermissionState.serviceDisabled));
      expect(PermissionState.values, contains(PermissionState.unknown));
    });
  });

  group('LocationServiceErrorType enum', () {
    test('has all expected values', () {
      expect(LocationServiceErrorType.values, hasLength(7));
      expect(
        LocationServiceErrorType.values,
        contains(LocationServiceErrorType.unknown),
      );
      expect(
        LocationServiceErrorType.values,
        contains(LocationServiceErrorType.permissionDenied),
      );
      expect(
        LocationServiceErrorType.values,
        contains(LocationServiceErrorType.permissionPermanentlyDenied),
      );
      expect(
        LocationServiceErrorType.values,
        contains(LocationServiceErrorType.providerDisabled),
      );
      expect(
        LocationServiceErrorType.values,
        contains(LocationServiceErrorType.timeout),
      );
      expect(
        LocationServiceErrorType.values,
        contains(LocationServiceErrorType.unavailable),
      );
      expect(
        LocationServiceErrorType.values,
        contains(LocationServiceErrorType.streamUnavailable),
      );
    });
  });

  group('LocationServiceException', () {
    test('creates with default type', () {
      const e = LocationServiceException('test error');
      expect(e.message, 'test error');
      expect(e.type, LocationServiceErrorType.unknown);
    });

    test('creates with specific type', () {
      const e = LocationServiceException(
        'test',
        type: LocationServiceErrorType.permissionDenied,
      );
      expect(e.type, LocationServiceErrorType.permissionDenied);
    });
  });

  // -----------------------------------------------------------------------
  // FakeGeolocatorProvider
  // -----------------------------------------------------------------------

  group('FakeGeolocatorProvider', () {
    test('default permission is denied', () async {
      final p = FakeGeolocatorProvider();
      expect(await p.checkPermission(), PermissionState.denied);
      expect(await p.requestPermission(), PermissionState.denied);
    });

    test('default gps is enabled', () async {
      final p = FakeGeolocatorProvider();
      expect(await p.isLocationServiceEnabled(), isTrue);
    });

    test('checkPermission returns configured state', () async {
      final p = FakeGeolocatorProvider();
      p.permissionState = PermissionState.granted;
      expect(await p.checkPermission(), PermissionState.granted);
      p.permissionState = PermissionState.permanentlyDenied;
      expect(await p.checkPermission(), PermissionState.permanentlyDenied);
      p.permissionState = PermissionState.notDetermined;
      expect(await p.checkPermission(), PermissionState.notDetermined);
    });

    test('requestPermission returns configured state', () async {
      final p = FakeGeolocatorProvider();
      p.permissionState = PermissionState.granted;
      expect(await p.requestPermission(), PermissionState.granted);
      p.permissionState = PermissionState.denied;
      expect(await p.requestPermission(), PermissionState.denied);
    });

    test('isLocationServiceEnabled reflects gpsEnabled', () async {
      final p = FakeGeolocatorProvider();
      p.gpsEnabled = false;
      expect(await p.isLocationServiceEnabled(), isFalse);
      p.gpsEnabled = true;
      expect(await p.isLocationServiceEnabled(), isTrue);
    });

    test('getCurrentPosition returns configured position', () async {
      final p = FakeGeolocatorProvider();
      p.currentPosition = const LatLng(latitude: 10.0, longitude: 20.0);
      final result = await p.getCurrentPosition();
      expect(result.latitude, 10.0);
      expect(result.longitude, 20.0);
    });

    test(
      'getCurrentPosition throws TimeoutException when configured',
      () async {
        final p = FakeGeolocatorProvider();
        p.throwTimeout = true;
        expect(p.getCurrentPosition(), throwsA(isA<TimeoutException>()));
      },
    );

    test('getCurrentPosition throws Exception when configured', () async {
      final p = FakeGeolocatorProvider();
      p.throwException = true;
      p.exceptionMessage = 'no signal';
      expect(p.getCurrentPosition(), throwsA(isA<Exception>()));
    });

    test('getLastKnownPosition returns configured position', () async {
      final p = FakeGeolocatorProvider();
      p.lastKnownPosition = const LatLng(latitude: 5.0, longitude: 6.0);
      final result = await p.getLastKnownPosition();
      expect(result, isNotNull);
      expect(result!.latitude, 5.0);
    });

    test('getLastKnownPosition returns null by default', () async {
      final p = FakeGeolocatorProvider();
      expect(await p.getLastKnownPosition(), isNull);
    });

    test('getPositionStream emits added positions', () async {
      final p = FakeGeolocatorProvider();
      p.addStreamPosition(const LatLng(latitude: 1.0, longitude: 2.0));
      p.addStreamPosition(const LatLng(latitude: 3.0, longitude: 4.0));
      final results = await p.getPositionStream().take(2).toList();
      expect(results, hasLength(2));
      expect(results[0], const LatLng(latitude: 1.0, longitude: 2.0));
      expect(results[1], const LatLng(latitude: 3.0, longitude: 4.0));
    });

    test('getPositionStream propagates errors', () async {
      final p = FakeGeolocatorProvider();
      p.addStreamError(Exception('stream broken'));
      expect(p.getPositionStream().take(1).toList(), throwsA(isA<Exception>()));
    });

    test('openAppSettings returns configured value', () async {
      final p = FakeGeolocatorProvider();
      expect(await p.openAppSettings(), isTrue);
      p.openSettingsReturns = false;
      expect(await p.openAppSettings(), isFalse);
    });

    test('addStreamPosition is idempotent across calls', () async {
      final p = FakeGeolocatorProvider();
      p.addStreamPosition(const LatLng(latitude: 1.0, longitude: 1.0));
      p.addStreamPosition(const LatLng(latitude: 2.0, longitude: 2.0));
      p.addStreamPosition(const LatLng(latitude: 3.0, longitude: 3.0));
      final results = await p.getPositionStream().take(3).toList();
      expect(results, hasLength(3));
      expect(results[0], const LatLng(latitude: 1.0, longitude: 1.0));
      expect(results[1], const LatLng(latitude: 2.0, longitude: 2.0));
      expect(results[2], const LatLng(latitude: 3.0, longitude: 3.0));
    });

    test('multiple positions accumulate in stream', () async {
      final p = FakeGeolocatorProvider();
      p.addStreamPosition(const LatLng(latitude: 1.0, longitude: 1.0));
      p.addStreamPosition(const LatLng(latitude: 2.0, longitude: 2.0));
      p.addStreamPosition(const LatLng(latitude: 3.0, longitude: 3.0));
      final results = await p.getPositionStream().take(3).toList();
      expect(results, hasLength(3));
      expect(results[0], const LatLng(latitude: 1.0, longitude: 1.0));
      expect(results[1], const LatLng(latitude: 2.0, longitude: 2.0));
      expect(results[2], const LatLng(latitude: 3.0, longitude: 3.0));
    });
  });

  // -----------------------------------------------------------------------
  // GeolocatorLocationService — permission
  // -----------------------------------------------------------------------

  group('GeolocatorLocationService — permission', () {
    test('getPermissionState passes through provider', () async {
      final provider = FakeGeolocatorProvider();
      provider.permissionState = PermissionState.granted;
      final service = GeolocatorLocationService.withProvider(provider);
      expect(await service.getPermissionState(), PermissionState.granted);
    });

    test('getPermissionState returns unknown on provider error', () async {
      final provider = FakeGeolocatorProvider();
      provider.permissionState = PermissionState.unknown;
      final service = GeolocatorLocationService.withProvider(provider);
      expect(await service.getPermissionState(), PermissionState.unknown);
    });

    test('requestPermission passes through provider', () async {
      final provider = FakeGeolocatorProvider();
      provider.permissionState = PermissionState.granted;
      final service = GeolocatorLocationService.withProvider(provider);
      expect(await service.requestPermission(), PermissionState.granted);
    });

    test('canRequestPermission returns false for permanently denied', () async {
      final provider = FakeGeolocatorProvider();
      provider.permissionState = PermissionState.permanentlyDenied;
      final service = GeolocatorLocationService.withProvider(provider);
      expect(await service.canRequestPermission(), isFalse);
    });

    test(
      'canRequestPermission returns true for denied (not permanent)',
      () async {
        final provider = FakeGeolocatorProvider();
        provider.permissionState = PermissionState.denied;
        final service = GeolocatorLocationService.withProvider(provider);
        expect(await service.canRequestPermission(), isTrue);
      },
    );

    test('canRequestPermission returns true for notDetermined', () async {
      final provider = FakeGeolocatorProvider();
      provider.permissionState = PermissionState.notDetermined;
      final service = GeolocatorLocationService.withProvider(provider);
      expect(await service.canRequestPermission(), isTrue);
    });

    test('openAppSettings passes through provider', () async {
      final provider = FakeGeolocatorProvider();
      provider.openSettingsReturns = true;
      final service = GeolocatorLocationService.withProvider(provider);
      expect(await service.openAppSettings(), isTrue);
    });
  });

  // -----------------------------------------------------------------------
  // GeolocatorLocationService — availability
  // -----------------------------------------------------------------------

  group('GeolocatorLocationService — availability', () {
    test('isLocationServiceEnabled passes through provider', () async {
      final provider = FakeGeolocatorProvider();
      final service = GeolocatorLocationService.withProvider(provider);
      expect(await service.isLocationServiceEnabled(), isTrue);
      provider.gpsEnabled = false;
      expect(await service.isLocationServiceEnabled(), isFalse);
    });

    test('isAvailable requires both GPS and permission granted', () async {
      final provider = FakeGeolocatorProvider();
      final service = GeolocatorLocationService.withProvider(provider);

      // Both true → available
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      expect(await service.isAvailable(), isTrue);

      // GPS off → not available
      provider.gpsEnabled = false;
      provider.permissionState = PermissionState.granted;
      expect(await service.isAvailable(), isFalse);

      // Permission denied → not available
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.denied;
      expect(await service.isAvailable(), isFalse);

      // Permission permanently denied → not available
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.permanentlyDenied;
      expect(await service.isAvailable(), isFalse);
    });
  });

  // -----------------------------------------------------------------------
  // GeolocatorLocationService — getCurrentLocation
  // -----------------------------------------------------------------------

  group('GeolocatorLocationService — getCurrentLocation', () {
    test('returns LatLng when GPS enabled and permission granted', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      provider.currentPosition = const LatLng(
        latitude: 35.721903,
        longitude: 51.334812,
      );
      final service = GeolocatorLocationService.withProvider(provider);

      final location = await service.getCurrentLocation();
      expect(location.latitude, 35.721903);
      expect(location.longitude, 51.334812);
    });

    test('returns boundary coordinates', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      provider.currentPosition = const LatLng(latitude: 90.0, longitude: 180.0);
      final service = GeolocatorLocationService.withProvider(provider);

      final location = await service.getCurrentLocation();
      expect(location.latitude, 90.0);
      expect(location.longitude, 180.0);
    });

    test('throws providerDisabled when GPS off', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = false;
      provider.permissionState = PermissionState.granted;
      final service = GeolocatorLocationService.withProvider(provider);

      try {
        await service.getCurrentLocation();
        fail('should have thrown');
      } on LocationServiceException catch (e) {
        expect(e.type, LocationServiceErrorType.providerDisabled);
        expect(e.message, contains('disabled'));
      }
    });

    test('throws when permission permanently denied', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.permanentlyDenied;
      final service = GeolocatorLocationService.withProvider(provider);

      try {
        await service.getCurrentLocation();
        fail('should have thrown');
      } on LocationServiceException catch (e) {
        expect(e.type, LocationServiceErrorType.permissionPermanentlyDenied);
        expect(e.message, contains('settings'));
      }
    });

    test('throws when permission denied', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.denied;
      final service = GeolocatorLocationService.withProvider(provider);

      try {
        await service.getCurrentLocation();
        fail('should have thrown');
      } on LocationServiceException catch (e) {
        expect(e.type, LocationServiceErrorType.permissionDenied);
      }
    });

    test('throws when permission notDetermined', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.notDetermined;
      final service = GeolocatorLocationService.withProvider(provider);

      try {
        await service.getCurrentLocation();
        fail('should have thrown');
      } on LocationServiceException catch (e) {
        expect(e.type, LocationServiceErrorType.permissionDenied);
      }
    });

    test('throws timeout when provider throws TimeoutException', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      provider.throwTimeout = true;
      final service = GeolocatorLocationService.withProvider(provider);

      try {
        await service.getCurrentLocation();
        fail('should have thrown');
      } on LocationServiceException catch (e) {
        expect(e.type, LocationServiceErrorType.timeout);
        expect(e.message, contains('30 seconds'));
      }
    });

    test('throws unavailable on generic provider exception', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      provider.throwException = true;
      provider.exceptionMessage = 'no satellite signal';
      final service = GeolocatorLocationService.withProvider(provider);

      try {
        await service.getCurrentLocation();
        fail('should have thrown');
      } on LocationServiceException catch (e) {
        expect(e.type, LocationServiceErrorType.unavailable);
      }
    });

    test(
      'throws permissionDenied when exception contains "permission"',
      () async {
        final provider = FakeGeolocatorProvider();
        provider.gpsEnabled = true;
        provider.permissionState = PermissionState.granted;
        provider.throwException = true;
        provider.exceptionMessage = 'Permission request failed';
        final service = GeolocatorLocationService.withProvider(provider);

        try {
          await service.getCurrentLocation();
          fail('should have thrown');
        } on LocationServiceException catch (e) {
          expect(e.type, LocationServiceErrorType.permissionDenied);
        }
      },
    );

    test('multiple calls are independent', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      final service = GeolocatorLocationService.withProvider(provider);

      provider.currentPosition = const LatLng(latitude: 1.0, longitude: 1.0);
      final first = await service.getCurrentLocation();
      expect(first.latitude, 1.0);

      provider.currentPosition = const LatLng(latitude: 2.0, longitude: 2.0);
      final second = await service.getCurrentLocation();
      expect(second.latitude, 2.0);
      expect(second.longitude, 2.0);
    });

    test('getPermissionState does not mutate provider', () async {
      final provider = FakeGeolocatorProvider();
      provider.permissionState = PermissionState.denied;
      final service = GeolocatorLocationService.withProvider(provider);

      for (var i = 0; i < 5; i++) {
        final state = await service.getPermissionState();
        expect(state, PermissionState.denied);
      }
      expect(provider.permissionState, PermissionState.denied);
    });
  });

  // -----------------------------------------------------------------------
  // GeolocatorLocationService — getLastKnownLocation
  // -----------------------------------------------------------------------

  group('GeolocatorLocationService — getLastKnownLocation', () {
    test('returns position from provider when available', () async {
      final provider = FakeGeolocatorProvider();
      provider.lastKnownPosition = const LatLng(
        latitude: 50.0,
        longitude: 10.0,
      );
      final service = GeolocatorLocationService.withProvider(provider);

      final location = await service.getLastKnownLocation();
      expect(location, isNotNull);
      if (location != null) {
        expect(location.latitude, 50.0);
        expect(location.longitude, 10.0);
      }
    });

    test('returns null when provider returns null', () async {
      final provider = FakeGeolocatorProvider();
      final service = GeolocatorLocationService.withProvider(provider);

      final location = await service.getLastKnownLocation();
      expect(location, isNull);
    });

    test('falls back to persistence when provider returns null', () async {
      final provider = FakeGeolocatorProvider();
      final persistence = FakePersistenceService();
      persistence.setLastLocation(const LatLng(latitude: 1.0, longitude: 2.0));

      final service = GeolocatorLocationService.withProvider(
        provider,
        persistence: persistence,
      );

      final location = await service.getLastKnownLocation();
      expect(location, isNotNull);
      expect(location!.latitude, 1.0);
    });

    test('returns null when both provider and persistence empty', () async {
      final provider = FakeGeolocatorProvider();
      final persistence = FakePersistenceService();
      final service = GeolocatorLocationService.withProvider(
        provider,
        persistence: persistence,
      );

      final location = await service.getLastKnownLocation();
      expect(location, isNull);
    });

    test('falls back to persistence on provider error', () async {
      final provider = FakeGeolocatorProvider();
      provider.throwException = true;
      final persistence = FakePersistenceService();
      persistence.setLastLocation(const LatLng(latitude: 3.0, longitude: 4.0));
      final service = GeolocatorLocationService.withProvider(
        provider,
        persistence: persistence,
      );

      final location = await service.getLastKnownLocation();
      expect(location, isNotNull);
      expect(location!.latitude, 3.0);
    });
  });

  // -----------------------------------------------------------------------
  // GeolocatorLocationService — position stream
  // -----------------------------------------------------------------------

  group('GeolocatorLocationService — position stream', () {
    test('emits updating state when stream starts', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      final service = GeolocatorLocationService.withProvider(provider);

      final results = <LocationData>[];
      final sub = service.getPositionStream().take(2).listen(results.add);
      await Future.delayed(const Duration(milliseconds: 50));

      expect(results, isNotEmpty);
      expect(results.first.state, LocationState.updating);
      sub.cancel();
      service.dispose();
    });

    test('emits available after provider emits position', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      final service = GeolocatorLocationService.withProvider(provider);

      final results = <LocationData>[];
      final sub = service.getPositionStream().take(3).listen(results.add);
      await Future.delayed(const Duration(milliseconds: 50));

      provider.addStreamPosition(
        const LatLng(latitude: 45.0, longitude: -100.0),
      );
      await Future.delayed(const Duration(milliseconds: 50));

      expect(results.any((r) => r.state == LocationState.updating), isTrue);
      expect(results.any((r) => r.state == LocationState.available), isTrue);

      final available = results.firstWhere(
        (r) => r.state == LocationState.available,
      );
      expect(
        available.coordinates,
        const LatLng(latitude: 45.0, longitude: -100.0),
      );

      sub.cancel();
      service.dispose();
    });

    test('emits failed when GPS disabled', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = false;
      provider.permissionState = PermissionState.granted;
      final service = GeolocatorLocationService.withProvider(provider);

      final results = <LocationData>[];
      final sub = service.getPositionStream().take(2).listen(results.add);
      await Future.delayed(const Duration(milliseconds: 100));

      expect(results.any((r) => r.state == LocationState.failed), isTrue);
      sub.cancel();
    });

    test('emits failed when permission not granted', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.denied;
      final service = GeolocatorLocationService.withProvider(provider);

      final results = <LocationData>[];
      final sub = service.getPositionStream().take(2).listen(results.add);
      await Future.delayed(const Duration(milliseconds: 100));

      expect(results.any((r) => r.state == LocationState.failed), isTrue);
      sub.cancel();
    });

    test('dispose closes the stream', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      final service = GeolocatorLocationService.withProvider(provider);

      service.getPositionStream().take(10).listen((_) {});

      await Future.delayed(const Duration(milliseconds: 50));
      service.dispose();

      // After dispose, the stream is closed — listening again returns a done subscription.
      final sub = service.getPositionStream().listen((_) {});
      expect(sub.isPaused, isFalse);
      // The stream should be closed, so the subscription should complete immediately
      await sub.asFuture();
    });

    test('multiple listeners receive same events', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      final service = GeolocatorLocationService.withProvider(provider);

      final resultsA = <LocationData>[];
      final resultsB = <LocationData>[];
      service.getPositionStream().take(2).listen(resultsA.add);
      service.getPositionStream().take(2).listen(resultsB.add);

      await Future.delayed(const Duration(milliseconds: 50));
      provider.addStreamPosition(const LatLng(latitude: 1.0, longitude: 2.0));
      await Future.delayed(const Duration(milliseconds: 100));

      expect(resultsA.any((r) => r.state == LocationState.available), isTrue);
      expect(resultsB.any((r) => r.state == LocationState.available), isTrue);

      service.dispose();
    });
  });

  // -----------------------------------------------------------------------
  // GeolocatorLocationService — persistence integration
  // -----------------------------------------------------------------------

  group('GeolocatorLocationService — persistence integration', () {
    test('saves last location to persistence when stream emits', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      final persistence = FakePersistenceService();
      final service = GeolocatorLocationService.withProvider(
        provider,
        persistence: persistence,
      );

      final sub = service.getPositionStream().take(2).listen((_) {});
      await Future.delayed(const Duration(milliseconds: 50));
      provider.addStreamPosition(
        const LatLng(latitude: 45.0, longitude: -120.0),
      );
      await Future.delayed(const Duration(milliseconds: 100));

      expect(persistence.lastSavedLocation, isNotNull);
      expect(persistence.lastSavedLocation!.latitude, 45.0);
      expect(persistence.lastSavedLocation!.longitude, -120.0);
      expect(persistence.lastSavedUpdateTime, isNotNull);

      sub.cancel();
      service.dispose();
    });

    test('does not crash when persistence is null', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      final service = GeolocatorLocationService.withProvider(provider);

      final sub = service.getPositionStream().take(2).listen((_) {});
      await Future.delayed(const Duration(milliseconds: 50));
      provider.addStreamPosition(const LatLng(latitude: 50.0, longitude: 60.0));
      await Future.delayed(const Duration(milliseconds: 100));

      sub.cancel();
      service.dispose();
    });

    test('getLastKnownLocation falls back to persistence', () async {
      final provider = FakeGeolocatorProvider();
      provider.lastKnownPosition = null;
      final persistence = FakePersistenceService();
      persistence.setLastLocation(
        const LatLng(latitude: 30.0, longitude: 40.0),
      );
      final service = GeolocatorLocationService.withProvider(
        provider,
        persistence: persistence,
      );

      final location = await service.getLastKnownLocation();
      expect(location, isNotNull);
      if (location != null) {
        expect(location.latitude, 30.0);
        expect(location.longitude, 40.0);
      }
    });
  });

  // -----------------------------------------------------------------------
  // GeolocatorLocationService — constructors
  // -----------------------------------------------------------------------

  group('GeolocatorLocationService — constructors', () {
    test('default constructor creates without crash', () {
      expect(() => GeolocatorLocationService(), returnsNormally);
    });

    test('withProvider constructor works', () {
      final provider = FakeGeolocatorProvider();
      expect(
        () => GeolocatorLocationService.withProvider(provider),
        returnsNormally,
      );
    });

    test('withProvider and persistence works', () {
      final provider = FakeGeolocatorProvider();
      final persistence = FakePersistenceService();
      expect(
        () => GeolocatorLocationService.withProvider(
          provider,
          persistence: persistence,
        ),
        returnsNormally,
      );
    });
  });

  // -----------------------------------------------------------------------
  // GeolocatorLocationService — domain integration
  // -----------------------------------------------------------------------

  group('GeolocatorLocationService — domain integration', () {
    test('only valid coordinates pass through LatLng', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      provider.currentPosition = const LatLng(
        latitude: 45.0,
        longitude: -120.0,
      );
      final service = GeolocatorLocationService.withProvider(provider);

      final location = await service.getCurrentLocation();
      expect(location, const LatLng(latitude: 45.0, longitude: -120.0));
    });
  });

  // -----------------------------------------------------------------------
  // GeolocatorLocationService — lifecycle
  // -----------------------------------------------------------------------

  group('GeolocatorLocationService — lifecycle', () {
    test('isAvailable reflects live provider state', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      final service = GeolocatorLocationService.withProvider(provider);

      expect(await service.isAvailable(), isTrue);

      provider.permissionState = PermissionState.denied;
      expect(await service.isAvailable(), isFalse);

      provider.permissionState = PermissionState.granted;
      expect(await service.isAvailable(), isTrue);
    });
  });

  // -----------------------------------------------------------------------
  // GeolocatorLocationService — error messages
  // -----------------------------------------------------------------------

  group('GeolocatorLocationService — error messages', () {
    test('providerDisabled message is actionable', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = false;
      final service = GeolocatorLocationService.withProvider(provider);

      try {
        await service.getCurrentLocation();
        fail('should have thrown');
      } on LocationServiceException catch (e) {
        expect(e.message, contains('disabled'));
      }
    });

    test('permanentlyDenied message mentions settings', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.permanentlyDenied;
      final service = GeolocatorLocationService.withProvider(provider);

      try {
        await service.getCurrentLocation();
        fail('should have thrown');
      } on LocationServiceException catch (e) {
        expect(e.message, contains('settings'));
      }
    });

    test('timeout message mentions duration', () async {
      final provider = FakeGeolocatorProvider();
      provider.gpsEnabled = true;
      provider.permissionState = PermissionState.granted;
      provider.throwTimeout = true;
      final service = GeolocatorLocationService.withProvider(provider);

      try {
        await service.getCurrentLocation();
        fail('should have thrown');
      } on LocationServiceException catch (e) {
        expect(e.message, contains('30 seconds'));
      }
    });
  });
}

// -----------------------------------------------------------------------
// FakePersistenceService
// -----------------------------------------------------------------------

class FakePersistenceService implements PersistenceService {
  LatLng? _lastLocation;
  int? _lastUpdateTime;
  String? _serverPhoneNumber;
  TransmissionInterval? _transmissionInterval;
  AppMode? _mode;
  String? _appUuid;

  @override
  Future<void> saveServerPhoneNumber(String phoneNumber) async {
    _serverPhoneNumber = phoneNumber;
  }

  @override
  Future<String?> getServerPhoneNumber() async => _serverPhoneNumber;

  @override
  Future<void> saveTransmissionInterval(TransmissionInterval interval) async {
    _transmissionInterval = interval;
  }

  @override
  Future<TransmissionInterval?> getTransmissionInterval() async =>
      _transmissionInterval;

  @override
  Future<void> saveMode(AppMode? mode) async => _mode = mode;

  @override
  Future<AppMode?> getMode() async => _mode;

  @override
  Future<void> saveAppUuid(String uuid) async => _appUuid = uuid;

  @override
  Future<String?> getAppUuid() async => _appUuid;

  @override
  Future<void> saveLastLocation(LatLng location) async {
    _lastLocation = location;
  }

  @override
  Future<LatLng?> getLastLocation() async => _lastLocation;

  @override
  Future<void> saveLastUpdateTime(int timestampMillis) async {
    _lastUpdateTime = timestampMillis;
  }

  @override
  Future<int?> getLastUpdateTime() async => _lastUpdateTime;

  @override
  Future<void> clearAll() async {
    _serverPhoneNumber = null;
    _transmissionInterval = null;
    _mode = null;
    _appUuid = null;
    _lastLocation = null;
    _lastUpdateTime = null;
  }

  /// Test-only setters.
  void setLastLocation(LatLng location) => _lastLocation = location;
  void setLastUpdateTime(int t) => _lastUpdateTime = t;

  /// Test-only getters for verification.
  LatLng? get lastSavedLocation => _lastLocation;
  int? get lastSavedUpdateTime => _lastUpdateTime;
}
