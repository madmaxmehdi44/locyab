import '../domain/sms_event.dart';

/// Service interface for SMS operations.
///
/// This interface separates SMS transport from the rest of the application.
/// SMS sending and receiving are independent concerns and must remain
/// separately testable per AGENTS.md §4.
///
/// The current protocol messages are plain "LAT,LNG" strings.
/// The transport layer is abstracted so the message format can be extended
/// later without changing the transport implementation.
abstract class SmsService {
  /// Sends an SMS message to the given phone number.
  ///
  /// The [message] is the SMS body (currently a LAT,LNG string).
  ///
  /// Returns an [SmsSendResult] indicating the outcome.
  ///
  /// May throw [SmsServiceException] on unrecoverable errors.
  Future<SmsSendResult> sendSms(String phoneNumber, String message);

  /// Returns whether SMS sending is currently possible (SIM available,
  /// permissions granted, network reachable).
  Future<bool> canSend();

  /// Returns the phone number of the device's default SMS slot, if available.
  ///
  /// Returns `null` if no SIM or phone number is available.
  Future<String?> getDefaultPhoneNumber();

  /// Returns the current SEND_SMS permission state.
  Future<SmsPermissionState> getSendPermissionState();

  /// Requests SEND_SMS permission.
  /// Returns the resulting permission state.
  Future<SmsPermissionState> requestSendPermission();

  /// Returns a stream of incoming SMS messages.
  ///
  /// Each [IncomingSms] represents a received message.
  /// The stream must not require the app UI to be visible.
  Stream<IncomingSms> getIncomingSmsStream();
}

/// Result of an SMS send operation.
enum SmsSendResult {
  /// The SMS was sent successfully.
  sent,

  /// The SMS was sent but delivery is not confirmed (SIM problem, network issue).
  sentUnconfirmed,

  /// The SMS could not be sent because permissions are denied.
  permissionDenied,

  /// The SMS could not be sent because no SIM is available.
  noSim,

  /// The SMS could not be sent due to a network error.
  networkError,

  /// The phone number is invalid.
  invalidNumber,

  /// An unknown error occurred.
  unknown,
}

/// Exception thrown when SMS operations fail with an unrecoverable error.
class SmsServiceException implements Exception {
  final String message;
  final SmsServiceErrorType type;

  const SmsServiceException(
    this.message, {
    this.type = SmsServiceErrorType.unknown,
  });

  @override
  String toString() => 'SmsServiceException: $message';
}

/// Categories of SMS service errors.
enum SmsServiceErrorType {
  unknown,
  permissionDenied,
  noSim,
  networkError,
  invalidNumber,
}

/// Platform permission state for SMS.
enum SmsPermissionState {
  /// Permission not yet requested.
  notDetermined,

  /// Permission granted.
  granted,

  /// Permission denied (can be re-requested).
  denied,

  /// Permission permanently denied (must use system settings).
  permanentlyDenied,
}
