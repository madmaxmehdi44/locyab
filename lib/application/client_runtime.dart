import 'dart:async';
import '../domain/transmission_interval.dart';
import '../domain/message_formatter.dart' as formatter;
import '../domain/location_data.dart';
import '../domain/lat_lng.dart';
import '../application/app_runtime_state.dart';
import '../services/location_service.dart';
import '../services/persistence_service.dart';
import '../services/sms_service.dart';
import '../services/sms_diagnostics_gate.dart';
import '../application/transmission_scheduler.dart';

/// Client-side runtime that wires LocationService → SMS → Persistence.
///
/// Responsibilities:
/// - Obtain current location from LocationService
/// - Format as LAT,LNG using the existing formatter
/// - Send via SmsService to the configured Server phone number
/// - Use persisted transmission interval for scheduling
/// - Support start/stop transmission
/// - Handle errors without crashing
/// - Expose transmission state to the application layer
///
/// Does NOT:
/// - Put coordinate formatting logic inside SMS transport
/// - Add metadata to SMS
/// - Add encryption
/// - Add Client IDs
/// - Persist location history
class ClientRuntime {
  final LocationService _locationService;
  final SmsService _smsService;
  final PersistenceService _persistence;

  ClientTransmissionState _state = const ClientTransmissionState();
  StreamSubscription<LocationData>? _locationSubscription;

  /// The transmission scheduler for periodic location sends.
  final TransmissionScheduler _scheduler = TransmissionScheduler();

  ClientTransmissionState get state => _state;

  final _stateController =
      StreamController<ClientTransmissionState>.broadcast();
  Stream<ClientTransmissionState> get stateStream => _stateController.stream;

  ClientRuntime({
    required this._locationService,
    required this._smsService,
    required this._persistence,
  });

  /// Diagnostic logging — tracks every state transition for runtime diagnosis.
  final _diagnosticLog = <String>[];
  List<String> get diagnosticLog => List.unmodifiable(_diagnosticLog);
  void _log(String message) {
    _diagnosticLog.add('${DateTime.now().millisecond}: $message');
    if (_diagnosticLog.length > 200) {
      _diagnosticLog.removeRange(0, _diagnosticLog.length - 200);
    }
  }

