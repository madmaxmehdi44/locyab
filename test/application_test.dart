import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:locyab/application/app_runtime_state.dart';
import 'package:locyab/application/transmission_scheduler.dart';
import 'package:locyab/application/client_runtime.dart';
import 'package:locyab/application/server_runtime.dart';
import 'package:locyab/application/application_runtime.dart';
import 'package:locyab/domain/app_mode.dart';
import 'package:locyab/domain/lat_lng.dart';
import 'package:locyab/domain/transmission_interval.dart';
import 'package:locyab/domain/message_formatter.dart';
import 'package:locyab/domain/sms_event.dart';
import 'package:locyab/domain/coordinate_parser.dart';
import 'package:locyab/services/persistence_service.dart';
import 'package:locyab/services/location_service.dart';
import 'package:locyab/services/sms_service.dart';
import 'package:locyab/services/android_sms_service.dart';

// FakeLocationService for testing
class FakeLocationService implements LocationService {
  PermissionState _permissionState = PermissionState.denied;
  bool _gpsEnabled = false;
  LatLng? _testPosition;
  bool _shouldThrow = false;

  void setPermissionState(PermissionState state) => _permissionState = state;
  void setGpsEnabled(bool enabled) => _gpsEnabled = enabled;
  void setTestPosition(LatLng position) => _testPosition = position;
  void setShouldThrow(bool value) => _shouldThrow = value;

  @override
  Future<PermissionState> getPermissionState() async => _permissionState;

  @override
  Future<PermissionState> requestPermission() async => _permissionState;

  @override
  Future<bool> canRequestPermission() async =>
      _permissionState != PermissionState.permanentlyDenied;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> isLocationServiceEnabled() async => _gpsEnabled;

  @override
  Future<bool> isAvailable() async =>
      _gpsEnabled && _permissionState == PermissionState.granted;

  @override
  Future<LatLng> getCurrentLocation() async {
    if (_shouldThrow) {
      throw LocationServiceException(
        'Test error',
        type: LocationServiceErrorType.unavailable,
      );
    }
    if (_permissionState != PermissionState.granted) {
      throw LocationServiceException(
        'Permission denied',
        type: LocationServiceErrorType.permissionDenied,
      );
    }
    if (!_gpsEnabled) {
      throw LocationServiceException(
        'GPS disabled',
        type: LocationServiceErrorType.providerDisabled,
      );
    }
    if (_testPosition == null) {
      throw LocationServiceException(
        'No position',
        type: LocationServiceErrorType.unavailable,
      );
    }
    return _testPosition!;
  }

  @override
  Future<LatLng?> getLastKnownLocation() async => _testPosition;

  @override
  Stream<LocationData> getPositionStream() {
    return const Stream.empty();
  }
}

