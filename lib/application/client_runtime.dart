import 'dart:async';
import '../application/app_runtime_state.dart';
import '../application/transmission_scheduler.dart';
import '../domain/lat_lng.dart';
import '../domain/location_data.dart';
import '../domain/message_formatter.dart' as formatter;
import '../domain/transmission_interval.dart';
import '../domain/sms_event.dart';
import '../services/location_service.dart';
import '../services/persistence_service.dart';
import '../services/sms_service.dart';

/// Client-side runtime that wires LocationService → SMS → Persistence.
///
/// Responsibilities:
/// - Obtain current location via LocationService
/// - Generate LAT,LNG payload (using existing formatLocationForSms)
/// - Send via SmsService to the persisted Server phone number
/// - Respect the persisted transmission interval
/// - Support start/stop transmission
/// - Handle errors without crashing
/// - Expose transmission state to the application layer
///
/// This class does NOT:
/// - Acquire location directly (delegates to LocationService)
/// - Send SMS directly (delegates to SmsService)
/// - Render UI
/// - Persist location history
class ClientRuntime {
  final LocationService _locationService;
  final SmsService _smsService;
  final PersistenceService _persistence;
  final TransmissionScheduler _scheduler;

  ClientTransmissionState _state = const ClientTransmissionState();
  StreamSubscription<LocationData>? _locationSubscription;

  /// Current client state, exposed for UI observation.
  ClientTransmissionState get state => _state;

  /// Stream of state changes for reactive UI.
  final _stateController = StreamController<ClientTransmissionState>.broadcast();
  Stream<ClientTransmissionState> get stateStream => _stateController.stream;

  ClientRuntime({
    required LocationService locationService,
    required SmsService smsService,
    required PersistenceService persistence,
  })  : _locationService = locationService,
        _smsService = smsService,
        _persistence = persistence,
        _scheduler = TransmissionScheduler() {
    _scheduler.tickStream.listen((_) {
      // Each tick triggers a transmission cycle
      _transmitCycle();
    });
  }

  /// Initializes the client by loading persisted configuration.
  ///
  /// Returns the initial state.
  Future<ClientTransmissionState> initialize() async {
    final serverPhone = await _persistence.getServerPhoneNumber();
    final interval = await _persistence.getTransmissionInterval();

    if (serverPhone == null || serverPhone.isEmpty) {
      _state = ClientTransmissionState.configurationError(
        'No Server phone number configured',
      );
      _emitState();
      return _state;
    }

    if (interval == null) {
      _state = ClientTransmissionState.configurationError(
        'No transmission interval configured',
      );
      _emitState();
      return _state;
    }

    _state = _state.copyWith(
      currentInterval: interval,
      errorMessage: null,
    );
    _emitState();
    return _state;
  }

  /// Starts client transmission.
  ///
  /// Loads config, validates, starts the scheduler.
  Future<void> start() async {
    final serverPhone = await _persistence.getServerPhoneNumber();
    final interval = await _persistence.getTransmissionInterval();

    if (serverPhone == null || serverPhone.isEmpty) {
      _state = ClientTransmissionState.configurationError(
        'No Server phone number configured',
      );
      _emitState();
      return;
    }

    if (interval == null) {
      _state = ClientTransmissionState.configurationError(
        'No transmission interval configured',
      );
      _emitState();
      return;
    }

    // Clear any previous error
    _state = _state.copyWith(
      kind: ClientTransmissionStateKind.idle,
      errorMessage: null,
      clearError: true,
    );
    _emitState();

    // Start the scheduler
    _scheduler.start(
      interval: interval,
      enabled: true,
      onTransmit: _transmitCycle,
    );
  }

  /// Stops client transmission.
  void stop() {
    _scheduler.stop();
    _locationSubscription?.cancel();
    _locationSubscription = null;
    _state = const ClientTransmissionState(
      kind: ClientTransmissionStateKind.stopped,
    );
    _emitState();
  }

  /// Updates the Server phone number in persistence.
  Future<void> updateServerPhoneNumber(String phoneNumber) async {
    await _persistence.saveServerPhoneNumber(phoneNumber);
    // Restart scheduler if running (interval unchanged, but validate config)
    if (_scheduler.isRunning) {
      final interval = _state.currentInterval;
      if (interval != null) {
        _scheduler.restart(
          interval: interval,
          onTransmit: _transmitCycle,
        );
      }
    }
    // Update state
    _state = _state.copyWith(
      errorMessage: null,
      clearError: true,
    );
    _emitState();
  }