  Future<ClientTransmissionState> initialize() async {
    _log('ClientRuntime.initialize() BEGIN');

    final serverPhone = await _persistence.getServerPhoneNumber();
    final interval = await _persistence.getTransmissionInterval();

    _log('initialize: serverPhone=$serverPhone, interval=$interval');

    if (serverPhone == null || serverPhone.isEmpty) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.configurationError,
        errorMessage: 'No Server phone number configured',
      );
      _emitState();
      _log('initialize: configurationError — no server phone');
      return _state;
    }

    if (interval == null) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.configurationError,
        errorMessage: 'No transmission interval configured',
      );
      _emitState();
      _log('initialize: configurationError — no interval');
      return _state;
    }

    _state = _state.copyWith(currentInterval: interval, errorMessage: null);
    _emitState();
    _log('initialize: configured OK — interval=${interval.description}');
    return _state;
  }

  /// Starts the Client transmission cycle.
  ///
  /// Sets up the location stream listener and starts the transmission scheduler.
  /// The scheduler triggers [_transmitCycle] at the configured interval.
  Future<void> start() async {
    _log('ClientRuntime.start() BEGIN');

    final serverPhone = await _persistence.getServerPhoneNumber();
    final interval = await _persistence.getTransmissionInterval();

    if (serverPhone == null || serverPhone.isEmpty) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.configurationError,
        errorMessage: 'No Server phone number configured',
      );
      _emitState();
      _log('start: configurationError — no server phone');
      return;
    }

    if (interval == null) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.configurationError,
        errorMessage: 'No transmission interval configured',
      );
      _emitState();
      _log('start: configurationError — no interval');
      return;
    }

    // Reset to idle and start the scheduler
    _state = _state.copyWith(
      kind: ClientTransmissionStateKind.idle,
      errorMessage: null,
      clearError: true,
    );
    _emitState();
    _log('start: state=idle, starting scheduler interval=${interval.seconds}s');

    // Cancel any previous location subscription
    _locationSubscription?.cancel();

    // Start listening to location updates (for live coordinate display)
    _locationSubscription = _locationService.getPositionStream().listen((data) {
      if (data.hasCoordinates && data.coordinates != null) {
        _state = _state.copyWith(lastKnownLocation: data.coordinates);
        _emitState();
        _log('locationStream: location updated ${data.coordinates?.latitude}, ${data.coordinates?.longitude}');
      }
    }, onError: (error) {
      _log('locationStream: ERROR — $error');
    });

    // Start the transmission scheduler immediately — first tick fires immediately
    // via Timer.periodic(..., 0) pattern, then periodically at the interval.
    _scheduler.start(
      interval: interval,
      enabled: true,
      onTransmit: _transmitCycle,
    );
    _log('start: scheduler started — first transmission immediate');
  }

  void stop() {
    _log('ClientRuntime.stop() BEGIN');
    _locationSubscription?.cancel();
    _locationSubscription = null;
    _scheduler.stop();
    _state = const ClientTransmissionState(
      kind: ClientTransmissionStateKind.stopped,
    );
    _emitState();
    _log('stop: state=stopped');
  }

  Future<void> updateServerPhoneNumber(String phoneNumber) async {
    await _persistence.saveServerPhoneNumber(phoneNumber);
    _state = _state.copyWith(errorMessage: null, clearError: true);
    _emitState();
    _log('updateServerPhoneNumber: saved $phoneNumber');
  }

  Future<void> updateTransmissionInterval(TransmissionInterval interval) async {
    await _persistence.saveTransmissionInterval(interval);
    _state = _state.copyWith(currentInterval: interval);
    // Restart scheduler with new interval
    _scheduler.restart(interval: interval, onTransmit: _transmitCycle);
    _emitState();
    _log('updateTransmissionInterval: ${interval.description}');
  }

  /// Core transmission cycle: acquire location → format → send SMS.
  ///
  /// This is called by the [TransmissionScheduler] on each tick.
  Future<void> _transmitCycle() async {
    _log('TRANSMIT_CYCLE BEGIN');

    final serverPhone = await _persistence.getServerPhoneNumber();
    if (serverPhone == null || serverPhone.isEmpty) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.configurationError,
        errorMessage: 'No Server phone number configured',
      );
      _emitState();
      _log('TRANSMIT_CYCLE: configurationError — no server phone');
      return;
    }

    _state = _state.copyWith(
      kind: ClientTransmissionStateKind.acquiringLocation,
      clearError: true,
    );
    _emitState();
    _log('TRANSMIT_CYCLE: state=acquiringLocation');

    LatLng? location;
    try {
      location = await _locationService.getCurrentLocation();
      _log('TRANSMIT_CYCLE: location acquired ${location.latitude}, ${location.longitude}');
    } on LocationServiceException catch (e) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.failed,
        errorMessage: _translateLocationError(e),
        clearError: false,
      );
      _emitState();
      _log('TRANSMIT_CYCLE: location FAILED — ${e.type}: ${e.message}');
      return;
    } catch (e) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.failed,
        errorMessage: 'Location acquisition failed: ${e.toString()}',
        clearError: false,
      );
      _emitState();
      _log('TRANSMIT_CYCLE: location FAILED — ${e.toString()}');
      return;
    }

    _state = _state.copyWith(lastKnownLocation: location);

    final payload = formatter.formatLocationForSms(location);
    _log('TRANSMIT_CYCLE: payload=$payload');

    _state = _state.copyWith(kind: ClientTransmissionStateKind.sendingSms);
    _emitState();
    _log('TRANSMIT_CYCLE: state=sendingSms');

    // DIAGNOSTIC GATE: Check before sending real SMS
    if (!realSmsTransmissionAllowed) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.smsBlockedForDiagnosticVerification,
        errorMessage: 'SMS BLOCKED FOR DIAGNOSTIC VERIFICATION',
      );
      _emitState();
      _log('TRANSMIT_CYCLE: SMS BLOCKED BY DIAGNOSTIC GATE');
      return;
    }

    final sendResult = await _smsService.sendSms(serverPhone, payload);
    _log('TRANSMIT_CYCLE: SMS result=$sendResult');

    final now = DateTime.now();
    if (sendResult == SmsSendResult.sent ||
        sendResult == SmsSendResult.sentUnconfirmed) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.sent,
        lastSendResult: sendResult,
        lastSentAt: now,
        errorMessage: null,
        clearError: true,
      );
      _emitState();
      _log('TRANSMIT_CYCLE: state=sent OK');
    } else {
      final errorMsg = switch (sendResult) {
        SmsSendResult.permissionDenied =>
          'SMS permission denied. Please enable SEND_SMS permission.',
        SmsSendResult.noSim => 'No SIM card available.',
        SmsSendResult.networkError => 'Network error while sending SMS.',
        SmsSendResult.invalidNumber => 'Invalid Server phone number.',
        SmsSendResult.unknown => 'Unknown error while sending SMS.',
        _ => 'SMS send failed.',
      };
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.failed,
        lastSendResult: sendResult,
        errorMessage: errorMsg,
        clearError: false,
      );
      _emitState();
      _log('TRANSMIT_CYCLE: state=failed — $errorMsg');
    }
  }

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

  void dispose() {
    stop();
    _stateController.close();
    _log('ClientRuntime.dispose()');
  }
}
