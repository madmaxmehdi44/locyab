import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../domain/location_data.dart';
import '../domain/transmission_interval.dart';
import '../services/sms_service.dart';

/// States representing the Client transmission lifecycle.
enum ClientTransmissionStateKind {
  /// Idle, not currently transmitting.
  idle,

  /// Acquiring a new GPS location.
  acquiringLocation,

  /// Sending the formatted SMS.
  sendingSms,

  /// SMS sent successfully (or sent unconfirmed).
  sent,

  /// Transmission failed.
  failed,

  /// Transmission stopped by user.
  stopped,

  /// Configuration is missing or invalid.
  configurationError,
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
      lastKnownLocation: clearLocation ? null : (lastKnownLocation ?? this.lastKnownLocation),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastSendResult: clearLastSendResult ? null : (lastSendResult ?? this.lastSendResult),
      lastSentAt: clearLastSentAt ? null : (lastSentAt ?? this.lastSentAt),
      currentInterval: clearCurrentInterval ? null : (currentInterval ?? this.currentInterval),
    );
  }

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
}
