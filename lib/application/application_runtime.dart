import 'dart:async';
import '../application/app_runtime_state.dart';
import '../application/client_runtime.dart';
import '../application/server_runtime.dart';
import '../domain/app_mode.dart';
import '../domain/transmission_interval.dart';
import '../services/location_service.dart';
import '../services/persistence_service.dart';
import '../services/sms_service.dart';

/// Application-level runtime that manages the active mode and wires
/// Client and Server runtimes.
class ApplicationRuntime {
  final ClientRuntime _clientRuntime;
  final ServerRuntime _serverRuntime;
  final PersistenceService _persistence;

  AppMode _mode = AppMode.client;
  AppRuntimeState _state = const AppRuntimeState();

  final _stateController = StreamController<AppRuntimeState>.broadcast();
  Stream<AppRuntimeState> get stateStream => _stateController.stream;

  AppRuntimeState get state => _state;
  AppMode get mode => _mode;
  ClientTransmissionState get clientState => _clientRuntime.state;
  ServerReceiveState get serverState => _serverRuntime.state;

  /// Cached server phone number from persistence.
  String? get serverPhoneNumber => _cachedServerPhone;
  String? _cachedServerPhone;

  /// Cached transmission interval from persistence.
  TransmissionInterval? get transmissionInterval => _cachedInterval;
  TransmissionInterval? _cachedInterval;

  /// Subscriptions to child runtime state streams for forwarding.
  List<StreamSubscription> _childSubscriptions = [];

  ApplicationRuntime({
    required LocationService locationService,
    required SmsService smsService,
    required PersistenceService persistence,
  })  : _persistence = persistence,
        _clientRuntime = ClientRuntime(
          locationService: locationService,
          smsService: smsService,
          persistence: persistence,
        ),
        _serverRuntime = ServerRuntime(
          smsService: smsService,
          persistence: persistence,
        );

  /// Initializes the application: loads persisted mode and configuration.
  Future<void> initialize() async {
    final savedMode = await _persistence.getMode();
    if (savedMode != null) {
      _mode = savedMode;
    }

    _cachedServerPhone = await _persistence.getServerPhoneNumber();
    _cachedInterval = await _persistence.getTransmissionInterval();

    if (_mode == AppMode.client) {
      await _clientRuntime.initialize();
    } else {
      await _serverRuntime.initialize();
    }

    _updateState();
    _emitState();
  }

  /// Switches to the given mode.
  Future<void> switchToMode(AppMode mode) async {
    if (mode == AppMode.client) {
      await switchToClient();
    } else {
      await switchToServer();
    }
  }

  /// Switches to Client mode.
  Future<void> switchToClient() async {
    // Dispose previous client subscription
    for (final sub in _childSubscriptions) {
      sub.cancel();
    }
    _childSubscriptions.clear();

    _serverRuntime.stop();
    _serverRuntime.dispose();
    _mode = AppMode.client;
    await _persistence.saveMode(_mode);
    await _clientRuntime.initialize();

    _updateState();
    _emitState();
    _forwardClientStates();
  }

  /// Switches to Server mode.
  Future<void> switchToServer() async {
    // Dispose previous client subscription
    for (final sub in _childSubscriptions) {
      sub.cancel();
    }
    _childSubscriptions.clear();

    _clientRuntime.stop();
    _clientRuntime.dispose();
    _mode = AppMode.server;
    await _persistence.saveMode(_mode);
    await _serverRuntime.initialize();
    await _serverRuntime.start();

    _updateState();
    _emitState();
    _forwardServerStates();
  }

  /// Starts client location transmission.
  Future<void> startTransmission() async {
    await _clientRuntime.start();
    _updateState();
    _emitState();
    _forwardClientStates();
  }

  /// Stops client location transmission.
  void stopTransmission() {
    _clientRuntime.stop();
    _updateState();
    _emitState();
    _forwardClientStates();
  }

  /// Updates the Server phone number.
  Future<void> updateServerPhoneNumber(String phoneNumber) async {
    await _clientRuntime.updateServerPhoneNumber(phoneNumber);
    _cachedServerPhone = phoneNumber.isEmpty ? null : phoneNumber;
    _updateState();
    _emitState();
  }

  /// Updates the transmission interval.
  Future<void> updateTransmissionInterval(TransmissionInterval interval) async {
    await _clientRuntime.updateTransmissionInterval(interval);
    _cachedInterval = interval;
    _updateState();
    _emitState();
  }

  /// Server mode: starts listening for incoming SMS.
  Future<void> startListening() async {
    await _serverRuntime.start();
    _updateState();
    _emitState();
    _forwardServerStates();
  }

  /// Server mode: stops listening for incoming SMS.
  void stopListening() {
    _serverRuntime.stop();
    _updateState();
    _emitState();
    _forwardServerStates();
  }

  /// Cleans up all resources.
  void dispose() {
    for (final sub in _childSubscriptions) {
      sub.cancel();
    }
    _childSubscriptions.clear();
    _clientRuntime.dispose();
    _serverRuntime.dispose();
    _stateController.close();
  }

  void _updateState() {
    if (_mode == AppMode.client) {
      _state = AppRuntimeState(mode: _mode, clientState: _clientRuntime.state);
    } else {
      _state = AppRuntimeState(mode: _mode, serverState: _serverRuntime.state);
    }
  }

  void _emitState() {
    _stateController.add(_state);
  }

  /// Forwards all intermediate ClientRuntime states to the application stream.
  void _forwardClientStates() {
    _childSubscriptions.add(
      _clientRuntime.stateStream.listen((clientState) {
        _state = AppRuntimeState(mode: _mode, clientState: clientState);
        _emitState();
      }),
    );
  }

  /// Forwards all intermediate ServerRuntime states to the application stream.
  void _forwardServerStates() {
    _childSubscriptions.add(
      _serverRuntime.stateStream.listen((serverState) {
        _state = AppRuntimeState(mode: _mode, serverState: serverState);
        _emitState();
      }),
    );
  }
}
