import 'dart:async';
import '../application/app_runtime_state.dart';
import '../domain/lat_lng.dart';
import '../domain/coordinate_parser.dart';
import '../domain/sms_event.dart';
import '../services/persistence_service.dart';
import '../services/sms_service.dart';

/// Server-side runtime that wires SmsService incoming stream → parser → location state.
///
/// Responsibilities:
/// - Listen to the SmsService incoming SMS stream
/// - Parse each incoming message as LAT,LNG using CoordinateParser
/// - Validate parsed coordinates
/// - Update the current Server-side Client location state
/// - Update last-received status/time
/// - Ignore invalid or unrelated messages safely
///
/// This class does NOT:
/// - Put parsing logic in Kotlin
/// - Modify the SMS protocol
/// - Persist every SMS event (only the last valid location/timestamp)
/// - Render UI
class ServerRuntime {
  final SmsService _smsService;
  final PersistenceService _persistence;

  ServerReceiveState _state = const ServerReceiveState();
  StreamSubscription<IncomingSms>? _smsSubscription;

  /// Current server state, exposed for UI observation.
  ServerReceiveState get state => _state;

  /// Stream of state changes for reactive UI.
  final _stateController = StreamController<ServerReceiveState>.broadcast();
  Stream<ServerReceiveState> get stateStream => _stateController.stream;

  /// Diagnostic logging.
  final _diagnosticLog = <String>[];
  List<String> get diagnosticLog => List.unmodifiable(_diagnosticLog);
  void _log(String message) {
    _diagnosticLog.add('${DateTime.now().millisecond}: $message');
    if (_diagnosticLog.length > 200) {
      _diagnosticLog.removeRange(0, _diagnosticLog.length - 200);
    }
  }

  ServerRuntime({required this._smsService, required this._persistence});

  /// Initializes the server by loading persisted state.
  Future<ServerReceiveState> initialize() async {
    _log('ServerRuntime.initialize() BEGIN');

    final lastLocation = await _persistence.getLastLocation();
    final lastUpdateTime = await _persistence.getLastUpdateTime();

    _log('initialize: lastLocation=$lastLocation, lastUpdateTime=$lastUpdateTime');

    if (lastLocation != null && lastUpdateTime != null) {
      _state = _state.copyWith(
        kind: ServerReceiveStateKind.validLocationReceived,
        lastValidLocation: lastLocation,
        lastReceivedAt: DateTime.fromMillisecondsSinceEpoch(lastUpdateTime),
        clearLocation: false,
      );
      _log('initialize: restored persisted state');
    }

    _emitState();
    _log('initialize: DONE');
    return _state;
  }

  /// Starts listening for incoming SMS.
  Future<void> start() async {
    _log('ServerRuntime.start() BEGIN');

    _state = _state.copyWith(
      kind: ServerReceiveStateKind.listening,
      clearError: true,
    );
    _emitState();
    _log('start: state=listening');

    _smsSubscription?.cancel();
    _smsSubscription = _smsService.getIncomingSmsStream().listen(
      _onIncomingSms,
      onError: (error) {
        _state = _state.copyWith(
          kind: ServerReceiveStateKind.receiveError,
          errorMessage: 'SMS stream error: ${error.toString()}',
          clearError: false,
        );
        _emitState();
        _log('stream ERROR: $error');
      },
    );
    _log('start: subscription active');
  }

  /// Stops listening for incoming SMS.
  void stop() {
    _log('ServerRuntime.stop() BEGIN');
    _smsSubscription?.cancel();
    _smsSubscription = null;
    _log('stop: DONE');
  }

  /// Processes an incoming SMS message.
  void _onIncomingSms(IncomingSms sms) {
    _log('SMS received: sender=${sms.sender}, body=${sms.body}');

    final parseResult = CoordinateParser.parse(sms.body);

    if (parseResult.isFailure) {
      _state = _state.copyWith(
        kind: ServerReceiveStateKind.invalidMessage,
        lastSender: sms.sender,
        clearError: true,
      );
      _emitState();
      _log('SMS: invalid — "${sms.body}" → kind=invalidMessage');
      return;
    }

    final location = parseResult.value!;
    final now = DateTime.now();

    _state = _state.copyWith(
      kind: ServerReceiveStateKind.validLocationReceived,
      lastValidLocation: location,
      lastReceivedAt: now,
      lastSender: sms.sender,
      validMessagesReceived: _state.validMessagesReceived + 1,
      clearError: true,
    );
    _emitState();
    _log('SMS: valid ${location.latitude},${location.longitude} from ${sms.sender}');
    _log('SMS: validMessagesReceived=${_state.validMessagesReceived}');

    _persistLocation(location, now);
  }

  Future<void> _persistLocation(LatLng location, DateTime timestamp) async {
    try {
      await _persistence.saveLastLocation(location);
      await _persistence.saveLastUpdateTime(timestamp.millisecondsSinceEpoch);
      _log('persist: saved location to persistence');
    } catch (e) {
      _log('persist: ERROR — $e');
    }
  }

  void dispose() {
    stop();
    _stateController.close();
    _log('ServerRuntime.dispose()');
  }
}
