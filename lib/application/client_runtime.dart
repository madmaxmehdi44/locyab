import 'dart:async';
import '../application/app_runtime_state.dart';
import '../application/transmission_scheduler.dart';
import '../domain/lat_lng.dart';
import '../domain/location_data.dart';
import '../domain/message_formatter.dart' as formatter;
import '../domain/transmission_interval.dart';
import '../domain/sms_event.dart' as sms_event;
import '../services/location_service.dart';
import '../services/persistence_service.dart';
import '../services/sms_service.dart';

/// Client-side runtime that wires LocationService → SMS → Persistence.
class ClientRuntime {
  final LocationService _locationService;
  final SmsService _smsService;
  final PersistenceService _persistence;
  final TransmissionScheduler _scheduler;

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
  }) : _locationService = locationService,
       _smsService = smsService,
       _persistence = persistence,
       _scheduler = TransmissionScheduler() {
    _scheduler.tickStream.listen((_) {
      _transmitCycle();
    });
  }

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

    _state = _state.copyWith(currentInterval: interval, errorMessage: null);
    _emitState();
    return _state;
  }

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

    _state = _state.copyWith(
      kind: ClientTransmissionStateKind.idle,
      errorMessage: null,
      clearError: true,
    );
    _emitState();

    _scheduler.start(
      interval: interval,
      enabled: true,
      onTransmit: _transmitCycle,
    );
  }

  void stop() {
    _scheduler.stop();
    _locationSubscription?.cancel();
    _locationSubscription = null;
    _state = const ClientTransmissionState(
      kind: ClientTransmissionStateKind.stopped,
    );
    _emitState();
  }

  Future<void> updateServerPhoneNumber(String phoneNumber) async {
    await _persistence.saveServerPhoneNumber(phoneNumber);
    if (_scheduler.isRunning) {
      final interval = _state.currentInterval;
      if (interval != null) {
        _scheduler.restart(interval: interval, onTransmit: _transmitCycle);
      }
    }
    _state = _state.copyWith(errorMessage: null, clearError: true);
    _emitState();
  }

  Future<void> updateTransmissionInterval(TransmissionInterval interval) async {
    await _persistence.saveTransmissionInterval(interval);
    if (_scheduler.isRunning) {
      _scheduler.restart(interval: interval, onTransmit: _transmitCycle);
    }
    _state = _state.copyWith(currentInterval: interval);
    _emitState();
  }

  Future<void> _transmitCycle() async {
    final serverPhone = await _persistence.getServerPhoneNumber();
    if (serverPhone == null || serverPhone.isEmpty) {
      _state = ClientTransmissionState.configurationError(
        'No Server phone number configured',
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
