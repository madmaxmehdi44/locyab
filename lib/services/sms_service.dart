/// Service interface for SMS operations.
///
/// This interface abstracts SMS sending and receiving capabilities
/// so that the rest of the application does not depend on the
/// platform-specific SMS implementation.
///
/// The SMS protocol currently uses plain "LAT,LNG" payloads.
/// Future protocol versions may extend this, but the interface
/// is designed to accommodate such changes without major refactoring.
abstract class SmsService {
  /// Sends an SMS message to the given phone number.
  ///
  /// Returns `true` if the message was sent successfully.
  Future<bool> sendSms(String phoneNumber, String message);

  /// Stream of incoming SMS messages.
  Stream<SmsMessage> get incomingMessages;

  /// Checks whether SMS sending is possible.
  Future<bool> canSend();

  /// Checks whether SMS receiving is possible.
  Future<bool> canReceive();
}

/// Represents an incoming SMS message.
class SmsMessage {
  final String sender;
  final String message;
  final DateTime receivedAt;

  const SmsMessage({
    required this.sender,
    required this.message,
    required this.receivedAt,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SmsMessage) return false;
    return sender == other.sender &&
        message == other.message &&
        receivedAt == other.receivedAt;
  }

  @override
  int get hashCode => Object.hash(sender, message, receivedAt);

  @override
  String toString() =>
      'SmsMessage(sender: $sender, message: "$message", receivedAt: $receivedAt)';
}

/// Exception thrown when SMS operations fail.
class SmsServiceException implements Exception {
  final String message;
  const SmsServiceException(this.message);

  @override
  String toString() => 'SmsServiceException: $message';
}

/// Exception thrown when SMS permissions are denied.
class SmsPermissionDeniedException implements Exception {
  final String message;
  const SmsPermissionDeniedException([
    this.message = 'SMS permission was denied by the user',
  ]);

  @override
  String toString() => 'SmsPermissionDeniedException: $message';
}