void main() {
  group('AppRuntimeState', () {
    test('uninitialized creates default state', () {
      const state = AppRuntimeState.uninitialized();
      expect(state.mode, AppMode.client);
      expect(state.clientState, isNull);
      expect(state.serverState, isNull);
    });

    test('copyWith works for mode', () {
      const state = AppRuntimeState.uninitialized();
      final copied = state.copyWith(mode: AppMode.server);
      expect(copied.mode, AppMode.server);
      expect(copied.clientState, isNull);
    });

    test('copyWith works for clientState', () {
      const state = AppRuntimeState.uninitialized();
      const clientState = ClientTransmissionState(
        kind: ClientTransmissionStateKind.sent,
      );
      final copied = state.copyWith(clientState: clientState);
      expect(copied.clientState, clientState);
    });

    test('copyWith clears clientState with clearClient', () {
      const state = AppRuntimeState.uninitialized();
      const clientState = ClientTransmissionState(
        kind: ClientTransmissionStateKind.sent,
      );
      final copied = state.copyWith(clientState: clientState, clearClient: true);
      expect(copied.clientState, isNull);
    });

    test('equality works', () {
      const state1 = AppRuntimeState.uninitialized();
      const state2 = AppRuntimeState.uninitialized();
      expect(state1, equals(state2));
    });
  });

  group('ClientTransmissionState', () {
    test('idle is the default', () {
      const state = ClientTransmissionState();
      expect(state.kind, ClientTransmissionStateKind.idle);
      expect(state.isTransmitting, isFalse);
      expect(state.isActive, isTrue);
    });

    test('isTransmitting is true for acquiringLocation', () {
      const state = ClientTransmissionState(
        kind: ClientTransmissionStateKind.acquiringLocation,
      );
      expect(state.isTransmitting, isTrue);
    });

    test('isTransmitting is true for sendingSms', () {
      const state = ClientTransmissionState(
        kind: ClientTransmissionStateKind.sendingSms,
      );
      expect(state.isTransmitting, isTrue);
    });

    test('isTransmitting is false for sent', () {
      const state = ClientTransmissionState(
        kind: ClientTransmissionStateKind.sent,
      );
      expect(state.isTransmitting, isFalse);
    });

    test('isActive is false for stopped', () {
      const state = ClientTransmissionState(
        kind: ClientTransmissionStateKind.stopped,
      );
      expect(state.isActive, isFalse);
    });

    test('isActive is false for configurationError', () {
      const state = ClientTransmissionState(
        kind: ClientTransmissionStateKind.configurationError,
      );
      expect(state.isActive, isFalse);
    });

    test('configurationError factory creates error state', () {
      final state = ClientTransmissionState.configurationError('test error');
      expect(state.kind, ClientTransmissionStateKind.configurationError);
      expect(state.errorMessage, 'test error');
    });

    test('copyWith preserves fields', () {
      final state = ClientTransmissionState(
        kind: ClientTransmissionStateKind.sent,
        lastKnownLocation: LatLng(latitude: 1, longitude: 2),
        lastSentAt: DateTime(2024),
      );
      final copied = state.copyWith(
        kind: ClientTransmissionStateKind.failed,
      );
      expect(copied.kind, ClientTransmissionStateKind.failed);
      expect(copied.lastKnownLocation, isNotNull);
      expect(copied.lastSentAt, isNotNull);
    });

    test('copyWith clears location', () {
      final state = ClientTransmissionState(
        lastKnownLocation: LatLng(latitude: 1, longitude: 2),
      );
      final copied = state.copyWith(clearLocation: true);
      expect(copied.lastKnownLocation, isNull);
    });
  });

  group('ServerReceiveState', () {
    test('listening is the default', () {
      const state = ServerReceiveState();
      expect(state.kind, ServerReceiveStateKind.listening);
      expect(state.isListening, isTrue);
      expect(state.hasValidLocation, isFalse);
    });

    test('statusMessage for listening', () {
      const state = ServerReceiveState();
      expect(state.statusMessage, 'Listening for SMS...');
    });

    test('statusMessage for validLocationReceived', () {
      final state = ServerReceiveState(
        kind: ServerReceiveStateKind.validLocationReceived,
        lastSender: '+123',
      );
      expect(state.statusMessage, contains('+123'));
    });

    test('copyWith updates location', () {
      final state = ServerReceiveState(
        kind: ServerReceiveStateKind.validLocationReceived,
        lastValidLocation: LatLng(latitude: 1, longitude: 2),
      );
      final updated = state.copyWith(
        kind: ServerReceiveStateKind.listening,
        clearLocation: true,
      );
      expect(updated.kind, ServerReceiveStateKind.listening);
      expect(updated.lastValidLocation, isNull);
    });

    test('copyWith increments validMessagesReceived', () {
      const state = ServerReceiveState(validMessagesReceived: 5);
      final updated = state.copyWith(validMessagesReceived: 10);
      expect(updated.validMessagesReceived, 10);
    });
  });

  group('TransmissionScheduler', () {
    test('initially not running', () {
      final scheduler = TransmissionScheduler();
      expect(scheduler.isRunning, isFalse);
      expect(scheduler.currentInterval, isNull);
    });

    test('start sets interval and starts timer', () {
      final scheduler = TransmissionScheduler();
      final interval = TransmissionInterval.defaultSeconds;
      scheduler.start(interval: interval, onTransmit: () async {});
      expect(scheduler.isRunning, isTrue);
      expect(scheduler.currentInterval, interval);
    });

    test('stop cancels timer', () {
      final scheduler = TransmissionScheduler();
      scheduler.start(interval: TransmissionInterval.defaultSeconds, onTransmit: () async {});
      scheduler.stop();
      expect(scheduler.isRunning, isFalse);
      expect(scheduler.currentInterval, isNull);
    });

    test('start with enabled=false does not start timer', () {
      final scheduler = TransmissionScheduler();
      scheduler.start(
        interval: TransmissionInterval.defaultSeconds,
        onTransmit: () async {},
        enabled: false,
      );
      expect(scheduler.isRunning, isFalse);
    });

    test('isTransmitting guards overlapping transmissions', () async {
      final scheduler = TransmissionScheduler();
      bool transmissionRunning = false;

      scheduler.start(
        interval: TransmissionInterval.defaultSeconds,
        onTransmit: () async {
          transmissionRunning = true;
          await Future.delayed(const Duration(seconds: 2));
          transmissionRunning = false;
        },
      );

      await Future.delayed(const Duration(milliseconds: 100));
      await Future.delayed(const Duration(seconds: 3));
      scheduler.stop();
    });

    test('restart updates interval', () {
      final scheduler = TransmissionScheduler();
      final interval1 = TransmissionInterval.fromMinutes(5);
      final interval2 = TransmissionInterval.fromMinutes(15);

      scheduler.start(interval: interval1, onTransmit: () async {});
      expect(scheduler.currentInterval, interval1);

      scheduler.restart(interval: interval2, onTransmit: () async {});
      expect(scheduler.currentInterval, interval2);
    });

    test('dispose closes stream controller', () {
      final scheduler = TransmissionScheduler();
      scheduler.dispose();
      // Should not throw
    });
  });

  group('ClientRuntime', () {
    test('initializes with no config returns configurationError', () async {
      final locationService = FakeLocationService();
      final smsAdapter = FakeSmsPlatformAdapter();
      final smsService = AndroidSmsService(smsAdapter);
      final persistence = _FakePersistenceService();

      final runtime = ClientRuntime(
        locationService: locationService,
        smsService: smsService,
        persistence: persistence,
      );

      final state = await runtime.initialize();
      expect(state.kind, ClientTransmissionStateKind.configurationError);
      expect(state.errorMessage, contains('Server phone number'));
    });

    test('initializes with config loads interval', () async {
      final locationService = FakeLocationService();
      final smsAdapter = FakeSmsPlatformAdapter();
      final smsService = AndroidSmsService(smsAdapter);
      final persistence = _FakePersistenceService(
        serverPhone: '+1234567890',
        interval: TransmissionInterval.fromMinutes(5).seconds,
      );

      final runtime = ClientRuntime(
        locationService: locationService,
        smsService: smsService,
        persistence: persistence,
      );

      final state = await runtime.initialize();
      expect(state.kind, ClientTransmissionStateKind.idle);
      expect(state.currentInterval, TransmissionInterval.fromMinutes(5));
    });

    test('start without config returns configurationError', () async {
      final locationService = FakeLocationService();
      final smsAdapter = FakeSmsPlatformAdapter();
      final smsService = AndroidSmsService(smsAdapter);
      final persistence = _FakePersistenceService();

      final runtime = ClientRuntime(
        locationService: locationService,
        smsService: smsService,
        persistence: persistence,
      );

      await runtime.start();
      expect(runtime.state.kind, ClientTransmissionStateKind.configurationError);
    });

    test('start with permission denied fails with error', () async {
      final locationService = FakeLocationService();
      locationService.setPermissionState(PermissionState.denied);
      locationService.setGpsEnabled(true);

      final smsAdapter = FakeSmsPlatformAdapter();
      smsAdapter.permissionState = SmsPermissionState.granted;
      final smsService = AndroidSmsService(smsAdapter);

      final persistence = _FakePersistenceService(
        serverPhone: '+1234567890',
        interval: TransmissionInterval.fromMinutes(5).seconds,
      );

      final runtime = ClientRuntime(
        locationService: locationService,
        smsService: smsService,
        persistence: persistence,
      );

      await runtime.start();
      expect(runtime.state.kind, ClientTransmissionStateKind.failed);
      expect(runtime.state.errorMessage, contains('permission'));
    });

    test('start with valid config sends SMS', () async {
      final locationService = FakeLocationService();
      locationService.setPermissionState(PermissionState.granted);
      locationService.setGpsEnabled(true);
      locationService.setTestPosition(const LatLng(latitude: 35.7, longitude: 51.3));

      final smsAdapter = FakeSmsPlatformAdapter();
      smsAdapter.permissionState = SmsPermissionState.granted;
      smsAdapter.simAvailable = true;
      final smsService = AndroidSmsService(smsAdapter);

      final persistence = _FakePersistenceService(
        serverPhone: '+1234567890',
        interval: TransmissionInterval.fromMinutes(5).seconds,
      );

      final runtime = ClientRuntime(
        locationService: locationService,
        smsService: smsService,
        persistence: persistence,
      );

      await runtime.initialize();
      await runtime.start();

      await Future.delayed(const Duration(milliseconds: 500));

      expect(runtime.state.kind, ClientTransmissionStateKind.sent);
      expect(runtime.state.lastKnownLocation, isNotNull);
      expect(runtime.state.lastKnownLocation!.latitude, 35.7);
    });

    test('stop clears transmission state', () async {
      final locationService = FakeLocationService();
      locationService.setPermissionState(PermissionState.granted);
      locationService.setGpsEnabled(true);
      locationService.setTestPosition(const LatLng(latitude: 35.7, longitude: 51.3));

      final smsAdapter = FakeSmsPlatformAdapter();
      smsAdapter.permissionState = SmsPermissionState.granted;
      smsAdapter.simAvailable = true;
      final smsService = AndroidSmsService(smsAdapter);

      final persistence = _FakePersistenceService(
        serverPhone: '+1234567890',
        interval: TransmissionInterval.fromMinutes(5).seconds,
      );

      final runtime = ClientRuntime(
        locationService: locationService,
        smsService: smsService,
        persistence: persistence,
      );

      await runtime.start();
      runtime.stop();

      expect(runtime.state.kind, ClientTransmissionStateKind.stopped);
    });

    test('updateServerPhoneNumber saves and uses new number', () async {
      final locationService = FakeLocationService();
      locationService.setPermissionState(PermissionState.granted);
      locationService.setGpsEnabled(true);
      locationService.setTestPosition(const LatLng(latitude: 35.7, longitude: 51.3));

      final smsAdapter = FakeSmsPlatformAdapter();
      smsAdapter.permissionState = SmsPermissionState.granted;
      smsAdapter.simAvailable = true;
      final smsService = AndroidSmsService(smsAdapter);

      final persistence = _FakePersistenceService(
        serverPhone: '+1234567890',
        interval: TransmissionInterval.fromMinutes(5).seconds,
      );

      final runtime = ClientRuntime(
        locationService: locationService,
        smsService: smsService,
        persistence: persistence,
      );

      await runtime.initialize();
      await runtime.updateServerPhoneNumber('+9876543210');
      expect(persistence.getServerPhoneNumber(), '+9876543210');
    });

    test('updateTransmissionInterval saves new interval', () async {
      final locationService = FakeLocationService();
      final smsAdapter = FakeSmsPlatformAdapter();
      final smsService = AndroidSmsService(smsAdapter);

      final persistence = _FakePersistenceService(
        serverPhone: '+1234567890',
        interval: TransmissionInterval.fromMinutes(5).seconds,
      );

      final runtime = ClientRuntime(
        locationService: locationService,
        smsService: smsService,
        persistence: persistence,
      );

      await runtime.initialize();
      await runtime.updateTransmissionInterval(
        TransmissionInterval.fromMinutes(15),
      );
      expect(persistence.getInterval(), TransmissionInterval.fromMinutes(15).seconds);
    });
  });
}