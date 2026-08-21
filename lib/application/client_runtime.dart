import 'dart:async';
import '../domain/transmission_interval.dart';
import '../domain/message_formatter.dart' as formatter;
import '../domain/location_data.dart';
import '../domain/lat_lng.dart';
import '../application/app_runtime_state.dart';
import '../services/location_service.dart';
import '../services/persistence_service.dart';
import '../services/sms_service.dart';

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

  ClientTransmissionState get state => _state;

  final _stateController =
      StreamController<ClientTransmissionState>.broadcast();
  Stream<ClientTransmissionState> get stateStream => _stateController.stream;

  ClientRuntime({
    required LocationService locationService,
    required SmsService smsService,
    required PersistenceService persistence,
  })  : _locationService = locationService,
        _smsService = smsService,
        _persistence = persistence;

  Future<ClientTransmissionState> initialize() async {
    final serverPhone = await _persistence.getServerPhoneNumber();
    final interval = await _persistence.getTransmissionInterval();

    if (serverPhone == null || serverPhone.isEmpty) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.configurationError,
        errorMessage: 'No Server phone number configured',
      );
      _emitState();
      return _state;
    }

    if (interval == null) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.configurationError,
        errorMessage: 'No transmission interval configured',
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

  Future<void> start() async {
    final serverPhone = await _persistence.getServerPhoneNumber();
    final interval = await _persistence.getTransmissionInterval();

    if (serverPhone == null || serverPhone.isEmpty) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.configurationError,
        errorMessage: 'No Server phone number configured',
      );
      _emitState();
      return;
    }

    if (interval == null) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.configurationError,
        errorMessage: 'No transmission interval configured',
      );
      _emitState();
      return;
    }

    _state = _state.copyWith(
      kind: ClientTransmissionStateKind.idle,
      errorMessage: null,
      clearError: true,
    );
    _emitState();

    _locationSubscription?.cancel();
    _locationSubscription = _locationService.getPositionStream().listen((data) {
      if (data.hasCoordinates && data.coordinates != null) {
        _state = _state.copyWith(lastKnownLocation: data.coordinates);
        _emitState();
      }
    });

    await _transmitCycle();
  }

  void stop() {
    _locationSubscription?.cancel();
    _locationSubscription = null;
    _state = const ClientTransmissionState(
      kind: ClientTransmissionStateKind.stopped,
    );
    _emitState();
  }

  Future<void> updateServerPhoneNumber(String phoneNumber) async {
    await _persistence.saveServerPhoneNumber(phoneNumber);
    _state = _state.copyWith(errorMessage: null, clearError: true);
    _emitState();
  }

  Future<void> updateTransmissionInterval(TransmissionInterval interval) async {
    await _persistence.saveTransmissionInterval(interval);
    _state = _state.copyWith(currentInterval: interval);
    _emitState();
  }

  Future<void> _transmitCycle() async {
    final serverPhone = await _persistence.getServerPhoneNumber();
    if (serverPhone == null || serverPhone.isEmpty) {
      _state = _state.copyWith(
        kind: ClientTransmissionStateKind.configurationError,
        errorMessage: 'No Server phone number configured',
      );
      _emitState();
      return;
    }

    _state = _state.copyWith(
      kind: ClientTransmissionStateKind.acquiringLocation,
      clearError: true,
    );
    _emitState();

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

    _state = _state.copyWith(lastKnownLocation: location);

    final payload = formatter.formatLocationForSms(location);

    _state = _state.copyWith(kind: ClientTransmissionStateKind.sendingSms);
    _emitState();

    final sendResult = await _smsService.sendSms(serverPhone, payload);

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
    }
    _emitState();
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
  }
}
