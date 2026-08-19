import 'package:flutter/foundation.dart';
import '../domain/app_mode.dart';
import '../domain/lat_lng.dart';
import '../domain/location_data.dart';
import '../domain/transmission_interval.dart';
import '../services/sms_service.dart';

/// Application runtime state for both Client and Server modes.
@immutable
class AppRuntimeState {
  final AppMode mode;
  final ClientTransmissionState? clientState;
  final ServerReceiveState? serverState;

  const AppRuntimeState({
    required this.mode,
    this.clientState,
    this.serverState,
  });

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

enum ClientTransmissionStateKind {
  idle,
  acquiringLocation,
  sendingSms,
  sent,
  failed,
  stopped,
  configurationError,
}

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

  bool get isTransmitting =>
      kind == ClientTransmissionStateKind.acquiringLocation ||
      kind == ClientTransmissionStateKind.sendingSms;

  bool get isActive =>
      kind != ClientTransmissionStateKind.stopped &&
      kind != ClientTransmissionStateKind.configurationError;

  static const ClientTransmissionState idle = ClientTransmissionState(
    kind: ClientTransmissionStateKind.idle,
  );

  static ClientTransmissionState configurationError(String message) =>
      ClientTransmissionState(
        kind: ClientTransmissionStateKind.configurationError,
        errorMessage: message,
      );

  String get statusMessage {
    switch (kind) {
      case ClientTransmissionStateKind.idle:
        return 'Ready';
      case ClientTransmissionStateKind.acquiringLocation:
        return 'Acquiring location...';
      case ClientTransmissionStateKind.sendingSms:
        return 'Sending SMS...';
      case ClientTransmissionStateKind.sent:
        return 'Location sent';
      case ClientTransmissionStateKind.failed:
        return errorMessage ?? 'Transmission failed';
      case ClientTransmissionStateKind.stopped:
        return 'Stopped';
      case ClientTransmissionStateKind.configurationError:
        return errorMessage ?? 'Configuration error';
    }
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
    kind,
    lastKnownLocation,
    errorMessage,
    lastSendResult,
    lastSentAt,
    currentInterval,
  );
}

enum ServerReceiveStateKind {
  listening,
  validLocationReceived,
  invalidMessage,
  receiveError,
}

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

  bool get isListening => kind == ServerReceiveStateKind.listening;
  bool get hasValidLocation => lastValidLocation != null;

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
    kind,
    lastValidLocation,
    lastReceivedAt,
    lastSender,
    errorMessage,
    validMessagesReceived,
  );
}
