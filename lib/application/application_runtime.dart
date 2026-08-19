import 'dart:async';
import '../application/app_runtime_state.dart';
import '../application/client_runtime.dart';
import '../application/server_runtime.dart';
import '../domain/app_mode.dart';
import '../domain/lat_lng.dart';
import '../domain/transmission_interval.dart';
import '../services/location_service.dart';
import '../services/persistence_service.dart';
import '../services/sms_service.dart';

/// Application-level runtime that manages the active mode and wires
/// Client and Server runtimes.
class ApplicationRuntime {
  final LocationService _locationService;
  final SmsService _smsService;
  final PersistenceService _persistence;

  final ClientRuntime _clientRuntime;
  final ServerRuntime _serverRuntime;

  AppMode _mode = AppMode.client;
  AppRuntimeState _state = const AppRuntimeState.uninitialized();
  bool _isInitialized = false;

  final _stateController = StreamController<AppRuntimeState>.broadcast();
  Stream<AppRuntimeState> get stateStream => _stateController.stream;

  AppRuntimeState get state => _state;
  AppMode get mode => _mode;
  ClientTransmissionState get clientState => _clientRuntime.state;
  ServerReceiveState get serverState => _serverRuntime.state;

  ApplicationRuntime({
    required LocationService locationService,
    required SmsService smsService,
    required PersistenceService persistence,
  })  : _locationService = locationService,
        _smsService = smsService,
        _persistence = persistence,
        _clientRuntime = ClientRuntime(
          locationService: locationService,
          smsService: smsService,
          persistence: persistence,
        ),
        _serverRuntime = ServerRuntime(
          smsService: smsService,
          persistence: persistence,
        );

  /// Initializes the application: loads persisted mode and delegates to runtime.
  Future<void> initialize() async {
    final savedMode = await _persistence.getMode();
    if (savedMode != null) {
      _mode = savedMode;
    }

    if (_mode == AppMode.client) {
      _state = _state.copyWith(clientState: _clientRuntime.state);
    } else {
      _state = _state.copyWith(serverState: _serverRuntime.state);
    }

    _isInitialized = true;
    _emitState();
  }

  /// Switches to Client mode.
  Future<void> switchToClient() async {
    _serverRuntime.stop();
    _serverRuntime.dispose();
    _mode = AppMode.client;
    await _persistence.saveMode(_mode);
    await _clientRuntime.initialize();
    _updateState();
    _emitState();
  }

  /// Switches to Server mode.
  Future<void> switchToServer() async {
    _clientRuntime.stop();
    _clientRuntime.dispose();
    _mode = AppMode.server;
    await _persistence.saveMode(_mode);
    await _serverRuntime.initialize();
    await _serverRuntime.start();
    _updateState();
    _emitState();
  }

  /// Client mode controls.
  Future<void> startTransmission() async {
    await _clientRuntime.start();
    _updateState();
    _emitState();
  }

  Future<void> stopTransmission() {
    _clientRuntime.stop();
    _updateState();
    _emitState();
  }

  Future<void> setServerPhoneNumber(String phoneNumber) async {
    await _clientRuntime.updateServerPhoneNumber(phoneNumber);
    _updateState();
    _emitState();
  }

  Future<String?> getServerPhoneNumber() async {
    return await _persistence.getServerPhoneNumber();
  }

  Future<void> setTransmissionInterval(TransmissionInterval interval) async {
    await _clientRuntime.updateTransmissionInterval(interval);
    _updateState();
    _emitState();
  }

  TransmissionInterval? getTransmissionInterval() {
    return _clientRuntime.state.currentInterval;
  }

  /// Cleans up all resources.
  void dispose() {
    _clientRuntime.dispose();
    _serverRuntime.dispose();
    _stateController.close();
  }

  void _updateState() {
    if (_mode == AppMode.client) {
      _state = AppRuntimeState(
        mode: _mode,
        clientState: _clientRuntime.state,
      );
    } else {
      _state = AppRuntimeState(
        mode: _mode,
        serverState: _serverRuntime.state,
      );
    }
  }

  void _emitState() {
    _stateController.add(_state);
  }
}