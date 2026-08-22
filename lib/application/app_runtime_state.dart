import '../domain/app_mode.dart';
import '../domain/lat_lng.dart';
import '../domain/transmission_interval.dart';
import '../services/sms_service.dart';

/// States representing the Client transmission lifecycle.
enum ClientTransmissionStateKind {
  idle,
  acquiringLocation,
  sendingSms,
  sent,
  failed,
  stopped,
  configurationError,
  smsBlockedForDiagnosticVerification,
}

/// Immutable state snapshot for the Client runtime.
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

  String get statusMessage {
    switch (kind) {
      case ClientTransmissionStateKind.idle:
        return 'Ready';
      case ClientTransmissionStateKind.acquiringLocation:
        return 'Acquiring location...';
      case ClientTransmissionStateKind.sendingSms:
        return errorMessage ?? 'Sending SMS...';
      case ClientTransmissionStateKind.sent:
        return 'Location sent';
      case ClientTransmissionStateKind.failed:
        return errorMessage ?? 'Transmission failed';
      case ClientTransmissionStateKind.stopped:
        return 'Stopped';
      case ClientTransmissionStateKind.configurationError:
        return errorMessage ?? 'Configuration error';
      case ClientTransmissionStateKind.smsBlockedForDiagnosticVerification:
        return errorMessage ?? 'SMS BLOCKED FOR DIAGNOSTIC VERIFICATION';
    }
  }
}

/// States representing the Server receive lifecycle.
enum ServerReceiveStateKind {
  notListening,
  listening,
  validLocationReceived,
  invalidMessage,
  receiveError,
}

/// Immutable state snapshot for the Server runtime.
class ServerReceiveState {
  final ServerReceiveStateKind kind;
  final LatLng? lastValidLocation;
  final DateTime? lastReceivedAt;
  final String? lastSender;
  final int validMessagesReceived;
  final bool isListening;
  final String? errorMessage;

  const ServerReceiveState({
    this.kind = ServerReceiveStateKind.notListening,
    this.lastValidLocation,
    this.lastReceivedAt,
    this.lastSender,
    this.validMessagesReceived = 0,
    this.isListening = false,
    this.errorMessage,
  });

  ServerReceiveState copyWith({
    ServerReceiveStateKind? kind,
    LatLng? lastValidLocation,
    DateTime? lastReceivedAt,
    String? lastSender,
    int? validMessagesReceived,
    bool? isListening,
    String? errorMessage,
    bool clearLocation = false,
    bool clearError = false,
    bool clearLastReceivedAt = false,
    bool clearLastSender = false,
  }) {
    return ServerReceiveState(
      kind: kind ?? this.kind,
      lastValidLocation: clearLocation
          ? null
          : (lastValidLocation ?? this.lastValidLocation),
      lastReceivedAt: clearLastReceivedAt
          ? null
          : (lastReceivedAt ?? this.lastReceivedAt),
      lastSender: clearLastSender ? null : (lastSender ?? this.lastSender),
      validMessagesReceived:
          validMessagesReceived ?? this.validMessagesReceived,
      isListening: isListening ?? this.isListening,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  String get statusMessage {
    switch (kind) {
      case ServerReceiveStateKind.notListening:
        return 'Not listening';
      case ServerReceiveStateKind.listening:
        return 'Listening for SMS...';
      case ServerReceiveStateKind.validLocationReceived:
        return 'Location received';
      case ServerReceiveStateKind.invalidMessage:
        return 'Invalid message ignored';
      case ServerReceiveStateKind.receiveError:
        return errorMessage ?? 'Receive error';
    }
  }
}

/// Combined application runtime state.
class AppRuntimeState {
  final AppMode mode;
  final ClientTransmissionState? clientState;
  final ServerReceiveState? serverState;

  const AppRuntimeState({
    this.mode = AppMode.client,
    this.clientState,
    this.serverState,
  });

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
}
