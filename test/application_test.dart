import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:locyab/application/app_runtime_state.dart';
import 'package:locyab/application/transmission_scheduler.dart';
import 'package:locyab/application/client_runtime.dart';
import 'package:locyab/application/server_runtime.dart';
import 'package:locyab/application/application_runtime.dart';
import 'package:locyab/domain/app_mode.dart';
import 'package:locyab/domain/lat_lng.dart';
import 'package:locyab/domain/location_data.dart';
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
    return const Stream<LocationData>.empty();
  }
}

// FakePersistenceService for testing
class FakePersistenceService implements PersistenceService {
  AppMode? _mode;
  String? _serverPhone;
  TransmissionInterval? _interval;
  LatLng? _lastLocation;
  int? _lastTime;
  String? _appUuid;

  FakePersistenceService({
    this._mode,
    this._serverPhone,
    this._interval,
    this._lastLocation,
    this._lastTime,
    this._appUuid,
  });

  @override
  Future<void> saveMode(AppMode? mode) async => _mode = mode;
  @override
  Future<AppMode?> getMode() async => _mode;
  @override
  Future<void> saveServerPhoneNumber(String phoneNumber) async =>
      _serverPhone = phoneNumber;
  @override
  Future<String?> getServerPhoneNumber() async => _serverPhone;
  @override
  Future<void> saveTransmissionInterval(TransmissionInterval interval) async =>
      _interval = interval;
  @override
  Future<TransmissionInterval?> getTransmissionInterval() async => _interval;
  @override
  Future<void> saveLastLocation(LatLng location) async =>
      _lastLocation = location;
  @override
  Future<LatLng?> getLastLocation() async => _lastLocation;
  @override
  Future<void> saveLastUpdateTime(int timestampMillis) async =>
      _lastTime = timestampMillis;
  @override
  Future<int?> getLastUpdateTime() async => _lastTime;
  @override
  Future<void> saveAppUuid(String uuid) async => _appUuid = uuid;
  @override
  Future<String?> getAppUuid() async => _appUuid;
  @override
  Future<void> clearAll() async {
    _mode = null;
    _serverPhone = null;
    _interval = null;
    _lastLocation = null;
    _lastTime = null;
    _appUuid = null;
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
      final copied = state.copyWith(
        clientState: clientState,
        clearClient: true,
      );
      expect(copied.clientState, isNull);
    });
  });

  group('TransmissionScheduler', () {
    test('initially not running', () {
      final scheduler = TransmissionScheduler();
      expect(scheduler.isRunning, isFalse);
    });

    test('start sets interval and starts timer', () {
      final scheduler = TransmissionScheduler();
      scheduler.start(
        interval: TransmissionInterval.fromMinutes(5),
        onTransmit: () async {},
      );
      expect(scheduler.isRunning, isTrue);
    });

    test('stop cancels timer', () {
      final scheduler = TransmissionScheduler();
      scheduler.start(
        interval: TransmissionInterval.fromMinutes(5),
        onTransmit: () async {},
      );
      scheduler.stop();
      expect(scheduler.isRunning, isFalse);
    });

    test('dispose closes stream controller', () {
      final scheduler = TransmissionScheduler();
      scheduler.dispose();
    });
  });

  group('ClientRuntime', () {
    test('initializes with no config returns configurationError', () async {
      final locationService = FakeLocationService();
      final smsAdapter = FakeSmsPlatformAdapter();
      final smsService = AndroidSmsService(smsAdapter);
      final persistence = FakePersistenceService();

      final runtime = ClientRuntime(
        locationService: locationService,
        smsService: smsService,
        persistence: persistence,
      );

      final state = await runtime.initialize();
      expect(state.kind, ClientTransmissionStateKind.configurationError);
      expect(state.errorMessage, contains('Server phone number'));
    });
  });
}
