import 'package:flutter/foundation.dart';
import '../domain/app_mode.dart';
import '../domain/lat_lng.dart';
import '../domain/location_data.dart';
import '../domain/transmission_interval.dart';
import '../services/sms_service.dart';

/// Application runtime state for both Client and Server modes.
///
/// This is the single source of truth for what the application is doing
/// at any point in time. All UI reads from this state. All services write to it.
@immutable
class AppRuntimeState {
  /// The current operating mode.
  final AppMode mode;

  /// Client-side transmission state (valid when mode == client).
  final ClientTransmissionState? clientState;

  /// Server-side receive state (valid when mode == server).
  final ServerReceiveState? serverState;

  const AppRuntimeState({
    required this.mode,
    this.clientState,
    this.serverState,
  });

  /// Creates the initial state with no mode selected.
  const AppRuntimeState.uninitialized()
      : mode = AppMode.client,
        clientState = null,
        serverState = null;

  AppRuntimeState copyWith({
    AppMode? mode,
    ClientTransmissionState? clientState,
    ServerReceiveState? serverState,
    bool clearClient = false,
    bool clearServer = false,
  }) {
    return AppRuntimeState(
      mode: mode ?? this.mode,
      clientState: clearClient ? null : (clientState ?? this.clientState),
      serverState: clearServer ? null : (serverState ?? this.serverState),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AppRuntimeState) return false;
    return mode == other.mode &&
        clientState == other.clientState &&
        serverState == other.serverState;
  }

  @override
  int get hashCode => Object.hash(mode, clientState, serverState);
}

/// Possible states during Client-side location transmission.
enum ClientTransmissionStateKind {
  /// Idle — not transmitting, but ready.
  idle,

  /// Acquiring current location from GPS.
  acquiringLocation,

  /// Formatting and sending SMS.
  sendingSms,

  /// SMS sent successfully.
  sent,

  /// SMS send failed.
  failed,

  /// Transmission was stopped by the user.
  stopped,

  /// Configuration is invalid (e.g. no server phone number).
  configurationError,
}

/// State of the Client transmission cycle.
@immutable
class ClientTransmissionState {
  final ClientTransmissionStateKind kind;
  final LatLng? lastKnownLocation;
  final String? errorMessage;
  final SmsSendResult? lastSendResult;
  final DateTime? lastSentAt;
  final TransmissionInterval? currentInterval;

  const ClientTransmissionState({
    this.kind = ClientTransmissionStateKind.idle,
    this.lastKnownLocation,
    this.errorMessage,
    this.lastSendResult,
    this.lastSentAt,
    this.currentInterval,
  });

  /// Whether the client is actively transmitting.
  bool get isTransmitting =>
      kind == ClientTransmissionStateKind.acquiringLocation ||
      kind == ClientTransmissionStateKind.sendingSms;

  /// Whether transmission is active (not stopped or in error state).
  bool get isActive => kind != ClientTransmissionStateKind.stopped &&
      kind != ClientTransmissionStateKind.configurationError;

  /// Creates a state for when transmission is not active.
  static const ClientTransmissionState idle =
      ClientTransmissionState(kind: ClientTransmissionStateKind.idle);

  /// Creates a state for configuration errors.
  static ClientTransmissionState configurationError(String message) {
    return ClientTransmissionState(
      kind: ClientTransmissionStateKind.configurationError,
      errorMessage: message,
    );
  }

  ClientTransmissionState copyWith({
    ClientTransmissionStateKind? kind,
    LatLng? lastKnownLocation,
    String? errorMessage,
    SmsSendResult? lastSendResult,
    DateTime? lastSentAt,
    TransmissionInterval? currentInterval,
    bool clearLocation = false,
    bool clearError = false,
    bool clearLastSendResult = false,
    bool clearLastSentAt = false,
    bool clearCurrentInterval = false,
  }) {
    return ClientTransmissionState(
      kind: kind ?? this.kind,
      lastKnownLocation: clearLocation
          ? null
          : (lastKnownLocation ?? this.lastKnownLocation),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastSendResult: clearLastSendResult
          ? null
          : (lastSendResult ?? this.lastSendResult),
      lastSentAt: clearLastSentAt ? null : (lastSentAt ?? this.lastSentAt),
      currentInterval: clearCurrentInterval
          ? null
          : (currentInterval ?? this.currentInterval),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ClientTransmissionState) return false;
    return kind == other.kind &&
        lastKnownLocation == other.lastKnownLocation &&
        errorMessage == other.errorMessage &&
        lastSendResult == other.lastSendResult &&
        lastSentAt == other.lastSentAt &&
        currentInterval == other.currentInterval;
  }

  @override
  int get hashCode => Object.hash(
      kind, lastKnownLocation, errorMessage, lastSendResult, lastSentAt, currentInterval);
}

/// Possible states for Server-side SMS receive handling.
enum ServerReceiveStateKind {
  /// Listening for incoming SMS.
  listening,

  /// A valid LAT,LNG message was received and parsed.
  validLocationReceived,

  /// An invalid or unrelated SMS was received.
  invalidMessage,

  /// An error occurred during receive processing.
  receiveError,
}

/// State of the Server receive cycle.
@immutable
class ServerReceiveState {
  final ServerReceiveStateKind kind;
  final LatLng? lastValidLocation;
  final DateTime? lastReceivedAt;
  final String? lastSender;
  final String? errorMessage;
  final int validMessagesReceived;

  const ServerReceiveState({
    this.kind = ServerReceiveStateKind.listening,
    this.lastValidLocation,
    this.lastReceivedAt,
    this.lastSender,
    this.errorMessage,
    this.validMessagesReceived = 0,
  });

  /// Whether the server is listening for incoming SMS.
  bool get isListening => kind == ServerReceiveStateKind.listening;

  /// Whether a valid location has been received at least once.
  bool get hasValidLocation => lastValidLocation != null;

  /// Human-readable status message.
  String get statusMessage {
    switch (kind) {
      case ServerReceiveStateKind.listening:
        return 'Listening for SMS...';
      case ServerReceiveStateKind.validLocationReceived:
        return 'Location received from $lastSender';
      case ServerReceiveStateKind.invalidMessage:
        return 'Ignored: not a Locyab message';
      case ServerReceiveStateKind.receiveError:
        return 'Error: $errorMessage';
    }
  }

  ServerReceiveState copyWith({
    ServerReceiveStateKind? kind,
    LatLng? lastValidLocation,
    DateTime? lastReceivedAt,
    String? lastSender,
    String? errorMessage,
    int? validMessagesReceived,
    bool clearLocation = false,
    bool clearError = false,
  }) {
    return ServerReceiveState(
      kind: kind ?? this.kind,
      lastValidLocation: clearLocation
          ? null
          : (lastValidLocation ?? this.lastValidLocation),
      lastReceivedAt: lastReceivedAt ?? this.lastReceivedAt,
      lastSender: lastSender ?? this.lastSender,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      validMessagesReceived:
          validMessagesReceived ?? this.validMessagesReceived,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ServerReceiveState) return false;
    return kind == other.kind &&
        lastValidLocation == other.lastValidLocation &&
        lastReceivedAt == other.lastReceivedAt &&
        lastSender == other.lastSender &&
        errorMessage == other.errorMessage &&
        validMessagesReceived == other.validMessagesReceived;
  }

  @override
  int get hashCode => Object.hash(
      kind, lastValidLocation, lastReceivedAt, lastSender, errorMessage, validMessagesReceived);
}