  /// Updates the transmission interval in persistence.
  Future<void> updateTransmissionInterval(TransmissionInterval interval) async {
    await _persistence.saveTransmissionInterval(interval.seconds);
    if (_scheduler.isRunning) {
      _scheduler.restart(
        interval: interval,
        onTransmit: _transmitCycle,
      );
    }
    _state = _state.copyWith(currentInterval: interval);
    _emitState();
  }

  /// Performs one full transmission cycle: acquire location → format → send SMS.
  Future<void> _transmitCycle() async {
    // Guard: check we still have valid config
    final serverPhone = await _persistence.getServerPhoneNumber();
    if (serverPhone == null || serverPhone.isEmpty) {
      _state = ClientTransmissionState.configurationError(
        'No Server phone number configured',
      );
      _emitState();
      return;
    }

    // Step 1: Set acquiring state
    _state = _state.copyWith(
      kind: ClientTransmissionStateKind.acquiringLocation,
      clearError: true,
    );
    _emitState();

    // Step 2: Acquire location
    LatLng? location;
    try {
      final latLng = await _locationService.getCurrentLocation();
      location = latLng;
    } on LocationServiceException catch (e) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.failed,
        errorMessage: _translateLocationError(e),
        clearError: false,
      );
      _emitState();
      return;
    } catch (e) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.failed,
        errorMessage: 'Location acquisition failed: ${e.toString()}',
        clearError: false,
      );
      _emitState();
      return;
    }

    if (location == null) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.failed,
        errorMessage: 'No location available',
        clearError: false,
      );
      _emitState();
      return;
    }

    // Update last known location
    _state = _state.copyWith(
      lastKnownLocation: location,
      clearLocation: false,
    );

    // Step 3: Format LAT,LNG
    final payload = formatter.formatLocationForSms(location);

    // Step 4: Set sending state
    _state = _state.copyWith(
      kind: ClientTransmissionStateKind.sendingSms,
    );
    _emitState();

    // Step 5: Send SMS
    final sendResult = await _smsService.sendSms(serverPhone, payload);

    // Step 6: Update state based on result
    DateTime now = DateTime.now();
    if (sendResult == SmsSendResult.sent ||
        sendResult == SmsSendResult.sentUnconfirmed) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.sent,
        lastSendResult: sendResult,
        lastSentAt: now,
        errorMessage: null,
        clearError: true,
      );
    } else {
      String errorMsg;
      switch (sendResult) {
        case SmsSendResult.permissionDenied:
          errorMsg = 'SMS permission denied. Please enable SEND_SMS permission.';
          break;
        case SmsSendResult.noSim:
          errorMsg = 'No SIM card available.';
          break;
        case SmsSendResult.networkError:
          errorMsg = 'Network error while sending SMS.';
          break;
        case SmsSendResult.invalidNumber:
          errorMsg = 'Invalid Server phone number.';
          break;
        case SmsSendResult.unknown:
          errorMsg = 'Unknown error while sending SMS.';
          break;
        default:
          errorMsg = 'SMS send failed.';
      }
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.failed,
        lastSendResult: sendResult,
        errorMessage: errorMsg,
        clearError: false,
      );
    }
    _emitState();
  }

  /// Translates a LocationServiceException to a user-friendly message.
  String _translateLocationError(LocationServiceException e) {
    switch (e.type) {
      case LocationServiceErrorType.permissionDenied:
        return 'Location permission denied. Please enable location access.';
      case LocationServiceErrorType.permissionPermanentlyDenied:
        return 'Location permission permanently denied. Please enable in system settings.';
      case LocationServiceErrorType.providerDisabled:
        return 'GPS/Location service is disabled. Please enable it.';
      case LocationServiceErrorType.timeout:
        return 'Location request timed out.';
      case LocationServiceErrorType.unavailable:
        return 'Location is currently unavailable.';
      case LocationServiceErrorType.streamUnavailable:
        return 'Location stream unavailable.';
      default:
        return 'Location error: ${e.message}';
    }
  }

  void _emitState() {
    _stateController.add(_state);
  }

  /// Cleans up resources.
  void dispose() {
    stop();
    _stateController.close();
  }
}