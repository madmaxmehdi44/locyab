import 'dart:async';
import '../application/app_runtime_state.dart';
import '../domain/lat_lng.dart';
import '../domain/lat_lng.dart';
import '../domain/message_formatter.dart' as formatter;
import '../domain/sms_event.dart';
import '../domain/coordinate_parser.dart';
import '../domain/transmission_interval.dart';
import '../services/location_service.dart';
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

  ServerRuntime({
    required SmsService smsService,
    required PersistenceService persistence,
  })  : _smsService = smsService,
        _persistence = persistence;

  /// Initializes the server by starting to listen for incoming SMS.
  ///
  /// Returns the initial state.
  Future<ServerReceiveState> initialize() async {
    // Check SMS permission
    final permissionState = await _smsService.getSendPermissionState();
    // Note: RECEIVE_SMS permission is separate from SEND_SMS.
    // For receive, we check if the stream works.
    // The actual receive permission is handled by the Android manifest.

    // Load last known location from persistence
    final lastLocation = await _persistence.getLastLocation();
    final lastUpdateTime = await _persistence.getLastUpdateTime();

    if (lastLocation != null && lastUpdateTime != null) {
      _state = _state.copyWith(
        kind: ServerReceiveStateKind.validLocationReceived,
        lastValidLocation: lastLocation,
        lastReceivedAt: DateTime.fromMillisecondsSinceEpoch(lastUpdateTime),
        clearLocation: false,
      );
    }

    _emitState();
    return _state;
  }

  /// Starts listening for incoming SMS.
  Future<void> start() async {
    // Clear any error state
    _state = _state.copyWith(
      kind: ServerReceiveStateKind.listening,
      clearError: true,
    );
    _emitState();

    // Listen to the SMS stream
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
      },
    );
  }

  /// Stops listening for incoming SMS.
  void stop() {
    _smsSubscription?.cancel();
    _smsSubscription = null;
  }

  /// Processes an incoming SMS message.
  void _onIncomingSms(IncomingSms sms) {
    // Step 1: Parse the message as LAT,LNG
    final parseResult = CoordinateParser.parse(sms.body);

    if (parseResult.isFailure) {
      // Invalid or unrelated message — ignore safely
      _state = _state.copyWith(
        kind: ServerReceiveStateKind.invalidMessage,
        lastSender: sms.sender,
        clearError: true,
      );
      _emitState();
      return;
    }

    // Step 2: Valid location received
    final location = parseResult.value!;
    final now = DateTime.now();

    // Step 3: Update state
    _state = _state.copyWith(
      kind: ServerReceiveStateKind.validLocationReceived,
      lastValidLocation: location,
      lastReceivedAt: now,
      lastSender: sms.sender,
      validMessagesReceived: _state.validMessagesReceived + 1,
      clearError: true,
    );
    _emitState();

    // Step 4: Persist last known location and timestamp
    _persistLocation(location, now);
  }

  /// Persists the last valid location and timestamp.
  Future<void> _persistLocation(LatLng location, DateTime timestamp) async {
    try {
      await _persistence.saveLastLocation(location);
      await _persistence.saveLastUpdateTime(
        timestamp.millisecondsSinceEpoch,
      );
    } catch (e) {
      // Don't crash — persistence failure shouldn't affect receive processing
      // The in-memory state is already updated
    }
  }

  /// Cleans up resources.
  void dispose() {
    stop();
    _stateController.close();
  }

  void _emitState() {
    _stateController.add(_state);
  }
}