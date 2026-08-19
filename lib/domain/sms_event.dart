/// Represents a received SMS message from the Android platform.
///
/// Pure Dart, no Android types. The domain layer sees only this
/// application-level type, never Android [SmsMessage] or similar.
class IncomingSms {
  /// Sender's phone number.
  final String sender;

  /// Message body text (the raw SMS payload).
  final String body;

  /// Timestamp when the SMS was received, in milliseconds since epoch,
  /// or null if available.
  final int? timestampMillis;

  const IncomingSms({
    required this.sender,
    required this.body,
    this.timestampMillis,
  });

  @override
  String toString() =>
      'IncomingSms(sender: $sender, body: $body, timestampMillis: $timestampMillis)';

  @override
  bool operator ==(Object other) =>
      other is IncomingSms &&
      sender == other.sender &&
      body == other.body &&
      timestampMillis == other.timestampMillis;

  @override
  int get hashCode => Object.hash(sender, body, timestampMillis);
}
